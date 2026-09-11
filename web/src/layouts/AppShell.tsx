import type { ReactNode } from 'react';

import logo from '../assets/lifesim-logo.png';
import { Icon, type IconName } from '../components/ui/Icon';
import { useLifeStore, selectUnreadCount } from '../stores/useLifeStore';
import { useUiStore, type View } from '../stores/useUiStore';
import { formatMinuteOfDay, dayLabel } from '../lib/format';
import { fetchNui } from '../lib/nui';
import { NuiIn } from '../types/actions';

const NAV: { view: View; label: string; icon: IconName }[] = [
  { view: 'dashboard', label: 'Dashboard', icon: 'dashboard' },
  { view: 'available', label: 'Available', icon: 'available' },
  { view: 'schedule', label: 'Schedule', icon: 'schedule' },
  { view: 'feed', label: 'Life Feed', icon: 'feed' },
  { view: 'relationships', label: 'Relationships', icon: 'relationships' },
  { view: 'notifications', label: 'Notifications', icon: 'notifications' },
];

export function AppShell({ children }: { children: ReactNode }) {
  const view = useUiStore((state) => state.view);
  const setView = useUiStore((state) => state.setView);

  const profile = useLifeStore((state) => state.profile);
  const clock = useLifeStore((state) => state.clock);
  const unread = useLifeStore(selectUnreadCount);

  const close = () => void fetchNui(NuiIn.CLOSE);

  const initials = (profile?.name ?? '')
    .split(' ')
    .slice(0, 2)
    .map((part) => part.charAt(0))
    .join('');

  return (
    <div className="relative">
      {/*
        The edge layer. It sits behind the shell and matches it exactly, so the
        halo in --life-edge follows the same corner radius at every theme
        setting and bleeds out past all four borders into the world.

        It has to be a separate element. Stacking this onto the shell would
        paint it under the shell's own background, and `overflow-hidden` there
        clips anything the interface tries to draw outside itself.
      */}
      <div aria-hidden className="absolute inset-0 rounded-life-lg life-edge" />

      {/*
        Sized off the viewport with a ceiling rather than fixed at 1120x700.
        A player on 1080p got a window filling barely half the screen while the
        dashboard's second row of panels sat below the fold; a player on a 768px
        laptop would have had a fixed 700px window with nowhere for the edge
        halo to go. The cap keeps it from becoming a wall on a 1440p monitor.

        min() is fine on the Chromium 103 CEF ships - it landed in 79. It is
        color-mix() and oklch() that are not.
      */}
      <div className="relative w-[min(1440px,92vw)] h-[min(800px,86vh)] flex overflow-hidden bg-life-bg border border-life-border rounded-life-lg shadow-life-lg">
        <nav className="w-60 shrink-0 flex flex-col life-sunken border-r border-life-border">
          {/*
            The artwork is a transparent PNG, so the sidebar shows through it and
            no fade or backing is needed. It is 3:2 against a 240px sidebar, so
            `contain` lands it at 240x160 with no crop and no letterboxing.
            Keep it PNG: any lossy re-encode drops the alpha channel.

            The height carries the top inset on top of that 160, rather than the
            padding eating into it: `contain` would answer a shorter box by
            scaling the whole logo down instead of moving it, which is not what
            was asked for. 176 = 160 + 16.
          */}
          <div className="h-44 pt-4 shrink-0 overflow-hidden">
            <img
              src={logo}
              alt="NEX.dev LifeSim"
              className="w-full h-full object-contain select-none"
              draggable={false}
            />
          </div>

          <ul className="flex-1 px-3 pt-2 flex flex-col gap-1">
            {NAV.map((item) => {
              const active = view === item.view;

              return (
                <li key={item.view}>
                  <button
                    type="button"
                    onClick={() => setView(item.view)}
                    // Every item carries a surface, not just the active one,
                    // so the nav reads as a stack of controls rather than a list
                    // of words. That costs the active state its contrast against
                    // the sidebar, so it is pushed well clear of the resting one:
                    // measured on the default theme, sidebar 7, resting 14,
                    // active 31.
                    className={`relative w-full life-row cursor-pointer px-3.5 py-2.5 text-base ${
                      active
                        ? 'bg-life-fg/10 text-life-fg font-700'
                        : 'bg-life-fg/3 text-life-fg-alt hover:bg-life-fg/6 hover:text-life-fg'
                    }`}
                  >
                    {/* Active rail rather than a moving indicator: layout
                        projection is the expensive kind of animation in CEF. */}
                    <span
                      className={`absolute left-0 top-2 bottom-2 w-0.5 rounded-full transition-opacity duration-200 ${
                        active ? 'bg-life-primary opacity-100' : 'opacity-0'
                      }`}
                    />

                    <Icon name={item.icon} size={18} />
                    <span className="flex-1 text-left">{item.label}</span>

                    {item.view === 'notifications' && unread > 0 ? (
                      <span className="min-w-5 h-5 px-1.5 flex items-center justify-center rounded-full bg-life-primary text-life-primary-fg text-xs font-800 tabular-nums">
                        {unread > 9 ? '9+' : unread}
                      </span>
                    ) : null}
                  </button>
                </li>
              );
            })}
          </ul>

          {/* A card rather than a rule and some text: this is the only block
              in the sidebar that is not a control, and it was the one thing left
              sitting directly on the shell. */}
          <div className="life-control mx-3 mb-3 px-3 py-3 flex items-center gap-3">
            <span className="w-9 h-9 shrink-0 flex items-center justify-center rounded-full bg-life-fg/10 border border-life-fg/15 text-sm font-700 text-life-fg">
              {initials || '—'}
            </span>

            <div className="min-w-0">
              <p className="text-sm font-700 text-life-fg truncate leading-tight">
                {profile?.name?.trim() || '—'}
              </p>
              <p className="life-hint truncate leading-tight">
                {profile?.job.label ?? ''}
                {profile?.job.gradeLabel ? ` · ${profile.job.gradeLabel}` : ''}
              </p>
            </div>
          </div>
        </nav>

        <div className="flex-1 flex flex-col min-w-0">
          {/* Sunken like the sidebar: both are chrome, and the content area
              between them is the only thing that should read as raised. */}
          <header className="h-15 shrink-0 flex items-center gap-4 px-6 life-sunken border-b border-life-border">
            {/* The clock is a read-out, so it gets the same resting surface
                as the controls beside it rather than sitting on the bar. */}
            <div className="life-control h-9 px-3 flex items-center gap-2.5 text-life-fg">
              <Icon name="clock" size={17} className="text-life-muted" />
              <span className="text-base font-700 tabular-nums">
                {clock ? formatMinuteOfDay(clock.minuteOfDay, clock.twelveHour) : '--:--'}
              </span>
              <span className="life-hint">
                {clock ? dayLabel(clock.unix, clock.unix, clock.offsetHours) : ''}
              </span>
            </div>

            <div className="flex-1" />

            {profile?.job.onDuty ? (
              <span className="life-chip">
                <span className="w-1.5 h-1.5 rounded-full bg-life-success" />
                On duty
              </span>
            ) : null}

            <button
              type="button"
              onClick={close}
              aria-label="Close"
              className="life-control w-9 h-9 flex items-center justify-center text-life-fg-alt transition-colors duration-150 hover:bg-life-fg/10 hover:text-life-fg"
            >
              <Icon name="close" size={17} />
            </button>
          </header>

          <main className="flex-1 life-scroll px-6 py-6">{children}</main>
        </div>
      </div>
    </div>
  );
}
