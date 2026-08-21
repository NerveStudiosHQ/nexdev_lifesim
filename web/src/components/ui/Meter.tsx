import { motion } from 'motion/react';

import { motionScale } from '../../lib/theme';

interface MeterProps {
  label: string;
  /** 0..max */
  value: number;
  max?: number;
  /** Short read of what the number means, e.g. "Building". */
  caption?: string;
  /** Row position, used to stagger the fill animation. */
  index?: number;
}

/**
 * A single pressure or relationship axis.
 *
 * Only the width animates, so this stays on the compositor rather than forcing
 * layout on every frame.
 */
export function Meter({ label, value, max = 100, caption, index = 0 }: MeterProps) {
  const scale = motionScale();
  const percent = Math.max(0, Math.min(100, (value / max) * 100));

  return (
    <div className="flex flex-col gap-1.5">
      <div className="flex items-baseline gap-2">
        <span className="text-sm text-life-fg-alt">{label}</span>
        <div className="flex-1" />
        {caption ? <span className="life-hint">{caption}</span> : null}
        <span className="text-sm font-700 text-life-fg tabular-nums">
          {Math.round(value)}
        </span>
      </div>

      <div className="life-track">
        <motion.div
          className="life-track-fill"
          initial={{ width: 0 }}
          animate={{ width: `${percent}%` }}
          transition={{
            duration: 0.55 * scale,
            delay: index * 0.06 * scale,
            ease: 'easeOut',
          }}
        />
      </div>
    </div>
  );
}
