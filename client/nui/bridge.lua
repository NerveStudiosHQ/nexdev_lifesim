--- NEX.dev LifeSim - NUI transport.
---
--- The only file in the resource allowed to call SendNUIMessage or
--- RegisterNUICallback. Everything else goes through LifeSim.NUI.

LifeSim = LifeSim or {}
LifeSim.NUI = {}

local NUI = LifeSim.NUI
local Utils = LifeSim.Utils

local visible = false

--- React sets this once its listeners are mounted. Messages sent before that
--- would be dropped, so they are queued instead.
local mounted = false

---@type { action: string, data: any }[]
local pending = {}

--- Sends a message to the interface.
---@param action string
---@param data? any
function NUI.send(action, data)
    if not mounted then
        pending[#pending + 1] = { action = action, data = data }
        return
    end

    SendNUIMessage({ action = action, data = data })
end

--- Registers a NUI callback. The handler result is returned to React, and any
--- error is contained rather than leaving the promise hanging.
---@param action string
---@param handler fun(data: any): any
function NUI.on(action, handler)
    RegisterNUICallback(action, function(data, cb)
        -- Handlers await server callbacks, so they need a thread they are
        -- allowed to yield from. Responding asynchronously is fine: the
        -- interface is holding a promise either way.
        CreateThread(function()
            local ok, result = pcall(handler, data)

            if not ok then
                lib.print.error(('NUI callback "%s" failed: %s'):format(action, result))
                cb({ ok = false, error = 'handler_failed' })
                return
            end

            cb(result == nil and { ok = true } or result)
        end)
    end)
end

--- Called by the READY callback once React has mounted.
function NUI.markMounted()
    if mounted then return end
    mounted = true

    for i = 1, #pending do
        SendNUIMessage({ action = pending[i].action, data = pending[i].data })
    end

    pending = {}
end

---@return boolean
function NUI.isVisible()
    return visible
end

--- Shows or hides the interface and owns NUI focus.
---@param state boolean
function NUI.setVisible(state)
    if visible == state then return end

    visible = state

    SetNuiFocus(state, state)
    SendNUIMessage({ action = LifeSim.NuiOut.SET_VISIBLE, data = state })
end

--- Builds the theme payload. Colours are converted to space separated RGB
--- channels so the interface can apply opacity through
--- rgb(var(--token) / <alpha>) without color-mix(), which does not exist in
--- the Chromium build FiveM ships.
---@return table
function NUI.buildTheme()
    local channels = {}

    for key, hex in pairs(Config.Theme) do
        channels[key] = Utils.hexToRgbChannels(hex) or '255 255 255'
    end

    return {
        colors = channels,
        style = {
            radius = Config.Style.Radius,
            density = Config.Style.Density,
            shadowIntensity = Config.Style.ShadowIntensity,
            motionScale = Config.Style.MotionScale,
        },
    }
end
