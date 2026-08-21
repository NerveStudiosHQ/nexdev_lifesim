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
      <header className="flex items-center gap-2.5 px-5 pt-4 pb-3">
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
