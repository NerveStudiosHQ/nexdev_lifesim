--- NEX.dev LifeSim - client boot.
--- The client owns no gameplay state. It renders, and it reports world signals
--- that the server independently verifies.

--- Standalone servers have no framework load event, so the client announces
--- itself once its ped exists. The server still resolves identity from the
--- source; this only tells it when to look.
local announced = false

local function announce()
    if announced then return end
    announced = true

    TriggerServerEvent('lifesim:server:standaloneReady')
end

AddEventHandler('playerSpawned', announce)

CreateThread(function()
    -- Covers a resource restart while the player is already in the world.
    if cache.ped and DoesEntityExist(cache.ped) then
        announce()
    end
end)
