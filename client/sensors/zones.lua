--- NEX.dev LifeSim - arrival detection.
---
--- Points are registered only for anchors the server says are currently
--- relevant, and ox_lib runs them on its own interval rather than per frame.
--- The signal sent from here is a request to check, not a claim: the server
--- re-derives the position before anything happens.

local Sensors = {}

---@type table<string, table> anchorId -> ox_lib point
local points = {}

---@type table<string, integer> anchorId -> GetGameTimer of last signal
local lastSignal = {}

local SIGNAL_COOLDOWN = 15000

---@param anchorId string
local function signalArrival(anchorId)
    local now = GetGameTimer()

    if lastSignal[anchorId] and (now - lastSignal[anchorId]) < SIGNAL_COOLDOWN then
        return
    end

    lastSignal[anchorId] = now

    TriggerServerEvent('lifesim:server:arrived', anchorId)
end

--- Confirms the player is still at the anchor after the dwell period, so
--- driving past a location does not count as turning up to it.
---@param anchorId string
---@param coords vector3
---@param radius number
local function confirmDwell(anchorId, coords, radius)
    SetTimeout(Config.LifeEvents.ArrivalDwellSeconds * 1000, function()
        if not points[anchorId] then return end

        local ped = cache.ped

        if ped and DoesEntityExist(ped) and #(GetEntityCoords(ped) - coords) <= radius then
            signalArrival(anchorId)
        end
    end)
end

---@param anchorId string
local function addPoint(anchorId)
    if points[anchorId] then return end

    local location = LifeSim.GetLocation(anchorId)
    if not location then return end

    local radius = location.radius or Config.LifeEvents.ArrivalRadius

    local point = lib.points.new({
        coords = location.coords,
        distance = radius,
    })

    function point:onEnter()
        confirmDwell(anchorId, location.coords, radius)
    end

    points[anchorId] = point
end

---@param anchorId string
local function removePoint(anchorId)
    local point = points[anchorId]
    if not point then return end

    point:remove()
    points[anchorId] = nil
    lastSignal[anchorId] = nil
end

--- Replaces the watched set with exactly what the server asked for.
---@param anchors string[]
function Sensors.setAnchors(anchors)
    local wanted = {}

    for i = 1, #anchors do
        wanted[anchors[i]] = true
    end

    for anchorId in pairs(points) do
        if not wanted[anchorId] then removePoint(anchorId) end
    end

    for anchorId in pairs(wanted) do
        addPoint(anchorId)
    end
end

function Sensors.clear()
    for anchorId in pairs(points) do
        removePoint(anchorId)
    end
end

RegisterNetEvent('lifesim:client:anchors', function(anchors)
    if type(anchors) ~= 'table' then return end

    Sensors.setAnchors(anchors)
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= LifeSim.RESOURCE then return end

    Sensors.clear()
end)

LifeSim.Sensors = Sensors
