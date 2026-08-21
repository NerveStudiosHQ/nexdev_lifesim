import type { FeedEntry } from '../../types/state';
import { formatTime, label } from '../../lib/format';

interface FeedRowProps {
  entry: FeedEntry;
  offsetHours: number;
  twelveHour: boolean;
  first?: boolean;
  last?: boolean;
}

export function FeedRow({
  entry,
  offsetHours,
  twelveHour,
  first = false,
  last = false,
}: FeedRowProps) {
  return (
    <article className="flex gap-4 px-5 group">
      <p className="w-18 shrink-0 pt-3 text-sm text-life-muted tabular-nums">
        {formatTime(entry.occurredAt, offsetHours, twelveHour)}
      </p>

      {/*
        Timeline spine, drawn as two segments around the dot rather than one
        absolutely positioned line. This is a history; it should read as one.
      */}
      <div className="w-2 shrink-0 flex flex-col items-center">
        <span className={`w-px h-4.5 ${first ? '' : 'bg-life-border'}`} />
        <span className="w-2 h-2 shrink-0 rounded-full bg-life-border transition-colors duration-200 group-hover:bg-life-fg-alt" />
        <span className={`w-px flex-1 ${last ? '' : 'bg-life-border'}`} />
      </div>

      <div className="min-w-0 py-3">
        <p className="text-base text-life-fg leading-snug">{entry.title}</p>

        <div className="flex items-center gap-2 mt-0.5">
          <span className="life-hint">{label(entry.kind)}</span>

          {entry.body ? (
            <>
              <span className="w-1 h-1 shrink-0 rounded-full bg-life-border" />
              <span className="life-hint truncate">{entry.body}</span>
            </>
          ) : null}
        </div>
      </div>
    </article>
  );
}
