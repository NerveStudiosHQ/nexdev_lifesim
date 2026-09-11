import { create } from 'zustand';

export type View =
  | 'dashboard'
  | 'available'
  | 'schedule'
  | 'feed'
  | 'relationships'
  | 'notifications';

/**
 * Interface-only state. A router would add a bundle and history semantics that
 * NUI does not have.
 */
interface UiStore {
  visible: boolean;
  view: View;
  /** Event id currently expanded in the detail panel. */
  openEventId: number | null;
  error: string | null;

  setVisible: (visible: boolean) => void;
  setView: (view: View) => void;
  openEvent: (id: number | null) => void;
  setError: (error: string | null) => void;
}

const VIEWS: View[] = [
  'dashboard',
  'available',
  'schedule',
  'feed',
  'relationships',
  'notifications',
];

/**
 * `?view=feed` opens straight onto a page in the browser preview, so a single
 * screen can be worked on without clicking through. Development only.
 */
function initialView(): View {
  if (!import.meta.env.DEV) return 'dashboard';

  const requested = new URLSearchParams(window.location.search).get('view');

  return VIEWS.find((view) => view === requested) ?? 'dashboard';
}

export const useUiStore = create<UiStore>((set) => ({
  visible: false,
  view: initialView(),
  openEventId: null,
  error: null,

  setVisible: (visible) =>
    set(visible ? { visible } : { visible, openEventId: null, error: null }),

  setView: (view) => set({ view, openEventId: null }),
  openEvent: (openEventId) => set({ openEventId }),
  setError: (error) => set({ error }),
}));
