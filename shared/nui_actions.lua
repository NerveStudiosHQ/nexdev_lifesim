--- NEX.dev LifeSim - the single source of truth for NUI action names.
--- web/src/types/actions.ts is generated from this file. Never edit both by hand.

LifeSim = LifeSim or {}

--- Lua -> React (SendNUIMessage).
LifeSim.NuiOut = {
    INIT             = 'lifesim:init',
    SET_VISIBLE      = 'lifesim:setVisible',
    STATE_FULL       = 'lifesim:state:full',
    PROFILE_UPDATE   = 'lifesim:profile:update',
    CLOCK_UPDATE     = 'lifesim:clock:update',
    SCHEDULE_UPDATE  = 'lifesim:schedule:update',
    EVENTS_UPDATE    = 'lifesim:events:update',
    FEED_PREPEND     = 'lifesim:feed:prepend',
    FEED_PAGE        = 'lifesim:feed:page',
    RELATIONS_UPDATE = 'lifesim:relationships:update',
    NOTIFY           = 'lifesim:notification',
    ERROR            = 'lifesim:error',
}

--- React -> Lua (RegisterNUICallback).
LifeSim.NuiIn = {
    CLOSE           = 'lifesim:close',
    READY           = 'lifesim:ready',
    EVENT_OPEN      = 'lifesim:event:open',
    EVENT_RESOLVE   = 'lifesim:event:resolve',
    FEED_LOAD_MORE  = 'lifesim:feed:loadMore',
    NOTIFY_READ     = 'lifesim:notification:read',
    NOTIFY_READ_ALL = 'lifesim:notification:readAll',
    SET_WAYPOINT    = 'lifesim:setWaypoint',
}
