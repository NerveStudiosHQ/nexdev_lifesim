--- NEX.dev LifeSim - objective verification.
---
--- The client reports that it thinks it arrived somewhere. That report is a
--- trigger to check, never evidence. The server re-derives the position from
--- its own view of the ped and decides for itself.

LifeSim = LifeSim or {}
LifeSim.Objectives = {}

local Objectives = LifeSim.Objectives
local Clock = LifeSim.Clock

--- lastSeen[source] = { coords = vector3, at = milliseconds }
---@type table<integer, { coords: vector3, at: integer }>
local lastSeen = {}

--- Rejects positions that could not have been reached legitimately since the
--- last sample. It does not make coordinates trustworthy, which is a structural
--- limit of the platform; it makes the cheapest abuse unprofitable, and no high
--- value outcome is gated on position alone.
---@param source integer
---@param coords vector3
---@return boolean plausible
local function plausible(source, coords)
    local now = GetGameTimer()
    local previous = lastSeen[source]

    lastSeen[source] = { coords = coords, at = now }

    if not previous then return true end

    local seconds = (now - previous.at) / 1000
    if seconds <= 0.5 then return false end

    local distance = #(coords - previous.coords)

    return (distance / seconds) <= Config.LifeEvents.MaxPlausibleSpeed
end

--- Confirms a player is genuinely standing at an anchor.
---@param source integer
---@param anchorId string
---@return boolean
function Objectives.verifyPosition(source, anchorId)
    local location = LifeSim.GetLocation(anchorId)
    if not location then return false end

    local ped = GetPlayerPed(source)
    if ped == 0 then return false end

    local coords = GetEntityCoords(ped)
    if not plausible(source, coords) then return false end

    local radius = location.radius or Config.LifeEvents.ArrivalRadius

    return #(coords - location.coords) <= radius
end

--- Handles an arrival signal: completes any objective and any schedule
--- commitment that the anchor satisfies.
---@param source integer
---@param anchorId string
---@return boolean handled
function Objectives.onArrival(source, anchorId)
    local characterId = LifeSim.Lifecycle.getCharacterId(source)
    if not characterId then return false end

    if not LifeSim.RateLimit.check(source, 'arrival', 12, 10000) then return false end
    if type(anchorId) ~= 'string' or #anchorId > 64 then return false end
    if not Objectives.verifyPosition(source, anchorId) then return false end

    local handled = false

    for _, instance in ipairs(LifeSim.Events.activeAt(characterId, anchorId)) do
        if Clock.now() <= (instance.state.objective.deadline or math.huge) then
            handled = LifeSim.Events.completeObjective(characterId, instance) or handled
        end
    end

    local occurrence = LifeSim.Schedule.openAtAnchor(characterId, anchorId)

    if occurrence then
        LifeSim.Schedule.attend(characterId, occurrence)
        LifeSim.Push.schedule(characterId)
        handled = true
    end

    return handled
end

---@param source integer
function Objectives.clear(source)
    lastSeen[source] = nil
end

RegisterNetEvent('lifesim:server:arrived', function(anchorId)
    Objectives.onArrival(source, anchorId)
end)

AddEventHandler('playerDropped', function()
    Objectives.clear(source)
end)
