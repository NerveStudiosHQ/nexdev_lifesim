--- NEX.dev LifeSim - NUI callback registrations and server pushes.
---
--- Handlers stay thin: they translate an interface intent into a server call
--- and return whatever the server decided. No handler decides an outcome.

local NUI = LifeSim.NUI

--- React has mounted its listeners. Send the theme and flush anything queued.
NUI.on(LifeSim.NuiIn.READY, function()
    NUI.markMounted()

    NUI.send(LifeSim.NuiOut.INIT, {
        theme = NUI.buildTheme(),
        locale = Config.Locale,
        version = LifeSim.VERSION,
        debug = Config.Debug,
    })

    return { ok = true }
end)

NUI.on(LifeSim.NuiIn.CLOSE, function()
    LifeSim.UI.close()

    return { ok = true }
end)

NUI.on(LifeSim.NuiIn.EVENT_OPEN, function(data)
    if type(data) ~= 'table' then return { ok = false } end

    local ok = lib.callback.await('lifesim:event:open', false, { eventId = data.eventId })

    return { ok = ok == true }
end)

NUI.on(LifeSim.NuiIn.EVENT_RESOLVE, function(data)
    if type(data) ~= 'table' then return { ok = false, reason = 'bad_payload' } end

    return lib.callback.await('lifesim:event:resolve', false, {
        eventId = data.eventId,
        choiceId = data.choiceId,
    })
end)

NUI.on(LifeSim.NuiIn.OFFER_TAKE, function(data)
    if type(data) ~= 'table' then return { ok = false, reason = 'bad_payload' } end

    return lib.callback.await('lifesim:offer:take', false, { offerId = data.offerId })
end)

NUI.on(LifeSim.NuiIn.FEED_LOAD_MORE, function(data)
    if type(data) ~= 'table' then return { entries = {} } end

    local entries = lib.callback.await('lifesim:feed:loadMore', false, {
        beforeId = data.beforeId,
    })

    return { entries = entries or {} }
end)

NUI.on(LifeSim.NuiIn.NOTIFY_READ, function(data)
    if type(data) ~= 'table' then return { ok = false } end

    local ok = lib.callback.await('lifesim:notification:read', false, { id = data.id })

    return { ok = ok == true }
end)

NUI.on(LifeSim.NuiIn.NOTIFY_READ_ALL, function()
    local ok = lib.callback.await('lifesim:notification:readAll', false)

    return { ok = ok == true }
end)

--- Sets a waypoint to an anchor. Coordinates come from the server so the
--- interface never has to hold a world map of its own.
NUI.on(LifeSim.NuiIn.SET_WAYPOINT, function(data)
    if type(data) ~= 'table' then return { ok = false } end

    local location = lib.callback.await('lifesim:location', false, {
        anchorId = data.anchorId,
    })

    if not location then return { ok = false } end

    SetNewWaypoint(location.x + 0.0, location.y + 0.0)

    lib.notify({
        title = 'LifeSim',
        description = ('Waypoint set: %s'):format(location.label),
        type = 'inform',
    })

    return { ok = true }
end)

-------------------------------------------------------------------------------
-- SERVER PUSHES
-------------------------------------------------------------------------------

--- A state delta for an open interface.
RegisterNetEvent('lifesim:client:push', function(action, data)
    if type(action) ~= 'string' then return end
    if not NUI.isVisible() then return end

    NUI.send(action, data)
end)

--- Something happened while the interface was closed.
RegisterNetEvent('lifesim:client:notify', function(payload)
    if type(payload) ~= 'table' then return end

    lib.notify({
        title = payload.title or 'LifeSim',
        description = payload.description,
        type = 'inform',
        duration = 7000,
    })
end)
