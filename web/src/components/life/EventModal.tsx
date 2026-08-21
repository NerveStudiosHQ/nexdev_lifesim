import { useState } from 'react';
import { motion } from 'motion/react';

import type { LifeEvent } from '../../types/state';
import { fetchNui } from '../../lib/nui';
import { NuiIn } from '../../types/actions';
import { timeUntil, label } from '../../lib/format';
import { motionScale } from '../../lib/theme';
import { Icon } from '../ui/Icon';

interface ResolveResult {
  ok: boolean;
  reason?: string;
}

/** Server rejection reasons, phrased for a player rather than a developer. */
const REASONS: Record<string, string> = {
  expired: 'That window has closed.',
  wrong_status: 'This is already underway.',
  already_resolved: 'You already decided this one.',
  requirements_unmet: 'You cannot take that on right now.',
  rate_limited: 'Slow down.',
  unknown_event: 'That is no longer available.',
};

interface EventModalProps {
  event: LifeEvent;
  nowUnix: number;
  onClose: () => void;
}

export function EventModal({ event, nowUnix, onClose }: EventModalProps) {
  const [pending, setPending] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);

  const duration = 0.16 * motionScale();

  const choose = async (choiceId: string) => {
    if (pending) return;

    setPending(choiceId);
    setError(null);

    try {
      const result = await fetchNui<ResolveResult>(NuiIn.EVENT_RESOLVE, {
        eventId: event.id,
        choiceId,
      });

      if (result?.ok) {
        // The authoritative state arrives as a push; nothing is assumed here.
        onClose();
        return;
      }

      setError(REASONS[result?.reason ?? ''] ?? 'That did not go through.');
    } catch {
      setError('Could not reach the server.');
    } finally {
      setPending(null);
    }
  };

  const waypoint = () => {
    if (!event.anchorId) return;

    void fetchNui(NuiIn.SET_WAYPOINT, { anchorId: event.anchorId });
  };

  return (
    <div className="fixed inset-0 z-10 flex items-center justify-center bg-life-bg/70">
      <motion.div
        initial={{ opacity: 0, scale: 0.98 }}
        animate={{ opacity: 1, scale: 1 }}
        transition={{ duration, ease: 'easeOut' }}
        className="w-[460px] life-panel"
      >
        <header className="flex items-start gap-3 px-6 pt-5">
          <div className="flex-1 min-w-0">
            <p className="life-label">{label(event.category)}</p>
            <h2 className="life-title mt-1 text-xl leading-snug">{event.title}</h2>
          </div>

          <button
            type="button"
            onClick={onClose}
            aria-label="Close"
            className="w-8 h-8 shrink-0 flex items-center justify-center rounded-life text-life-fg-alt transition-colors duration-150 hover:bg-life-surface-alt hover:text-life-fg"
          >
            <Icon name="close" size={16} />
          </button>
        </header>

        <p className="px-6 pt-3 text-base text-life-fg-alt leading-relaxed">
          {event.body}
        </p>

        <div className="px-6 pt-4 flex items-center gap-2 flex-wrap">
          {event.location ? (
            <button
              type="button"
              onClick={waypoint}
              disabled={!event.anchorId}
              className="life-chip gap-1.5 transition-colors duration-150 hover:bg-life-surface-alt disabled:cursor-default"
            >
              <Icon name="location" size={12} />
              {event.location}
            </button>
          ) : null}

          {event.expiresAt ? (
            <span className="life-chip gap-1.5">
              <Icon name="clock" size={12} />
              {timeUntil(event.expiresAt, nowUnix)}
            </span>
          ) : null}
        </div>

        {error ? (
          <p className="px-6 pt-3 text-sm text-life-error">{error}</p>
        ) : null}

        <div className="life-divider mt-5" />

        <div className="px-6 py-5 flex flex-col gap-2">
          {event.choices.map((choice, index) => (
            <button
              key={choice.id}
              type="button"
              disabled={!choice.available || pending !== null}
              onClick={() => void choose(choice.id)}
              className={`w-full justify-between ${
                index === 0 ? 'life-btn' : 'life-btn-ghost'
              } ${pending === choice.id ? 'opacity-60' : ''}`}
            >
              <span>{choice.label}</span>

              {choice.hint ? (
                <span className="text-xs font-400 opacity-70">{choice.hint}</span>
              ) : null}
            </button>
          ))}
        </div>
      </motion.div>
    </div>
  );
}
