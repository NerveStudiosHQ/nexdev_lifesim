--- NEX.dev LifeSim - framework adapter contract.
---
--- The LifeSim core never talks to QBCore, Qbox or ESX. It talks to the
--- normalized interface described here. Framework specific identifiers exist
--- only inside framework/<name>.lua.

LifeSim = LifeSim or {}

--- Resolved adapter. Set by framework/detect.lua during boot.
---@type LifeSimAdapter?
LifeSim.Framework = nil

---@class LifeSimJob
---@field name string
---@field label string
---@field grade integer
---@field gradeLabel string
---@field onDuty boolean

---@class LifeSimPlayer
---@field source integer
---@field identifier string  Account level identity (license). Stable per account.
---@field characterId string Character level identity. Profiles key on this.
---@field name string
---@field job LifeSimJob

---@class LifeSimAdapter
---@field name string
---@field isPresent fun(): boolean
---@field init fun()
---@field getPlayer fun(source: integer): LifeSimPlayer?
---@field getPlayerByCharId fun(characterId: string): LifeSimPlayer?
---@field addMoney fun(source: integer, account: string, amount: integer, reason: string): boolean
---@field removeMoney fun(source: integer, account: string, amount: integer, reason: string): boolean
---@field getMoney fun(source: integer, account: string): integer
---@field hasItem? fun(source: integer, item: string, count: integer): boolean
---@field getMetadata? fun(source: integer, key: string): any
---@field setMetadata? fun(source: integer, key: string, value: any): boolean

local REQUIRED_METHODS = {
    'isPresent',
    'init',
    'getPlayer',
    'getPlayerByCharId',
    'addMoney',
    'removeMoney',
    'getMoney',
}

---@type table<string, LifeSimAdapter>
LifeSim.Adapters = {}

--- Registers an adapter under its own name. A partial adapter fails loudly at
--- boot rather than silently returning nil during gameplay.
---@param adapter LifeSimAdapter
function LifeSim.RegisterAdapter(adapter)
    assert(type(adapter) == 'table', 'adapter must be a table')
    assert(type(adapter.name) == 'string', 'adapter is missing a name')

    for i = 1, #REQUIRED_METHODS do
        local method = REQUIRED_METHODS[i]

        if type(adapter[method]) ~= 'function' then
            error(('framework adapter "%s" is missing required method "%s"')
                :format(adapter.name, method))
        end
    end

    LifeSim.Adapters[adapter.name] = adapter
end

-------------------------------------------------------------------------------
-- LIFECYCLE
-------------------------------------------------------------------------------
-- Adapters translate framework events into these three normalized signals.
-- Deliberately a plain callback registry rather than TriggerEvent, so no other
-- resource can forge a player load.

local handlers = {
    playerLoaded = {},
    playerDropped = {},
    jobChanged = {},
}

--- Sources currently considered loaded, mapped to their character id.
--- Doubles as the duplicate guard for frameworks that emit both their own and
--- QBCore compatible events for the same load.
---@type table<integer, string>
local loaded = {}

LifeSim.Lifecycle = {}

--- Subscribes to a normalized lifecycle signal.
---@param signal 'playerLoaded'|'playerDropped'|'jobChanged'
---@param handler function
function LifeSim.Lifecycle.on(signal, handler)
    local list = handlers[signal]

    if not list then
        error(('unknown lifecycle signal "%s"'):format(tostring(signal)))
    end

    list[#list + 1] = handler
end

local function dispatch(signal, ...)
    local list = handlers[signal]

    for i = 1, #list do
        local ok, err = pcall(list[i], ...)

        if not ok then
            lib.print.error(('lifecycle handler for "%s" failed: %s'):format(signal, err))
        end
    end
end

--- Emitted by adapters once a character is fully loaded and playable.
---@param source integer
---@param characterId string
function LifeSim.Lifecycle.playerLoaded(source, characterId)
    if not characterId or characterId == '' then return end
    if loaded[source] == characterId then return end

    -- Character switch without an unload: retire the previous character first.
    if loaded[source] then
        LifeSim.Lifecycle.playerDropped(source)
    end

    loaded[source] = characterId
    dispatch('playerLoaded', source, characterId)
end

--- Emitted on disconnect and on character switch.
---@param source integer
function LifeSim.Lifecycle.playerDropped(source)
    local characterId = loaded[source]
    if not characterId then return end

    loaded[source] = nil
    dispatch('playerDropped', source, characterId)
end

--- Emitted when the player job changes.
---@param source integer
---@param job LifeSimJob
function LifeSim.Lifecycle.jobChanged(source, job)
    local characterId = loaded[source]
    if not characterId then return end

    dispatch('jobChanged', source, characterId, job)
end

--- Character id for a currently loaded source, or nil.
--- The server resolves character identity from the source through this and
--- never from a client supplied payload.
---@param source integer
---@return string?
function LifeSim.Lifecycle.getCharacterId(source)
    return loaded[source]
end

--- Every currently loaded source, mapped to character id.
---@return table<integer, string>
function LifeSim.Lifecycle.getLoaded()
    return loaded
end

-------------------------------------------------------------------------------
-- SHARED ADAPTER HELPERS
-------------------------------------------------------------------------------

LifeSim.AdapterUtil = {}

--- Account level identifier. Taken from the native rather than the framework so
--- every adapter agrees on its shape.
---@param source integer
---@return string?
function LifeSim.AdapterUtil.license(source)
    return GetPlayerIdentifierByType(source, 'license')
end

--- Fallback job used when a framework has no job for the player.
---@return LifeSimJob
function LifeSim.AdapterUtil.emptyJob()
    return {
        name = 'unemployed',
        label = 'Unemployed',
        grade = 0,
        gradeLabel = '',
        onDuty = false,
    }
end
