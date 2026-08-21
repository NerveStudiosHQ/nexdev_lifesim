--- NEX.dev LifeSim - schedule.
---
--- Recurring rules are materialized lazily into dated occurrences for a short
--- window, never months ahead. Occurrence status is resolved by arrival, and by
--- a sweep folded into the engine tick rather than its own loop.

LifeSim = LifeSim or {}
LifeSim.Schedule = {}

local Schedule = LifeSim.Schedule
local Clock = LifeSim.Clock
local Utils = LifeSim.Utils
local Status = LifeSim.OccurrenceStatus

--- cache[characterId] = occurrence[]
---@type table<string, table[]>
local cache = {}

---@param row table
---@return table
local function toOccurrence(row)
    local meta = nil

    if type(row.meta) == 'string' and row.meta ~= '' then
        local ok, decoded = pcall(json.decode, row.meta)
        meta = ok and decoded or nil
    end

    return {
        id = row.id,
        ruleId = row.rule_id,
        category = row.category,
        title = row.title,
        anchorId = row.anchor_id,
        location = LifeSim.LocationLabel(row.anchor_id),
        startsAt = Clock.fromSql(row.starts_at) or 0,
        endsAt = Clock.fromSql(row.ends_at) or 0,
        status = row.status,
        meta = meta,
    }
end

--- True when the bitmask covers this weekday. wday is 1 = Sunday.
---@param mask integer
---@param wday integer
---@return boolean
local function maskCoversDay(mask, wday)
    return (mask & (1 << (wday - 1))) ~= 0
end

--- Creates the default rules for a character's job, once.
---@param characterId string
---@param job string
local function seedRoutines(characterId, job)
    local routines = LifeSim.GetRoutines(job)
    if #routines == 0 then return end

    local existing = MySQL.query.await([[
        SELECT `meta` FROM `nexdev_lifesim_schedule_rules` WHERE `character_id` = ?
    ]], { characterId }) or {}

    local seeded = {}

    for i = 1, #existing do
        local raw = existing[i].meta

        if type(raw) == 'string' and raw ~= '' then
            local ok, decoded = pcall(json.decode, raw)

            if ok and type(decoded) == 'table' and decoded.routineKey then
                seeded[decoded.routineKey] = true
            end
        end
    end

    for i = 1, #routines do
        local routine = routines[i]

        if not seeded[routine.key] then
            MySQL.insert.await([[
                INSERT INTO `nexdev_lifesim_schedule_rules`
                    (`character_id`, `category`, `title`, `days_mask`, `start_minute`,
                     `duration_min`, `anchor_id`, `active`, `meta`)
                VALUES (?, ?, ?, ?, ?, ?, ?, 1, ?)
            ]], {
                characterId,
                routine.category,
                Utils.truncate(routine.title, 96),
                routine.days,
                routine.startMinute,
                routine.durationMin,
                routine.anchor,
                json.encode({ routineKey = routine.key, actor = routine.actor }),
            })
        end
    end
end

--- Expands active rules into dated occurrences for today and the configured
--- lookahead. The unique key on (character, rule, start) makes this idempotent.
---@param characterId string
local function materialize(characterId)
    local rules = MySQL.query.await([[
        SELECT `id`, `category`, `title`, `days_mask`, `start_minute`,
               `duration_min`, `anchor_id`, `meta`
        FROM `nexdev_lifesim_schedule_rules`
        WHERE `character_id` = ? AND `active` = 1
    ]], { characterId }) or {}

    if #rules == 0 then return end

    local today = Clock.dayStart()
    local daysAhead = math.max(0, Config.Schedule.MaterializeDaysAhead or 0)

    for offset = 0, daysAhead do
        local dayStart = today + (offset * 86400)
        local wday = Clock.dayOfWeek(dayStart + 43200)

        for i = 1, #rules do
            local rule = rules[i]

            if maskCoversDay(rule.days_mask, wday) then
                local startsAt = Clock.atMinute(dayStart, rule.start_minute)

                MySQL.insert.await([[
                    INSERT IGNORE INTO `nexdev_lifesim_schedule_occurrences`
                        (`character_id`, `rule_id`, `category`, `title`, `anchor_id`,
                         `starts_at`, `ends_at`, `status`, `meta`)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
                ]], {
                    characterId,
                    rule.id,
                    rule.category,
                    rule.title,
                    rule.anchor_id,
                    Clock.toSql(startsAt),
                    Clock.toSql(startsAt + (rule.duration_min * 60)),
                    Status.SCHEDULED,
                    rule.meta,
                })
            end
        end
    end
end

--- Reads the visible window into memory: yesterday through the lookahead.
---@param characterId string
local function refresh(characterId)
    local from = Clock.dayStart() - 86400
    local to = Clock.dayStart() + ((Config.Schedule.MaterializeDaysAhead + 1) * 86400)

    local rows = MySQL.query.await([[
        SELECT `id`, `rule_id`, `category`, `title`, `anchor_id`, `starts_at`,
               `ends_at`, `status`, `meta`
        FROM `nexdev_lifesim_schedule_occurrences`
        WHERE `character_id` = ? AND `starts_at` >= ? AND `starts_at` < ?
        ORDER BY `starts_at` ASC
    ]], { characterId, Clock.toSql(from), Clock.toSql(to) }) or {}

    local out = {}

    for i = 1, #rows do
        out[i] = toOccurrence(rows[i])
    end

    cache[characterId] = out
end

--- Loads a character's schedule: seed, materialize, read.
---@param characterId string
---@param job string
function Schedule.load(characterId, job)
    if not Config.Schedule.Enabled then
        cache[characterId] = {}
        return
    end

    seedRoutines(characterId, job)
    materialize(characterId)
    refresh(characterId)
end

---@param characterId string
function Schedule.unload(characterId)
    cache[characterId] = nil
end

---@param characterId string
---@return table[]
function Schedule.list(characterId)
    return cache[characterId] or {}
end

--- Occurrences starting today, in world time.
---@param characterId string
---@return table[]
function Schedule.today(characterId)
    local dayStart = Clock.dayStart()
    local dayEnd = dayStart + 86400
    local out = {}

    for _, occurrence in ipairs(cache[characterId] or {}) do
        if occurrence.startsAt >= dayStart and occurrence.startsAt < dayEnd then
            out[#out + 1] = occurrence
        end
    end

    return out
end

--- The next occurrence the character has not resolved yet.
---@param characterId string
---@return table?
function Schedule.next(characterId)
    local now = Clock.now()

    for _, occurrence in ipairs(cache[characterId] or {}) do
        if occurrence.status == Status.SCHEDULED and occurrence.endsAt > now then
            return occurrence
        end
    end

    return nil
end

---@param characterId string
---@param anchorId string
---@return table? occurrence currently open at that anchor
function Schedule.openAtAnchor(characterId, anchorId)
    local now = Clock.now()

    for _, occurrence in ipairs(cache[characterId] or {}) do
        if occurrence.status == Status.SCHEDULED
            and occurrence.anchorId == anchorId
            and now >= (occurrence.startsAt - 900)
            and now <= occurrence.endsAt
        then
            return occurrence
        end
    end

    return nil
end

---@param occurrenceId integer
---@param status string
---@param resolvedAt integer
local function persistStatus(occurrenceId, status, resolvedAt)
    MySQL.update([[
        UPDATE `nexdev_lifesim_schedule_occurrences`
        SET `status` = ?, `resolved_at` = ?
        WHERE `id` = ?
    ]], { status, Clock.toSql(resolvedAt), occurrenceId })
end

--- Records an arrival. Called only after the server has verified the position.
---@param characterId string
---@param occurrence table
---@return string status
function Schedule.attend(characterId, occurrence)
    local now = Clock.now()
    local grace = (Config.Schedule.GraceMinutes or 0) * 60
    local status = now <= (occurrence.startsAt + grace) and Status.ATTENDED or Status.LATE

    occurrence.status = status
    persistStatus(occurrence.id, status, now)

    local actor = occurrence.meta and occurrence.meta.actor

    LifeSim.Consequences.apply(characterId, {
        drives = {
            [LifeSim.Drive.OBLIGATION_DEBT] = status == Status.ATTENDED and -10 or -4,
            [LifeSim.Drive.WORK_PRESSURE] = occurrence.category == 'WORK' and -25 or nil,
            [LifeSim.Drive.SOCIAL_PRESSURE] = occurrence.category == 'SOCIAL' and -30 or nil,
        },
        relationship = actor and {
            actorId = actor,
            trust = status == Status.ATTENDED and 3 or 1,
            familiarity = 2,
            affinity = status == Status.ATTENDED and 2 or 0,
            tension = status == Status.ATTENDED and -2 or 0,
            kind = 'showed_up',
        } or nil,
        feed = {
            kind = occurrence.category,
            title = status == Status.ATTENDED
                and ('Showed up: %s'):format(occurrence.title)
                or ('Arrived late: %s'):format(occurrence.title),
            body = occurrence.location,
        },
    }, { sourceType = 'schedule', sourceId = occurrence.id })

    return status
end

--- Marks anything whose window has closed unattended. Runs inside the engine
--- tick, scoped to one character.
---@param characterId string
---@return integer missed
function Schedule.sweep(characterId)
    local occurrences = cache[characterId]
    if not occurrences then return 0 end

    local now = Clock.now()
    local missed = 0

    for _, occurrence in ipairs(occurrences) do
        if occurrence.status == Status.SCHEDULED and occurrence.endsAt < now then
            occurrence.status = Status.MISSED
            persistStatus(occurrence.id, Status.MISSED, now)
            missed = missed + 1

            local actor = occurrence.meta and occurrence.meta.actor

            LifeSim.Consequences.apply(characterId, {
                drives = {
                    [LifeSim.Drive.OBLIGATION_DEBT] = Config.Schedule.MissedObligationDebt,
                },
                relationship = actor and {
                    actorId = actor,
                    trust = -5,
                    affinity = -3,
                    tension = 6,
                    kind = 'no_show',
                } or nil,
                feed = {
                    kind = LifeSim.FeedKind.SCHEDULE,
                    title = ('Missed: %s'):format(occurrence.title),
                    body = occurrence.location,
                },
                notify = {
                    kind = LifeSim.FeedKind.SCHEDULE,
                    title = ('You missed %s'):format(occurrence.title),
                    body = actor and 'They noticed.' or nil,
                },
            }, { sourceType = 'schedule', sourceId = occurrence.id })
        end
    end

    return missed
end

--- Adds a one off commitment. Used by event consequences.
---@param characterId string
---@param spec { title: string, category: string, anchor?: string, startsAt: integer, durationMin: integer, actor?: string }
---@return table? occurrence
function Schedule.addOccurrence(characterId, spec)
    if not Config.Schedule.Enabled then return nil end

    local startsAt = spec.startsAt
    local endsAt = startsAt + ((spec.durationMin or 60) * 60)

    local id = MySQL.insert.await([[
        INSERT INTO `nexdev_lifesim_schedule_occurrences`
            (`character_id`, `rule_id`, `category`, `title`, `anchor_id`,
             `starts_at`, `ends_at`, `status`, `meta`)
        VALUES (?, NULL, ?, ?, ?, ?, ?, ?, ?)
    ]], {
        characterId,
        spec.category or 'PERSONAL',
        Utils.truncate(spec.title, 96),
        spec.anchor,
        Clock.toSql(startsAt),
        Clock.toSql(endsAt),
        Status.SCHEDULED,
        spec.actor and json.encode({ actor = spec.actor }) or nil,
    })

    local occurrence = {
        id = id,
        ruleId = nil,
        category = spec.category or 'PERSONAL',
        title = spec.title,
        anchorId = spec.anchor,
        location = LifeSim.LocationLabel(spec.anchor),
        startsAt = startsAt,
        endsAt = endsAt,
        status = Status.SCHEDULED,
        meta = spec.actor and { actor = spec.actor } or nil,
    }

    local store = cache[characterId]

    if store then
        store[#store + 1] = occurrence
        table.sort(store, function(a, b) return a.startsAt < b.startsAt end)
    end

    return occurrence
end

--- Re-materializes after a world day rollover.
---@param characterId string
function Schedule.rollover(characterId)
    if not Config.Schedule.Enabled then return end

    materialize(characterId)
    refresh(characterId)
end
