import { useLifeStore } from '../stores/useLifeStore';
import { Panel, PanelHeader, EmptyState } from '../components/ui/Panel';
import { StaggerItem } from '../components/ui/Stagger';
import { ScheduleRow } from '../components/life/ScheduleRow';
import { dayLabel } from '../lib/format';
import type { ScheduleOccurrence } from '../types/state';

export function Schedule() {
  const clock = useLifeStore((state) => state.clock);
  const schedule = useLifeStore((state) => state.schedule);

  if (!clock) return null;

  const groups = new Map<string, ScheduleOccurrence[]>();

  for (const occurrence of schedule) {
    const key = dayLabel(occurrence.startsAt, clock.unix, clock.offsetHours);
    const bucket = groups.get(key);

    if (bucket) {
      bucket.push(occurrence);
    } else {
      groups.set(key, [occurrence]);
    }
  }

  const nextUp = schedule.find(
    (occurrence) =>
      occurrence.status === 'SCHEDULED' && occurrence.endsAt > clock.unix,
  );

  return (
    <div className="flex flex-col gap-6">
      <header>
        <h1 className="life-heading">Schedule</h1>
        <p className="life-meta mt-1">
          Nothing here forces you. Missing something has its own consequences.
        </p>
      </header>

      {groups.size === 0 ? (
        <Panel>
          <PanelHeader label="Commitments" />
          <EmptyState
            title="No commitments yet."
            hint="Work, appointments and plans you agree to will show up here."
          />
        </Panel>
      ) : (
        [...groups.entries()].map(([key, occurrences]) => (
          <Panel key={key}>
            <PanelHeader label={key} count={occurrences.length} />

            <div className="py-2">
              {occurrences.map((occurrence, index) => (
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
          </Panel>
        ))
      )}
    </div>
  );
}
