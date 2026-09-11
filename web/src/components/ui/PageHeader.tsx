import type { ReactNode } from 'react';

interface PageHeaderProps {
  title: string;
  subtitle?: string;
  /** Optional trailing control, right aligned on the same band. */
  action?: ReactNode;
}

/**
 * The title block every page opens with.
 *
 * One band, not a stacked block. Title and subtitle share a baseline so the
 * whole thing costs a single line: the shell tops out at 800px and a page that
 * spends 130 of them restating its own name has little left for the list it
 * exists to show.
 */
export function PageHeader({ title, subtitle, action }: PageHeaderProps) {
  return (
    <header className="life-panel flex items-baseline gap-3 px-5 py-3">
      <h1 className="text-xl font-800 text-life-fg shrink-0">{title}</h1>

      {subtitle ? <p className="life-meta truncate">{subtitle}</p> : null}

      {action ? (
        <>
          <div className="flex-1" />
          {action}
        </>
      ) : null}
    </header>
  );
}
