--- NEX.dev LifeSim - standalone adapter.
---
--- Used when no supported framework is present. Identity comes from the license
--- identifier, so standalone servers get exactly one character per account and
--- no economy integration. Those are real limitations, reported at boot rather
--- than faked.

local warnedAboutMoney = false

local function warnMoney()
    if warnedAboutMoney then return end
    warnedAboutMoney = true

    lib.print.warn('standalone mode has no economy integration; money effects are ignored')
end

---@param source integer
---@return LifeSimPlayer?
local function normalize(source)
    local license = LifeSim.AdapterUtil.license(source)
    if not license then return nil end

    return {
        source = source,
        identifier = license,
        characterId = license,
        -- The FiveM display name, and deliberately so: standalone has no
        -- character system, so there is no character name to read. Every other
        -- adapter resolves a real one and must never fall back to this.
        name = GetPlayerName(source) or 'Unknown',
        job = LifeSim.AdapterUtil.emptyJob(),
    }
end

---@type LifeSimAdapter
local adapter = {
    name = 'standalone',
}

function adapter.isPresent()
    return true
end

function adapter.init()
    -- No framework means no load event. The client announces itself once its
    -- ped exists; the server still resolves identity from the source, never
    -- from anything the client sends.
    RegisterNetEvent('lifesim:server:standaloneReady', function()
        local src = source
        local player = normalize(src)

        if player then
            LifeSim.Lifecycle.playerLoaded(src, player.characterId)
        end
    end)

    for _, src in ipairs(GetPlayers()) do
        local player = normalize(tonumber(src))

        if player then
            LifeSim.Lifecycle.playerLoaded(player.source, player.characterId)
        end
    end
end

function adapter.getPlayer(source)
    return normalize(source)
end

function adapter.getPlayerByCharId(characterId)
    for _, src in ipairs(GetPlayers()) do
        src = tonumber(src)

        if LifeSim.AdapterUtil.license(src) == characterId then
            return normalize(src)
        end
    end

    return nil
end

function adapter.addMoney()
    warnMoney()
    return false
end

function adapter.removeMoney()
    warnMoney()
    return false
end

function adapter.getMoney()
    return 0
end

LifeSim.RegisterAdapter(adapter)
