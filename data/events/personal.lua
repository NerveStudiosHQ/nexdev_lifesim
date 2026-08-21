--- NEX.dev LifeSim - personal events.
--- Things that come from the character's own circumstances rather than from
--- another person.

local Templates = LifeSim.Templates
local Drive = LifeSim.Drive
local Category = LifeSim.EventCategory
local FeedKind = LifeSim.FeedKind

Templates.register({
    id = 'personal_overdue_errand',
    category = Category.PERSONAL,
    drive = Drive.OBLIGATION_DEBT,

    anchor = 'legion_bank',
    expiresIn = 10 * 3600,

    title = 'Something you keep putting off',

    body = 'Paperwork at the bank that has been sitting for days. It is not going to sort itself.',

    conditions = function(ctx)
        return ctx.drive(Drive.OBLIGATION_DEBT) > 20
            and ctx.categoryFree(Category.PERSONAL)
    end,

    weight = function(ctx)
        return 0.6 + (ctx.drive(Drive.OBLIGATION_DEBT) / 40)
    end,

    choices = {
        {
            id = 'handle_it',
            label = 'Deal with it',
            objective = { type = 'goto', anchor = 'legion_bank', withinSeconds = 8 * 3600 },

            onComplete = {
                drives = { [Drive.OBLIGATION_DEBT] = -60 },
                feed = {
                    kind = FeedKind.MILESTONE,
                    title = 'Finally cleared the paperwork',
                    body = 'Legion Square Bank',
                },
            },

            onFail = {
                drives = { [Drive.OBLIGATION_DEBT] = 15 },
                feed = { kind = FeedKind.SCHEDULE, title = 'Put it off again' },
            },
        },
        {
            id = 'later',
            label = 'Another day',
            status = LifeSim.EventStatus.DECLINED,

            effects = {
                drives = { [Drive.OBLIGATION_DEBT] = 8 },
                feed = { kind = FeedKind.SCHEDULE, title = 'Decided it could wait' },
            },
        },
    },
})

Templates.register({
    id = 'personal_quiet_evening',
    category = Category.PERSONAL,

    anchor = 'del_perro_pier',
    expiresIn = 4 * 3600,

    title = 'A quiet hour',

    body = 'Nothing is on fire for once. The pier is a decent place to do nothing for a while.',

    conditions = function(ctx)
        return ctx.hourBucket == 'evening'
            and ctx.events.openCount == 0
            and ctx.drive(Drive.OBLIGATION_DEBT) < 20
    end,

    weight = 0.5,

    choices = {
        {
            id = 'take_it',
            label = 'Take the evening',
            objective = { type = 'goto', anchor = 'del_perro_pier', withinSeconds = 3 * 3600 },

            onComplete = {
                drives = { [Drive.SOCIAL_PRESSURE] = -15, [Drive.WORK_PRESSURE] = -10 },
                feed = {
                    kind = FeedKind.PERSONAL,
                    title = 'Took an evening off',
                    body = 'Del Perro Pier',
                },
            },
        },
        {
            id = 'skip',
            label = 'Keep moving',
            status = LifeSim.EventStatus.DECLINED,
        },
    },
})

Templates.register({
    id = 'personal_first_week',
    category = Category.PERSONAL,

    expiresIn = 48 * 3600,

    title = 'A week in',

    body = 'A week of this life is behind you. Worth noticing.',

    -- Fires once, and only once, and only for someone who has actually stayed.
    conditions = function(ctx)
        return ctx.daysLived >= 7 and not ctx.flags.milestone_first_week
    end,

    weight = 3.0,

    choices = {
        {
            id = 'acknowledge',
            label = 'Noted',
            status = LifeSim.EventStatus.COMPLETED,

            effects = {
                flags = { milestone_first_week = true },
                feed = {
                    kind = FeedKind.MILESTONE,
                    title = 'One week in this city',
                },
            },
        },
    },
})
