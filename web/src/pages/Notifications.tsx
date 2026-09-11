import { useLifeStore, selectUnreadCount } from '../stores/useLifeStore';
import { useUiStore } from '../stores/useUiStore';
import { Panel, PanelHeader, EmptyState } from '../components/ui/Panel';
import { PageHeader } from '../components/ui/PageHeader';
import { StaggerItem } from '../components/ui/Stagger';
import { formatTime, dayLabel, label } from '../lib/format';
import { fetchNui } from '../lib/nui';
import { NuiIn } from '../types/actions';
import type { NotificationEntry } from '../types/state';

export function Notifications() {
  const clock = useLifeStore((state) => state.clock);
  const notifications = useLifeStore((state) => state.notifications);
  const unread = useLifeStore(selectUnreadCount);
  const markRead = useLifeStore((state) => state.markNotificationRead);
  const markAllRead = useLifeStore((state) => state.markAllNotificationsRead);

  const openEvent = useUiStore((state) => state.openEvent);

  if (!clock) return null;

  const open = (entry: NotificationEntry) => {
    if (!entry.read) {
      markRead(entry.id);
      void fetchNui(NuiIn.NOTIFY_READ, { id: entry.id });
    }

    if (entry.eventId !== null) {
      openEvent(entry.eventId);
    }
  };

  const readAll = () => {
    markAllRead();
    void fetchNui(NuiIn.NOTIFY_READ_ALL);
  };

  return (
    <div className="flex flex-col gap-4">
      <PageHeader
        title="Notifications"
        subtitle="Things that happened while you were busy."
      />

      <Panel>
        <PanelHeader
          label="Inbox"
          count={unread}
          action={
            unread > 0 ? (
              <button type="button" onClick={readAll} className="life-btn-quiet">
                Mark all read
              </button>
            ) : undefined
          }
        />

        {notifications.length === 0 ? (
          <EmptyState title="Nothing new." />
        ) : (
          <div className="life-list py-2">
            {notifications.map((entry, index) => {
              const day = dayLabel(entry.createdAt, clock.unix, clock.offsetHours);

              return (
                <StaggerItem key={entry.id} index={index}>
                  <button
                    type="button"
                    onClick={() => open(entry)}
                    // Unread carries a raised band as well as the dot and the
                    // weight. Three cues sounds like a lot for one bit of state,
                    // but the band is the only one that survives a glance at the
                    // whole list rather than a read of one row.
                    className={`w-full text-left life-row-interactive ${
                      entry.read ? 'opacity-55' : 'life-row-marked'
                    }`}
                  >
                    {/* On the title's line box, not the row's centre - see
                        ScheduleRow for why. */}
                    <span
                      className={`w-2 h-2 shrink-0 self-start mt-2 rounded-full ${
                        entry.read ? 'bg-life-border' : 'bg-life-primary'
                      }`}
                    />

                    <span className="flex-1 min-w-0">
                      <span
                        className={`block text-base text-life-fg truncate leading-snug ${
                          entry.read ? '' : 'font-700'
                        }`}
                      >
                        {entry.title}
                      </span>

                      <span className="flex items-center gap-2 mt-0.5">
                        <span className="life-hint">{label(entry.kind)}</span>

                        {entry.body ? (
                          <>
                            <span className="w-1 h-1 shrink-0 rounded-full bg-life-border" />
                            <span className="life-hint truncate">{entry.body}</span>
                          </>
                        ) : null}
                      </span>
                    </span>

                    <span className="life-hint shrink-0 tabular-nums">
                      {day === 'Today'
                        ? formatTime(
                            entry.createdAt,
                            clock.offsetHours,
                            clock.twelveHour,
                          )
                        : day}
                    </span>
                  </button>
                </StaggerItem>
              );
            })}
          </div>
        )}
      </Panel>
    </div>
  );
}
