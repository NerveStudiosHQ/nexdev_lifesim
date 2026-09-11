/**
 * Applies the theme Lua sent to CSS custom properties.
 *
 * Config.Theme -> NUI init -> CSS variables -> UnoCSS utilities. Server owners
 * restyle the whole interface from Lua and never touch this source.
 */

import type { ThemePayload } from '../types/state';

/** Config.Theme key -> CSS variable suffix. */
const COLOR_VARS: Record<string, string> = {
  Background: 'bg',
  BackgroundAlt: 'bg-alt',
  Surface: 'surface',
  SurfaceAlt: 'surface-alt',
  Foreground: 'fg',
  ForegroundAlt: 'fg-alt',
  Muted: 'muted',
  Border: 'border',
  Primary: 'primary',
  PrimaryForeground: 'primary-fg',
  Accent: 'accent',
  AccentForeground: 'accent-fg',
  Success: 'success',
  Warning: 'warning',
  Error: 'error',
};

const RADIUS: Record<string, [string, string]> = {
  sharp: ['2px', '4px'],
  soft: ['8px', '12px'],
  round: ['14px', '20px'],
};

const DENSITY: Record<string, string> = {
  compact: '12px',
  comfortable: '16px',
};

/** Matches the "R G B" channel strings Lua produces. */
const CHANNELS = /^\d{1,3} \d{1,3} \d{1,3}$/;

export function applyTheme(theme: ThemePayload): void {
  const root = document.documentElement;

  for (const [key, suffix] of Object.entries(COLOR_VARS)) {
    const value = theme.colors?.[key];

    // A malformed colour keeps the base.css default rather than blanking the
    // interface.
    if (typeof value === 'string' && CHANNELS.test(value)) {
      root.style.setProperty(`--life-${suffix}`, value);
    }
  }

  const style = theme.style;
  if (!style) return;

  const radius = RADIUS[style.radius] ?? RADIUS.soft!;
  root.style.setProperty('--life-radius', radius[0]);
  root.style.setProperty('--life-radius-lg', radius[1]);

  root.style.setProperty('--life-gap', DENSITY[style.density] ?? DENSITY.comfortable!);

  const shadow = clamp(style.shadowIntensity ?? 1, 0, 2);
  root.style.setProperty(
    '--life-shadow',
    `0 1px 2px rgb(0 0 0 / ${0.5 * shadow}), 0 8px 24px rgb(0 0 0 / ${0.35 * shadow})`,
  );
  root.style.setProperty(
    '--life-shadow-lg',
    `0 2px 4px rgb(0 0 0 / ${0.55 * shadow}), 0 24px 64px rgb(0 0 0 / ${0.5 * shadow})`,
  );

  // Scaled off the same dial: an owner who turns depth off gets no frame
  // either, rather than a shadowless panel still ringed in black.
  root.style.setProperty(
    '--life-edge',
    `0 0 0 1px rgb(0 0 0 / ${0.75 * shadow}), 0 0 0 8px rgb(0 0 0 / ${0.5 * shadow}), ` +
      `0 0 0 9px rgb(255 255 255 / ${0.22 * shadow}), ` +
      `0 0 24px 10px rgb(0 0 0 / ${0.4 * shadow}), 0 0 80px 28px rgb(0 0 0 / ${0.45 * shadow})`,
  );

  root.style.setProperty('--life-motion', String(clamp(style.motionScale ?? 1, 0, 2)));
}

/** Motion scale, read by animated components so 0 disables animation. */
export function motionScale(): number {
  const raw = getComputedStyle(document.documentElement).getPropertyValue('--life-motion');
  const parsed = Number.parseFloat(raw);

  return Number.isFinite(parsed) ? parsed : 1;
}

function clamp(value: number, min: number, max: number): number {
  return value < min ? min : value > max ? max : value;
}
