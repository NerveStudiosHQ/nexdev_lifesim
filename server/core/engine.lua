--- NEX.dev LifeSim - the Life Engine.
---
--- One tick, one bucket. Players are hashed into buckets at load, so the cost
--- of a tick is flat no matter how many people are online: adding players adds
--- buckets, not work per tick.

LifeSim = LifeSim or {}
LifeSim.Engine = {}

local Engine = LifeSim.Engine
local Clock = LifeSim.Clock
local Profile = LifeSim.Profile
local Selector = LifeSim.Selector
local Utils = LifeSim.Utils

local currentBucket = 0
local running = false

--- The world day the engine last rolled over on.
local lastDayStart = 0

--- Accrues pressure for time spent online without relieving it.
---@param profile LifeSimProfile
---@param hours number
local function accrue(profile, hours)
    local max = Config.Engine.DriveMax

    for drive, rate in pairs(Config.Engine.DriveRates) do
        profile.drives[drive] = Utils.clamp(
            (profile.drives[drive] or 0) + (rate * hours),
            0.0,
            max
        )
    end

    LifeSim.Queue.markDirty('profile', profile.characterId)
end

--- Full evaluation for one character. Only reached by players who passed the
--- cheap gate.
---@param profile LifeSimProfile
---@return boolean created
local function evaluate(profile)
    local ctx = LifeSim.Context.build(profile.characterId)
    if not ctx then return false end

    local template = Selector.pick(ctx)
    if not template then return false end

    local instance = LifeSim.Events.create(profile.characterId, template.id, { ctx = ctx })
    if not instance then return false end

    Profile.setFlag(profile.characterId, 'lastEventAt', Clock.now())

    return true
end

--- Processes one bucket.
---@param bucket integer
---@return integer evaluated, integer created
function Engine.tick(bucket)
    local hours = Config.Engine.TickSeconds / 3600
    local evaluated, created = 0, 0

    for _, profile in pairs(Profile.all()) do
        if profile.bucket == bucket then
            evaluated = evaluated + 1

            -- Housekeeping runs for everyone in the bucket, event generation
            -- does not.
            LifeSim.Events.sweep(profile.characterId)
            LifeSim.Schedule.sweep(profile.characterId)

            accrue(profile, hours)

            if Config.Engine.Enabled and Config.LifeEvents.Enabled then
                if Selector.gate(profile) and evaluate(profile) then
                    created = created + 1
                end
            end
        end
    end

    return evaluated, created
end

--- Re-materializes schedules for everyone when the world day changes.
local function rollover()
    local dayStart = Clock.dayStart()
    if dayStart == lastDayStart then return end

    lastDayStart = dayStart

    for characterId in pairs(Profile.all()) do
        LifeSim.Schedule.rollover(characterId)
        LifeSim.Push.schedule(characterId)
    end
end

--- Starts the engine loop. Called once from boot.
function Engine.start()
    if running then return end
    running = true

    lastDayStart = Clock.dayStart()

    CreateThread(function()
        local interval = Config.Engine.TickSeconds * 1000
        local buckets = Config.Engine.Buckets

        while true do
            Wait(interval)

            local ok, err = pcall(function()
                rollover()

                local evaluated, created = Engine.tick(currentBucket)

                if Config.Debug and evaluated > 0 then
                    lib.print.debug(('engine tick: bucket=%d evaluated=%d created=%d')
                        :format(currentBucket, evaluated, created))
                end
            end)

            if not ok then
                lib.print.error(('engine tick failed: %s'):format(err))
            end

            currentBucket = (currentBucket + 1) % buckets
        end
    end)

    -- Retention pruning is slow and rare; keep it well away from the tick.
    CreateThread(function()
        while true do
            Wait(3600000)

            local ok, err = pcall(LifeSim.Feed.prune)

            if not ok then
                lib.print.error(('retention prune failed: %s'):format(err))
            end
        end
    end)
end

--- Forces one evaluation, for owner testing.
---@param characterId string
---@return string result
function Engine.forceEvent(characterId)
    local profile = Profile.get(characterId)
    if not profile then return 'character not loaded' end

    local ctx = LifeSim.Context.build(characterId)
    if not ctx then return 'no context' end

    local template = Selector.pick(ctx)
    if not template then return 'no template matched the current context' end

    local instance = LifeSim.Events.create(characterId, template.id, { ctx = ctx })

    return instance and ('created "%s"'):format(template.id) or 'creation failed'
end
