import { useState } from 'react';

import { useLifeStore } from '../stores/useLifeStore';
import { Panel, PanelHeader, EmptyState } from '../components/ui/Panel';
import { PageHeader } from '../components/ui/PageHeader';
import { StaggerItem } from '../components/ui/Stagger';
import { Icon } from '../components/ui/Icon';
import { label } from '../lib/format';
import { fetchNui } from '../lib/nui';
import { NuiIn } from '../types/actions';
import type { Offer } from '../types/state';

interface TakeResult {
  ok: boolean;
  reason?: string;
}

/** Server refusals, phrased for a player rather than a developer. */
const REASONS: Record<string, string> = {
  too_many_open: 'You already have too much on.',
  category_busy: 'You are already on something like this.',
  unavailable: 'Not available to you right now.',
  rate_limited: 'Slow down.',
  unknown_offer: 'That is no longer on the board.',
  not_loaded: 'Your character is still loading.',
};

/** Why an entry is greyed out, shown in place of the button. */
const BLOCKED: Record<string, string> = {
  too_many_open: 'Too much on',
  category_busy: 'Already on one',
  unavailable: 'Unavailable',
};

/** "2h", "45m" - the window you have to get there, not a countdown. */
function windowLabel(seconds: number | null): string | null {
  if (!seconds) return null;

  const hours = Math.floor(seconds / 3600);

  if (hours >= 1) return `${hours}h limit`;

  return `${Math.max(1, Math.round(seconds / 60))}m limit`;
}

function OfferRow({
  offer,
  pending,
  onTake,
}: {
  offer: Offer;
  pending: boolean;
  onTake: (offer: Offer) => void;
}) {
  const window = windowLabel(offer.withinSeconds);
  const blocked = !offer.available;

  return (
    <div className={`life-row items-start gap-4 ${blocked ? 'opacity-55' : ''}`}>
      <div className="flex-1 min-w-0">
        <div className="flex items-center gap-2">
          <span className="life-label">{label(offer.category)}</span>

          {offer.reward > 0 ? (
            <span className="text-xs font-700 text-life-fg tabular-nums">
              ${offer.reward.toLocaleString()}
            </span>
          ) : null}

          {window ? <span className="life-hint">{window}</span> : null}
        </div>

        <p className="life-title mt-1 text-base leading-snug">{offer.title}</p>
        <p className="life-meta mt-0.5 leading-snug">{offer.body}</p>

        {offer.location ? (
          <p className="life-hint mt-1 flex items-center gap-1">
            <Icon name="location" size={13} />
            {offer.location}
          </p>
        ) : null}
      </div>

      {blocked ? (
        <span className="life-chip shrink-0 mt-0.5">
          {BLOCKED[offer.reason ?? ''] ?? 'Unavailable'}
        </span>
      ) : (
        <button
          type="button"
          onClick={() => onTake(offer)}
          disabled={pending}
          className="life-btn shrink-0 mt-0.5"
        >
          {pending ? 'Taking' : offer.label}
        </button>
      )}
    </div>
  );
}

export function Available() {
  const offers = useLifeStore((state) => state.offers);

  const [pending, setPending] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);

  const take = async (offer: Offer) => {
    if (pending) return;

    setPending(offer.id);
    setError(null);

    try {
      const result = await fetchNui<TakeResult>(NuiIn.OFFER_TAKE, { offerId: offer.id });

      // Nothing is assumed here. Taking it pushes a new event list and a new
      // board; this component just stops spinning.
      if (!result?.ok) {
        setError(REASONS[result?.reason ?? ''] ?? 'That did not go through.');
      }
    } catch {
      setError('Could not reach the server.');
    } finally {
      setPending(null);
    }
  };

  const open = offers.filter((offer) => offer.available).length;

  return (
    <div className="flex flex-col gap-4">
      <PageHeader
        title="Available"
        subtitle="Things you can pick up whenever you want them. No waiting on anyone."
      />

      <Panel>
        <PanelHeader label="On the board" count={open} />

        {offers.length === 0 ? (
          <EmptyState
            title="Nothing on the board."
            hint="Starter work is content, not engine. A server with no starter templates registered shows an empty board."
          />
        ) : (
          <div className="life-list py-2">
            {offers.map((offer, index) => (
              <StaggerItem key={offer.id} index={index}>
                <OfferRow
                  offer={offer}
                  pending={pending === offer.id}
                  onTake={(value) => void take(value)}
                />
              </StaggerItem>
            ))}
          </div>
        )}

        {error ? (
          <p className="px-5 pb-4 text-sm text-life-error">{error}</p>
        ) : null}
      </Panel>
    </div>
  );
}
