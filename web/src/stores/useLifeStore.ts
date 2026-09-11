import { useMemo } from 'react';
import { create } from 'zustand';
import type {
  FeedEntry,
  LifeEvent,
  LifeState,
  NotificationEntry,
  Offer,
  ClockState,
  ProfileState,
  RelationshipEntry,
  ScheduleOccurrence,
} from '../types/state';

/**
 * Mirror of the authoritative server state. Nothing here is ever computed into
 * a gameplay decision; it exists to be rendered.
 */
interface LifeStore {
  loaded: boolean;
  profile: ProfileState | null;
  clock: ClockState | null;
  schedule: ScheduleOccurrence[];
  events: LifeEvent[];
  feed: FeedEntry[];
  notifications: NotificationEntry[];
  relationships: RelationshipEntry[];
  offers: Offer[];

  setFullState: (state: LifeState) => void;
  setProfile: (profile: ProfileState) => void;
  setClock: (clock: ClockState) => void;
  setSchedule: (schedule: ScheduleOccurrence[]) => void;
  setEvents: (events: LifeEvent[]) => void;
  prependFeed: (entries: FeedEntry[]) => void;
  appendFeed: (entries: FeedEntry[]) => void;
  setNotifications: (entries: NotificationEntry[]) => void;
  markNotificationRead: (id: number) => void;
  markAllNotificationsRead: () => void;
  setRelationships: (entries: RelationshipEntry[]) => void;
  setOffers: (entries: Offer[]) => void;
  /** Advances the clock locally between server pushes. */
  tickClock: () => void;
}

export const useLifeStore = create<LifeStore>((set) => ({
  loaded: false,
  profile: null,
  clock: null,
  schedule: [],
  events: [],
  feed: [],
  notifications: [],
  relationships: [],
  offers: [],

  setFullState: (state) =>
    set({
      loaded: true,
      profile: state.profile,
      clock: state.clock,
      schedule: state.schedule ?? [],
      events: state.events ?? [],
      feed: state.feed ?? [],
      notifications: state.notifications ?? [],
      relationships: state.relationships ?? [],
      offers: state.offers ?? [],
    }),

  setProfile: (profile) => set({ profile }),
  setClock: (clock) => set({ clock }),
  setSchedule: (schedule) => set({ schedule }),
  setEvents: (events) => set({ events }),

  prependFeed: (entries) =>
    set((current) => ({ feed: [...entries, ...current.feed] })),

  appendFeed: (entries) =>
    set((current) => ({ feed: [...current.feed, ...entries] })),

  setNotifications: (notifications) => set({ notifications }),

  markNotificationRead: (id) =>
    set((current) => ({
      notifications: current.notifications.map((entry) =>
        entry.id === id ? { ...entry, read: true } : entry,
      ),
    })),

  markAllNotificationsRead: () =>
    set((current) => ({
      notifications: current.notifications.map((entry) => ({ ...entry, read: true })),
    })),

  setRelationships: (relationships) => set({ relationships }),
  setOffers: (offers) => set({ offers }),

  tickClock: () =>
    set((current) => {
      if (!current.clock) return current;

      const unix = current.clock.unix + 1;
      const minuteOfDay = Math.floor(
        (((unix + current.clock.offsetHours * 3600) % 86400) + 86400) % 86400 / 60,
      );

      return { clock: { ...current.clock, unix, minuteOfDay } };
    }),
}));

/**
 * Events the player still has to act on.
 *
 * Deliberately not a plain selector. Zustand compares snapshots with `Object.is`,
 * so a selector that derives a new array on every call never compares equal and
 * drives an infinite render loop. Select the raw slice, then memoize on it.
 */
export function useOpenEvents(): LifeEvent[] {
  const events = useLifeStore((state) => state.events);

  return useMemo(
    () =>
      events.filter(
        (event) =>
          event.status === 'OFFERED' ||
          event.status === 'ACCEPTED' ||
          event.status === 'ACTIVE',
      ),
    [events],
  );
}

/**
 * Safe as a direct selector: it returns a primitive, which compares by value.
 * Only derived objects and arrays need the treatment above.
 */
export const selectUnreadCount = (state: LifeStore): number =>
  state.notifications.reduce((count, entry) => (entry.read ? count : count + 1), 0);
