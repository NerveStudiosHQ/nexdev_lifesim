import { useEffect, useRef } from 'react';
import type { NuiMessage } from '../lib/nui';
import type { NuiOutAction } from '../types/actions';

/**
 * Subscribes to one Lua -> React action.
 *
 * The handler is held in a ref so a caller passing an inline function does not
 * tear down and rebuild the listener on every render.
 */
export function useNuiEvent<T = unknown>(
  action: NuiOutAction,
  handler: (data: T) => void,
): void {
  const saved = useRef(handler);
  saved.current = handler;

  useEffect(() => {
    const listener = (event: MessageEvent<NuiMessage<T>>) => {
      const message = event.data;

      if (!message || message.action !== action) return;

      saved.current(message.data);
    };

    window.addEventListener('message', listener);

    return () => window.removeEventListener('message', listener);
  }, [action]);
}
