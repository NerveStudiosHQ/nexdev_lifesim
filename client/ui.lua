--- NEX.dev LifeSim - interface lifecycle.
--- Owns opening, closing and the state fetch that backs both.

LifeSim = LifeSim or {}
LifeSim.UI = {}

local UI = LifeSim.UI
local NUI = LifeSim.NUI

local opening = false

--- Opens LifeSim. Fetches authoritative state first so the interface never
--- renders placeholder data.
function UI.open()
    if opening or NUI.isVisible() then return end

    -- Another resource holds focus (phone, inventory, pause menu). Refusing is
    -- better than fighting over the cursor.
    if IsNuiFocused() then
        lib.notify({
            title = 'LifeSim',
            description = 'Close the other menu first.',
            type = 'error',
        })

        return
    end

    opening = true

    local state = lib.callback.await('lifesim:requestState', false)

    opening = false

    if not state then
        lib.notify({
            title = 'LifeSim',
            description = 'Your life is still loading.',
            type = 'error',
        })

        return
    end

    NUI.send(LifeSim.NuiOut.STATE_FULL, state)
    NUI.setVisible(true)
end

function UI.close()
    if not NUI.isVisible() then return end

    NUI.setVisible(false)

    -- Stop the server pushing deltas at an interface nobody is looking at.
    TriggerServerEvent('lifesim:server:uiClosed')
end

function UI.toggle()
    if NUI.isVisible() then
        UI.close()
    else
        UI.open()
    end
end

RegisterCommand(Config.Command, function()
    UI.toggle()
end, false)

if Config.Keybind and Config.Keybind ~= '' then
    lib.addKeybind({
        name = 'lifesim_toggle',
        description = 'Open NEX.dev LifeSim',
        defaultKey = Config.Keybind,
        onPressed = function()
            UI.toggle()
        end,
    })
end

--- Other resources can check whether LifeSim currently holds focus.
exports('isOpen', function()
    return NUI.isVisible()
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= LifeSim.RESOURCE then return end

    SetNuiFocus(false, false)
end)
