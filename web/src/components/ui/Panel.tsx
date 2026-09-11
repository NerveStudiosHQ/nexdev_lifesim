import type { ReactNode } from 'react';

interface PanelProps {
  children: ReactNode;
  className?: string;
}

/**
 * A raised surface. Depth comes from a vertical gradient, a one pixel top
 * highlight, a border and a shadow — never from backdrop blur, which does not
 * survive the CEF build FiveM ships.
 */
export function Panel({ children, className = '' }: PanelProps) {
  return <section className={`life-panel ${className}`}>{children}</section>;
}

interface PanelHeaderProps {
  label: string;
  count?: number;
  action?: ReactNode;
}

export function PanelHeader({ label, count, action }: PanelHeaderProps) {
  return (
    <>
      {/*
        The header sits on its own band. A panel body is a 16 -> 11 gradient and
        the header text was floating straight on it, so the label read as the
        first row of the list rather than as its heading. The wash is struck off
        the foreground for the same reason life-row-marked is: nothing in the
        5 -> 21 surface ramp is far enough from the panel to be seen against it.
      */}
      <header className="life-panel-head flex items-center gap-2.5 px-5 pt-2.5 pb-2">
        <h2 className="life-label">{label}</h2>

        {typeof count === 'number' && count > 0 ? (
          <span className="text-xs font-600 text-life-muted tabular-nums">{count}</span>
        ) : null}

        <div className="flex-1" />

        {action}
      </header>

      <div className="life-divider" />
    </>
  );
}

interface EmptyStateProps {
  title: string;
  hint?: string;
}

/**
 * Shown when a section genuinely has nothing in it. The interface never invents
 * filler to look populated.
 */
export function EmptyState({ title, hint }: EmptyStateProps) {
  return (
    <div className="flex flex-col items-center justify-center gap-1.5 px-5 py-11 text-center">
      <p className="text-sm text-life-fg-alt">{title}</p>
      {hint ? <p className="life-hint max-w-72 leading-relaxed">{hint}</p> : null}
    </div>
  );
}
