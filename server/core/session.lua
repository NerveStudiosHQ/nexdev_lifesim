--- NEX.dev LifeSim - per character session lifecycle.
---
--- Profile load is only the first step. This brings up the rest of a
--- character's state in dependency order, runs the offline catch-up, and tears
--- everything down again on disconnect.

LifeSim = LifeSim or {}
LifeSim.Session = {}

local Session = LifeSim.Session
local Clock = LifeSim.Clock

--- Resolves anything whose window closed while the player was away.
---
--- The sweep always runs, so consequences are never silently skipped. Only the
--- reporting is capped: a two week absence must not bury someone under sixty
--- individual notifications, so past the caps it collapses into one line.
---@param characterId string
---@param awayHours number
local function catchUp(characterId, awayHours)
    local missed = LifeSim.Schedule.sweep(characterId)

    if not Config.Catchup.Enabled or missed == 0 then return end

    local days = awayHours / 24

    if days > Config.Catchup.MaxDetailedDays or missed > Config.Catchup.MaxDetailedMissed then
        LifeSim.Notifications.add(
            characterId,
            LifeSim.FeedKind.SCHEDULE,
            ('You were away for %d days'):format(math.max(1, math.floor(days))),
            ('%d commitments lapsed while you were gone.'):format(missed)
        )
    end
end

--- Brings a character's full state online.
---@param source integer
---@param characterId string
function Session.start(source, characterId)
    local profile = LifeSim.Profile.get(characterId)
    if not profile then return end

    local awayHours = Clock.hoursBetween(
        profile.previousSeenAt or profile.lastSeenAt,
        profile.sessionStart
    )

    LifeSim.Templates.loadSeen(characterId)
    LifeSim.Relationships.load(characterId)
    LifeSim.Schedule.load(characterId, profile.job and profile.job.name or 'unemployed')
    LifeSim.Events.load(characterId)

    -- Anything whose window closed while they were offline resolves now, not
    -- silently on the next tick.
    LifeSim.Events.sweep(characterId)
    catchUp(characterId, awayHours)

    LifeSim.Push.anchors(characterId)

    if Config.Debug then
        lib.print.debug(('session ready: %s (%d open events, %d schedule entries)'):format(
            characterId,
            LifeSim.Events.openCount(characterId),
            #LifeSim.Schedule.list(characterId)
        ))
    end
end

--- Persists every dirty slice, then drops the character from memory.
---
--- Flush strictly before eviction: a saver reads from the same cache the
--- teardown clears, so doing this in the other order silently loses writes.
---@param characterId string
function Session.stop(characterId)
    LifeSim.Queue.flushCharacter(characterId)

    LifeSim.Templates.unloadSeen(characterId)
    LifeSim.Relationships.unload(characterId)
    LifeSim.Schedule.unload(characterId)
    LifeSim.Events.unload(characterId)
    LifeSim.Consequences.unload(characterId)
    LifeSim.Profile.evict(characterId)
end

AddEventHandler('lifesim:internal:profileReady', function(source, characterId)
    CreateThread(function()
        Session.start(source, characterId)
    end)
end)

LifeSim.Lifecycle.on('playerDropped', function(_, characterId)
    CreateThread(function()
        Session.stop(characterId)
    end)
end)
