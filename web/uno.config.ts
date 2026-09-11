import {
  defineConfig,
  presetUno,
  transformerVariantGroup,
  transformerDirectives,
} from 'unocss';

/**
 * Every colour resolves to `rgb(var(--life-*) / <alpha>)`.
 *
 * The variables hold space separated RGB channels rather than hex, which is
 * what lets utilities like `bg-life-surface/60` work at all: `color-mix()` and
 * relative colour syntax do not exist in the Chromium build FiveM ships.
 */
const token = (name: string) => `rgb(var(--life-${name}) / <alpha-value>)`;

export default defineConfig({
  presets: [presetUno()],

  transformers: [transformerVariantGroup(), transformerDirectives()],

  theme: {
    // Nested with DEFAULT rather than hyphenated leaf keys: UnoCSS resolves
    // `bg-life-surface-alt` by walking the tree, and a literal "surface-alt"
    // key never matches.
    colors: {
      life: {
        bg: {
          DEFAULT: token('bg'),
          alt: token('bg-alt'),
        },
        surface: {
          DEFAULT: token('surface'),
          alt: token('surface-alt'),
        },
        fg: {
          DEFAULT: token('fg'),
          alt: token('fg-alt'),
        },
        muted: token('muted'),
        border: token('border'),
        primary: {
          DEFAULT: token('primary'),
          fg: token('primary-fg'),
        },
        accent: {
          DEFAULT: token('accent'),
          fg: token('accent-fg'),
        },
        success: token('success'),
        warning: token('warning'),
        error: token('error'),
      },
    },

    /**
     * Deliberate scale rather than the preset default, which bottoms out far too
     * small for a screen read at a distance. Nothing in the interface is allowed
     * below 13px, and body copy sits at 15px.
     */
    fontSize: {
      xs: ['0.8125rem', '1.25rem'], //  13px
      sm: ['0.875rem', '1.375rem'], //  14px
      base: ['0.9375rem', '1.5rem'], // 15px
      lg: ['1.0625rem', '1.5rem'], //   17px
      xl: ['1.25rem', '1.75rem'], //    20px
      '2xl': ['1.5625rem', '2rem'], //  25px
    },

    borderRadius: {
      life: 'var(--life-radius)',
      'life-lg': 'var(--life-radius-lg)',
    },

    boxShadow: {
      life: 'var(--life-shadow)',
      'life-lg': 'var(--life-shadow-lg)',
    },

    fontFamily: {
      sans: 'Nunito, "Segoe UI", system-ui, -apple-system, sans-serif',
    },
  },

  /**
   * Surface treatments that need real gradients. Kept here rather than in a
   * stylesheet so the whole design system stays in one file.
   */
  rules: [
    [
      'life-elevated',
      {
        background:
          'linear-gradient(180deg, rgb(var(--life-surface)) 0%, rgb(var(--life-bg-alt)) 100%)',
        'box-shadow': 'var(--life-hairline), var(--life-shadow)',
      },
    ],
    [
      'life-sunken',
      {
        background:
          'linear-gradient(180deg, rgb(var(--life-bg-alt)) 0%, rgb(var(--life-bg)) 100%)',
      },
    ],
    [
      'life-edge',
      {
        // Carried by its own element behind the shell rather than by more
        // shadows on the shell itself: box-shadow paints under a translucent
        // background, and a spread this wide would show through the interface.
        'box-shadow': 'var(--life-edge)',
      },
    ],
    /**
     * Separators between list rows, drawn on the row rather than between them
     * so no wrapper element is needed and `gap` stays free for the caller.
     *
     * Full bleed, and the rows are squared off to match. A row's own background
     * - the hover state, and life-row-marked - bleeds to the panel's inner edge,
     * so an inset separator drew a line that started 20px right of the band it
     * sat between, and a rounded row curved its background away from the accent
     * rail pinned at left 0, leaving the rail hanging over nothing. One set of
     * edges for all three. This also lands the separators on exactly the bounds
     * life-divider uses under the panel heading.
     *
     * A raw CSS string rather than a shortcut: it needs child selectors. The
     * fade is life-rule's, so a row separator and a section divider read as the
     * same mark at two weights.
     */
    [
      /^life-list$/,
      ([], { rawSelector }) => `
.${rawSelector} > * > * { border-radius: 0; }
.${rawSelector} > * + * { position: relative; }
.${rawSelector} > * + *::before {
  content: '';
  position: absolute;
  top: 0;
  left: 0;
  right: 0;
  height: 1px;
  background: linear-gradient(
    90deg,
    transparent 0%,
    rgb(var(--life-border)) 6%,
    rgb(var(--life-border)) 94%,
    transparent 100%
  );
}`,
    ],
    [
      'life-rule',
      {
        background:
          'linear-gradient(90deg, transparent 0%, rgb(var(--life-border)) 12%, rgb(var(--life-border)) 88%, transparent 100%)',
      },
    ],
  ],

  /**
   * The semantic layer. Pages and feature components use these; raw palette
   * utilities and hex values do not belong outside this file.
   *
   * No uppercase transforms and no letter-spacing tricks: labels are read, not
   * decorated.
   */
  shortcuts: {
    'life-panel': 'life-elevated border border-life-border rounded-life-lg',
    'life-panel-alt': 'bg-life-surface-alt border border-life-border rounded-life',

    'life-row':
      'flex items-center gap-3.5 px-5 py-2.5 rounded-life transition-colors duration-150',
    'life-row-interactive':
      'life-row cursor-pointer hover:bg-life-surface-alt',

    /*
     * The wash that marks a row as wanting attention - unread, or the next
     * thing actually due.
     *
     * A fraction of the foreground rather than a surface token. The surface
     * ramp only spans 5 to 21, and a panel's own gradient already moves through
     * 16 down to 11, so any fill drawn from that ramp lands within a level or
     * two of the panel behind it and vanishes. Measured on the default theme:
     * the panel reads 15 under a row, and this puts the row at about 26.
     */
    'life-row-marked': 'bg-life-fg/5',

    'life-title': 'text-life-fg font-700',
    'life-heading': 'text-life-fg font-800 text-2xl',
    'life-label': 'text-xs font-700 text-life-fg-alt',
    'life-meta': 'text-sm text-life-fg-alt',
    'life-hint': 'text-xs text-life-muted',

    'life-btn':
      'inline-flex items-center justify-center gap-2 h-10 px-4 rounded-life text-sm font-700 ' +
      'bg-life-primary text-life-primary-fg transition-opacity duration-150 ' +
      'hover:opacity-85 disabled:opacity-40 disabled:cursor-not-allowed',
    'life-btn-ghost':
      'inline-flex items-center justify-center gap-2 h-10 px-4 rounded-life text-sm font-600 ' +
      'bg-transparent text-life-fg border border-life-border transition-colors duration-150 ' +
      'hover:bg-life-surface-alt disabled:opacity-40 disabled:cursor-not-allowed',
    'life-btn-quiet':
      'text-xs font-600 text-life-muted transition-colors duration-150 hover:text-life-fg',

    /*
     * Both fill and outline are struck off the foreground, because a chip has
     * to read on four different grounds: the chrome, a panel body, a marked
     * row, and a raised card that is lighter than any fixed fill it could
     * carry. A fixed colour reads on one of those and disappears on the rest -
     * the original --life-bg-alt fill was invisible on a panel, whose gradient
     * bottoms out at exactly that value. A fraction of the foreground steps up
     * by the same amount from whatever it is put on, about 11 on the default
     * theme, and inverts correctly if an owner themes this light.
     */
    'life-chip':
      'inline-flex items-center gap-1.5 h-6.5 px-2.5 rounded-full border border-life-fg/15 ' +
      'bg-life-fg/5 text-xs font-600 text-life-fg-alt',

    'life-divider': 'h-px w-full life-rule',

    /** Heading band at the top of a panel. Rounded to sit inside the border. */
    'life-panel-head': 'bg-life-fg/3 rounded-t-life-lg',

    /*
     * Resting surface for a control or a read-out that sits on chrome rather
     * than inside a panel. The top bar is 8 and the sidebar is 7, so a control
     * there has almost nothing to stand on; this lands it near 20 with a rim at
     * about 31. Struck off the foreground for the same reason everything else
     * here is: the surface ramp is too narrow to be seen against itself.
     */
    'life-control': 'bg-life-fg/5 border border-life-fg/10 rounded-life',

    'life-scroll': 'overflow-y-auto overflow-x-hidden',

    /** Thin progress track used by drive meters and relationship axes. */
    'life-track': 'h-1.5 w-full rounded-full bg-life-border overflow-hidden',
    'life-track-fill': 'h-full rounded-full bg-life-fg-alt transition-all duration-500',
  },

  /**
   * Classes assembled from server data at runtime, which the scanner cannot
   * see in source.
   */
  safelist: [
    'text-life-success',
    'text-life-warning',
    'text-life-error',
    'bg-life-success',
    'bg-life-warning',
    'bg-life-error',
  ],
});
