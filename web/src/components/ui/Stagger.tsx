import { motion } from 'motion/react';
import type { ReactNode } from 'react';

import { motionScale } from '../../lib/theme';

interface StaggerItemProps {
  index: number;
  children: ReactNode;
}

/**
 * Entrance for list rows.
 *
 * Opacity and transform only, and no layout animation: layout projection is the
 * main source of jank in NUI, and rows do not need it. Respects
 * Config.Style.MotionScale, so an owner can set 0 and get no animation at all.
 */
export function StaggerItem({ index, children }: StaggerItemProps) {
  const scale = motionScale();

  return (
    <motion.div
      initial={{ opacity: 0, y: 6 }}
      animate={{ opacity: 1, y: 0 }}
      transition={{
        duration: 0.22 * scale,
        delay: Math.min(index, 12) * 0.035 * scale,
        ease: 'easeOut',
      }}
    >
      {children}
    </motion.div>
  );
}
