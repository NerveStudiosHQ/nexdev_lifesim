/**
 * Generated from shared/nui_actions.lua by `npm run gen:actions`.
 * Do not edit by hand.
 */

/** Lua -> React. */
export const NuiOut = {
  INIT: 'lifesim:init',
  SET_VISIBLE: 'lifesim:setVisible',
  STATE_FULL: 'lifesim:state:full',
  PROFILE_UPDATE: 'lifesim:profile:update',
  CLOCK_UPDATE: 'lifesim:clock:update',
  SCHEDULE_UPDATE: 'lifesim:schedule:update',
  EVENTS_UPDATE: 'lifesim:events:update',
  FEED_PREPEND: 'lifesim:feed:prepend',
  FEED_PAGE: 'lifesim:feed:page',
  RELATIONS_UPDATE: 'lifesim:relationships:update',
  OFFERS_UPDATE: 'lifesim:offers:update',
  NOTIFY: 'lifesim:notification',
  ERROR: 'lifesim:error',
} as const;

/** React -> Lua. */
export const NuiIn = {
  CLOSE: 'lifesim:close',
  READY: 'lifesim:ready',
  EVENT_OPEN: 'lifesim:event:open',
  EVENT_RESOLVE: 'lifesim:event:resolve',
  FEED_LOAD_MORE: 'lifesim:feed:loadMore',
  NOTIFY_READ: 'lifesim:notification:read',
  NOTIFY_READ_ALL: 'lifesim:notification:readAll',
  OFFER_TAKE: 'lifesim:offer:take',
  SET_WAYPOINT: 'lifesim:setWaypoint',
} as const;

export type NuiOutAction = (typeof NuiOut)[keyof typeof NuiOut];
export type NuiInAction = (typeof NuiIn)[keyof typeof NuiIn];
