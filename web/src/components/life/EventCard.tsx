import type { LifeEvent } from '../../types/state';
import { timeUntil, label } from '../../lib/format';
import { Icon } from '../ui/Icon';

interface EventCardProps {
  event: LifeEvent;
  nowUnix: number;
  onOpen: (id: number) => void;
}

/** Under an hour left is worth calling out before the player opens it. */
const URGENT_SECONDS = 3600;

export function EventCard({ event, nowUnix, onOpen }: EventCardProps) {
  const urgent =
    event.expiresAt !== null && event.expiresAt - nowUnix < URGENT_SECONDS;

  return (
    <button
      type="button"
      onClick={() => onOpen(event.id)}
      className="group relative w-full text-left life-panel-alt overflow-hidden px-4 py-3.5 transition-colors duration-200 hover:bg-life-surface"
    >
      {/* Category rail, brighter while the card is hovered. */}
      <span
        className={`absolute left-0 top-0 bottom-0 w-0.5 transition-colors duration-200 ${
          urgent ? 'bg-life-fg' : 'bg-life-border group-hover:bg-life-fg-alt'
        }`}
      />

      <div className="flex items-start gap-3 pl-1.5">
        <div className="min-w-0 flex-1">
          <div className="flex items-center gap-2">
            <span className="life-label">{label(event.category)}</span>

            {urgent ? (
              <span className="w-1.5 h-1.5 rounded-full bg-life-fg" />
            ) : null}
          </div>

          <p className="life-title mt-1 text-base leading-snug">{event.title}</p>
          <p className="life-meta mt-1 line-clamp-2 leading-snug">{event.body}</p>
        </div>

        {event.expiresAt ? (
          <span className={`life-chip shrink-0 ${urgent ? 'text-life-fg' : ''}`}>
            <Icon name="clock" size={12} />
            {timeUntil(event.expiresAt, nowUnix)}
          </span>
        ) : null}
      </div>

      {event.location ? (
        <p className="life-hint mt-2.5 pl-1.5 flex items-center gap-1">
          <Icon name="location" size={13} />
          {event.location}
        </p>
      ) : null}
    </button>
  );
}
