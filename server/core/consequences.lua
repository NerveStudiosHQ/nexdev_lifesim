--- NEX.dev LifeSim - the effects funnel.
---
--- Every outcome in the resource routes through here. One place applies money,
--- one place writes the feed, one place touches relationships. That makes the
--- economy auditable and rate limitable instead of scattered across content.

LifeSim = LifeSim or {}
LifeSim.Consequences = {}

local Consequences = LifeSim.Consequences
local Clock = LifeSim.Clock
local Profile = LifeSim.Profile
local Utils = LifeSim.Utils

--- payouts[characterId] = { total = integer, windowStart = integer }
---@type table<string, { total: integer, windowStart: integer }>
local payouts = {}

--- completions[characterId][category] = { count = integer, windowStart = integer }
---@type table<string, table<string, { count: integer, windowStart: integer }>>
local completions = {}

--- Resolves a value that content may express as either a literal or a function.
---@generic T
---@param value T|fun(ctx: table): T
---@param ctx table
---@return T
local function resolve(value, ctx)
    if type(value) == 'function' then return value(ctx) end

    return value
end

--- Diminishing returns multiplier for repeating the same category of work.
---@param characterId string
---@param category string
---@return number
local function diminishing(characterId, category)
    local factor = Config.Economy.DiminishingFactor or 1.0
    if factor >= 1.0 then return 1.0 end

    local windowSeconds = (Config.Economy.DiminishingWindowHours or 6) * 3600
    local now = Clock.now()

    local perCharacter = completions[characterId]

    if not perCharacter then
        perCharacter = {}
        completions[characterId] = perCharacter
    end

    local record = perCharacter[category]

    if not record or (now - record.windowStart) >= windowSeconds then
        perCharacter[category] = { count = 1, windowStart = now }
        return 1.0
    end

    local multiplier = factor ^ record.count
    record.count = record.count + 1

    return multiplier
end

--- Applies the hourly payout ceiling. Returns what may actually be paid.
---@param characterId string
---@param amount integer
---@return integer allowed
local function capPayout(characterId, amount)
    local max = Config.Economy.MaxPayoutPerHour or 0
    if max <= 0 then return amount end

    local now = Clock.now()
    local record = payouts[characterId]

    if not record or (now - record.windowStart) >= 3600 then
        record = { total = 0, windowStart = now }
        payouts[characterId] = record
    end

    local remaining = max - record.total
    if remaining <= 0 then return 0 end

    local allowed = math.min(amount, remaining)
    record.total = record.total + allowed

    return allowed
end

--- Pays a character. Never called from anywhere but this file.
---@param profile LifeSimProfile
---@param spec table
---@param meta table
---@return integer paid
local function applyMoney(profile, spec, meta)
    if not Config.Economy.PayoutsEnabled then return 0 end

    local amount = math.floor(tonumber(resolve(spec.amount, meta)) or 0)
    if amount <= 0 then return 0 end

    amount = math.floor(amount * diminishing(profile.characterId, meta.category or 'GENERAL'))
    amount = capPayout(profile.characterId, amount)

    if amount <= 0 then return 0 end

    local account = spec.account or Config.Economy.DefaultAccount
    local reason = Utils.truncate(spec.reason or 'LifeSim event', 96)

    -- Money needs a live player: framework adapters credit by source.
    if not profile.source or GetPlayerName(profile.source) == nil then
        lib.print.warn(('skipped payout for offline character %s'):format(profile.characterId))
        return 0
    end

    local ok = LifeSim.Framework.addMoney(profile.source, account, amount, reason)
    if not ok then return 0 end

    if Config.Economy.AuditLog then
        MySQL.insert([[
            INSERT INTO `nexdev_lifesim_money_log`
                (`character_id`, `account`, `amount`, `reason`, `event_id`, `created_at`)
            VALUES (?, ?, ?, ?, ?, ?)
        ]], {
            profile.characterId,
            account,
            amount,
            reason,
            meta.eventId,
            Clock.toSql(),
        })
    end

    return amount
end

---@param characterId string
---@param spec table
---@param meta table
local function applyRelationship(characterId, spec, meta)
    local actorId = spec.actorId or (meta.actors and meta.actors[spec.actor])
    if not actorId then return end

    LifeSim.Relationships.adjust(
        characterId,
        LifeSim.RelationshipTarget.NPC,
        actorId,
        {
            trust = spec.trust,
            familiarity = spec.familiarity,
            affinity = spec.affinity,
            tension = spec.tension,
            kind = spec.kind,
        },
        meta.sourceType,
        meta.sourceId
    )
end

--- Applies a full effects table.
---
--- @param characterId string
--- @param effects table
--- @param meta? table { source, eventId, sourceType, sourceId, category, actors }
--- @return table result { money = integer, feed = table[] }
function Consequences.apply(characterId, effects, meta)
    local profile = Profile.get(characterId)
    if not profile or type(effects) ~= 'table' then
        return { money = 0, feed = {} }
    end

    meta = meta or {}
    meta.characterId = characterId
    meta.profile = profile

    local result = { money = 0, feed = {} }

    if effects.money then
        result.money = applyMoney(profile, effects.money, meta)
    end

    if effects.drives then
        for drive, delta in pairs(effects.drives) do
            local value = tonumber(resolve(delta, meta))

            if value then
                Profile.adjustDrive(characterId, drive, value)
            end
        end
    end

    if effects.relationship then
        local specs = effects.relationship

        if specs.actorId or specs.actor then
            applyRelationship(characterId, specs, meta)
        else
            for i = 1, #specs do
                applyRelationship(characterId, specs[i], meta)
            end
        end
    end

    if effects.flags then
        for key, value in pairs(effects.flags) do
            Profile.setFlag(characterId, key, resolve(value, meta))
        end
    end

    if effects.schedule then
        local spec = effects.schedule

        local occurrence = LifeSim.Schedule.addOccurrence(characterId, {
            title = spec.title,
            category = spec.category,
            anchor = spec.anchor,
            startsAt = Clock.now() + (spec.inSeconds or 3600),
            durationMin = spec.durationMin or 60,
            actor = spec.actor or (meta.actors and meta.actors[spec.actorRole]),
        })

        if occurrence then
            LifeSim.Push.schedule(characterId)
            -- The new commitment has a location, so the client needs to start
            -- watching it.
            LifeSim.Push.anchors(characterId)
        end
    end

    if effects.feed then
        local entries = effects.feed
        local list = entries.title and { entries } or entries

        for i = 1, #list do
            local spec = list[i]
            local title = resolve(spec.title, meta)

            if type(title) == 'string' and title ~= '' then
                local entry = LifeSim.Feed.add(
                    characterId,
                    spec.kind or LifeSim.FeedKind.EVENT,
                    title,
                    resolve(spec.body, meta),
                    spec.meta
                )

                result.feed[#result.feed + 1] = entry
            end
        end

        if #result.feed > 0 then
            LifeSim.Push.feed(characterId, result.feed)
        end
    end

    if effects.notify then
        local spec = effects.notify
        local title = resolve(spec.title, meta)

        if type(title) == 'string' and title ~= '' then
            LifeSim.Notifications.add(
                characterId,
                spec.kind or LifeSim.FeedKind.SYSTEM,
                title,
                resolve(spec.body, meta),
                meta.eventId
            )

            LifeSim.Push.notifications(characterId, title, resolve(spec.body, meta))
        end
    end

    if effects.spawnEvent then
        local spec = effects.spawnEvent

        LifeSim.Events.spawn(characterId, spec.templateId, {
            delaySeconds = spec.delaySeconds,
            chainId = meta.chainId,
            actors = meta.actors,
        })
    end

    LifeSim.Push.profile(characterId)

    return result
end

--- Drops per character economy counters on disconnect.
---@param characterId string
function Consequences.unload(characterId)
    payouts[characterId] = nil
    completions[characterId] = nil
end
