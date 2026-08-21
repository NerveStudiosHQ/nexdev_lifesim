--- NEX.dev LifeSim - persistent character profile.
---
--- One row per character, loaded once per session and held in memory for the
--- whole session. Every other core module reads profile state from here rather
--- than querying the database.

LifeSim = LifeSim or {}
LifeSim.Profile = {}

local Profile = LifeSim.Profile
local Clock = LifeSim.Clock
local Queue = LifeSim.Queue
local Utils = LifeSim.Utils

---@class LifeSimProfile
---@field characterId string
---@field identifier string
---@field source integer
---@field name string
---@field createdAt integer
---@field lastSeenAt integer
---@field previousSeenAt integer when this character was last online, before this session
---@field sessionStart integer
---@field drives table<string, number>
---@field reputation table<string, number>
---@field flags table<string, any>
---@field job LifeSimJob cached from the framework adapter
---@field bucket integer engine tick bucket, derived from characterId

---@type table<string, LifeSimProfile>
local cache = {}

---@type table<integer, string>
local sourceToCharacter = {}

local function defaultDrives()
    return {
        [LifeSim.Drive.WORK_PRESSURE] = 0.0,
        [LifeSim.Drive.SOCIAL_PRESSURE] = 0.0,
        [LifeSim.Drive.OBLIGATION_DEBT] = 0.0,
        [LifeSim.Drive.OPPORTUNITY] = 0.0,
    }
end

---@param raw string?
---@param fallback table
---@return table
local function decode(raw, fallback)
    if type(raw) ~= 'string' or raw == '' then return fallback end

    local ok, decoded = pcall(json.decode, raw)

    if not ok or type(decoded) ~= 'table' then return fallback end

    return decoded
end

--- Applies drive accrual for the time the character spent offline.
--- Life continues while logged off, but clamping keeps a two week absence from
--- producing a different result than a two day one.
---@param profile LifeSimProfile
local function accrueOffline(profile)
    local hours = Clock.hoursBetween(profile.lastSeenAt)
    if hours <= 0 then return end

    local max = Config.Engine.DriveMax

    for drive, rate in pairs(Config.Engine.DriveRates) do
        local current = profile.drives[drive] or 0.0

        profile.drives[drive] = Utils.clamp(current + (rate * hours), 0.0, max)
    end
end

--- Reads a profile row, creating it on first sight.
---@param player LifeSimPlayer
---@return table row
local function fetchOrCreate(player)
    local row = MySQL.single.await([[
        SELECT `character_id`, `identifier`, `display_name`, `created_at`,
               `last_seen_at`, `drives`, `reputation`, `flags`
        FROM `nexdev_lifesim_profiles`
        WHERE `character_id` = ?
    ]], { player.characterId })

    if row then return row end

    local now = Clock.toSql()

    MySQL.insert.await([[
        INSERT INTO `nexdev_lifesim_profiles`
            (`character_id`, `identifier`, `display_name`, `created_at`,
             `last_seen_at`, `drives`, `reputation`, `flags`)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?)
    ]], {
        player.characterId,
        player.identifier,
        Utils.truncate(player.name, 64),
        now,
        now,
        json.encode(defaultDrives()),
        json.encode({}),
        json.encode({}),
    })

    return {
        character_id = player.characterId,
        identifier = player.identifier,
        display_name = player.name,
        created_at = now,
        last_seen_at = now,
        drives = json.encode(defaultDrives()),
        reputation = '{}',
        flags = '{}',
    }
end

--- Loads a character profile into memory. Safe to call twice for one source.
---@param source integer
---@param characterId string
function Profile.load(source, characterId)
    CreateThread(function()
        local framework = LifeSim.Framework
        local player = framework.getPlayer(source)

        if not player or player.characterId ~= characterId then return end

        local row = fetchOrCreate(player)

        -- The player may have dropped while the query was in flight.
        if LifeSim.Lifecycle.getCharacterId(source) ~= characterId then return end

        local now = Clock.now()

        ---@type LifeSimProfile
        local profile = {
            characterId = characterId,
            identifier = player.identifier,
            source = source,
            name = player.name,
            createdAt = Clock.fromSql(row.created_at) or now,
            lastSeenAt = Clock.fromSql(row.last_seen_at) or now,
            sessionStart = now,
            drives = decode(row.drives, defaultDrives()),
            reputation = decode(row.reputation, {}),
            flags = decode(row.flags, {}),
            job = player.job,
            bucket = Utils.hashString(characterId) % Config.Engine.Buckets,
        }

        -- Guard against a drive key added in a later version.
        for key, value in pairs(defaultDrives()) do
            if type(profile.drives[key]) ~= 'number' then
                profile.drives[key] = value
            end
        end

        accrueOffline(profile)

        -- Kept because lastSeenAt is about to become "now": the session layer
        -- still needs to know how long they were actually gone.
        profile.previousSeenAt = profile.lastSeenAt
        profile.lastSeenAt = now
        cache[characterId] = profile
        sourceToCharacter[source] = characterId

        Queue.markDirty('profile', characterId)

        TriggerEvent('lifesim:internal:profileReady', source, characterId)
    end)
end

--- Marks a character for persistence on disconnect. The actual flush and cache
--- eviction are owned by server/core/session.lua, so every slice is written
--- before any of them is dropped from memory.
---@param source integer
---@param characterId string
function Profile.unload(source, characterId)
    local profile = cache[characterId]

    if profile then
        profile.lastSeenAt = Clock.now()
        Queue.markDirty('profile', characterId)
    end

    sourceToCharacter[source] = nil
end

--- Drops a profile from memory. Only valid once its slices have been flushed.
---@param characterId string
function Profile.evict(characterId)
    cache[characterId] = nil
end

---@param characterId string
---@return LifeSimProfile?
function Profile.get(characterId)
    return cache[characterId]
end

---@param source integer
---@return LifeSimProfile?
function Profile.getBySource(source)
    local characterId = sourceToCharacter[source]

    return characterId and cache[characterId] or nil
end

--- Every loaded profile. Used by the engine tick.
---@return table<string, LifeSimProfile>
function Profile.all()
    return cache
end

--- Adjusts a drive and clamps it into range.
---@param characterId string
---@param drive string
---@param delta number
function Profile.adjustDrive(characterId, drive, delta)
    local profile = cache[characterId]
    if not profile then return end

    profile.drives[drive] = Utils.clamp(
        (profile.drives[drive] or 0.0) + delta,
        0.0,
        Config.Engine.DriveMax
    )

    Queue.markDirty('profile', characterId)
end

---@param characterId string
---@param key string
---@param value any
function Profile.setFlag(characterId, key, value)
    local profile = cache[characterId]
    if not profile then return end

    profile.flags[key] = value

    Queue.markDirty('profile', characterId)
end

---@param characterId string
---@param key string
---@return any
function Profile.getFlag(characterId, key)
    local profile = cache[characterId]

    return profile and profile.flags[key] or nil
end

Queue.registerSaver('profile', function(characterId)
    local profile = cache[characterId]
    if not profile then return end

    MySQL.update.await([[
        UPDATE `nexdev_lifesim_profiles`
        SET `display_name` = ?, `last_seen_at` = ?, `drives` = ?,
            `reputation` = ?, `flags` = ?
        WHERE `character_id` = ?
    ]], {
        Utils.truncate(profile.name, 64),
        Clock.toSql(profile.lastSeenAt),
        json.encode(profile.drives),
        json.encode(profile.reputation),
        json.encode(profile.flags),
        characterId,
    })
end)

LifeSim.Lifecycle.on('playerLoaded', Profile.load)
LifeSim.Lifecycle.on('playerDropped', Profile.unload)

LifeSim.Lifecycle.on('jobChanged', function(_, characterId, job)
    local profile = cache[characterId]
    if not profile then return end

    profile.job = job
end)
