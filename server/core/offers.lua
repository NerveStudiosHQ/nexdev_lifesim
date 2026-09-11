--- NEX.dev LifeSim - the Available board.
---
--- Everything the engine does is reactive: pressure builds, conditions line up,
--- an event is offered. That is the right model for a life, and the wrong one
--- for the first ten minutes of a character who has no pressure yet. This is the
--- other direction - a standing pool the player pulls from when they want
--- something to do.
---
--- Taking one is not a shortcut around the funnel. It creates a real event
--- instance and resolves its first choice, so the objective, the arrival check,
--- the payout cap and the feed entry are all the same code paths a generated
--- event goes through. The only thing that differs is who started it.

LifeSim = LifeSim or {}
LifeSim.Offers = {}

local Offers = LifeSim.Offers
local Templates = LifeSim.Templates
local Events = LifeSim.Events
local Clock = LifeSim.Clock

--- Reads the headline reward off a choice, for display only. The authoritative
--- number is applied by the consequence funnel at completion, after diminishing
--- returns and the hourly cap; this is what the board advertises, not what the
--- player is promised.
---@param choice table
---@return integer
local function rewardOf(choice)
    local money = choice.onComplete and choice.onComplete.money

    return money and math.floor(money.amount or 0) or 0
end

--- The category a starter template occupies while it is open. One at a time per
--- category, so the board cannot be used to stack five jobs and run them as a
--- single trip.
---@param characterId string
---@param category string
---@return boolean
local function categoryFree(characterId, category)
    local open = Events.list(characterId)

    for i = 1, #open do
        local event = open[i]

        if event.category == category
            and (event.status == LifeSim.EventStatus.OFFERED
                or event.status == LifeSim.EventStatus.ACCEPTED
                or event.status == LifeSim.EventStatus.ACTIVE)
        then
            return false
        end
    end

    return true
end

--- Why this offer cannot be taken right now, or nil when it can.
---@param characterId string
---@param template table
---@param ctx table
---@return string? reason
local function blockedBy(characterId, template, ctx)
    if #Events.list(characterId) >= Config.Engine.MaxActiveEvents then
        return 'too_many_open'
    end

    if not categoryFree(characterId, template.category) then
        return 'category_busy'
    end

    -- Starter content is job agnostic by design, but a pack author can still
    -- attach conditions, and the board honours them rather than pretending.
    if template.conditions then
        local ok, passed = pcall(template.conditions, ctx)

        if not ok then
            lib.print.error(('conditions for starter template "%s" errored: %s')
                :format(template.id, passed))
            return 'unavailable'
        end

        if passed ~= true then return 'unavailable' end
    end

    return nil
end

--- The board, as the interface renders it. Blocked entries are returned too, so
--- a player can see what exists and why it is greyed out rather than watching
--- the list silently shrink.
---@param characterId string
---@return table[]
function Offers.list(characterId)
    local ids = Templates.starterIds()
    if #ids == 0 then return {} end

    local ctx = LifeSim.Context.build(characterId)
    if not ctx then return {} end

    local out = {}

    for i = 1, #ids do
        local template = Templates.get(ids[i])
        local primary = template.choices[1]

        local anchorId = type(template.anchor) == 'string' and template.anchor or nil
        local within = primary.objective and primary.objective.withinSeconds or nil
        local reason = blockedBy(characterId, template, ctx)

        out[#out + 1] = {
            id = template.id,
            category = template.category,
            title = template.title,
            body = type(template.body) == 'string' and template.body or '',
            label = primary.label,
            hint = primary.hint,
            location = LifeSim.LocationLabel(anchorId),
            anchorId = anchorId,
            reward = rewardOf(primary),
            withinSeconds = within and math.floor(within) or nil,
            available = reason == nil,
            reason = reason,
        }
    end

    return out
end

--- Takes one offer. Creates the instance and immediately resolves its first
--- choice, because "Take it" on the board already was the decision - making the
--- player accept a second time in the modal would be the same click twice.
---@param source integer
---@param templateId string
---@return boolean ok, string? reason
function Offers.take(source, templateId)
    local characterId = LifeSim.Lifecycle.getCharacterId(source)
    if not characterId then return false, 'not_loaded' end

    local template = Templates.get(templateId)

    -- Only starter templates. Without this the client could name any template
    -- in the registry and hand itself a generated event.
    if not template or not template.starter then return false, 'unknown_offer' end

    local ctx = LifeSim.Context.build(characterId)
    if not ctx then return false, 'no_context' end

    local reason = blockedBy(characterId, template, ctx)
    if reason then return false, reason end

    local instance = Events.create(characterId, templateId, { ctx = ctx })
    if not instance then return false, 'create_failed' end

    local ok, resolveReason = Events.resolve(source, instance.id, template.choices[1].id)

    if not ok then
        lib.print.error(('offer "%s" created but its first choice would not resolve: %s')
            :format(templateId, tostring(resolveReason)))

        return false, resolveReason or 'resolve_failed'
    end

    -- Events.resolve already pushed the event list, and Push.events carries the
    -- board with it, so the interface is up to date by here.
    Templates.markSeen(characterId, templateId)

    if Config.Debug then
        lib.print.debug(('offer taken: %s by %s at %d'):format(templateId, characterId, Clock.now()))
    end

    return true
end
