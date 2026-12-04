# UpLift design system: Soft Glass

Two materials, one rule each:

- **Soft (neumorphic)** is for things that live *on* the page: cards, controls, wells.
- **Glass** is for things that float *over* the page while it scrolls: the tab bar, the bottom action bar, sheets.

Everything else is type, space and one accent. If a screen needs a third material, a gradient, or a glow to make sense, the layout is wrong.

Code: `Views/DesignSystem/` (`Tokens.swift`, `Surfaces.swift`, `Motion.swift`, `Typography.swift`, `Components/`).

## 1. Surfaces

The page and every card share one color (`Color.uplift.bg`). Depth comes only from light: highlight top-left, shade bottom-right.

| Surface | Token | Means | Use for |
|---|---|---|---|
| Raised | `.fill(.neuRaised)` | "this is a thing" / "you can press this" | cards, rows, buttons, chips, the selected segment |
| Inset | `.fill(.neuInset)` | "a value goes here" / "this is on" | text fields, steppers, segmented tracks, effort scale, a selected day |
| Glass | `.glassEffect(...)`, system tab bar, sheets | "this floats; content passes under it" | bottom action bar, tab bar, sheets |
| Solid accent | `Color.uplift.accent` | "the one thing to do next" | one primary button per screen at most |

Rules:
- A raised surface inside a pressed `.neuPress` button turns inset by itself. Never fake a press with a darker fill.
- Never stack two raised cards. Group rows inside one card, separated by hairlines.
- Leave room for shadows (about 14pt). Scroll views showing raised content get `.scrollClipDisabled()` or inner padding.
- Inside system `List`s, rows are flat and separated by hairlines. Do not raise every row.

## 2. Color

- **Neutrals:** `fg` (text), `fgMuted` (secondary text), `fgDim` (hints and placeholders only), `fgFaint` (empty strokes). All text reaches 4.5:1 on `bg` in both appearances.
- **Accent:** one blue (`accent`), for the primary action, links and selection marks. Never decorative.
- **Day palette:** six inks (`DayPalette`) that belong to the user's days. A day's ink appears only where that day is meant: its badge, its progress, its calendar cell, its border when selected.
- **Semantic:** `up` / `down` for change, `pr` for records (`prGlow` for washes behind them). They appear only where that meaning applies.
- Every token has a light and a dark value. No hard-coded `.white` / `.black` except text on a solid ink fill.

## 3. Type

SF Pro only. Three roles (`Font.uplift`):

| Role | Size / weight | For |
|---|---|---|
| `display` | 34 bold (screen title), 28 bold (workout title), 19–22 semibold (card title) | headings and hero numbers |
| `text` | 17 medium (fields), 16 medium (rows), 15 semibold (buttons), 13 medium/semibold (secondary, section labels) | everything else |
| `mono` | 12–14 semibold | numbers that tick or line up: weights, reps, timers, counts |

- Section labels use sentence case at 13 semibold in `fgMuted`. No UPPERCASE eyebrows with tracking.
- Fields use 16pt or larger.

## 4. Space and shape

- **Spacing steps:** 4, 8, 12, 16, 20, 24, 32. Screens are inset 20 horizontally.
- **Radii:** cards 20, controls and fields 14, small chips use a capsule. Always `.continuous`.
- **Touch targets:** at least 44×44, even when the glyph is smaller.

## 5. Motion (`Motion.swift`)

Pick by what the user is doing, never by taste:

| Token | Curve | When |
|---|---|---|
| `Motion.press` | 160ms ease-out (0.23, 1, 0.32, 1) | a finger lands on a control |
| `Motion.snappy` | spring 0.3s, no bounce | a choice changes state in place: select a day, toggle a chip or color |
| `Motion.smooth` | spring 0.42s, 0.06 bounce | content enters, leaves or reorders |
| `Motion.celebrate` | spring 0.6s, 0.28 bounce | rare earned moments: a PR, finishing a workout |

- Enter with `.settleTransition()`: fade, a 6pt rise from 97%, and a 4pt blur that clears. Exits are faster than entries.
- Use `.motion(_:value:)` and `withMotion(_:_:)`, never bare `.animation` or `withAnimation`. Under Reduce Motion they become an 180ms fade.
- Animate only transform, opacity and blur. Counters use `.contentTransition(.numericText())`.
- Haptics come in pairs with meaning. `.sensoryFeedback(.selection)` fires on a selection change, `HapticService` on logging a set or a PR. Nothing buzzes for navigation.
- Never animate: tab switches, keyboard-driven actions, or anything you do 20 times per workout beyond its press feedback.

## 6. Icons

- SF Symbols only, at a medium or semibold weight that matches the adjacent text. Never mix filled and outline styles in one row.
- An icon either replaces a word (tab bar, toolbar `+`, `pencil` for edit) or does not appear. No icon in front of a label that already says the thing ("bolt" + "Start", "checkmark" + "Finish").
- Days are shown with their color and name, not pictograms of bodies.

## 7. Words

- Say it once. If the screen title says "Exercises", sections do not say "Exercises" again.
- Buttons are verbs with their object: "Start Push", "Add 3 exercises", "Save".
- No instructions that explain the UI. If a control needs a caption, redesign the control.
- Empty states give one sentence and one action.
