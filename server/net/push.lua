--- NEX.dev LifeSim - server to client state pushes.
---
--- Nothing is sent to a closed interface. The full state is rebuilt when it
--- opens, so a player with LifeSim closed costs zero network traffic beyond
--- world signals.

LifeSim = LifeSim or {}
LifeSim.Push = {}

local Push = LifeSim.Push
local Profile = LifeSim.Profile

---@type table<integer, boolean>
local uiOpen = {}

---@param characterId string
---@return integer? source
local function sourceOf(characterId)
    local profile = Profile.get(characterId)

    return profile and profile.source or nil
end

--- Whether this player's interface is currently rendering.
---@param source integer
---@return boolean
function Push.isOpen(source)
    return uiOpen[source] == true
end

---@param source integer
---@param open boolean
function Push.setOpen(source, open)
    if open then
        uiOpen[source] = true
    else
        uiOpen[source] = nil
    end
end

---@param characterId string
function Push.profile(characterId)
    local source = sourceOf(characterId)
    if not source or not uiOpen[source] then return end

    local profile = Profile.get(characterId)
    if not profile then return end

    TriggerClientEvent('lifesim:client:push', source, LifeSim.NuiOut.PROFILE_UPDATE, {
        characterId = profile.characterId,
        name = profile.name,
        createdAt = profile.createdAt,
        drives = profile.drives,
        reputation = profile.reputation,
        job = profile.job,
    })
end

---@param characterId string
function Push.schedule(characterId)
    local source = sourceOf(characterId)
    if not source or not uiOpen[source] then return end

    TriggerClientEvent(
        'lifesim:client:push',
        source,
        LifeSim.NuiOut.SCHEDULE_UPDATE,
        LifeSim.Schedule.list(characterId)
    )
end

--- The Available board. What is takeable depends on what is already open, so
--- this rides along with every event push rather than being requested.
---@param characterId string
function Push.offers(characterId)
    local source = sourceOf(characterId)
    if not source or not uiOpen[source] then return end
    if not LifeSim.Offers then return end

    TriggerClientEvent(
        'lifesim:client:push',
        source,
        LifeSim.NuiOut.OFFERS_UPDATE,
        LifeSim.Offers.list(characterId)
    )
end

---@param characterId string
function Push.events(characterId)
    local source = sourceOf(characterId)
    if not source then return end

    if uiOpen[source] then
        TriggerClientEvent(
            'lifesim:client:push',
            source,
            LifeSim.NuiOut.EVENTS_UPDATE,
            LifeSim.Events.list(characterId)
        )

        -- Taking a job, or finishing one, changes what the board will accept.
        Push.offers(characterId)
    end
end

---@param characterId string
---@param entries table[]
function Push.feed(characterId, entries)
    local source = sourceOf(characterId)
    if not source or not uiOpen[source] or #entries == 0 then return end

    TriggerClientEvent('lifesim:client:push', source, LifeSim.NuiOut.FEED_PREPEND, entries)
end

--- Notifications reach the player whether or not the interface is open: when it
--- is closed they surface as an in world notification instead.
---@param characterId string
---@param title string
---@param body? string
function Push.notifications(characterId, title, body)
    local source = sourceOf(characterId)
    if not source then return end

    if uiOpen[source] then
        TriggerClientEvent(
            'lifesim:client:push',
            source,
            LifeSim.NuiOut.NOTIFY,
            LifeSim.Notifications.list(characterId)
        )

        return
    end

    TriggerClientEvent('lifesim:client:notify', source, {
        title = title,
        description = body,
    })
end

---@param characterId string
function Push.relationships(characterId)
    local source = sourceOf(characterId)
    if not source or not uiOpen[source] then return end

    TriggerClientEvent(
        'lifesim:client:push',
        source,
        LifeSim.NuiOut.RELATIONS_UPDATE,
        LifeSim.Relationships.list(characterId)
    )
end

--- Tells the client which anchors to watch. Sent regardless of interface state,
--- because arrival detection is world side.
---@param characterId string
function Push.anchors(characterId)
    local source = sourceOf(characterId)
    if not source then return end

    local anchors = LifeSim.Events.activeAnchors(characterId)
    local seen = {}

    for i = 1, #anchors do
        seen[anchors[i]] = true
    end

    for _, occurrence in ipairs(LifeSim.Schedule.list(characterId)) do
        if occurrence.status == LifeSim.OccurrenceStatus.SCHEDULED and occurrence.anchorId then
            seen[occurrence.anchorId] = true
        end
    end

    local out = {}

    for anchorId in pairs(seen) do
        out[#out + 1] = anchorId
    end

    TriggerClientEvent('lifesim:client:anchors', source, out)
end

AddEventHandler('playerDropped', function()
    uiOpen[source] = nil
end)
