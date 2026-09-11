import { useLifeStore, useOpenEvents } from '../stores/useLifeStore';
import { useUiStore } from '../stores/useUiStore';
import { Panel, PanelHeader, EmptyState } from '../components/ui/Panel';
import { PageHeader } from '../components/ui/PageHeader';
import { Meter } from '../components/ui/Meter';
import { StaggerItem } from '../components/ui/Stagger';
import { ScheduleRow } from '../components/life/ScheduleRow';
import { FeedRow } from '../components/life/FeedRow';
import { EventCard } from '../components/life/EventCard';
import { greeting, dayLabel, dayDistance } from '../lib/format';

/** Reads a pressure value as a sentence rather than a bare number. */
function pressureCaption(value: number): string {
  if (value < 25) return 'Settled';
  if (value < 50) return 'Noticeable';
  if (value < 75) return 'Building';

  return 'Overdue';
}

const DRIVE_TITLES = {
  work_pressure: 'Work',
  social_pressure: 'People',
  obligation_debt: 'Obligations',
  opportunity: 'Opportunity',
} as const;

export function Dashboard() {
  const profile = useLifeStore((state) => state.profile);
  const clock = useLifeStore((state) => state.clock);
  const schedule = useLifeStore((state) => state.schedule);
  const feed = useLifeStore((state) => state.feed);
  const events = useOpenEvents();

  const setView = useUiStore((state) => state.setView);
  const openEvent = useUiStore((state) => state.openEvent);

  if (!profile || !clock) return null;

  // An adapter that cannot resolve a character name sends an empty one rather
  // than handing over the account name, so greet the hour instead of greeting
  // nobody.
  const firstName = profile.name.trim().split(' ')[0] ?? '';
  const greetingText = greeting(clock.minuteOfDay);

  // The server sends a window spanning yesterday through the lookahead, so this
  // panel has to narrow it to the current world day itself.
  const today = schedule.filter(
    (occurrence) =>
      dayDistance(occurrence.startsAt, clock.unix, clock.offsetHours) === 0,
  );

  const nextUp = today.find((occurrence) => occurrence.status === 'SCHEDULED');
  const visible = today.slice(0, 4);
  const recent = feed.slice(0, 4);

  return (
    <div className="flex flex-col gap-4">
      <PageHeader
        title={firstName ? `${greetingText}, ${firstName}` : greetingText}
        subtitle={
          `${dayLabel(clock.unix, clock.unix, clock.offsetHours)} · ${profile.job.label}` +
          (profile.job.gradeLabel ? ` · ${profile.job.gradeLabel}` : '')
        }
      />

      <div className="grid grid-cols-5 gap-5 items-start">
        <Panel className="col-span-3">
          <PanelHeader
            label="Today"
            count={today.length}
            action={
              <button
                type="button"
                onClick={() => setView('schedule')}
                className="life-btn-quiet"
              >
                View all
              </button>
            }
          />

          {visible.length === 0 ? (
            <EmptyState
              title="Nothing scheduled today."
              hint="Commitments you take on will appear here."
            />
          ) : (
            <div className="life-list py-2">
              {visible.map((occurrence, index) => (
                <StaggerItem key={occurrence.id} index={index}>
                  <ScheduleRow
                    occurrence={occurrence}
                    offsetHours={clock.offsetHours}
                    twelveHour={clock.twelveHour}
                    upcoming={occurrence.id === nextUp?.id}
                  />
                </StaggerItem>
              ))}
            </div>
          )}
        </Panel>

        <Panel className="col-span-2">
          <PanelHeader label="Needs a decision" count={events.length} />

          {events.length === 0 ? (
            <EmptyState title="Nothing waiting on you." />
          ) : (
            <div className="flex flex-col gap-2.5 px-4 py-4">
              {events.slice(0, 2).map((event, index) => (
                <StaggerItem key={event.id} index={index}>
                  <EventCard
                    event={event}
                    nowUnix={clock.unix}
                    onOpen={openEvent}
                  />
                </StaggerItem>
              ))}
            </div>
          )}
        </Panel>
      </div>

      <div className="grid grid-cols-5 gap-5 items-start">
        <Panel className="col-span-3">
          <PanelHeader
            label="Recent activity"
            action={
              <button
                type="button"
                onClick={() => setView('feed')}
                className="life-btn-quiet"
              >
                Life feed
              </button>
            }
          />

          {recent.length === 0 ? (
            <EmptyState
              title="Your history starts here."
              hint="What you do on the server gets written down."
            />
          ) : (
            <div className="life-list py-2">
              {recent.map((entry, index) => (
                <StaggerItem key={entry.id} index={index}>
                  <FeedRow
                    entry={entry}
                    offsetHours={clock.offsetHours}
                    twelveHour={clock.twelveHour}
                    first={index === 0}
                    last={index === recent.length - 1}
                  />
                </StaggerItem>
              ))}
            </div>
          )}
        </Panel>

        {/*
          Not decoration: these are the pressures the Life Engine actually reads
          when it decides what happens next, so the player can see why.
        */}
        <Panel className="col-span-2">
          <PanelHeader label="What's building" />

          <div className="flex flex-col gap-4 px-5 py-4">
            {(Object.keys(DRIVE_TITLES) as (keyof typeof DRIVE_TITLES)[]).map(
              (key, index) => (
                <Meter
                  key={key}
                  index={index}
                  label={DRIVE_TITLES[key]}
                  value={profile.drives[key] ?? 0}
                  caption={pressureCaption(profile.drives[key] ?? 0)}
                />
              ),
            )}
          </div>
        </Panel>
      </div>
    </div>
  );
}
