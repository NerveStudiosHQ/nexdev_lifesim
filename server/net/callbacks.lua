--- NEX.dev LifeSim - client facing callbacks.
---
--- Every entry point resolves character identity from the source. Nothing a
--- client sends is ever used to decide which character is being acted on, and
--- no payload carries an outcome, an amount or a timestamp.

local Profile = LifeSim.Profile
local Clock = LifeSim.Clock
local RateLimit = LifeSim.RateLimit
local Validate = LifeSim.Validate

--- Resolves the caller to a loaded character, or nil.
---@param source integer
---@return string? characterId, LifeSimProfile? profile
local function resolveCaller(source)
    if not LifeSim.Ready then return nil end

    local characterId = LifeSim.Lifecycle.getCharacterId(source)
    if not characterId then return nil end

    local profile = Profile.get(characterId)
    if not profile then return nil end

    return characterId, profile
end

--- The full state payload sent when the interface opens.
---@param characterId string
---@param profile LifeSimProfile
---@return table
local function buildState(characterId, profile)
    return {
        profile = {
            characterId = profile.characterId,
            name = profile.name,
            createdAt = profile.createdAt,
            drives = profile.drives,
            reputation = profile.reputation,
            job = profile.job,
        },
        clock = Clock.payload(),
        schedule = LifeSim.Schedule.list(characterId),
        events = LifeSim.Events.list(characterId),
        feed = LifeSim.Feed.recent(characterId),
        notifications = LifeSim.Notifications.list(characterId),
        relationships = LifeSim.Relationships.list(characterId),
        offers = LifeSim.Offers.list(characterId),
    }
end

lib.callback.register('lifesim:requestState', function(source)
    if not RateLimit.check(source, 'requestState', 6, 10000) then return nil end

    local characterId, profile = resolveCaller(source)
    if not characterId or not profile then return nil end

    local player = LifeSim.Framework.getPlayer(source)
    if not player or player.characterId ~= characterId then return nil end

    -- Keep the cached identity in step with a framework side rename or job
    -- change that happened without an event firing.
    if player.name ~= '' and player.name ~= profile.name then
        profile.name = player.name
        LifeSim.Queue.markDirty('profile', characterId)
    end

    profile.job = player.job

    LifeSim.Push.setOpen(source, true)

    return buildState(characterId, profile)
end)

--- The interface closed. Stops every push until it opens again.
RegisterNetEvent('lifesim:server:uiClosed', function()
    LifeSim.Push.setOpen(source, false)
end)

--- Takes one standing offer off the Available board. The payload carries a
--- template id and nothing else; Offers.take re-derives everything from it and
--- refuses anything that is not starter content.
lib.callback.register('lifesim:offer:take', function(source, data)
    if not RateLimit.check(source, 'offerTake', 6, 10000) then
        return { ok = false, reason = 'rate_limited' }
    end

    local payload = Validate.table(data)
    if not payload then return { ok = false, reason = 'bad_payload' } end

    local offerId = Validate.string(payload.offerId, 64)
    if not offerId then return { ok = false, reason = 'bad_payload' } end

    local ok, reason = LifeSim.Offers.take(source, offerId)

    return { ok = ok, reason = reason }
end)

--- Marks an event read, which is what separates ignoring one from declining it.
lib.callback.register('lifesim:event:open', function(source, data)
    if not RateLimit.check(source, 'eventOpen', 30, 10000) then return false end

    local payload = Validate.table(data)
    if not payload then return false end

    local eventId = Validate.integer(payload.eventId, 1)
    if not eventId then return false end

    return LifeSim.Events.markOpened(source, eventId)
end)

--- Resolves a decision. The payload carries two ids and nothing else; the
--- server decides what that means.
lib.callback.register('lifesim:event:resolve', function(source, data)
    if not RateLimit.check(source, 'eventResolve', 10, 10000) then
        return { ok = false, reason = 'rate_limited' }
    end

    local payload = Validate.table(data)
    if not payload then return { ok = false, reason = 'bad_payload' } end

    local eventId = Validate.integer(payload.eventId, 1)
    local choiceId = Validate.string(payload.choiceId, 64)

    if not eventId or not choiceId then
        return { ok = false, reason = 'bad_payload' }
    end

    local ok, reason = LifeSim.Events.resolve(source, eventId, choiceId)

    return { ok = ok, reason = reason }
end)

--- Older life feed entries, keyset paginated.
lib.callback.register('lifesim:feed:loadMore', function(source, data)
    if not RateLimit.check(source, 'feedPage', 20, 10000) then return {} end

    local characterId = resolveCaller(source)
    if not characterId then return {} end

    local payload = Validate.table(data)
    local beforeId = payload and Validate.integer(payload.beforeId, 1)

    if not beforeId then return {} end

    return LifeSim.Feed.page(characterId, beforeId)
end)

lib.callback.register('lifesim:notification:read', function(source, data)
    if not RateLimit.check(source, 'notifyRead', 40, 10000) then return false end

    local characterId = resolveCaller(source)
    if not characterId then return false end

    local payload = Validate.table(data)
    local id = payload and Validate.integer(payload.id, 1)

    if not id then return false end

    return LifeSim.Notifications.markRead(characterId, id)
end)

lib.callback.register('lifesim:notification:readAll', function(source)
    if not RateLimit.check(source, 'notifyReadAll', 10, 10000) then return false end

    local characterId = resolveCaller(source)
    if not characterId then return false end

    LifeSim.Notifications.markAllRead(characterId)

    return true
end)

--- Anchor coordinates for a waypoint. Read only, and only for anchors that
--- actually exist in the shared location table.
lib.callback.register('lifesim:location', function(source, data)
    local payload = Validate.table(data)
    local anchorId = payload and Validate.string(payload.anchorId, 64)

    if not anchorId then return nil end

    local location = LifeSim.GetLocation(anchorId)
    if not location then return nil end

    return { x = location.coords.x, y = location.coords.y, label = location.label }
end)
