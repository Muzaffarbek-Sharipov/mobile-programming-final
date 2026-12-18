# Zakovat Club design system

One look for every screen. Tokens and components live in
`lib/screens/dashboard/wireframe_style.dart` (`Wf.*`, `Wf*` widgets), the
drawings in `assets/svg/`. Screens never hard-code colours, radii or
durations: they read them from `Wf`.

## Idea

Registan tilework: deep night blue, lapis, turquoise and a little gold.
Most of the app is calm and light (white cards on a pale blue page). The
tile pattern and the dark gradient appear in one place per screen only, the
hero card, so they stay special.

## Colour

| Token | Hex | Use |
|---|---|---|
| `Wf.ink` | `#0F1E45` | text, dark surfaces, snackbars |
| `Wf.lapis` | `#2557E6` | primary actions, selection, focus, links |
| `Wf.lapisSoft` | `#DDE6FD` | selected backgrounds, notes, icon tiles |
| `Wf.turquoise` / `turquoiseSoft` | `#14A3B3` / `#D5F1F3` | registered, your team, success |
| `Wf.gold` / `goldSoft` | `#F0B43C` / `#FCEFD3` | live, winners, the logo. Sparingly |
| `Wf.danger` / `dangerSoft` | `#D64545` / `#FBE3E3` | destructive actions, errors |
| `Wf.page` | `#F3F6FC` | scaffold background |
| `Wf.card` | white | cards, sheets, bars |
| `Wf.fill` / `fillLight` | `#E4EAF6` / `#EEF2FA` | secondary buttons, tracks, table headers |
| `Wf.line` | `#DCE3F1` | 1 px borders and dividers |
| `Wf.muted` | `#5D6886` | secondary text, inactive icons |

Rules: one primary (lapis) action per view. Gold only for live and
winning. Red only for things that delete or end something. Text on lapis,
turquoise and the hero gradient is white; on gold it is `ink`.

## Type

The platform's own font: Roboto on Android, SF Pro on iOS (as both
Material 3 and Apple's HIG ask). Weight does the work:

- headings `w700–w800` with slightly negative tracking
- titles `w600`, body `w400`
- every style uses tabular figures, so scores and `3 / 12` don't jitter
- sentence case everywhere, except `WfBadge` and `WfSectionLabel`, which
  are uppercase by design

## Space and shape

- 4 pt grid: `Wf.s1` 4, `s2` 8, `s3` 12, `s4` 16, `s5` 20, `s6` 24, `s8` 32.
  Screen padding 16, gap between cards 12, inside cards 16.
- Radii: `radiusSm` 10 (chips, small tiles), `radiusMd` 14 (buttons,
  fields), `radius` 16 (cards), `radiusLg` 24 (hero, dialogs), `radiusXl`
  28 (sheets).
- Cards are flat with a 1 px `line` border. Only floating things get
  `Wf.lift` (the hero card, the current team's row).
- Touch targets at least 48 × 48 (44 pt on iOS is covered by that).

## Motion

| Token | Value | For |
|---|---|---|
| `Wf.fast` | 160 ms | press feedback, small state changes |
| `Wf.smooth` | 320 ms | segment thumbs, badge colours, switches |
| `Wf.slow` | 520 ms | the one entrance per screen (`WfReveal`) |
| `Wf.curve` | easeOutCubic | default |
| `Wf.emphasized` | M3 emphasized | larger layout changes |

- Motion answers the user: buttons shrink a little when pressed
  (`WfPressable`, built into `WfButton`), segment thumbs slide, progress
  bars grow, badges cross-fade colour.
- At most one unprompted animation per screen: a `WfReveal` on the hero,
  or the LIVE dot pulsing three times. Nothing loops forever.
- `Wf.motion(context, d)` returns zero when the phone asks for reduced
  motion. Always wrap durations with it.
- Selection changes give a light haptic tick: `Wf.tick()`.

## Platform

- Android: Material 3, fade-forward page transitions, left-aligned app bar
  titles.
- iOS / macOS: Cupertino swipe-back transition, centred titles,
  `Switch.adaptive` / `CircularProgressIndicator.adaptive` where a switch
  or spinner is used.
- Back button: the wireframes' `‹` chevron on every screen and platform
  (#82), set once in `Wf.theme`. Don't build a custom `leading:`.

## Icons

Material Symbols, rounded style (`Icons.*_rounded`, outlined when
unselected in a navigation bar, filled when selected). An icon earns its
place only if it tells you something faster than the words:

- Yes: navigation destinations, the leading icon of an info row (date,
  place, team size), an action whose meaning is universal (share, delete,
  edit, add, search, back, close), status (live dot, check).
- No: icons that repeat a label word for word inside a button that
  already says it clearly, decorative icons in headings, more than one
  icon per row, icons in a different style next to each other.
- Leading icons in rows go in a `WfIconTile` so they line up; trailing
  icons are chevrons (`chevron_right_rounded`) only when the row opens
  something.
- Size 20 inside buttons and chips, 24 in bars and rows.

## Components

- `WfHero`: dark gradient card with the tile pattern. One per screen at
  most, for the most important thing on it (the live game, the team
  header, the profile).
- `WfButton` / `WfButtonRow`: full-width lapis (primary) or light blue
  buttons with press feedback.
- `WfBadge` / `StatusChip`: status pill. LIVE gold with a pulsing dot,
  REGISTERED turquoise, OPEN blue, FULL amber, FINISHED grey.
- `WfSegmented`: pill with a sliding lapis thumb.
- `WfProgress`: animated bar plus `12 / 20`.
- `WfSectionLabel`: small uppercase label above a group.
- `WfNote`: light blue note with an optional leading icon.
- `WfIconTile`: tinted square for a row's leading icon.
- `WfBottomBar`: white bar pinned to the bottom.
- `EmptyState` / `ErrorView` / `LoadingView`: empty screens get a drawing
  (`art:`), small inline empties keep the icon tile.

## Drawings (`assets/svg`)

All flat, same palette, soft ground ellipse and a few star sparkles.

| File | `WfArtwork` | Where |
|---|---|---|
| `logo.svg` | `WfLogo` | login header, about |
| `girih_pattern.svg` | `WfPattern` | inside `WfHero` and the login header only |
| `empty_games.svg` | `games` | no games yet / no upcoming games |
| `empty_team.svg` | `team` | not in a team yet |
| `empty_questions.svg` | `questions` | no questions |
| `offline.svg` | `offline` | errors (`ErrorView`) |
| `trophy.svg` | `trophy` | final results, winners |
| `search.svg` | `search` | a search or filter finds nothing |
