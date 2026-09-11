--- NEX.dev LifeSim - event selection.
---
--- Candidates are filtered by their own conditions, scored against the current
--- context, weighted by which pressure the character is actually under, and
--- suppressed by how recently they were last seen. Randomness only breaks ties
--- between things that already fit.

LifeSim = LifeSim or {}
LifeSim.Selector = {}

local Selector = LifeSim.Selector
local Templates = LifeSim.Templates
local Utils = LifeSim.Utils

--- How strongly a template is favoured for relieving the drive that is
--- currently over threshold.
local DRIVE_BONUS = 2.5

--- Which drives are currently above their configured threshold.
---@param ctx table
---@return table<string, number> drive -> amount over threshold
local function pressures(ctx)
    local out = {}

    for drive, threshold in pairs(Config.Engine.DriveThresholds) do
        local value = ctx.drives[drive] or 0

        if value >= threshold then
            out[drive] = value - threshold
        end
    end

    return out
end

--- Picks the template that best fits the character right now.
---@param ctx table
---@return LifeSimTemplate? template
function Selector.pick(ctx)
    local ids = Templates.ids()
    if #ids == 0 then return nil end

    local active = pressures(ctx)
    local candidates = {}

    for i = 1, #ids do
        local template = Templates.get(ids[i])

        -- Starter content is taken from the Available page, never pushed. If
        -- the engine offered it too, the same job would arrive unasked for and
        -- burn the character's open event slots.
        local ok = not template.starter

        if template.conditions then
            local success, passed = pcall(template.conditions, ctx)

            if not success then
                lib.print.error(('conditions for template "%s" errored: %s')
                    :format(template.id, passed))
                ok = false
            else
                ok = passed == true
            end
        end

        if ok then
            local weight = template.weight

            if type(weight) == 'function' then
                local success, value = pcall(weight, ctx)
                weight = success and tonumber(value) or 0
            end

            weight = tonumber(weight) or 0

            if weight > 0 then
                -- Favour whatever relieves the pressure the character is under.
                if template.drive and active[template.drive] then
                    weight = weight * DRIVE_BONUS
                end

                weight = weight * Templates.fatigueMultiplier(ctx.characterId, template.id)

                if weight > 0 then
                    candidates[#candidates + 1] = { template = template, weight = weight }
                end
            end
        end
    end

    if #candidates == 0 then return nil end

    local chosen = Utils.weightedPick(candidates)

    return chosen and chosen.template or nil
end

--- True when the character is in a state where a new event makes sense.
--- Deliberately cheap: this runs for every player in the bucket, and rejects
--- most of them before any context is built.
---@param profile LifeSimProfile
---@return boolean
function Selector.gate(profile)
    local now = LifeSim.Clock.now()

    if (now - profile.sessionStart) < Config.Engine.MinSessionSeconds then
        return false
    end

    if LifeSim.Events.openCount(profile.characterId) >= Config.Engine.MaxActiveEvents then
        return false
    end

    local lastEventAt = profile.flags.lastEventAt or 0

    if (now - lastEventAt) < Config.Engine.EventCooldownSeconds then
        return false
    end

    -- Something has to actually be pressing before the engine invents anything.
    for drive, threshold in pairs(Config.Engine.DriveThresholds) do
        if (profile.drives[drive] or 0) >= threshold then return true end
    end

    -- A character under no pressure at all still gets the occasional low key
    -- event: milestones, a quiet evening. Far rarer, and only when nothing else
    -- is already open.
    if LifeSim.Events.openCount(profile.characterId) == 0
        and (now - lastEventAt) >= (Config.Engine.EventCooldownSeconds * 4)
    then
        return true
    end

    return false
end
