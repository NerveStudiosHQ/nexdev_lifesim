--- NEX.dev LifeSim - work events.
---
--- Content, not engine. Conditions decide whether an event makes sense for this
--- character right now; weight decides how strongly it competes with everything
--- else that also makes sense.

local Templates = LifeSim.Templates
local Drive = LifeSim.Drive
local Category = LifeSim.EventCategory
local FeedKind = LifeSim.FeedKind

---@param actors table<string, string>
---@param role string
---@return string
local function actorName(actors, role)
    local archetype = LifeSim.GetArchetype(actors[role])

    return archetype and archetype.name or 'Someone'
end

Templates.register({
    id = 'work_emergency_repair',
    category = Category.WORK,
    drive = Drive.WORK_PRESSURE,

    actors = { owner = { archetype = 'shop_owner' } },
    anchor = 'downtown_auto',
    expiresIn = 6 * 3600,

    title = 'Emergency repair',

    body = function(ctx, actors)
        local contact = ctx.relationship(actors.owner)

        if contact and contact.trust > 40 then
            return ('%s has a car that has to be back on the road tonight, and he asked for you by name.')
                :format(actorName(actors, 'owner'))
        end

        return ('%s needs an emergency repair covered at the shop. Short notice, decent money.')
            :format(actorName(actors, 'owner'))
    end,

    conditions = function(ctx)
        return ctx.job.name == 'mechanic' and ctx.categoryFree(Category.WORK)
    end,

    weight = function(ctx)
        local weight = 1.0 + (ctx.drive(Drive.WORK_PRESSURE) / 50)
        local contact = ctx.relationship('shop_owner')

        if contact then
            weight = weight + (contact.trust / 60) - (contact.tension / 80)
        end

        return math.max(0, weight)
    end,

    choices = {
        {
            id = 'accept',
            label = 'Take the job',
            hint = 'Head to Downtown Auto within two hours',
            objective = { type = 'goto', anchor = 'downtown_auto', withinSeconds = 2 * 3600 },

            effects = {
                feed = {
                    kind = FeedKind.WORK,
                    title = 'Agreed to an emergency repair',
                    body = 'Downtown Auto',
                },
            },

            onComplete = {
                money = { amount = 2400, reason = 'Emergency repair' },
                drives = { [Drive.WORK_PRESSURE] = -60 },
                relationship = { actor = 'owner', trust = 6, familiarity = 3, affinity = 4, tension = -3, kind = 'came_through' },
                feed = {
                    kind = FeedKind.WORK,
                    title = 'Completed the emergency repair',
                    body = 'Downtown Auto',
                },
                notify = { kind = FeedKind.WORK, title = 'Repair finished', body = 'Payment cleared.' },
            },

            onFail = {
                relationship = { actor = 'owner', trust = -8, affinity = -4, tension = 8, kind = 'left_hanging' },
                feed = {
                    kind = FeedKind.WORK,
                    title = 'Never showed for the repair',
                    body = 'The car sat there all night.',
                },
            },
        },
        {
            id = 'decline',
            label = 'Turn it down',
            status = LifeSim.EventStatus.DECLINED,

            effects = {
                relationship = { actor = 'owner', trust = -1, familiarity = 1, tension = 1, kind = 'declined' },
                feed = {
                    kind = FeedKind.WORK,
                    title = 'Turned down an emergency repair',
                },
            },
        },
    },
})

Templates.register({
    id = 'work_shift_pickup',
    category = Category.WORK,
    drive = Drive.WORK_PRESSURE,

    actors = { boss = { archetype = 'dispatcher' } },
    anchor = 'legion_square',
    expiresIn = 4 * 3600,

    title = 'Someone called out',

    body = function(_, actors)
        return ('%s is short a body and is asking around. Whoever picks it up gets the hours.')
            :format(actorName(actors, 'boss'))
    end,

    conditions = function(ctx)
        return ctx.job.name ~= 'unemployed'
            and ctx.drive(Drive.WORK_PRESSURE) > 40
            and ctx.categoryFree(Category.WORK)
    end,

    weight = function(ctx)
        return 0.8 + (ctx.drive(Drive.WORK_PRESSURE) / 80)
    end,

    choices = {
        {
            id = 'accept',
            label = 'Pick up the shift',
            hint = 'Report to Legion Square',
            objective = { type = 'goto', anchor = 'legion_square', withinSeconds = 3 * 3600 },

            effects = {
                schedule = {
                    title = 'Covering a shift',
                    category = 'WORK',
                    anchor = 'legion_square',
                    inSeconds = 1800,
                    durationMin = 180,
                    actorRole = 'boss',
                },
            },

            onComplete = {
                money = { amount = 1500, reason = 'Covered a shift' },
                drives = { [Drive.WORK_PRESSURE] = -45 },
                relationship = { actor = 'boss', trust = 5, familiarity = 3, affinity = 2, kind = 'reliable' },
                feed = { kind = FeedKind.WORK, title = 'Covered a shift at short notice' },
            },

            onFail = {
                relationship = { actor = 'boss', trust = -6, tension = 5, kind = 'no_show' },
                feed = { kind = FeedKind.WORK, title = 'Said yes to a shift and never turned up' },
            },
        },
        {
            id = 'ignore',
            label = 'Not today',
            status = LifeSim.EventStatus.DECLINED,

            effects = {
                feed = { kind = FeedKind.WORK, title = 'Let a shift go to someone else' },
            },
        },
    },
})

Templates.register({
    id = 'work_reputation_referral',
    category = Category.WORK,
    drive = Drive.OPPORTUNITY,

    actors = { owner = { archetype = 'shop_owner' } },
    anchor = 'bennys_garage',
    expiresIn = 12 * 3600,

    title = 'A referral',

    body = function(_, actors)
        return ('%s passed your name to someone at Benny\'s. They want to talk before they commit.')
            :format(actorName(actors, 'owner'))
    end,

    conditions = function(ctx)
        local contact = ctx.relationship('shop_owner')

        -- Referrals are earned. This one only exists because of who you know.
        return contact ~= nil and contact.trust >= 35 and ctx.categoryFree(Category.WORK)
    end,

    weight = function(ctx)
        local contact = ctx.relationship('shop_owner')

        return contact and (0.6 + (contact.trust / 100)) or 0
    end,

    choices = {
        {
            id = 'meet',
            label = 'Go and meet them',
            objective = { type = 'goto', anchor = 'bennys_garage', withinSeconds = 6 * 3600 },

            onComplete = {
                money = { amount = 3200, reason = 'Referral work' },
                drives = { [Drive.WORK_PRESSURE] = -50, [Drive.OPPORTUNITY] = -40 },
                relationship = { actor = 'owner', trust = 4, affinity = 3, kind = 'made_him_look_good' },
                feed = {
                    kind = FeedKind.MILESTONE,
                    title = 'Picked up work through a referral',
                    body = 'Word gets around.',
                },
            },

            onFail = {
                relationship = { actor = 'owner', trust = -5, tension = 4, kind = 'embarrassed_him' },
                feed = { kind = FeedKind.WORK, title = 'Never followed up on the referral' },
            },
        },
        {
            id = 'pass',
            label = 'Pass on it',
            status = LifeSim.EventStatus.DECLINED,

            effects = {
                relationship = { actor = 'owner', trust = -2, kind = 'declined' },
                feed = { kind = FeedKind.WORK, title = 'Passed on a referral' },
            },
        },
    },
})
