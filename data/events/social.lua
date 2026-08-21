--- NEX.dev LifeSim - social events.
--- These exist because of people, so almost all of them are gated on an actual
--- relationship rather than on random chance.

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
    id = 'social_friend_needs_hand',
    category = Category.SOCIAL,
    drive = Drive.SOCIAL_PRESSURE,

    actors = { friend = { archetype = 'old_friend' } },
    anchor = 'del_perro_pier',
    expiresIn = 5 * 3600,

    title = 'A favour',

    body = function(_, actors)
        return ('%s is stuck at the pier and would rather ask you than a stranger.')
            :format(actorName(actors, 'friend'))
    end,

    conditions = function(ctx)
        return ctx.categoryFree(Category.SOCIAL)
            and ctx.drive(Drive.SOCIAL_PRESSURE) > 30
    end,

    weight = function(ctx)
        local contact = ctx.relationship('old_friend')
        local base = 1.0 + (ctx.drive(Drive.SOCIAL_PRESSURE) / 70)

        if contact then
            base = base + (contact.affinity / 80) - (contact.tension / 60)
        end

        return math.max(0, base)
    end,

    choices = {
        {
            id = 'help',
            label = 'Go and help',
            objective = { type = 'goto', anchor = 'del_perro_pier', withinSeconds = 2 * 3600 },

            onComplete = {
                drives = { [Drive.SOCIAL_PRESSURE] = -55 },
                relationship = { actor = 'friend', trust = 7, familiarity = 4, affinity = 6, tension = -4, kind = 'showed_up_for_them' },
                feed = {
                    kind = FeedKind.SOCIAL,
                    title = 'Helped a friend out',
                    body = 'Del Perro Pier',
                },
            },

            onFail = {
                relationship = { actor = 'friend', trust = -7, affinity = -6, tension = 9, kind = 'let_them_down' },
                feed = {
                    kind = FeedKind.SOCIAL,
                    title = 'Said you would come, and did not',
                },
            },
        },
        {
            id = 'busy',
            label = 'Tell them you are busy',
            status = LifeSim.EventStatus.DECLINED,

            effects = {
                relationship = { actor = 'friend', affinity = -2, familiarity = 1, kind = 'declined' },
                feed = { kind = FeedKind.SOCIAL, title = 'Told a friend you were busy' },
            },
        },
    },
})

Templates.register({
    id = 'social_neighbour_invite',
    category = Category.SOCIAL,
    drive = Drive.SOCIAL_PRESSURE,

    actors = { neighbour = { archetype = 'neighbour' } },
    anchor = 'mirror_park',
    expiresIn = 8 * 3600,

    title = 'An invitation',

    body = function(_, actors)
        return ('%s is having people over at Mirror Park this evening and left you a message.')
            :format(actorName(actors, 'neighbour'))
    end,

    conditions = function(ctx)
        return (ctx.hourBucket == 'day' or ctx.hourBucket == 'evening')
            and ctx.categoryFree(Category.SOCIAL)
    end,

    weight = function(ctx)
        return 0.7 + (ctx.drive(Drive.SOCIAL_PRESSURE) / 90)
    end,

    choices = {
        {
            id = 'accept',
            label = 'Say you will come',
            objective = { type = 'goto', anchor = 'mirror_park', withinSeconds = 6 * 3600 },

            effects = {
                schedule = {
                    title = 'Evening at Mirror Park',
                    category = 'SOCIAL',
                    anchor = 'mirror_park',
                    inSeconds = 3600,
                    durationMin = 150,
                    actorRole = 'neighbour',
                },
                feed = { kind = FeedKind.SOCIAL, title = 'Accepted an invitation' },
            },

            onComplete = {
                drives = { [Drive.SOCIAL_PRESSURE] = -60 },
                relationship = { actor = 'neighbour', trust = 4, familiarity = 6, affinity = 5, kind = 'spent_time' },
                feed = { kind = FeedKind.SOCIAL, title = 'Spent the evening at Mirror Park' },
            },

            onFail = {
                relationship = { actor = 'neighbour', trust = -4, affinity = -4, tension = 6, kind = 'no_show' },
                feed = { kind = FeedKind.SOCIAL, title = 'Said you would come, and stayed home' },
            },
        },
        {
            id = 'decline',
            label = 'Make an excuse',
            status = LifeSim.EventStatus.DECLINED,

            effects = {
                relationship = { actor = 'neighbour', familiarity = 1, affinity = -1, kind = 'declined' },
                feed = { kind = FeedKind.SOCIAL, title = 'Turned down an invitation' },
            },
        },
    },
})

Templates.register({
    id = 'social_mend_fences',
    category = Category.SOCIAL,

    actors = { friend = { archetype = 'old_friend' } },
    anchor = 'vespucci_diner',
    expiresIn = 24 * 3600,

    title = 'Unfinished business',

    body = function(_, actors)
        return ('Things have been cold with %s for a while. They are at the diner most mornings.')
            :format(actorName(actors, 'friend'))
    end,

    -- Only exists once a relationship has genuinely gone wrong.
    conditions = function(ctx)
        local contact = ctx.relationship('old_friend')

        return contact ~= nil
            and contact.tension >= 40
            and contact.familiarity >= 20
            and ctx.categoryFree(Category.SOCIAL)
    end,

    weight = function(ctx)
        local contact = ctx.relationship('old_friend')

        return contact and (0.5 + (contact.tension / 60)) or 0
    end,

    choices = {
        {
            id = 'talk',
            label = 'Go and sort it out',
            objective = { type = 'goto', anchor = 'vespucci_diner', withinSeconds = 12 * 3600 },

            onComplete = {
                relationship = { actor = 'friend', trust = 8, affinity = 8, tension = -35, kind = 'made_peace' },
                feed = {
                    kind = FeedKind.MILESTONE,
                    title = 'Patched things up',
                    body = 'Vespucci Diner',
                },
            },

            onFail = {
                relationship = { actor = 'friend', tension = 10, affinity = -3, kind = 'avoided_it' },
                feed = { kind = FeedKind.SOCIAL, title = 'Left things unsaid' },
            },
        },
        {
            id = 'leave_it',
            label = 'Leave it alone',
            status = LifeSim.EventStatus.DECLINED,

            effects = {
                relationship = { actor = 'friend', tension = 3, kind = 'walked_away' },
                feed = { kind = FeedKind.SOCIAL, title = 'Decided some things are not worth fixing' },
            },
        },
    },
})
