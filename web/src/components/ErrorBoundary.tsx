import { Component, type ErrorInfo, type ReactNode } from 'react';

import { fetchNui } from '../lib/nui';
import { NuiIn } from '../types/actions';

interface Props {
  children: ReactNode;
}

interface State {
  error: Error | null;
}

/**
 * Without this, a render throw unmounts the tree and leaves a blank page with
 * NUI focus still held: the player cannot see anything and cannot click out.
 * The escape hatch matters more than the message.
 */
export class ErrorBoundary extends Component<Props, State> {
  state: State = { error: null };

  static getDerivedStateFromError(error: Error): State {
    return { error };
  }

  componentDidCatch(error: Error, info: ErrorInfo) {
    console.error('[LifeSim] interface crashed', error, info.componentStack);
  }

  private close = () => {
    void fetchNui(NuiIn.CLOSE);
    this.setState({ error: null });
  };

  render() {
    const { error } = this.state;

    if (!error) return this.props.children;

    return (
      <div className="w-full h-full flex items-center justify-center">
        <div className="life-panel px-6 py-5 w-[420px]">
          <p className="life-label">NEX.dev LifeSim</p>
          <p className="life-title mt-2 text-sm">Something went wrong</p>
          <p className="life-meta mt-1 break-words">{error.message}</p>

          <button type="button" onClick={this.close} className="life-btn mt-4">
            Close
          </button>
        </div>
      </div>
    );
  }
}
