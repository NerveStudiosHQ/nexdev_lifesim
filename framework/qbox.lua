--- NEX.dev LifeSim - Qbox (qbx_core) adapter.
--- The only file in the resource permitted to reference qbx_core APIs.

---@type table<string, string>
local ACCOUNTS = {
    cash = 'cash',
    bank = 'bank',
}

---@param player table qbx_core player object
---@return LifeSimPlayer
local function normalize(player)
    local data = player.PlayerData
    local job = data.job or {}
    local grade = job.grade or {}
    local charinfo = data.charinfo or {}

    local name = ('%s %s'):format(charinfo.firstname or '', charinfo.lastname or '')

    return {
        source = data.source,
        identifier = LifeSim.AdapterUtil.license(data.source) or data.license or data.citizenid,
        characterId = data.citizenid,
        name = LifeSim.Utils.trim(name),
        job = {
            name = job.name or 'unemployed',
            label = job.label or 'Unemployed',
            grade = tonumber(grade.level) or 0,
            gradeLabel = grade.name or '',
            onDuty = job.onduty == true,
        },
    }
end

---@type LifeSimAdapter
local adapter = {
    name = 'qbox',
}

function adapter.isPresent()
    return GetResourceState('qbx_core') == 'started'
end

--- Qbox emits its own events and, on some builds, QBCore compatible ones for
--- the same load. LifeSim.Lifecycle deduplicates, so both are safe to bind.
function adapter.init()
    local function onLoaded(arg)
        local src = tonumber(arg)

        if not src and type(arg) == 'table' and arg.PlayerData then
            src = arg.PlayerData.source
        end

        if not src then return end

        local player = adapter.getPlayer(src)
        if player then
            LifeSim.Lifecycle.playerLoaded(src, player.characterId)
        end
    end

    AddEventHandler('qbx_core:server:onPlayerLoaded', onLoaded)
    AddEventHandler('QBCore:Server:PlayerLoaded', onLoaded)

    local function onUnload(src)
        LifeSim.Lifecycle.playerDropped(tonumber(src))
    end

    AddEventHandler('qbx_core:server:onPlayerUnload', onUnload)
    AddEventHandler('QBCore:Server:OnPlayerUnload', onUnload)

    local function onJobUpdate(src)
        local player = adapter.getPlayer(tonumber(src))
        if player then
            LifeSim.Lifecycle.jobChanged(player.source, player.job)
        end
    end

    AddEventHandler('qbx_core:server:onJobUpdate', onJobUpdate)
    AddEventHandler('QBCore:Server:OnJobUpdate', onJobUpdate)

    for _, player in pairs(exports.qbx_core:GetQBPlayers()) do
        local data = player and player.PlayerData

        if data then
            LifeSim.Lifecycle.playerLoaded(data.source, data.citizenid)
        end
    end
end

function adapter.getPlayer(source)
    local player = exports.qbx_core:GetPlayer(source)
    if not player then return nil end

    return normalize(player)
end

function adapter.getPlayerByCharId(characterId)
    local player = exports.qbx_core:GetPlayerByCitizenId(characterId)
    if not player then return nil end

    return normalize(player)
end

function adapter.addMoney(source, account, amount, reason)
    local player = exports.qbx_core:GetPlayer(source)
    if not player then return false end

    return player.Functions.AddMoney(ACCOUNTS[account] or 'bank', amount, reason) == true
end

function adapter.removeMoney(source, account, amount, reason)
    local player = exports.qbx_core:GetPlayer(source)
    if not player then return false end

    return player.Functions.RemoveMoney(ACCOUNTS[account] or 'bank', amount, reason) == true
end

function adapter.getMoney(source, account)
    local player = exports.qbx_core:GetPlayer(source)
    if not player then return 0 end

    return tonumber(player.PlayerData.money[ACCOUNTS[account] or 'bank']) or 0
end

function adapter.hasItem(source, item, count)
    if GetResourceState('ox_inventory') == 'started' then
        return (exports.ox_inventory:GetItemCount(source, item) or 0) >= (count or 1)
    end

    return false
end

function adapter.getMetadata(source, key)
    local player = exports.qbx_core:GetPlayer(source)
    if not player then return nil end

    return player.PlayerData.metadata and player.PlayerData.metadata[key]
end

function adapter.setMetadata(source, key, value)
    local player = exports.qbx_core:GetPlayer(source)
    if not player then return false end

    player.Functions.SetMetaData(key, value)

    return true
end

LifeSim.RegisterAdapter(adapter)
