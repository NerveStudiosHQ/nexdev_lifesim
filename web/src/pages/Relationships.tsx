import { useLifeStore } from '../stores/useLifeStore';
import { Panel, PanelHeader, EmptyState } from '../components/ui/Panel';
import { Meter } from '../components/ui/Meter';
import { StaggerItem } from '../components/ui/Stagger';
import { dayLabel } from '../lib/format';
import type { ClockState } from '../types/state';

/**
 * "today" and "yesterday" read naturally in lower case mid-sentence; a weekday
 * or a date does not, so it gets a preposition instead of being flattened.
 */
function lastSpoke(unix: number, clock: ClockState): string {
  const day = dayLabel(unix, clock.unix, clock.offsetHours);

  if (day === 'Today' || day === 'Yesterday') return day.toLowerCase();

  return `on ${day}`;
}

export function Relationships() {
  const clock = useLifeStore((state) => state.clock);
  const relationships = useLifeStore((state) => state.relationships);

  if (!clock) return null;

  return (
    <div className="flex flex-col gap-6">
      <header>
        <h1 className="life-heading">Relationships</h1>
        <p className="life-meta mt-1">
          Who you know, and what your history with them adds up to.
        </p>
      </header>

      {relationships.length === 0 ? (
        <Panel>
          <PanelHeader label="People" />
          <EmptyState
            title="You have not met anyone yet."
            hint="People you work with and spend time around start showing up here."
          />
        </Panel>
      ) : (
        <div className="grid grid-cols-2 gap-5 items-start">
          {relationships.map((relationship, index) => (
            <StaggerItem key={relationship.id} index={index}>
              <Panel>
                <div className="flex items-center gap-3 px-5 pt-4 pb-3">
                  <span className="w-10 h-10 shrink-0 flex items-center justify-center rounded-full bg-life-surface-alt border border-life-border text-sm font-700 text-life-fg-alt">
                    {relationship.name
                      .split(' ')
                      .slice(0, 2)
                      .map((part) => part.charAt(0))
                      .join('')}
                  </span>

                  <div className="min-w-0 flex-1">
                    <p className="text-base font-700 text-life-fg truncate leading-tight">
                      {relationship.name}
                    </p>
                    <p className="life-hint leading-tight">
                      Last spoke {lastSpoke(relationship.lastInteractionAt, clock)}
                    </p>
                  </div>

                  <span className="life-chip shrink-0">{relationship.level}</span>
                </div>

                <div className="life-divider" />

                {/*
                  Four axes, not one bar. This is what makes an ex-friend
                  expressible: high familiarity, high tension, low affinity.
                */}
                <div className="flex flex-col gap-3 px-5 py-4">
                  <Meter label="Trust" value={relationship.trust} index={0} />
                  <Meter
                    label="Familiarity"
                    value={relationship.familiarity}
                    index={1}
                  />
                  <Meter label="Affinity" value={relationship.affinity} index={2} />
                  <Meter label="Tension" value={relationship.tension} index={3} />
                </div>
              </Panel>
            </StaggerItem>
          ))}
        </div>
      )}
    </div>
  );
}
