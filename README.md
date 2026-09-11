# NEX.dev LifeSim

A persistent life simulation engine for FiveM.

Your character has a life that continues whether or not you are looking at it: a
schedule, people who remember you, a history that is written down, and events
that come from what you have actually been doing rather than from a random
number. The interface is how you read that life. The life itself happens in the
world.

---

## Requirements

| Dependency | Notes |
| --- | --- |
| [ox_lib](https://github.com/overextended/ox_lib) | Primary utility layer: callbacks, notifications, zones, keybinds |
| [oxmysql](https://github.com/overextended/oxmysql) | All persistence |
| MySQL / MariaDB | Schema is created automatically on first start |
| [Bun](https://bun.sh) | Only to build or develop the interface, not to run the resource |

Frameworks are optional. QBCore, Qbox and ESX are supported through adapters,
and standalone works with reduced identity and no economy integration.

---

## Installation

1. Drop `nexdev_lifesim` into your resources folder.
2. Ensure `ox_lib` and `oxmysql` start before it.
3. Add `ensure nexdev_lifesim` to your server config.
4. Start the server. The schema migrates itself; there is no SQL file to import
   by hand.

Payouts are disabled by default. Set `Config.Economy.PayoutsEnabled = true`
once you have reviewed the numbers in `shared/config.lua`.

---

## Configuration

`shared/config.lua` is the only file a server owner needs to edit. It covers the
clock, the Life Engine tuning, schedule behaviour, relationship decay, economy
caps, retention and the full visual theme.

Theming flows one way:

```
Config.Theme  ->  NUI init  ->  CSS variables  ->  UnoCSS utilities
```

Changing a colour in Lua restyles the entire interface. React source is never
edited for theming.

---

## Architecture

```
                        nexdev_lifesim
                              |
                        +-----+-----+
                        |  LifeSim  |
                        |    Core   |   framework agnostic, server authoritative
                        +-----+-----+
                              |
             +----------------+----------------+
             |                |                |
          ox_lib        FiveM natives       oxmysql
             |
                     +--------+--------+
                     |    Framework    |
                     |     Adapter     |
                     +--------+--------+
                              |
                 +------------+------------+
                 |            |            |
              QBCore        Qbox          ESX
```

- The server owns every gameplay decision. The client renders and reports world
  signals; the server re-derives the truth before acting on any of them.
- Framework APIs appear only inside `framework/<name>.lua`. The core never sees
  them.
- Content lives in `data/`, separate from the engine, so events can be written
  and shipped without touching engine code.

### Layout

| Path | Purpose |
| --- | --- |
| `shared/` | Config, constants, pure utilities, NUI action names |
| `data/` | Event templates, locations, NPC archetypes |
| `framework/` | Adapter contract, detection, one file per framework |
| `server/core/` | Clock, profile, engine, events, schedule, relationships, feed |
| `server/db/` | Versioned migrations and the batched write queue |
| `server/net/` | Callbacks and state pushes |
| `server/security/` | Rate limiting and payload validation |
| `client/nui/` | The only place `SendNUIMessage` is called |
| `client/sensors/` | World signals (arrival, presence) |
| `web/` | React + TypeScript + Vite + UnoCSS interface |

---

## Interface development

```bash
cd web
bun install
bun run dev      # browser dev server
bun run build    # writes web/build, which fxmanifest serves
```

`bun run gen:actions` regenerates `web/src/types/actions.ts` from
`shared/nui_actions.lua`. Run it after changing an action name.

The build targets Chromium 103 because that is roughly what FiveM's CEF is.
`backdrop-filter`, `color-mix()`, `oklch()`, CSS nesting, `:has()`, container
queries and `dvh` units are all off the table; depth comes from layered
surfaces, borders and shadow instead.

Two preview-only query flags: `?motion=0` renders every animation at its final
frame, and `?view=feed` opens straight onto a page. Both are stripped from the
shipped build.

Nunito ships with the resource as a variable woff2 rather than being fetched, so
it works with no network. The sidebar artwork lives at
`web/src/assets/lifesim-logo.png`, downscaled from `lifesim-logo-source.png`
alongside it; the source is never imported, so it never reaches the bundle.
Keep the logo as PNG — it has a transparent background, and any lossy re-encode
flattens the alpha to a solid rectangle. Anything imported from `src/assets` is
hashed into `web/build/assets`, which `fxmanifest.lua` serves.

`web/src/dev/mock.ts` is a design fixture for browser styling work: it holds
representative content so layouts can be judged against real text lengths. It is
unreachable inside FiveM, where every call goes over the NUI bridge to Lua, and
it is tree-shaken out of the shipped bundle. Nothing in the resource itself
falls back to it.

---

## How a life actually runs

```
   pressure builds while you do not work / do not see anyone
                    |
        engine tick evaluates your bucket
                    |
        does anything actually fit right now?     <- conditions, not dice
                    |
              an event is offered
                    |
        you accept, decline, or leave it
                    |
        accepting gives you somewhere to be
                    |
        you drive there yourself
                    |
        the server verifies you are standing there
                    |
     money, relationships, feed entry, pressure relieved
                    |
        what you did narrows what comes next
```

Declining is a decision. Letting it expire unread is neglect. They are recorded
differently and the people involved react differently.

## Starter work

The loop above is reactive: it waits for pressure. Pressure accrues at a few
points an hour, so a character who just spawned has every drive near zero, no
relationships, and - unless someone wrote content for their job - nothing that
will ever match. That is a correct engine and an empty first ten minutes.

The **Available** page is the other direction. `data/events/starter.lua` holds a
standing pool the player pulls from whenever they want something to do:

- no job gate, no drive threshold, no relationship requirement
- never offered by the engine; `Selector.pick` skips any template marked
  `starter = true`, so it cannot arrive unasked for or burn an event slot
- one at a time per category, and still bounded by `MaxActiveEvents`

Taking one is not a shortcut around the funnel. `Offers.take` creates a real
event instance and resolves its first choice, so the objective, the arrival
check, the payout cap and the feed entry are the same code paths a generated
event goes through. The only difference is who started it.

Write one exactly like any other template, add `starter = true`, and put the
accepting choice first - that is the one the board's button resolves.

## Owner commands

| Command | Purpose |
| --- | --- |
| `/lifesim` | Open the interface (also `F7` by default) |
| `/lifesim_force` | Force one engine evaluation for yourself (`group.admin`) |
| `/lifesim_context` | Print your live Life Context, for tuning content (`group.admin`) |

## Writing events

Templates are declarative and live in `data/events/`. A template describes when
it makes sense, how strongly it competes, who is involved, where it happens and
what each choice costs or earns. Nothing in a template touches the database, the
economy, or the interface directly; everything routes through the consequence
funnel.

Other resources can ship their own content without editing this one:

```lua
exports.nexdev_lifesim:registerEventPack({ myTemplate, myOtherTemplate })
```

## Status

`v1.0.0` is the first full release.

Working:

- Versioned schema migration on boot
- Framework adapters for QBCore, Qbox, ESX, standalone
- Persistent profiles, offline drive accrual, capped catch-up on return
- Batched write queue, flushed before any cache is dropped
- Life Engine: bucketed ticks, pressure model, condition filtering, weighted
  selection, template fatigue
- Life events: state machine, choices, world objectives, server verified
  arrival, expiry, chains
- Schedule: recurring rules, lazy materialization, attend / late / missed
- Relationships: four axes, lazy decay, derived levels, interaction ledger
- Consequence funnel with payout caps, diminishing returns and an audit log
- Life feed and notification inbox, both paginated
- Full NUI: Dashboard, Schedule, Life Feed, Relationships, Notifications, event
  decisions, waypoints
- Theme injection from Lua

Not yet:

- Multi stage event chains beyond a single follow-up
- Player to player relationships
- `interact`, `deliver` and `composite` objectives
- Reputation factions
- Locales beyond English

---

Built by NEX.dev.
