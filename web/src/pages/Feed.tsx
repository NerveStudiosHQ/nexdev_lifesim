import { useState } from 'react';

import { useLifeStore } from '../stores/useLifeStore';
import { Panel, PanelHeader, EmptyState } from '../components/ui/Panel';
import { StaggerItem } from '../components/ui/Stagger';
import { FeedRow } from '../components/life/FeedRow';
import { dayLabel } from '../lib/format';
import { fetchNui } from '../lib/nui';
import { NuiIn } from '../types/actions';
import type { FeedEntry } from '../types/state';

interface PageResult {
  entries: FeedEntry[];
}

export function Feed() {
  const clock = useLifeStore((state) => state.clock);
  const feed = useLifeStore((state) => state.feed);
  const appendFeed = useLifeStore((state) => state.appendFeed);

  const [loading, setLoading] = useState(false);
  const [exhausted, setExhausted] = useState(false);

  if (!clock) return null;

  const groups = new Map<string, FeedEntry[]>();

  for (const entry of feed) {
    const key = dayLabel(entry.occurredAt, clock.unix, clock.offsetHours);
    const bucket = groups.get(key);

    if (bucket) {
      bucket.push(entry);
    } else {
      groups.set(key, [entry]);
    }
  }

  const loadMore = async () => {
    const oldest = feed[feed.length - 1];

    if (!oldest || loading) return;

    setLoading(true);

    try {
      const result = await fetchNui<PageResult>(NuiIn.FEED_LOAD_MORE, {
        beforeId: oldest.id,
      });

      const entries = result?.entries ?? [];

      if (entries.length === 0) {
        setExhausted(true);
      } else {
        appendFeed(entries);
      }
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="flex flex-col gap-6">
      <header>
        <h1 className="life-heading">Life Feed</h1>
        <p className="life-meta mt-1">
          Everything your character has actually done.
        </p>
      </header>

      {groups.size === 0 ? (
        <Panel>
          <PanelHeader label="History" />
          <EmptyState
            title="Nothing written down yet."
            hint="Work, decisions, arrivals and consequences all land here."
          />
        </Panel>
      ) : (
        <>
          {[...groups.entries()].map(([key, entries]) => (
            <Panel key={key}>
              <PanelHeader label={key} count={entries.length} />

              <div className="py-2">
                {entries.map((entry, index) => (
                  <StaggerItem key={entry.id} index={index}>
                    <FeedRow
                      entry={entry}
                      offsetHours={clock.offsetHours}
                      twelveHour={clock.twelveHour}
                      first={index === 0}
                      last={index === entries.length - 1}
                    />
                  </StaggerItem>
                ))}
              </div>
            </Panel>
          ))}

          <div className="flex justify-center pb-2">
            {exhausted ? (
              <p className="life-hint">That is as far back as it goes.</p>
            ) : (
              <button
                type="button"
                onClick={() => void loadMore()}
                disabled={loading}
                className="life-btn-ghost"
              >
                {loading ? 'Loading' : 'Load earlier'}
              </button>
            )}
          </div>
        </>
      )}
    </div>
  );
}
