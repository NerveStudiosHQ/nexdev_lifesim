/**
 * Browser development only — a design fixture, not gameplay.
 *
 * This module is reached solely when the page is opened in a normal browser
 * (`isBrowser` in lib/nui.ts), which never happens inside FiveM: there, every
 * call goes over the real NUI bridge to Lua. Vite tree-shakes it out of any
 * build that is loaded by the game.
 *
 * It exists so the interface can be laid out and polished without launching the
 * game, which means it has to contain representative content. None of it is a
 * stand-in for server logic: resolving an event here just edits this file's
 * local copy of the state.
 */

import { NuiIn, NuiOut } from '../types/actions';
import type {
  FeedEntry,
  LifeEvent,
  LifeState,
  NotificationEntry,
  Offer,
  RelationshipEntry,
  ScheduleOccurrence,
} from '../types/state';

const now = Math.floor(Date.now() / 1000);

/** Match the previewer's wall clock so times read the way they expect. */
const offsetHours = -new Date().getTimezoneOffset() / 60;

const DAY = 86400;
const HOUR = 3600;
const MINUTE = 60;

/** Start of today in world time, expressed as a UTC timestamp. */
const todayStart =
  Math.floor((now + offsetHours * HOUR) / DAY) * DAY - offsetHours * HOUR;

/** A world-clock time on a given day, as a UTC timestamp. */
const at = (dayOffset: number, hours: number, minutes = 0): number =>
  todayStart + dayOffset * DAY + hours * HOUR + minutes * MINUTE;

const schedule: ScheduleOccurrence[] = [
  {
    id: 1,
    category: 'WORK',
    title: 'Shift at Downtown Auto',
    location: 'Downtown Auto',
    startsAt: at(-1, 9),
    endsAt: at(-1, 17),
    status: 'MISSED',
  },
  {
    id: 2,
    category: 'WORK',
    title: 'Shift at Downtown Auto',
    location: 'Downtown Auto',
    startsAt: at(0, 9),
    endsAt: at(0, 17),
    status: 'ATTENDED',
  },
  {
    id: 3,
    category: 'PERSONAL',
    title: 'Parts pickup',
    location: "Benny's Garage",
    startsAt: at(0, 13, 30),
    endsAt: at(0, 14, 30),
    status: 'LATE',
  },
  {
    id: 4,
    category: 'SOCIAL',
    title: 'Evening at Mirror Park',
    location: 'Mirror Park',
    startsAt: at(0, 18),
    endsAt: at(0, 20, 30),
    status: 'SCHEDULED',
  },
  {
    id: 5,
    category: 'SOCIAL',
    title: 'Catch up with James',
    location: 'Del Perro Pier',
    startsAt: at(1, 19),
    endsAt: at(1, 21),
    status: 'SCHEDULED',
  },
];

const events: LifeEvent[] = [
  {
    id: 101,
    templateId: 'work_emergency_repair',
    category: 'WORK',
    title: 'Emergency repair',
    body: 'Marcus Reed has a car that has to be back on the road tonight, and he asked for you by name.',
    status: 'OFFERED',
    createdAt: now - 40 * MINUTE,
    expiresAt: now + 5 * HOUR,
    location: 'Downtown Auto',
    anchorId: 'downtown_auto',
    choices: [
      {
        id: 'accept',
        label: 'Take the job',
        hint: 'Within two hours',
        available: true,
      },
      { id: 'decline', label: 'Turn it down', hint: null, available: true },
    ],
  },
  {
    id: 102,
    templateId: 'social_friend_needs_hand',
    category: 'SOCIAL',
    title: 'A favour',
    body: 'James Ortiz is stuck at the pier and would rather ask you than a stranger.',
    status: 'OFFERED',
    createdAt: now - 12 * MINUTE,
    expiresAt: now + 2 * HOUR + 20 * MINUTE,
    location: 'Del Perro Pier',
    anchorId: 'del_perro_pier',
    choices: [
      { id: 'help', label: 'Go and help', hint: null, available: true },
      {
        id: 'busy',
        label: 'Tell them you are busy',
        hint: null,
        available: true,
      },
    ],
  },
];

const feed: FeedEntry[] = [
  {
    id: 520,
    kind: 'WORK',
    title: 'Completed the emergency repair',
    body: 'Downtown Auto',
    occurredAt: at(0, 14, 12),
  },
  {
    id: 519,
    kind: 'MONEY',
    title: 'Received payment',
    body: '$2,400',
    occurredAt: at(0, 14, 9),
  },
  {
    id: 518,
    kind: 'PERSONAL',
    title: 'Arrived late: Parts pickup',
    body: "Benny's Garage",
    occurredAt: at(0, 13, 52),
  },
  {
    id: 517,
    kind: 'WORK',
    title: 'Showed up: Shift at Downtown Auto',
    body: 'Downtown Auto',
    occurredAt: at(0, 9, 4),
  },
  {
    id: 516,
    kind: 'SOCIAL',
    title: 'Helped a friend out',
    body: 'Del Perro Pier',
    occurredAt: at(-1, 20, 41),
  },
  {
    id: 515,
    kind: 'SCHEDULE',
    title: 'Missed: Shift at Downtown Auto',
    body: 'Downtown Auto',
    occurredAt: at(-1, 17, 0),
  },
  {
    id: 514,
    kind: 'SOCIAL',
    title: 'Turned down an invitation',
    body: null,
    occurredAt: at(-1, 11, 26),
  },
  {
    id: 513,
    kind: 'MILESTONE',
    title: 'Picked up work through a referral',
    body: 'Word gets around.',
    occurredAt: at(-2, 16, 12),
  },
  {
    id: 512,
    kind: 'WORK',
    title: 'Covered a shift at short notice',
    body: 'Legion Square',
    occurredAt: at(-3, 10, 5),
  },
  {
    id: 511,
    kind: 'SOCIAL',
    title: 'Spent the evening at Mirror Park',
    body: null,
    occurredAt: at(-4, 21, 18),
  },
  {
    id: 510,
    kind: 'MILESTONE',
    title: 'One week in this city',
    body: null,
    occurredAt: at(-6, 8, 30),
  },
];

/** Older entries handed out one page at a time by the load-more handler. */
const archive: FeedEntry[] = Array.from({ length: 9 }, (_, index) => ({
  id: 509 - index,
  kind: index % 3 === 0 ? 'WORK' : index % 3 === 1 ? 'SOCIAL' : 'SCHEDULE',
  title: [
    'Finished a job at the shop',
    'Met James at the bowling alley',
    'Missed an appointment',
  ][index % 3] as string,
  body: null,
  occurredAt: at(-7 - index, 12 + (index % 6), (index * 7) % 60),
}));

const notifications: NotificationEntry[] = [
  {
    id: 90,
    kind: 'WORK',
    title: 'Emergency repair',
    body: 'Marcus Reed needs an answer tonight.',
    createdAt: now - 40 * MINUTE,
    read: false,
    eventId: 101,
  },
  {
    id: 89,
    kind: 'SOCIAL',
    title: 'A favour',
    body: 'James Ortiz is stuck at the pier.',
    createdAt: now - 12 * MINUTE,
    read: false,
    eventId: 102,
  },
  {
    id: 88,
    kind: 'MONEY',
    title: 'Payment cleared',
    body: 'Repair finished.',
    createdAt: at(0, 14, 9),
    read: true,
    eventId: null,
  },
  {
    id: 87,
    kind: 'SCHEDULE',
    title: 'You missed Shift at Downtown Auto',
    body: 'They noticed.',
    createdAt: at(-1, 17),
    read: true,
    eventId: null,
  },
  {
    id: 86,
    kind: 'SOCIAL',
    title: 'Dana Whitlock left you a message',
    body: null,
    createdAt: at(-2, 19, 40),
    read: true,
    eventId: null,
  },
];

const relationships: RelationshipEntry[] = [
  {
    id: 10,
    targetType: 'npc',
    targetId: 'shop_owner',
    name: 'Marcus Reed',
    level: 'Close',
    trust: 68,
    familiarity: 74,
    affinity: 63,
    tension: 4,
    lastInteractionAt: at(0, 14, 12),
  },
  {
    id: 11,
    targetType: 'npc',
    targetId: 'old_friend',
    name: 'James Ortiz',
    level: 'Friend',
    trust: 41,
    familiarity: 58,
    affinity: 47,
    tension: 12,
    lastInteractionAt: at(-1, 20, 41),
  },
  {
    id: 12,
    targetType: 'npc',
    targetId: 'neighbour',
    name: 'Dana Whitlock',
    level: 'Acquaintance',
    trust: 18,
    familiarity: 31,
    affinity: 22,
    tension: 6,
    lastInteractionAt: at(-2, 19, 40),
  },
  {
    id: 13,
    targetType: 'npc',
    targetId: 'dispatcher',
    name: 'Ruth Alvarez',
    level: 'Estranged',
    trust: 9,
    familiarity: 44,
    affinity: 11,
    tension: 67,
    lastInteractionAt: at(-5, 9, 15),
  },
];

const offers: Offer[] = [
  {
    id: 'starter_courier_run',
    category: 'WORK',
    title: 'Courier run',
    body: 'An envelope needs to reach the bank on Legion Square before the end of the day. Nothing complicated attached to it, and nobody is watching the clock that closely.',
    label: 'Take the run',
    hint: 'Reach the Legion Square bank within two hours',
    location: 'Legion Square',
    anchorId: 'legion_bank',
    reward: 320,
    withinSeconds: 2 * HOUR,
    available: true,
    reason: null,
  },
  {
    id: 'starter_hand_at_the_diner',
    category: 'WORK',
    title: 'Short hands at the diner',
    body: 'The diner on Vespucci is a body short for the rush and is not fussy about who covers it. Cash at the end of it, and it is honest work.',
    label: 'Cover the shift',
    hint: 'Get to the Vespucci diner within an hour',
    location: 'Vespucci Diner',
    anchorId: 'vespucci_diner',
    reward: 180,
    withinSeconds: HOUR,
    available: true,
    reason: null,
  },
  {
    id: 'starter_errand_run',
    category: 'PERSONAL',
    title: 'The errand you keep putting off',
    body: 'There is something waiting to be collected downtown that you have walked past twice already. Ten minutes, and it stops nagging at you.',
    label: 'Go and do it',
    hint: 'Legion Square, no particular rush',
    location: 'Legion Square',
    anchorId: 'legion_square',
    reward: 0,
    withinSeconds: 3 * HOUR,
    available: true,
    reason: null,
  },
  {
    id: 'starter_clear_your_head',
    category: 'PERSONAL',
    title: 'Get some air',
    body: 'Nothing is on fire. Walk out to the pier, stand there a while, and let the day settle before the next one starts.',
    label: 'Head to the pier',
    hint: 'Del Perro Pier, whenever you get there',
    location: 'Del Perro Pier',
    anchorId: 'del_perro_pier',
    reward: 0,
    withinSeconds: 4 * HOUR,
    available: false,
    // One per category at a time, and the errand above already holds PERSONAL.
    // Carried in the fixture so the blocked state has something to render.
    reason: 'category_busy',
  },
  {
    id: 'starter_introduce_yourself',
    category: 'SOCIAL',
    title: 'Say hello to your neighbour',
    body: 'You have been living down the road from someone for a while now without ever actually speaking to them. Five minutes would fix that.',
    label: 'Go and say hello',
    hint: 'Mirror Park, within three hours',
    location: 'Mirror Park',
    anchorId: 'mirror_park',
    reward: 0,
    withinSeconds: 3 * HOUR,
    available: true,
    reason: null,
  },
];

const state: LifeState = {
  profile: {
    characterId: 'DEV00001',
    name: 'Elena Vance',
    createdAt: now - 34 * DAY,
    drives: {
      work_pressure: 52,
      social_pressure: 38,
      obligation_debt: 14,
      opportunity: 21,
    },
    reputation: { mechanic: 62 },
    job: {
      name: 'mechanic',
      label: 'Mechanic',
      grade: 2,
      gradeLabel: 'Technician',
      onDuty: true,
    },
  },
  clock: {
    unix: now,
    minuteOfDay: Math.floor((((now + offsetHours * HOUR) % DAY) + DAY) % DAY / MINUTE),
    dayOfWeek: new Date().getDay() + 1,
    offsetHours,
    twelveHour: true,
  },
  schedule,
  events,
  feed,
  notifications,
  relationships,
  offers,
};

const post = (action: string, data: unknown) =>
  window.postMessage({ action, data }, '*');

/** Reopens the preview after a close, since there is no game to press F7 in. */
function armReopen() {
  const reopen = () => {
    window.removeEventListener('keydown', reopen);
    window.removeEventListener('click', reopen);
    post(NuiOut.SET_VISIBLE, true);
  };

  window.addEventListener('keydown', reopen);
  window.addEventListener('click', reopen);
}

let archiveCursor = 0;

export async function devFetch<T>(action: string, data?: unknown): Promise<T> {
  const payload = (data ?? {}) as Record<string, unknown>;

  switch (action) {
    case NuiIn.READY: {
      // `?motion=0` renders every animation at its final frame. Useful for
      // screenshots and for judging layout without waiting on entrances;
      // mirrors what Config.Style.MotionScale = 0 does in game.
      const motionParam = new URLSearchParams(window.location.search).get('motion');
      const motionScale = motionParam === null ? 1 : Number(motionParam) || 0;

      post(NuiOut.INIT, {
        theme: {
          colors: {},
          style: {
            radius: 'soft',
            density: 'comfortable',
            shadowIntensity: 1,
            motionScale,
          },
        },
        locale: 'en',
        version: 'dev',
        debug: true,
      });

      post(NuiOut.STATE_FULL, state);
      post(NuiOut.SET_VISIBLE, true);
      break;
    }

    case NuiIn.CLOSE: {
      post(NuiOut.SET_VISIBLE, false);
      armReopen();
      break;
    }

    case NuiIn.EVENT_RESOLVE: {
      const eventId = payload.eventId as number;
      const index = state.events.findIndex((event) => event.id === eventId);

      if (index === -1) return { ok: false, reason: 'unknown_event' } as T;

      const [resolved] = state.events.splice(index, 1);

      const entry: FeedEntry = {
        id: 900 + eventId,
        kind: resolved!.category,
        title: `Decided: ${resolved!.title}`,
        body: resolved!.location,
        occurredAt: Math.floor(Date.now() / 1000),
      };

      state.feed.unshift(entry);

      post(NuiOut.EVENTS_UPDATE, state.events);
      post(NuiOut.FEED_PREPEND, [entry]);

      return { ok: true } as T;
    }

    case NuiIn.OFFER_TAKE: {
      const offerId = payload.offerId as string;
      const offer = state.offers.find((entry) => entry.id === offerId);

      if (!offer) return { ok: false, reason: 'unknown_offer' } as T;
      if (!offer.available) return { ok: false, reason: offer.reason } as T;

      // In game the server creates a real event and resolves its first choice.
      // Here that is faked just far enough to see the board react: the offer
      // goes unavailable, everything in its category follows, and the accepted
      // job turns up in the feed.
      const entry: FeedEntry = {
        id: 800 + state.feed.length,
        kind: offer.category,
        title: `Took on: ${offer.title}`,
        body: offer.location,
        occurredAt: Math.floor(Date.now() / 1000),
      };

      state.feed.unshift(entry);

      state.offers = state.offers.map((other) =>
        other.category === offer.category
          ? { ...other, available: false, reason: 'category_busy' }
          : other,
      );

      post(NuiOut.OFFERS_UPDATE, state.offers);
      post(NuiOut.FEED_PREPEND, [entry]);

      return { ok: true } as T;
    }

    case NuiIn.FEED_LOAD_MORE: {
      const page = archive.slice(archiveCursor, archiveCursor + 6);
      archiveCursor += page.length;

      return { entries: page } as T;
    }

    default:
      break;
  }

  return { ok: true } as T;
}
