import type { ScheduleOccurrence } from '../../types/state';
import { formatTime } from '../../lib/format';
import { Icon } from '../ui/Icon';

const STATUS_LABEL: Record<ScheduleOccurrence['status'], string> = {
  SCHEDULED: 'Upcoming',
  ATTENDED: 'Attended',
  LATE: 'Late',
  MISSED: 'Missed',
  COMPLETED: 'Completed',
  CANCELLED: 'Cancelled',
};

/**
 * The default theme is monochrome, so status reads through weight and opacity
 * rather than colour. A themed server gets colour for free through the tokens.
 */
const STATUS_DOT: Record<ScheduleOccurrence['status'], string> = {
  SCHEDULED: 'bg-life-fg',
  ATTENDED: 'bg-life-success/70',
  LATE: 'bg-life-warning/45',
  MISSED: 'bg-life-error/25 ring-1 ring-life-border',
  COMPLETED: 'bg-life-success/70',
  CANCELLED: 'bg-life-muted/40',
};

interface ScheduleRowProps {
  occurrence: ScheduleOccurrence;
  offsetHours: number;
  twelveHour: boolean;
  /** Marks the next thing the character actually has to be somewhere for. */
  upcoming?: boolean;
}

export function ScheduleRow({
  occurrence,
  offsetHours,
  twelveHour,
  upcoming = false,
}: ScheduleRowProps) {
  const settled =
    occurrence.status === 'CANCELLED' ||
    occurrence.status === 'COMPLETED' ||
    occurrence.status === 'ATTENDED';

  return (
    <div
      className={`life-row relative ${settled ? 'opacity-60' : ''} ${
        upcoming ? 'life-row-marked' : ''
      }`}
    >
      {/* Accent rail: only the next commitment gets one, so the eye lands on it. */}
      {upcoming ? (
        <span className="absolute left-0 top-2 bottom-2 w-0.5 rounded-full bg-life-primary" />
      ) : null}

      <div className="w-20 shrink-0">
        <p className="text-sm font-700 text-life-fg tabular-nums">
          {formatTime(occurrence.startsAt, offsetHours, twelveHour)}
        </p>
        <p className="life-hint tabular-nums">
          {formatTime(occurrence.endsAt, offsetHours, twelveHour)}
        </p>
      </div>

      {/*
        Pinned to the title's line box rather than centred on the row. The row
        is two lines tall, so centring parked the dot in the gap between them,
        aligned to nothing. mt-2 is half of text-base's 24px line minus the
        dot's own 8px.
      */}
      <span
        className={`w-2 h-2 shrink-0 self-start mt-2 rounded-full ${STATUS_DOT[occurrence.status]}`}
      />

      <div className="flex-1 min-w-0">
        <p
          className={`text-base text-life-fg truncate ${
            occurrence.status === 'CANCELLED' ? 'line-through' : ''
          }`}
        >
          {occurrence.title}
        </p>

        {occurrence.location ? (
          <p className="life-hint flex items-center gap-1 truncate">
            <Icon name="location" size={13} />
            {occurrence.location}
          </p>
        ) : null}
      </div>

      <span className="life-chip shrink-0">{STATUS_LABEL[occurrence.status]}</span>
    </div>
  );
}
