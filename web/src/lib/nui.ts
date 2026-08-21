/**
 * The single bridge to Lua. Nothing else in the interface calls `fetch` or
 * touches `window.postMessage`.
 */

import type { NuiInAction } from '../types/actions';

interface FiveMWindow extends Window {
  invokeNative?: unknown;
  GetParentResourceName?: () => string;
}

const fivem = window as FiveMWindow;

/** True when running in a browser tab rather than inside FiveM's NUI. */
export const isBrowser = typeof fivem.invokeNative === 'undefined';

const resourceName = (): string =>
  typeof fivem.GetParentResourceName === 'function'
    ? fivem.GetParentResourceName()
    : 'nexdev_lifesim';

export class NuiError extends Error {
  constructor(
    public readonly action: string,
    message: string,
  ) {
    super(`${action}: ${message}`);
    this.name = 'NuiError';
  }
}

/**
 * Calls a Lua NUI callback.
 *
 * `AbortSignal.timeout` is not reliable on the Chromium build FiveM ships, so
 * the timeout is wired manually.
 */
export async function fetchNui<TResponse = unknown, TRequest = unknown>(
  action: NuiInAction,
  data?: TRequest,
  timeoutMs = 8000,
): Promise<TResponse> {
  if (isBrowser) {
    const { devFetch } = await import('../dev/mock');
    return devFetch<TResponse>(action, data);
  }

  const controller = new AbortController();
  const timer = window.setTimeout(() => controller.abort(), timeoutMs);

  try {
    const response = await fetch(`https://${resourceName()}/${action}`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json; charset=UTF-8' },
      body: JSON.stringify(data ?? {}),
      signal: controller.signal,
    });

    if (!response.ok) {
      throw new NuiError(action, `HTTP ${response.status}`);
    }

    return (await response.json()) as TResponse;
  } catch (error) {
    if (error instanceof NuiError) throw error;

    const reason = error instanceof Error ? error.message : String(error);
    throw new NuiError(action, reason);
  } finally {
    window.clearTimeout(timer);
  }
}

/** Envelope every Lua -> React message uses. */
export interface NuiMessage<T = unknown> {
  action: string;
  data: T;
}
