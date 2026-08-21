--- NEX.dev LifeSim - life event instances.
---
--- The client never tells the server what happened. It sends an event id and a
--- choice id, and the server decides everything else from its own state.

LifeSim = LifeSim or {}
LifeSim.Events = {}

local Events = LifeSim.Events
local Clock = LifeSim.Clock
local Status = LifeSim.EventStatus
local Templates = LifeSim.Templates

--- cache[characterId][eventId] = instance
---@type table<string, table<integer, table>>
local cache = {}

---@param raw string?
---@return table
local function decode(raw)
    if type(raw) ~= 'string' or raw == '' then return {} end

    local ok, decoded = pcall(json.decode, raw)

    return (ok and type(decoded) == 'table') and decoded or {}
end

---@param characterId string
---@return table<integer, table>
local function store(characterId)
    local existing = cache[characterId]

    if not existing then
        existing = {}
        cache[characterId] = existing
    end

    return existing
end

--- Binds template actor roles to concrete contacts and makes sure a
--- relationship row exists for each, so the person has history from the start.
---@param characterId string
---@param template LifeSimTemplate
---@return table<string, string> actors
local function resolveActors(characterId, template)
    local actors = {}

    for role, spec in pairs(template.actors or {}) do
        local archetype = LifeSim.GetArchetype(spec.archetype)

        if archetype then
            actors[role] = archetype.id
            LifeSim.Relationships.ensure(
                characterId,
                LifeSim.RelationshipTarget.NPC,
                archetype.id
            )
        elseif not spec.optional then
            return actors
        end
    end

    return actors
end

---@param value any
---@param ctx table
---@param actors table
---@return any
local function resolve(value, ctx, actors)
    if type(value) == 'function' then return value(ctx, actors) end

    return value
end

--- Builds the payload the interface renders. Everything was rendered at
--- creation, so this is a straight read.
---@param instance table
---@return table
function Events.toPayload(instance)
    local choices = {}

    for i = 1, #(instance.state.choices or {}) do
        local choice = instance.state.choices[i]

        choices[i] = {
            id = choice.id,
            label = choice.label,
            hint = choice.hint,
            available = choice.available ~= false,
        }
    end

    return {
        id = instance.id,
        templateId = instance.templateId,
        category = instance.category,
        title = instance.state.title,
        body = instance.state.body,
        status = instance.status,
        createdAt = instance.createdAt,
        expiresAt = instance.expiresAt,
        location = LifeSim.LocationLabel(instance.state.anchorId),
        anchorId = instance.state.anchorId,
        choices = choices,
    }
end

--- Every non terminal event for a character.
---@param characterId string
---@return table[]
function Events.list(characterId)
    local out = {}

    for _, instance in pairs(cache[characterId] or {}) do
        out[#out + 1] = Events.toPayload(instance)
    end

    table.sort(out, function(a, b) return a.createdAt > b.createdAt end)

    return out
end

--- Anchors the client should watch for this character.
---@param characterId string
---@return string[]
function Events.activeAnchors(characterId)
    local anchors = {}

    for _, instance in pairs(cache[characterId] or {}) do
        if instance.status == Status.ACTIVE and instance.state.objective then
            local anchor = instance.state.objective.anchor

            if anchor then anchors[#anchors + 1] = anchor end
        end
    end

    return anchors
end

--- Loads open events from the database.
---@param characterId string
function Events.load(characterId)
    local rows = MySQL.query.await([[
        SELECT `id`, `template_id`, `chain_id`, `stage`, `status`, `created_at`,
               `expires_at`, `reward_claimed`, `actors`, `state`
        FROM `nexdev_lifesim_events`
        WHERE `character_id` = ? AND `status` IN (?, ?, ?)
    ]], { characterId, Status.OFFERED, Status.ACCEPTED, Status.ACTIVE }) or {}

    local out = {}

    for i = 1, #rows do
        local row = rows[i]
        local template = Templates.get(row.template_id)

        -- A template removed by a content update leaves an orphan row; retire
        -- it rather than crashing the load.
        if template then
            out[row.id] = {
                id = row.id,
                characterId = characterId,
                templateId = row.template_id,
                category = template.category,
                chainId = row.chain_id,
                stage = row.stage,
                status = row.status,
                createdAt = Clock.fromSql(row.created_at) or Clock.now(),
                expiresAt = Clock.fromSql(row.expires_at),
                rewardClaimed = row.reward_claimed == 1,
                actors = decode(row.actors),
                state = decode(row.state),
            }
        else
            MySQL.update('UPDATE `nexdev_lifesim_events` SET `status` = ? WHERE `id` = ?', {
                Status.ABANDONED,
                row.id,
            })
        end
    end

    cache[characterId] = out
end

---@param characterId string
function Events.unload(characterId)
    cache[characterId] = nil
end

--- Creates an event instance from a template.
---@param characterId string
---@param templateId string
---@param opts? { ctx: table, chainId: string, actors: table }
---@return table? instance
function Events.create(characterId, templateId, opts)
    local template = Templates.get(templateId)
    if not template then return nil end

    opts = opts or {}

    local ctx = opts.ctx or LifeSim.Context.build(characterId)
    if not ctx then return nil end

    local actors = opts.actors or resolveActors(characterId, template)
    local now = Clock.now()

    local expiresIn = resolve(template.expiresIn, ctx, actors)
    local expiresAt = expiresIn and (now + math.floor(expiresIn)) or nil

    local anchorId = resolve(template.anchor, ctx, actors)

    if not anchorId then
        -- Fall back to where the primary actor is normally found.
        for _, archetypeId in pairs(actors) do
            local archetype = LifeSim.GetArchetype(archetypeId)

            if archetype and archetype.anchor then
                anchorId = archetype.anchor
                break
            end
        end
    end

    local choices = {}

    for i = 1, #template.choices do
        local choice = template.choices[i]

        choices[i] = {
            id = choice.id,
            label = resolve(choice.label, ctx, actors),
            hint = resolve(choice.hint, ctx, actors),
            available = choice.requires == nil or choice.requires(ctx) == true,
        }
    end

    local state = {
        title = resolve(template.title, ctx, actors),
        body = resolve(template.body, ctx, actors),
        anchorId = anchorId,
        choices = choices,
        opened = false,
    }

    local id = MySQL.insert.await([[
        INSERT INTO `nexdev_lifesim_events`
            (`character_id`, `template_id`, `chain_id`, `stage`, `status`,
             `created_at`, `expires_at`, `actors`, `state`)
        VALUES (?, ?, ?, 1, ?, ?, ?, ?, ?)
    ]], {
        characterId,
        templateId,
        opts.chainId,
        Status.OFFERED,
        Clock.toSql(now),
        expiresAt and Clock.toSql(expiresAt) or nil,
        json.encode(actors),
        json.encode(state),
    })

    local instance = {
        id = id,
        characterId = characterId,
        templateId = templateId,
        category = template.category,
        chainId = opts.chainId,
        stage = 1,
        status = Status.OFFERED,
        createdAt = now,
        expiresAt = expiresAt,
        rewardClaimed = false,
        actors = actors,
        state = state,
    }

    store(characterId)[id] = instance

    Templates.markSeen(characterId, templateId)

    LifeSim.Notifications.add(
        characterId,
        template.category,
        state.title,
        state.body,
        id
    )

    LifeSim.Push.events(characterId)
    LifeSim.Push.notifications(characterId, state.title, state.body)

    return instance
end

--- Creates an event, optionally after a delay. Used by event chains.
---@param characterId string
---@param templateId string
---@param opts? table
function Events.spawn(characterId, templateId, opts)
    opts = opts or {}

    local delay = math.floor((opts.delaySeconds or 0) * 1000)

    if delay <= 0 then
        Events.create(characterId, templateId, opts)
        return
    end

    SetTimeout(delay, function()
        -- Only if the character is still loaded; otherwise it is regenerated by
        -- the engine on their next session if conditions still hold.
        if LifeSim.Profile.get(characterId) then
            Events.create(characterId, templateId, opts)
        end
    end)
end

---@param instance table
---@param status string
---@param choiceId? string
---@param claimReward? boolean
---@return boolean applied
local function transition(instance, status, choiceId, claimReward)
    if not LifeSim.EventTransitions[instance.status]
        or not LifeSim.EventTransitions[instance.status][status]
    then
        return false
    end

    -- The claim flip and the status flip happen in one conditional write, so a
    -- duplicate request loses the race instead of paying out twice.
    local affected = MySQL.update.await([[
        UPDATE `nexdev_lifesim_events`
        SET `status` = ?, `choice_id` = COALESCE(?, `choice_id`),
            `resolved_at` = ?, `reward_claimed` = ?, `state` = ?
        WHERE `id` = ? AND `status` = ? AND `reward_claimed` = 0
    ]], {
        status,
        choiceId,
        LifeSim.EventTerminal[status] and Clock.toSql() or nil,
        claimReward and 1 or 0,
        json.encode(instance.state),
        instance.id,
        instance.status,
    })

    if (affected or 0) == 0 then return false end

    instance.status = status
    instance.rewardClaimed = claimReward == true

    if choiceId then instance.choiceId = choiceId end

    if LifeSim.EventTerminal[status] then
        local events = cache[instance.characterId]

        if events then events[instance.id] = nil end
    end

    return true
end

--- Marks an event as read so expiry can tell ignoring from declining.
---@param source integer
---@param eventId integer
---@return boolean
function Events.markOpened(source, eventId)
    local characterId = LifeSim.Lifecycle.getCharacterId(source)
    if not characterId then return false end

    local instance = (cache[characterId] or {})[eventId]
    if not instance or instance.state.opened then return false end

    instance.state.opened = true

    MySQL.update('UPDATE `nexdev_lifesim_events` SET `state` = ? WHERE `id` = ?', {
        json.encode(instance.state),
        eventId,
    })

    return true
end

--- Resolves a player's decision on an offered event.
---
--- Every check below is server side. The payload carries nothing but two ids.
---@param source integer
---@param eventId integer
---@param choiceId string
---@return boolean ok, string? reason
function Events.resolve(source, eventId, choiceId)
    local characterId = LifeSim.Lifecycle.getCharacterId(source)
    if not characterId then return false, 'not_loaded' end

    local instance = (cache[characterId] or {})[eventId]
    if not instance then return false, 'unknown_event' end

    if instance.status ~= Status.OFFERED then return false, 'wrong_status' end
    if instance.rewardClaimed then return false, 'already_resolved' end

    if instance.expiresAt and Clock.now() > instance.expiresAt then
        Events.expire(instance)
        return false, 'expired'
    end

    local template = Templates.get(instance.templateId)
    if not template then return false, 'unknown_template' end

    local choice

    for i = 1, #template.choices do
        if template.choices[i].id == choiceId then
            choice = template.choices[i]
            break
        end
    end

    if not choice then return false, 'unknown_choice' end

    local ctx = LifeSim.Context.build(characterId)
    if not ctx then return false, 'no_context' end

    -- Requirements are re-evaluated now, not trusted from what was rendered
    -- when the event was created.
    if choice.requires and choice.requires(ctx) ~= true then
        return false, 'requirements_unmet'
    end

    local meta = {
        source = source,
        eventId = instance.id,
        sourceType = 'event',
        sourceId = instance.id,
        category = instance.category,
        actors = instance.actors,
        chainId = instance.chainId,
    }

    if choice.objective then
        local objective = {
            type = choice.objective.type or LifeSim.ObjectiveType.GOTO,
            anchor = choice.objective.anchor or instance.state.anchorId,
            deadline = Clock.now() + math.floor(choice.objective.withinSeconds or 3600),
        }

        instance.state.objective = objective
        instance.state.choiceId = choiceId

        if not transition(instance, Status.ACCEPTED, choiceId, false) then
            return false, 'transition_rejected'
        end

        transition(instance, Status.ACTIVE, choiceId, false)

        if choice.effects then
            LifeSim.Consequences.apply(characterId, choice.effects, meta)
        end

        LifeSim.Push.events(characterId)
        LifeSim.Push.anchors(characterId)

        return true
    end

    local status = choice.status or Status.DECLINED

    if not transition(instance, status, choiceId, true) then
        return false, 'transition_rejected'
    end

    if choice.effects then
        LifeSim.Consequences.apply(characterId, choice.effects, meta)
    end

    LifeSim.Push.events(characterId)
    LifeSim.Push.anchors(characterId)

    return true
end

--- Completes an active event whose objective the server has verified.
---@param characterId string
---@param instance table
---@return boolean
function Events.completeObjective(characterId, instance)
    local template = Templates.get(instance.templateId)
    if not template then return false end

    local choice

    for i = 1, #template.choices do
        if template.choices[i].id == instance.state.choiceId then
            choice = template.choices[i]
            break
        end
    end

    if not transition(instance, Status.COMPLETED, nil, true) then return false end

    if choice and choice.onComplete then
        LifeSim.Consequences.apply(characterId, choice.onComplete, {
            source = LifeSim.Profile.get(characterId) and LifeSim.Profile.get(characterId).source,
            eventId = instance.id,
            sourceType = 'event',
            sourceId = instance.id,
            category = instance.category,
            actors = instance.actors,
            chainId = instance.chainId,
        })
    end

    if template.drive then
        LifeSim.Profile.adjustDrive(characterId, template.drive, -100)
    end

    LifeSim.Push.events(characterId)
    LifeSim.Push.anchors(characterId)

    return true
end

--- Retires one expired instance and applies the matching consequence.
---@param instance table
function Events.expire(instance)
    local characterId = instance.characterId
    local template = Templates.get(instance.templateId)

    local status = instance.status == Status.OFFERED
        and (instance.state.opened and Status.EXPIRED or Status.IGNORED)
        or Status.FAILED

    if not transition(instance, status, nil, true) then return end

    local choice

    if template and instance.state.choiceId then
        for i = 1, #template.choices do
            if template.choices[i].id == instance.state.choiceId then
                choice = template.choices[i]
                break
            end
        end
    end

    local effects = choice and choice.onFail or {
        feed = {
            kind = LifeSim.FeedKind.EVENT,
            title = ('Let it pass: %s'):format(instance.state.title),
        },
    }

    LifeSim.Consequences.apply(characterId, effects, {
        eventId = instance.id,
        sourceType = 'event',
        sourceId = instance.id,
        category = instance.category,
        actors = instance.actors,
    })

    LifeSim.Push.events(characterId)
    LifeSim.Push.anchors(characterId)
end

--- Expires anything past its deadline for one character.
---@param characterId string
---@return integer expired
function Events.sweep(characterId)
    local now = Clock.now()
    local expired = 0

    for _, instance in pairs(cache[characterId] or {}) do
        local deadline = instance.status == Status.ACTIVE
            and instance.state.objective
            and instance.state.objective.deadline
            or instance.expiresAt

        if deadline and now > deadline then
            Events.expire(instance)
            expired = expired + 1
        end
    end

    return expired
end

---@param characterId string
---@return integer
function Events.openCount(characterId)
    local count = 0

    for _ in pairs(cache[characterId] or {}) do
        count = count + 1
    end

    return count
end

--- Active instances with a goto objective pointing at an anchor.
---@param characterId string
---@param anchorId string
---@return table[]
function Events.activeAt(characterId, anchorId)
    local out = {}

    for _, instance in pairs(cache[characterId] or {}) do
        local objective = instance.state.objective

        if instance.status == Status.ACTIVE
            and objective
            and objective.type == LifeSim.ObjectiveType.GOTO
            and objective.anchor == anchorId
        then
            out[#out + 1] = instance
        end
    end

    return out
end
