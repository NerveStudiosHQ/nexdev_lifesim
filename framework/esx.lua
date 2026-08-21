--- NEX.dev LifeSim - ESX adapter.
--- The only file in the resource permitted to reference ESX APIs.

local ESX

--- ESX calls the cash account "money".
---@type table<string, string>
local ACCOUNTS = {
    cash = 'money',
    bank = 'bank',
}

---@param xPlayer table
---@return LifeSimPlayer
local function normalize(xPlayer)
    local job = xPlayer.job or {}

    return {
        source = xPlayer.source,
        identifier = LifeSim.AdapterUtil.license(xPlayer.source) or xPlayer.identifier,
        -- ESX has no separate character id. Multicharacter plugins namespace the
        -- identifier per slot, so the identifier is the character.
        characterId = xPlayer.identifier,
        name = xPlayer.getName and xPlayer.getName() or (xPlayer.name or 'Unknown'),
        job = {
            name = job.name or 'unemployed',
            label = job.label or 'Unemployed',
            grade = tonumber(job.grade) or 0,
            gradeLabel = job.grade_label or job.grade_name or '',
            -- ESX has no duty state. Treat an employed player as on duty.
            onDuty = (job.name or 'unemployed') ~= 'unemployed',
        },
    }
end

---@type LifeSimAdapter
local adapter = {
    name = 'esx',
}

function adapter.isPresent()
    return GetResourceState('es_extended') == 'started'
end

function adapter.init()
    ESX = exports['es_extended']:getSharedObject()

    AddEventHandler('esx:playerLoaded', function(playerId, xPlayer)
        if not xPlayer then return end

        LifeSim.Lifecycle.playerLoaded(tonumber(playerId), xPlayer.identifier)
    end)

    AddEventHandler('esx:playerDropped', function(playerId)
        LifeSim.Lifecycle.playerDropped(tonumber(playerId))
    end)

    AddEventHandler('esx:setJob', function(playerId, job)
        local player = adapter.getPlayer(tonumber(playerId))
        if player then
            LifeSim.Lifecycle.jobChanged(player.source, player.job)
        end
    end)

    for _, src in pairs(ESX.GetPlayers()) do
        local xPlayer = ESX.GetPlayerFromId(src)

        if xPlayer then
            LifeSim.Lifecycle.playerLoaded(tonumber(src), xPlayer.identifier)
        end
    end
end

function adapter.getPlayer(source)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return nil end

    return normalize(xPlayer)
end

function adapter.getPlayerByCharId(characterId)
    local xPlayer = ESX.GetPlayerFromIdentifier(characterId)
    if not xPlayer then return nil end

    return normalize(xPlayer)
end

function adapter.addMoney(source, account, amount, reason)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return false end

    xPlayer.addAccountMoney(ACCOUNTS[account] or 'bank', amount, reason)

    return true
end

function adapter.removeMoney(source, account, amount, reason)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return false end

    local name = ACCOUNTS[account] or 'bank'
    local balance = xPlayer.getAccount(name)

    -- Older ESX builds allow accounts to go negative. Guard here.
    if not balance or (balance.money or 0) < amount then return false end

    xPlayer.removeAccountMoney(name, amount, reason)

    return true
end

function adapter.getMoney(source, account)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return 0 end

    local balance = xPlayer.getAccount(ACCOUNTS[account] or 'bank')

    return balance and tonumber(balance.money) or 0
end

function adapter.hasItem(source, item, count)
    if GetResourceState('ox_inventory') == 'started' then
        return (exports.ox_inventory:GetItemCount(source, item) or 0) >= (count or 1)
    end

    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return false end

    local found = xPlayer.getInventoryItem(item)

    return found ~= nil and (found.count or 0) >= (count or 1)
end

function adapter.getMetadata(source, key)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return nil end

    return xPlayer.getMeta and xPlayer.getMeta(key) or nil
end

function adapter.setMetadata(source, key, value)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer or not xPlayer.setMeta then return false end

    xPlayer.setMeta(key, value)

    return true
end

LifeSim.RegisterAdapter(adapter)
