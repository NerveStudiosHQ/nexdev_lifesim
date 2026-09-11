--- NEX.dev LifeSim - life event templates.
---
--- A template is static content. An instance is a row in the database. Content
--- lives in data/events and is registered through here, which is also the
--- export other resources use to ship their own event packs.

LifeSim = LifeSim or {}
LifeSim.Templates = {}

local Templates = LifeSim.Templates
local Clock = LifeSim.Clock

---@class LifeSimChoice
---@field id string
---@field label string
---@field hint? string
---@field requires? fun(ctx: table): boolean
---@field effects? table applied the moment the choice is made
---@field objective? table { type, anchor, withinSeconds } - accepting starts it
---@field onComplete? table effects applied when the objective is verified
---@field onFail? table effects applied when the objective expires unmet
---@field status? string terminal status when there is no objective

---@class LifeSimTemplate
---@field id string
---@field category string
---@field starter? boolean player initiated: never engine offered, always listed
---@field drive? string the pressure this event relieves
---@field title string
---@field body string|fun(ctx: table, actors: table): string
---@field conditions? fun(ctx: table): boolean
---@field weight number|fun(ctx: table): number
---@field actors? table<string, { archetype: string, optional?: boolean }>
---@field anchor? string|fun(ctx: table, actors: table): string?
---@field expiresIn? number seconds
---@field choices LifeSimChoice[]

---@type table<string, LifeSimTemplate>
local registry = {}

---@type string[]
local order = {}

--- seen[characterId][templateId] = { count = integer, lastSeenAt = integer }
---@type table<string, table<string, { count: integer, lastSeenAt: integer }>>
local seen = {}

---@param template LifeSimTemplate
local function validate(template)
    assert(type(template) == 'table', 'event template must be a table')
    assert(type(template.id) == 'string' and template.id ~= '', 'event template needs an id')
    assert(not registry[template.id], ('duplicate event template "%s"'):format(tostring(template.id)))
    assert(type(template.title) == 'string', ('template "%s" needs a title'):format(template.id))
    assert(
        type(template.body) == 'string' or type(template.body) == 'function',
        ('template "%s" needs a body'):format(template.id)
    )
    assert(
        type(template.choices) == 'table' and #template.choices > 0,
        ('template "%s" needs at least one choice'):format(template.id)
    )

    local ids = {}

    for i = 1, #template.choices do
        local choice = template.choices[i]

        assert(type(choice.id) == 'string', ('template "%s" choice %d needs an id'):format(template.id, i))
        assert(not ids[choice.id], ('template "%s" has duplicate choice "%s"'):format(template.id, choice.id))
        assert(type(choice.label) == 'string', ('template "%s" choice "%s" needs a label'):format(template.id, choice.id))

        ids[choice.id] = true
    end
end

--- Registers one event template.
---@param template LifeSimTemplate
function Templates.register(template)
    validate(template)

    template.category = template.category or LifeSim.EventCategory.PERSONAL
    template.weight = template.weight or 1

    registry[template.id] = template
    order[#order + 1] = template.id
end

---@param id string
---@return LifeSimTemplate?
function Templates.get(id)
    return registry[id]
end

---@return string[]
function Templates.ids()
    return order
end

--- Templates a player can start themselves, in registration order.
---
--- These are deliberately outside the engine's reach. The engine offers work
--- when pressure builds; this pool exists so a character with no pressure, no
--- relationships and a job nobody has written content for still has something
--- to do. Selector.pick skips them, so taking one never competes with, or
--- suppresses, generated content.
---@return string[]
function Templates.starterIds()
    local ids = {}

    for i = 1, #order do
        local template = registry[order[i]]

        if template.starter then
            ids[#ids + 1] = template.id
        end
    end

    return ids
end

---@return integer
function Templates.count()
    return #order
end

--- Loads the fatigue record for a character.
---@param characterId string
function Templates.loadSeen(characterId)
    local rows = MySQL.query.await([[
        SELECT `template_id`, `seen_count`, `last_seen_at`
        FROM `nexdev_lifesim_template_seen`
        WHERE `character_id` = ?
    ]], { characterId }) or {}

    local store = {}

    for i = 1, #rows do
        local row = rows[i]

        store[row.template_id] = {
            count = row.seen_count,
            lastSeenAt = Clock.fromSql(row.last_seen_at) or 0,
        }
    end

    seen[characterId] = store
end

---@param characterId string
function Templates.unloadSeen(characterId)
    seen[characterId] = nil
end

--- Records that a template was shown, so it is down-weighted next time.
---@param characterId string
---@param templateId string
function Templates.markSeen(characterId, templateId)
    local store = seen[characterId]

    if not store then
        store = {}
        seen[characterId] = store
    end

    local record = store[templateId]
    local now = Clock.now()

    if record then
        record.count = record.count + 1
        record.lastSeenAt = now
    else
        store[templateId] = { count = 1, lastSeenAt = now }
    end

    MySQL.insert([[
        INSERT INTO `nexdev_lifesim_template_seen`
            (`character_id`, `template_id`, `seen_count`, `last_seen_at`)
        VALUES (?, ?, 1, ?)
        ON DUPLICATE KEY UPDATE `seen_count` = `seen_count` + 1, `last_seen_at` = VALUES(`last_seen_at`)
    ]], { characterId, templateId, Clock.toSql(now) })
end

--- Fatigue multiplier for a template, 0 exclusive to 1 inclusive.
--- Recently shown content is suppressed so a long lived character keeps seeing
--- something new.
---@param characterId string
---@param templateId string
---@return number
function Templates.fatigueMultiplier(characterId, templateId)
    local store = seen[characterId]
    if not store then return 1.0 end

    local record = store[templateId]
    if not record then return 1.0 end

    local fatigue = Config.Engine.Fatigue
    local hours = Clock.hoursBetween(record.lastSeenAt)

    if hours >= fatigue.WindowHours then return 1.0 end

    -- Recency scales the penalty: something seen an hour ago is suppressed far
    -- harder than something seen two days ago.
    local recency = 1.0 - (hours / fatigue.WindowHours)
    local penalty = fatigue.PenaltyPerSeen * record.count * recency

    return math.max(fatigue.FloorMultiplier, 1.0 - penalty)
end

--- Lets other resources ship event packs without touching this resource.
exports('registerEventPack', function(pack)
    if type(pack) ~= 'table' then return false end

    for i = 1, #pack do
        local ok, err = pcall(Templates.register, pack[i])

        if not ok then
            lib.print.error(('event pack entry %d rejected: %s'):format(i, err))
            return false
        end
    end

    return true
end)
