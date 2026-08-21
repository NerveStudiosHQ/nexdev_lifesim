--- NEX.dev LifeSim - the life feed.
---
--- The persistent record of what a character has actually done. Written
--- through immediately rather than batched: this is the product, and losing a
--- page of someone's history to a restart is not acceptable.

LifeSim = LifeSim or {}
LifeSim.Feed = {}

local Feed = LifeSim.Feed
local Clock = LifeSim.Clock
local Utils = LifeSim.Utils

local PAGE_SIZE = 40

---@param row table
---@return table
local function toEntry(row)
    local meta = nil

    if type(row.meta) == 'string' and row.meta ~= '' then
        local ok, decoded = pcall(json.decode, row.meta)
        meta = ok and decoded or nil
    end

    return {
        id = row.id,
        kind = row.kind,
        title = row.title,
        body = row.body,
        occurredAt = Clock.fromSql(row.occurred_at) or Clock.now(),
        meta = meta,
    }
end

--- Appends an entry and returns it, so callers can push it straight to the
--- interface without a second query.
---@param characterId string
---@param kind string
---@param title string
---@param body? string
---@param meta? table
---@return table entry
function Feed.add(characterId, kind, title, body, meta)
    local occurredAt = Clock.now()

    local id = MySQL.insert.await([[
        INSERT INTO `nexdev_lifesim_history`
            (`character_id`, `kind`, `title`, `body`, `occurred_at`, `meta`)
        VALUES (?, ?, ?, ?, ?, ?)
    ]], {
        characterId,
        Utils.truncate(kind, 32),
        Utils.truncate(title, 120),
        body and Utils.truncate(body, 255) or nil,
        Clock.toSql(occurredAt),
        meta and json.encode(meta) or nil,
    })

    return {
        id = id,
        kind = kind,
        title = title,
        body = body,
        occurredAt = occurredAt,
        meta = meta,
    }
end

--- Most recent entries, newest first.
---@param characterId string
---@param limit? integer
---@return table[]
function Feed.recent(characterId, limit)
    local rows = MySQL.query.await([[
        SELECT `id`, `kind`, `title`, `body`, `occurred_at`, `meta`
        FROM `nexdev_lifesim_history`
        WHERE `character_id` = ?
        ORDER BY `occurred_at` DESC, `id` DESC
        LIMIT ?
    ]], { characterId, math.min(limit or PAGE_SIZE, PAGE_SIZE) }) or {}

    local out = {}

    for i = 1, #rows do
        out[i] = toEntry(rows[i])
    end

    return out
end

--- Older entries for infinite scroll. Keyset pagination rather than OFFSET, so
--- deep pages cost the same as the first one.
---@param characterId string
---@param beforeId integer
---@return table[]
function Feed.page(characterId, beforeId)
    local rows = MySQL.query.await([[
        SELECT `id`, `kind`, `title`, `body`, `occurred_at`, `meta`
        FROM `nexdev_lifesim_history`
        WHERE `character_id` = ? AND `id` < ?
        ORDER BY `id` DESC
        LIMIT ?
    ]], { characterId, beforeId, PAGE_SIZE }) or {}

    local out = {}

    for i = 1, #rows do
        out[i] = toEntry(rows[i])
    end

    return out
end

--- Counts entries of a kind inside a recent window. The Life Engine uses this
--- to know what the character has actually been doing.
---@param characterId string
---@param kind string
---@param hours number
---@return integer
function Feed.countSince(characterId, kind, hours)
    local row = MySQL.single.await([[
        SELECT COUNT(*) AS `total`
        FROM `nexdev_lifesim_history`
        WHERE `character_id` = ? AND `kind` = ? AND `occurred_at` >= ?
    ]], { characterId, kind, Clock.toSql(Clock.now() - math.floor(hours * 3600)) })

    return row and tonumber(row.total) or 0
end

--- Deletes entries past the configured retention window.
---@return integer removed
function Feed.prune()
    local days = Config.DB.HistoryRetentionDays or 0
    if days <= 0 then return 0 end

    local cutoff = Clock.toSql(Clock.now() - (days * 86400))

    local removed = MySQL.update.await(
        'DELETE FROM `nexdev_lifesim_history` WHERE `occurred_at` < ?',
        { cutoff }
    ) or 0

    local notifDays = Config.DB.NotificationRetentionDays or 0

    if notifDays > 0 then
        MySQL.update.await(
            'DELETE FROM `nexdev_lifesim_notifications` WHERE `created_at` < ?',
            { Clock.toSql(Clock.now() - (notifDays * 86400)) }
        )
    end

    return removed
end
