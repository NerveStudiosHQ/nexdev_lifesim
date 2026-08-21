--- NEX.dev LifeSim - relationships.
---
--- Four independent axes rather than one experience bar. The relationship level
--- is derived from them and never stored, which is what lets an ex-friend exist
--- at all: high familiarity, high tension, low affinity.
---
--- Decay is applied on read from last_interaction_at. No background job ever
--- walks these rows.

LifeSim = LifeSim or {}
LifeSim.Relationships = {}

local Relationships = LifeSim.Relationships
local Clock = LifeSim.Clock
local Utils = LifeSim.Utils

local AXES = { 'trust', 'familiarity', 'affinity', 'tension' }

--- cache[characterId][targetType .. ':' .. targetId] = row
---@type table<string, table<string, table>>
local cache = {}

---@type table<string, boolean>
local dirty = {}

local function key(targetType, targetId)
    return targetType .. ':' .. targetId
end

--- Applies elapsed decay to a row in place.
---@param row table
local function decay(row)
    local days = Clock.hoursBetween(row.lastInteractionAt) / 24
    if days <= 0 then return end

    local rates = Config.Relationships.DecayPerDay
    local floors = Config.Relationships.DecayFloor

    for i = 1, #AXES do
        local axis = AXES[i]
        local rate = rates[axis] or 0

        if rate > 0 and row[axis] > (floors[axis] or 0) then
            row[axis] = math.max(floors[axis] or 0, row[axis] - (rate * days))
        end
    end
end

--- Relationship level, derived from the four axes.
---@param row table
---@return string
function Relationships.level(row)
    if row.familiarity < 15 then return 'Stranger' end
    if row.tension > 60 and row.affinity < 20 then return 'Estranged' end
    if row.affinity > 60 and row.trust > 50 then return 'Close' end
    if row.affinity > 30 then return 'Friend' end

    return 'Acquaintance'
end

--- Display name for a relationship target.
---@param row table
---@return string
local function displayName(row)
    if row.targetType == LifeSim.RelationshipTarget.NPC then
        local archetype = LifeSim.GetArchetype(row.targetId)

        return archetype and archetype.name or row.targetId
    end

    return (row.meta and row.meta.name) or row.targetId
end

--- Loads every relationship for a character into memory.
---@param characterId string
function Relationships.load(characterId)
    local rows = MySQL.query.await([[
        SELECT `id`, `target_type`, `target_id`, `trust`, `familiarity`,
               `affinity`, `tension`, `first_met_at`, `last_interaction_at`, `meta`
        FROM `nexdev_lifesim_relationships`
        WHERE `character_id` = ?
    ]], { characterId }) or {}

    local store = {}

    for i = 1, #rows do
        local row = rows[i]
        local decoded = nil

        if type(row.meta) == 'string' and row.meta ~= '' then
            local ok, value = pcall(json.decode, row.meta)
            decoded = ok and value or nil
        end

        store[key(row.target_type, row.target_id)] = {
            id = row.id,
            targetType = row.target_type,
            targetId = row.target_id,
            trust = row.trust,
            familiarity = row.familiarity,
            affinity = row.affinity,
            tension = row.tension,
            firstMetAt = Clock.fromSql(row.first_met_at) or Clock.now(),
            lastInteractionAt = Clock.fromSql(row.last_interaction_at) or Clock.now(),
            meta = decoded,
        }
    end

    cache[characterId] = store
end

---@param characterId string
function Relationships.unload(characterId)
    cache[characterId] = nil
end

--- Returns an existing relationship, creating the row on first contact.
---@param characterId string
---@param targetType string
---@param targetId string
---@return table
function Relationships.ensure(characterId, targetType, targetId)
    local store = cache[characterId]

    if not store then
        store = {}
        cache[characterId] = store
    end

    local existing = store[key(targetType, targetId)]
    if existing then return existing end

    local now = Clock.now()
    local sqlNow = Clock.toSql(now)

    local id = MySQL.insert.await([[
        INSERT INTO `nexdev_lifesim_relationships`
            (`character_id`, `target_type`, `target_id`, `first_met_at`, `last_interaction_at`)
        VALUES (?, ?, ?, ?, ?)
        ON DUPLICATE KEY UPDATE `id` = LAST_INSERT_ID(`id`)
    ]], { characterId, targetType, targetId, sqlNow, sqlNow })

    local row = {
        id = id,
        targetType = targetType,
        targetId = targetId,
        trust = 0,
        familiarity = 0,
        affinity = 0,
        tension = 0,
        firstMetAt = now,
        lastInteractionAt = now,
        meta = nil,
    }

    store[key(targetType, targetId)] = row

    return row
end

--- Applies axis deltas and records the interaction in the ledger.
---@param characterId string
---@param targetType string
---@param targetId string
---@param deltas table<string, number>
---@param sourceType? string
---@param sourceId? integer
function Relationships.adjust(characterId, targetType, targetId, deltas, sourceType, sourceId)
    if not Config.Relationships.Enabled then return end

    local row = Relationships.ensure(characterId, targetType, targetId)

    -- Decay first so the delta applies to the current, not the stale, value.
    decay(row)

    local min, max = Config.Relationships.Min, Config.Relationships.Max
    local weight = 0

    for i = 1, #AXES do
        local axis = AXES[i]
        local delta = tonumber(deltas[axis])

        if delta then
            row[axis] = Utils.clamp(row[axis] + delta, min, max)
            weight = weight + delta
        end
    end

    row.lastInteractionAt = Clock.now()
    dirty[characterId] = true

    MySQL.insert([[
        INSERT INTO `nexdev_lifesim_relationship_events`
            (`relationship_id`, `kind`, `weight`, `source_type`, `source_id`, `created_at`)
        VALUES (?, ?, ?, ?, ?, ?)
    ]], {
        row.id,
        deltas.kind or 'interaction',
        math.floor(Utils.clamp(weight, -32000, 32000)),
        sourceType,
        sourceId,
        Clock.toSql(row.lastInteractionAt),
    })

    LifeSim.Queue.markDirty('relationships', characterId)
end

--- Every relationship for a character, decayed and ready for the interface.
---@param characterId string
---@return table[]
function Relationships.list(characterId)
    local store = cache[characterId]
    if not store then return {} end

    local out = {}

    for _, row in pairs(store) do
        decay(row)

        out[#out + 1] = {
            id = row.id,
            targetType = row.targetType,
            targetId = row.targetId,
            name = displayName(row),
            level = Relationships.level(row),
            trust = Utils.round(row.trust, 1),
            familiarity = Utils.round(row.familiarity, 1),
            affinity = Utils.round(row.affinity, 1),
            tension = Utils.round(row.tension, 1),
            lastInteractionAt = row.lastInteractionAt,
        }
    end

    table.sort(out, function(a, b) return a.lastInteractionAt > b.lastInteractionAt end)

    return out
end

--- Strongest relationship matching an optional filter. Used by the Life Engine
--- to decide who an event should involve.
---@param characterId string
---@param predicate? fun(row: table): boolean
---@return table?
function Relationships.strongest(characterId, predicate)
    local store = cache[characterId]
    if not store then return nil end

    local best, bestScore = nil, -math.huge

    for _, row in pairs(store) do
        if not predicate or predicate(row) then
            decay(row)

            local score = row.trust + row.affinity + (row.familiarity * 0.5) - row.tension

            if score > bestScore then
                best, bestScore = row, score
            end
        end
    end

    return best
end

LifeSim.Queue.registerSaver('relationships', function(characterId)
    local store = cache[characterId]
    if not store or not dirty[characterId] then return end

    dirty[characterId] = nil

    for _, row in pairs(store) do
        MySQL.update.await([[
            UPDATE `nexdev_lifesim_relationships`
            SET `trust` = ?, `familiarity` = ?, `affinity` = ?, `tension` = ?,
                `last_interaction_at` = ?
            WHERE `id` = ?
        ]], {
            math.floor(row.trust + 0.5),
            math.floor(row.familiarity + 0.5),
            math.floor(row.affinity + 0.5),
            math.floor(row.tension + 0.5),
            Clock.toSql(row.lastInteractionAt),
            row.id,
        })
    end
end)
