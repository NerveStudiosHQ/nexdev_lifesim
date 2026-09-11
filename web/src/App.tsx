import { useEffect, useState } from 'react';
import { AnimatePresence, motion } from 'motion/react';

import { AppShell } from './layouts/AppShell';
import { Dashboard } from './pages/Dashboard';
import { Available } from './pages/Available';
import { Schedule } from './pages/Schedule';
import { Feed } from './pages/Feed';
import { Relationships } from './pages/Relationships';
import { Notifications } from './pages/Notifications';
import { EventModal } from './components/life/EventModal';

import { useNuiEvent } from './hooks/useNuiEvent';
import { useLifeStore } from './stores/useLifeStore';
import { useUiStore } from './stores/useUiStore';
import { fetchNui, isBrowser } from './lib/nui';
import { applyTheme, motionScale } from './lib/theme';
import { NuiIn, NuiOut } from './types/actions';
import type {
  FeedEntry,
  InitPayload,
  LifeEvent,
  LifeState,
  NotificationEntry,
  Offer,
  ProfileState,
  RelationshipEntry,
  ScheduleOccurrence,
} from './types/state';

const PAGES = {
  dashboard: Dashboard,
  available: Available,
  schedule: Schedule,
  feed: Feed,
  relationships: Relationships,
  notifications: Notifications,
} as const;

export function App() {
  const visible = useUiStore((state) => state.visible);
  const setVisible = useUiStore((state) => state.setVisible);
  const view = useUiStore((state) => state.view);
  const openEventId = useUiStore((state) => state.openEventId);
  const openEvent = useUiStore((state) => state.openEvent);

  const loaded = useLifeStore((state) => state.loaded);
  const clock = useLifeStore((state) => state.clock);
  const events = useLifeStore((state) => state.events);
  const setFullState = useLifeStore((state) => state.setFullState);
  const tickClock = useLifeStore((state) => state.tickClock);

  const [bootError, setBootError] = useState<string | null>(null);

  // Tell Lua the listeners are mounted. Anything the client queued before this
  // point is flushed in response.
  //
  // Until this round trip completes there is deliberately nothing on screen:
  // in game that is correct, because the interface is closed. In a browser it
  // is indistinguishable from a failure, so the reason is surfaced below.
  useEffect(() => {
    fetchNui(NuiIn.READY).catch((error: unknown) => {
      setBootError(error instanceof Error ? error.message : String(error));
    });
  }, []);

  useNuiEvent<InitPayload>(NuiOut.INIT, (payload) => {
    if (payload?.theme) applyTheme(payload.theme);
  });

  useNuiEvent<LifeState>(NuiOut.STATE_FULL, setFullState);
  useNuiEvent<boolean>(NuiOut.SET_VISIBLE, setVisible);

  // Deltas. Each one replaces exactly the slice the server recomputed.
  useNuiEvent<ProfileState>(NuiOut.PROFILE_UPDATE, useLifeStore.getState().setProfile);
  useNuiEvent<ScheduleOccurrence[]>(NuiOut.SCHEDULE_UPDATE, useLifeStore.getState().setSchedule);
  useNuiEvent<LifeEvent[]>(NuiOut.EVENTS_UPDATE, useLifeStore.getState().setEvents);
  useNuiEvent<FeedEntry[]>(NuiOut.FEED_PREPEND, useLifeStore.getState().prependFeed);
  useNuiEvent<NotificationEntry[]>(NuiOut.NOTIFY, useLifeStore.getState().setNotifications);
  useNuiEvent<RelationshipEntry[]>(
    NuiOut.RELATIONS_UPDATE,
    useLifeStore.getState().setRelationships,
  );
  useNuiEvent<Offer[]>(NuiOut.OFFERS_UPDATE, useLifeStore.getState().setOffers);

  // Reading an event is what separates ignoring it from declining it, so the
  // server is told the moment it is opened.
  useEffect(() => {
    if (openEventId === null) return;

    void fetchNui(NuiIn.EVENT_OPEN, { eventId: openEventId });
  }, [openEventId]);

  // Escape closes through Lua so NUI focus is always released by the owner of
  // it, never by the interface guessing.
  useEffect(() => {
    if (!visible) return;

    const onKeyDown = (event: KeyboardEvent) => {
      if (event.key !== 'Escape') return;

      if (useUiStore.getState().openEventId !== null) {
        useUiStore.getState().openEvent(null);
        return;
      }

      void fetchNui(NuiIn.CLOSE);
    };

    window.addEventListener('keydown', onKeyDown);

    return () => window.removeEventListener('keydown', onKeyDown);
  }, [visible]);

  // Advance the displayed clock locally so it does not sit frozen between
  // server pushes.
  useEffect(() => {
    if (!visible) return;

    const timer = window.setInterval(tickClock, 1000);

    return () => window.clearInterval(timer);
  }, [visible, tickClock]);

  const Page = PAGES[view];
  const duration = 0.18 * motionScale();
  const active = events.find((event) => event.id === openEventId) ?? null;

  // Browser preview only. Inside FiveM an empty screen is the correct resting
  // state, so this never renders there.
  if (import.meta.env.DEV && isBrowser && !loaded) {
    return (
      <div className="w-full h-full flex items-center justify-center">
        <div className="life-panel px-6 py-5 max-w-96">
          <p className="life-label">NEX.dev LifeSim</p>
          <p className="life-title mt-2 text-sm">
            {bootError ? 'Preview failed to start' : 'Starting preview'}
          </p>
          <p className="life-meta mt-1">
            {bootError ?? 'Loading the browser design fixture.'}
          </p>
        </div>
      </div>
    );
  }

  return (
    <AnimatePresence>
      {visible && loaded ? (
        <motion.div
          key="lifesim"
          initial={{ opacity: 0, y: 8 }}
          animate={{ opacity: 1, y: 0 }}
          exit={{ opacity: 0, y: 8 }}
          transition={{ duration, ease: 'easeOut' }}
          className="w-full h-full flex items-center justify-center"
        >
          <AppShell>
            <Page />
          </AppShell>

          {active && clock ? (
            <EventModal
              event={active}
              nowUnix={clock.unix}
              onClose={() => openEvent(null)}
            />
          ) : null}
        </motion.div>
      ) : null}
    </AnimatePresence>
  );
}
