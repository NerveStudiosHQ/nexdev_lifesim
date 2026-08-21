--- NEX.dev LifeSim - server boot.
--- Orchestrates startup order: config validation, schema migration, framework
--- detection. Nothing else in the resource may assume the database is ready
--- before LifeSim.Ready is true.

--- True once migrations have run and a framework adapter is bound.
LifeSim.Ready = false

--- Validates owner facing config and repairs what can be repaired.
--- A bad colour must not take the whole interface down.
local function validateConfig()
    local problems = 0

    for key, value in pairs(Config.Theme) do
        if not LifeSim.Utils.isHexColor(value) then
            lib.print.warn(('Config.Theme.%s is not a #RRGGBB colour (got %s), using #FFFFFF')
                :format(key, tostring(value)))

            Config.Theme[key] = '#FFFFFF'
            problems = problems + 1
        end
    end

    if Config.Engine.Buckets < 1 then
        Config.Engine.Buckets = 1
        problems = problems + 1
    end

    if Config.Engine.TickSeconds < 5 then
        lib.print.warn('Config.Engine.TickSeconds below 5 is wasteful; clamped to 5')
        Config.Engine.TickSeconds = 5
        problems = problems + 1
    end

    if Config.Clock.Source ~= 'real' then
        lib.print.warn(('Config.Clock.Source "%s" is not implemented in v%s, using "real"')
            :format(tostring(Config.Clock.Source), LifeSim.VERSION))

        Config.Clock.Source = 'real'
        problems = problems + 1
    end

    return problems
end

local function banner(framework, migrated)
    lib.print.info(('NEX.dev LifeSim v%s ready | framework: %s | migrations: %d | templates: %d')
        :format(LifeSim.VERSION, framework, migrated, LifeSim.Templates.count()))

    if not Config.Economy.PayoutsEnabled then
        lib.print.info('economy payouts are disabled (Config.Economy.PayoutsEnabled = false)')
    end

    if LifeSim.Templates.count() == 0 then
        lib.print.warn('no event templates registered; the Life Engine has nothing to offer')
    end
end

MySQL.ready(function()
    validateConfig()

    local migrated = LifeSim.Migrations.run()
    local framework = LifeSim.DetectFramework()

    LifeSim.Queue.start()
    LifeSim.Engine.start()
    LifeSim.Ready = true

    banner(framework.name, migrated)
end)

--- Forces one Life Engine evaluation for the calling player. Owner tooling for
--- tuning content, gated behind an ace permission.
lib.addCommand('lifesim_force', {
    help = 'Force a LifeSim event evaluation for yourself',
    restricted = 'group.admin',
}, function(source)
    local characterId = LifeSim.Lifecycle.getCharacterId(source)

    if not characterId then
        lib.print.info('no LifeSim character loaded for that source')
        return
    end

    lib.print.info(('lifesim_force: %s'):format(LifeSim.Engine.forceEvent(characterId)))
end)

--- Prints the current context, which is the only practical way to tune why an
--- event did or did not fire.
lib.addCommand('lifesim_context', {
    help = 'Print your current LifeSim context',
    restricted = 'group.admin',
}, function(source)
    local characterId = LifeSim.Lifecycle.getCharacterId(source)
    if not characterId then return end

    local ctx = LifeSim.Context.build(characterId)
    if not ctx then return end

    lib.print.info(('context %s | job=%s | bucket drives=%s | open=%d | missed=%d'):format(
        characterId,
        ctx.job.name,
        json.encode(ctx.drives),
        ctx.events.openCount,
        ctx.schedule.missedRecently
    ))
end)

--- Framework unload events are not always reliable on hard disconnects, so the
--- native drop is the backstop. LifeSim.Lifecycle deduplicates.
AddEventHandler('playerDropped', function()
    LifeSim.Lifecycle.playerDropped(source)
end)

if Config.Debug then
    LifeSim.Lifecycle.on('playerLoaded', function(src, characterId)
        lib.print.debug(('player loaded: source=%d character=%s'):format(src, characterId))
    end)

    LifeSim.Lifecycle.on('playerDropped', function(src, characterId)
        lib.print.debug(('player dropped: source=%d character=%s'):format(src, characterId))
    end)

    LifeSim.Lifecycle.on('jobChanged', function(src, characterId, job)
        lib.print.debug(('job changed: character=%s job=%s grade=%d')
            :format(characterId, job.name, job.grade))
    end)
end
