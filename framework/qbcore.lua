--- NEX.dev LifeSim - QBCore adapter.
--- The only file in the resource permitted to reference QBCore APIs.

local QBCore

---@type table<string, string>
local ACCOUNTS = {
    cash = 'cash',
    bank = 'bank',
}

---@param player table QBCore player object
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
    name = 'qbcore',
}

function adapter.isPresent()
    return GetResourceState('qb-core') == 'started'
end

function adapter.init()
    QBCore = exports['qb-core']:GetCoreObject()

    AddEventHandler('QBCore:Server:PlayerLoaded', function(player)
        local data = player and player.PlayerData
        if not data then return end

        LifeSim.Lifecycle.playerLoaded(data.source, data.citizenid)
    end)

    AddEventHandler('QBCore:Server:OnPlayerUnload', function(source)
        LifeSim.Lifecycle.playerDropped(tonumber(source))
    end)

    AddEventHandler('QBCore:Server:OnJobUpdate', function(source, job)
        local player = adapter.getPlayer(tonumber(source))
        if player then
            LifeSim.Lifecycle.jobChanged(player.source, player.job)
        end
    end)

    -- Players already online when the resource starts (script restart mid-session).
    for _, player in pairs(QBCore.Functions.GetQBPlayers()) do
        local data = player and player.PlayerData

        if data then
            LifeSim.Lifecycle.playerLoaded(data.source, data.citizenid)
        end
    end
end

function adapter.getPlayer(source)
    local player = QBCore.Functions.GetPlayer(source)
    if not player then return nil end

    return normalize(player)
end

function adapter.getPlayerByCharId(characterId)
    local player = QBCore.Functions.GetPlayerByCitizenId(characterId)
    if not player then return nil end

    return normalize(player)
end

function adapter.addMoney(source, account, amount, reason)
    local player = QBCore.Functions.GetPlayer(source)
    if not player then return false end

    return player.Functions.AddMoney(ACCOUNTS[account] or 'bank', amount, reason) == true
end

function adapter.removeMoney(source, account, amount, reason)
    local player = QBCore.Functions.GetPlayer(source)
    if not player then return false end

    return player.Functions.RemoveMoney(ACCOUNTS[account] or 'bank', amount, reason) == true
end

function adapter.getMoney(source, account)
    local player = QBCore.Functions.GetPlayer(source)
    if not player then return 0 end

    return tonumber(player.PlayerData.money[ACCOUNTS[account] or 'bank']) or 0
end

function adapter.hasItem(source, item, count)
    local player = QBCore.Functions.GetPlayer(source)
    if not player then return false end

    local found = player.Functions.GetItemByName(item)

    return found ~= nil and (found.amount or 0) >= (count or 1)
end

function adapter.getMetadata(source, key)
    local player = QBCore.Functions.GetPlayer(source)
    if not player then return nil end

    return player.PlayerData.metadata and player.PlayerData.metadata[key]
end

function adapter.setMetadata(source, key, value)
    local player = QBCore.Functions.GetPlayer(source)
    if not player then return false end

    player.Functions.SetMetaData(key, value)

    return true
end

LifeSim.RegisterAdapter(adapter)
