fx_version 'cerulean'
game 'gta5'
lua54 'yes'
use_experimental_fxv2_oal 'yes'

name 'nexdev_lifesim'
author 'NEX.dev'
description 'NEX.dev LifeSim - persistent life simulation engine for FiveM'
version '1.0.0'

shared_scripts {
    '@ox_lib/init.lua',
    'shared/constants.lua',
    'shared/config.lua',
    'shared/utils.lua',
    'shared/nui_actions.lua',
    -- Shared so the server verifies arrivals against the same coordinates the
    -- client registers detection points from.
    'data/locations.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',

    'framework/interface.lua',
    'framework/qbcore.lua',
    'framework/qbox.lua',
    'framework/esx.lua',
    'framework/standalone.lua',
    'framework/detect.lua',

    'server/db/migrations.lua',
    'server/db/queue.lua',
    'server/security/ratelimit.lua',
    'server/security/validate.lua',

    'server/core/clock.lua',
    'server/core/profile.lua',
    'server/core/relationships.lua',
    'server/core/feed.lua',
    'server/core/notifications.lua',
    'server/core/templates.lua',

    -- Content registers into the template registry, so it loads after it and
    -- before anything that selects from it.
    'data/archetypes.lua',
    'data/routines.lua',
    'data/events/*.lua',

    'server/core/consequences.lua',
    'server/core/schedule.lua',
    'server/core/events.lua',
    'server/core/objectives.lua',
    'server/core/context.lua',
    'server/core/offers.lua',
    'server/core/selector.lua',
    'server/core/engine.lua',
    'server/core/session.lua',

    'server/net/push.lua',
    'server/net/callbacks.lua',
    'server/main.lua',
}

client_scripts {
    'client/nui/bridge.lua',
    'client/ui.lua',
    'client/nui/handlers.lua',
    'client/sensors/zones.lua',
    'client/main.lua',
}

ui_page 'web/build/index.html'

files {
    'web/build/index.html',
    'web/build/assets/*.js',
    'web/build/assets/*.css',
    'web/build/assets/*.woff2',
    'web/build/assets/*.jpg',
    'web/build/assets/*.png',
    'web/build/assets/*.svg',
    'locales/*.json',
}

dependencies {
    'ox_lib',
    'oxmysql',
}
