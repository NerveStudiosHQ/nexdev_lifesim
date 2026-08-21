--- NEX.dev LifeSim - life context.
---
--- A read only snapshot of everything the Life Engine and event content are
--- allowed to reason about. Built entirely from in memory state: no database
--- access, so building one is cheap enough to do inside a tick.

LifeSim = LifeSim or {}
LifeSim.Context = {}

local Context = LifeSim.Context
local Clock = LifeSim.Clock

---@param minuteOfDay integer
---@return string
local function hourBucket(minuteOfDay)
    local hour = math.floor(minuteOfDay / 60)

    if hour < 5 then return 'night' end
    if hour < 12 then return 'morning' end
    if hour < 18 then return 'day' end

    return 'evening'
end

--- Builds the snapshot for one character.
---@param characterId string
---@return table? ctx
function Context.build(characterId)
    local profile = LifeSim.Profile.get(characterId)
    if not profile then return nil end

    local now = Clock.now()
    local minuteOfDay = Clock.minuteOfDay(now)

    local schedule = LifeSim.Schedule.list(characterId)
    local missed, todayCount = 0, 0
    local dayStart = Clock.dayStart()

    for i = 1, #schedule do
        local occurrence = schedule[i]

        if occurrence.status == LifeSim.OccurrenceStatus.MISSED then
            missed = missed + 1
        end

        if occurrence.startsAt >= dayStart and occurrence.startsAt < (dayStart + 86400) then
            todayCount = todayCount + 1
        end
    end

    local openEvents = LifeSim.Events.list(characterId)
    local openCategories = {}

    for i = 1, #openEvents do
        openCategories[openEvents[i].category] = true
    end

    local ctx

    ctx = {
        characterId = characterId,
        source = profile.source,
        name = profile.name,
        job = profile.job or LifeSim.AdapterUtil.emptyJob(),

        now = now,
        minuteOfDay = minuteOfDay,
        dayOfWeek = Clock.dayOfWeek(now),
        hourBucket = hourBucket(minuteOfDay),
        sessionSeconds = now - profile.sessionStart,
        daysLived = math.floor((now - profile.createdAt) / 86400),

        drives = profile.drives,
        reputation = profile.reputation,
        flags = profile.flags,

        schedule = {
            next = LifeSim.Schedule.next(characterId),
            todayCount = todayCount,
            missedRecently = missed,
        },

        events = {
            openCount = #openEvents,
            openCategories = openCategories,
        },

        --- Relationship with one archetype, or nil if they have never met.
        ---@param archetypeId string
        ---@return table?
        relationship = function(archetypeId)
            local store = LifeSim.Relationships.list(characterId)

            for i = 1, #store do
                if store[i].targetId == archetypeId then return store[i] end
            end

            return nil
        end,

        --- Convenience: a drive value, defaulting to zero.
        ---@param key string
        ---@return number
        drive = function(key)
            return profile.drives[key] or 0
        end,

        --- True when no open event already belongs to that category.
        ---@param category string
        ---@return boolean
        categoryFree = function(category)
            return not openCategories[category]
        end,
    }

    return ctx
end
