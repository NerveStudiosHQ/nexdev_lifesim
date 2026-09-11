--- NEX.dev LifeSim - starter work.
---
--- Content, not engine. Everything here is marked `starter`, which means two
--- things: the engine never offers it (Selector.pick skips starter templates),
--- and it is always listed on the Available page for the player to take.
---
--- Why this file exists: the engine only speaks when pressure builds, and
--- pressure accrues at a few points an hour. A character who just spawned has
--- every drive near zero, no relationships, and - unless someone wrote content
--- for their job - nothing that will ever match. That is a correct engine and a
--- terrible first ten minutes. These fill it.
---
--- The rules they follow, so they stay a floor and not the whole game:
---   * no job gate, no drive threshold, no relationship requirement
---   * modest pay, well under Config.Economy.MaxPayoutPerHour
---   * they relieve pressure a little, so taking one is never wasted, but far
---     less than a generated event written for that exact moment
---   * the first choice is the one the Available page's "Take it" resolves;
---     anything after it is the way out

local Templates = LifeSim.Templates
local Drive = LifeSim.Drive
local Category = LifeSim.EventCategory
local FeedKind = LifeSim.FeedKind
local Status = LifeSim.EventStatus

Templates.register({
    id = 'starter_courier_run',
    starter = true,
    category = Category.WORK,
    drive = Drive.WORK_PRESSURE,

    anchor = 'legion_bank',
    expiresIn = 4 * 3600,

    title = 'Courier run',
    body = 'An envelope needs to reach the bank on Legion Square before the end of the day. '
        .. 'Nothing complicated attached to it, and nobody is watching the clock that closely.',

    choices = {
        {
            id = 'take',
            label = 'Take the run',
            hint = 'Reach the Legion Square bank within two hours',
            objective = { type = 'goto', anchor = 'legion_bank', withinSeconds = 2 * 3600 },

            effects = {
                feed = { kind = FeedKind.WORK, title = 'Picked up a courier run', body = 'Legion Square' },
            },

            onComplete = {
                money = { amount = 320, reason = 'Courier run' },
                drives = { [Drive.WORK_PRESSURE] = -12 },
                feed = { kind = FeedKind.WORK, title = 'Delivered the envelope', body = 'Legion Square' },
                notify = { kind = FeedKind.MONEY, title = 'Courier run paid', body = 'Delivered.' },
            },

            onFail = {
                drives = { [Drive.OBLIGATION_DEBT] = 6 },
                feed = { kind = FeedKind.WORK, title = 'Never delivered the envelope', body = 'It went back' },
            },
        },
        {
            id = 'pass',
            label = 'Leave it',
            status = Status.DECLINED,
        },
    },
})

Templates.register({
    id = 'starter_hand_at_the_diner',
    starter = true,
    category = Category.WORK,
    drive = Drive.WORK_PRESSURE,

    anchor = 'vespucci_diner',
    expiresIn = 4 * 3600,

    title = 'Short hands at the diner',
    body = 'The diner on Vespucci is a body short for the rush and is not fussy about who '
        .. 'covers it. Cash at the end of it, and it is honest work.',

    choices = {
        {
            id = 'take',
            label = 'Cover the shift',
            hint = 'Get to the Vespucci diner within an hour',
            objective = { type = 'goto', anchor = 'vespucci_diner', withinSeconds = 3600 },

            effects = {
                feed = { kind = FeedKind.WORK, title = 'Agreed to cover a shift', body = 'Vespucci' },
            },

            onComplete = {
                money = { amount = 180, reason = 'Diner shift' },
                drives = { [Drive.WORK_PRESSURE] = -10, [Drive.SOCIAL_PRESSURE] = -6 },
                feed = { kind = FeedKind.WORK, title = 'Worked the rush at the diner', body = 'Vespucci' },
            },

            onFail = {
                drives = { [Drive.OBLIGATION_DEBT] = 5 },
                feed = { kind = FeedKind.WORK, title = 'Left the diner short', body = 'They covered it themselves' },
            },
        },
        {
            id = 'pass',
            label = 'Not today',
            status = Status.DECLINED,
        },
    },
})

Templates.register({
    id = 'starter_errand_run',
    starter = true,
    category = Category.PERSONAL,
    drive = Drive.OBLIGATION_DEBT,

    anchor = 'legion_square',
    expiresIn = 6 * 3600,

    title = 'The errand you keep putting off',
    body = 'There is something waiting to be collected downtown that you have walked past '
        .. 'twice already. Ten minutes, and it stops nagging at you.',

    choices = {
        {
            id = 'take',
            label = 'Go and do it',
            hint = 'Legion Square, no particular rush',
            objective = { type = 'goto', anchor = 'legion_square', withinSeconds = 3 * 3600 },

            onComplete = {
                drives = { [Drive.OBLIGATION_DEBT] = -18 },
                feed = { kind = FeedKind.PERSONAL, title = 'Finally ran that errand', body = 'Downtown' },
            },

            onFail = {
                drives = { [Drive.OBLIGATION_DEBT] = 8 },
                feed = { kind = FeedKind.PERSONAL, title = 'Still have not run that errand' },
            },
        },
        {
            id = 'pass',
            label = 'It can wait',
            status = Status.DECLINED,
        },
    },
})

Templates.register({
    id = 'starter_clear_your_head',
    starter = true,
    category = Category.PERSONAL,

    anchor = 'del_perro_pier',
    expiresIn = 8 * 3600,

    title = 'Get some air',
    body = 'Nothing is on fire. Walk out to the pier, stand there a while, and let the day '
        .. 'settle before the next one starts.',

    choices = {
        {
            id = 'take',
            label = 'Head to the pier',
            hint = 'Del Perro Pier, whenever you get there',
            objective = { type = 'goto', anchor = 'del_perro_pier', withinSeconds = 4 * 3600 },

            onComplete = {
                drives = { [Drive.WORK_PRESSURE] = -8, [Drive.SOCIAL_PRESSURE] = -4 },
                feed = { kind = FeedKind.PERSONAL, title = 'Spent a while out at the pier', body = 'Del Perro' },
            },
        },
        {
            id = 'pass',
            label = 'Some other time',
            status = Status.DECLINED,
        },
    },
})

Templates.register({
    id = 'starter_introduce_yourself',
    starter = true,
    category = Category.SOCIAL,
    drive = Drive.SOCIAL_PRESSURE,

    actors = { neighbour = { archetype = 'neighbour' } },
    anchor = 'mirror_park',
    expiresIn = 8 * 3600,

    title = 'Say hello to your neighbour',
    body = 'You have been living down the road from someone for a while now without ever '
        .. 'actually speaking to them. Five minutes would fix that.',

    choices = {
        {
            id = 'take',
            label = 'Go and say hello',
            hint = 'Mirror Park, within three hours',
            objective = { type = 'goto', anchor = 'mirror_park', withinSeconds = 3 * 3600 },

            onComplete = {
                drives = { [Drive.SOCIAL_PRESSURE] = -20 },
                relationship = {
                    actor = 'neighbour',
                    trust = 4, familiarity = 8, affinity = 5,
                    kind = 'introduced',
                },
                feed = { kind = FeedKind.SOCIAL, title = 'Introduced yourself to a neighbour', body = 'Mirror Park' },
            },

            onFail = {
                feed = { kind = FeedKind.SOCIAL, title = 'Never got round to saying hello' },
            },
        },
        {
            id = 'pass',
            label = 'Another day',
            status = Status.DECLINED,
        },
    },
})
