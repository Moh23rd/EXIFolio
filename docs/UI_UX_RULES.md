# General UI/UX Building Rules

**Scope:** reusable rules for building interface elements, components, motion, copy and states in a Kotlin Android app.

**Platform:** Android with Kotlin. The rules are toolkit-neutral: use them with Jetpack Compose or Android Views.

**Not included:** product screens, routes, page layouts, product copy, data flows or app-specific examples.

Treat these as a design system. Reuse the tokens and element rules below for any new screen. Do not copy a specific app's page layouts.

---

## 1. Principles

1. **Content first, shell quiet.** The main content is the hero. Keep the surrounding interface neutral and out of the way. Let content carry colour, type and character.
2. **Poster hierarchy.** Use a clear type jump: a large display size, a comfortable body size and small uppercase labels. Do not fill every size between them. Intentional empty space is part of the design.
3. **One accent, used sparingly.** Use one highlighter accent for brand marks, waits/progress, primary emphasis in dialogs and small live/current dots. Everything else in the shell is black, white and neutral grey.
4. **Calm, short motion.** Screens fade and lift a few pixels. Buttons shrink slightly on press. Controls cross-fade instead of sliding far. Nothing bounces unless a cancelled gesture springs back.
5. **Stable live content.** A preview or canvas stays fixed while controls scroll. Content changes update in place without a cross-fade or flash. Shape changes tween one layout; do not re-lay out text on every animation tick.
6. **Every action is visible.** Put actions on the page or in a visible action row. Avoid hidden drawers and "more" menus unless the product truly needs them.
7. **Quiet when the user did not ask.** Failed background work stays silent. Direct actions (save, share, delete, purchase, update) always answer with a snackbar, dialog or visible state change.
8. **Private and predictable by default.** Do not request permissions on startup. Ask only when a direct action needs them. Keep state local unless the product needs a server.
9. **One corner family.** All rounded shapes use continuous superellipse corners ("squircles"), not plain circular arcs. Outer radius tracks the display corner.
10. **Paper, not glass.** Pages are opaque paper colours. Use blur or veil only where content needs it (for example a blurred backdrop or an intentional transition wash).
11. **No ripple.** Replace ripple/ink indication with press scale and a faint highlight.
12. **Accessible by construction.** Minimum targets, readable contrast, semantics labels and text-scaling resilience are requirements, not polish.

**Avoid:** coloured Material You/dynamic themes; tinted grey surfaces; gradient buttons; glass panels; page/card shadows; marketing pop-ups; permission requests on startup; auto-advancing screens; mixed-case tracking-heavy headings.

---

## 2. Colour and surfaces

### 2.1 Shell tokens

Use semantic tokens. Do not hard-code shell colours at call sites.

| Token | Light | Dark | Meaning |
|---|---|---|---|
| `paper` | `#FFFFFF` | `#000000` | Page background, text on ink, sheet/card surface |
| `surface` | `#F7F7F7` | `#0B0B0B` | Subtle raised or inset block |
| `soft` | `#EFEFEF` | `#1C1C1C` | Quiet fill for unselected chips, tiles, icon circles, inputs |
| `ink` | `#000000` | `#FFFFFF` | Primary text, selected fills, primary button fills |
| `inkSoft` | `#666666` | `#9A9A9A` | Secondary text, captions, eyebrows, hints, quiet icons |
| `hairline` | `#E3E3E3` | `#262626` | 1 px dividers and borders |
| `shadow` | `#000000` | `#000000` | Shadow base |
| `marker` | `#F0E24C` | `#F0E24C` | The single warm accent, identical in both themes |
| `error` | `#B4482F` | `#B4482F` | Inline validation error text |

Rules:

- Shell surfaces are neutral. No warm tint on greys.
- `marker` is used only for: brand/wordmark rules, busy spinners, progress bars, one strong dialog action, ticker/rule accents, and small live/current dots. Do not make large areas yellow.
- Progress indicators default to `marker`. If the container is `paper` or `ink`, use the contrast colour instead: a spinner on an ink fill uses `paper`; a spinner on a soft pill uses `marker` on an ink 15% track.
- Supply the palette through one shared theme/token holder; read it through a helper with a light fallback.
- Set the Material colour roles explicitly: seed with `ink`, then set primary = `ink`, on-primary = `paper`, secondary = `inkSoft`, surface = `paper`. This blocks Material 3 tinted buttons and surfaces.
- Text selection: cursor and handles `ink`; selection highlight `ink` at 18% alpha.
- Snackbars: background `ink`, text and action `paper`.
- Tooltips use the current theme. Do not invent a custom tooltip surface.
- No color-only states. Selected items also change fill/border or show a check, star, ring or thumb position.

### 2.2 Readable ink on custom backgrounds

When a card, preview or canvas uses a custom, blurred or image-derived background, choose text colours from luminance instead of hard-coding.

- Threshold: `background.computeLuminance() < 0.45` is dark.
- Dark background: primary ink `#F3ECE0`, muted ink `#B6AB99`.
- Light background: primary ink `#2A2620`, muted ink `#8B8375`.
- Accent ink = muted ink.
- If a custom colour equals the surface's own declared colour, keep the declared ink/muted/accent.
- Over a blurred image or background, either use the surface's declared blur ink or default light ink `#F7F2E8`, muted `#D8D0C2`, accent `#CCF7F2E8`.
- If the background is bright enough to hurt light ink, add a dark tint under it (for example `#18181A` at 35%) before drawing text.

### 2.3 Image-derived palette (optional)

When a surface should take colours from an image:

1. Draw the image into a 32 × 32 sample.
2. Skip pixels with alpha below 200; fewer than 32 usable pixels → fallback palette.
3. Sort pixels by luminance and average them into five bands, light to dark.
4. Use the lightest band as the base page colour, mixed 18% toward `#F6F1E7` so it never becomes pure white or black.
5. Fallback palette: paper `#F1ECE3`; swatches `#F1ECE3`, `#D9D0C2`, `#B5A894`, `#7D7263`, `#3D372F`.

---

## 3. Typography

### 3.1 Families

- UI shell and controls: **Plus Jakarta Sans**, variable font with italic. Use it for all buttons, labels, body, titles and inputs.
- Content/canvas designs may use different bundled typefaces. Keep those separate from the shell.
- Bundle every font and its licence locally. Never load fonts from the network at runtime.
- Variable weights must be set in both places: the weight value and the `wght` variation axis. Provide one helper that updates both.

### 3.2 Shell type scale

Styles carry no colour. Set colour from the palette at the call site.

| Style | Size | Line height | Tracking | Weight | Use |
|---|---|---|---|---|---|
| `wordmark` | 22 italic | 1.10 | -0.4 | 600 | Brand wordmark |
| `display` | 44 | 0.98 | -1.5 | 500 | Large headline or hero name |
| `title` | 26 | 1.08 | -0.7 | 600 | Screen/dialog/card titles; override smaller where needed |
| `body` | 15 | 1.55 | 0 | 400 | Paragraphs, descriptive text, text-sheet input |
| `label` | 10 | 1.20 | 1.6 | 600 | Uppercase section headers |
| `micro` | 9 | 1.20 | 1.4 | 600 | Eyebrows, field labels, footers, tiny uppercase stamps |
| `note` | 13.5 | 1.50 | 0 | 400 | Quiet explanations, dialog body, errors |
| `button` | 11 | 1.20 | 1.4 | 700 | Uppercase button/text-action labels |
| `value` | 13.5 | 1.40 | 0 | 400 | Values, list rows, control labels |
| `valueStrong` | 13.5 | 1.40 | 0 | 500 | Emphasised values and names |

Common overrides:

- Screen bar title: title 24, tracking -0.6, one line with ellipsis.
- Section caption / expandable header: title 20, tracking -0.4, one line; scale down if narrow.
- Sheet/dialog title: title 22 (tracking -0.5 in sheets).
- Field/status labels: micro or 11–12.5 px `value` style depending context.
- Large single-line display names: fit them with the shared scale-down helper; never clip glyphs.

### 3.3 Capitalisation and text rules

- Eyebrows and field labels are **UPPERCASE**, rendered with `.toUpperCase()` at paint time, in micro/label style with wide tracking.
- Buttons and text actions are **UPPERCASE** at render time. Store natural case (`Save`, `Choose a file`, `Use the file`).
- Screen and section titles use Title Case or sentence case as written: `Account`, `Edit profile`, `Billing`.
- Body copy uses sentence case, plain short sentences and full stops. Avoid exclamation marks.
- Pick one spelling variant and keep it. This system uses British spelling in visible labels: `Colour`, `centre`, `favourites`.
- Use tabular figures for numbers that align in columns or tickers.
- Single-line labels that may overflow use ellipsis; controls that must stay on one line shrink via the shared fit-to-width helper.
- Do not use clipping fixes that cut glyph tops/bottoms. Use the fade-safe rules in section 6.4.

---

## 4. Geometry, spacing, responsive layout and elevation

### 4.1 Continuous corners

- Use the shared continuous superellipse corner shape ("squircle") helper for every main surface and control. Do not use ordinary circular corner radii for primary shell surfaces.
- Outer shell radius = device display top-left corner radius in logical px, clamped **20–30**; fallback **24** on older devices or when unavailable.
- `tile = 16` for cards/rows in the middle of a page.
- Nested curves share a centre:
  - `inside(gap) = (radius - gap).clamp(0, radius)`
  - `within(outer, gap) = (outer - gap).clamp(0, outer)`
- Pills and switches use fully rounded stadium ends.
- Small chips/tiles: 11–13; fields: 12–14; sheets: outer shell radius; dialogs: tile or outer radius; small controls (toggles, tiny fields) may use a plain small radius that matches the family visually.
- Standard target radii: segmented 34 stadium; option/tool tiles 11–12; mark/alignment tiles 11–12; colour dot outer 11 / inner 8; coach card 18; large card/pill 18; list thumbnails 12; sheet outer radius.

### 4.2 Spacing rhythm

- Use a consistent spacing set: 2, 4, 6, 8, 10, 12, 14, 16, 18, 20, 22, 24, 26, 28, 30, 32, 40, 44, 46, 50, 64.
- Inside a control: 3–10 padding. Between related controls: 4–8. Between control groups/sections: 18–26. Between major page blocks: 30–50.
- Standard page gutter: 20 horizontal, 10–12 top, 40 bottom. Hero/full-page layouts can use 24 all round, with 8 top and 24 bottom.
- Reading column max width: 620–680. Compact panel/control column: 560–620. Wide layouts: 760 for long-form/portfolio content, 1100 for a two-column hero page.
- Control panels: inner padding 16 horizontal, 8 vertical; content centered and top-aligned; keep a fixed panel height when tabs switch so surrounding content never jumps.
- Touch targets never shrink below 44 × 44 logical px, even when the glyph is 15–21 px.
- Screen bar padding: 20, 4, 20, 10; back arrow then 12 gap; trailing action separated by 10.
- Section bar padding: group label then 4–5 gap before its controls.
- Bottom action row: horizontal padding 12, vertical 4/10; 8 gap between circular actions.

### 4.3 Responsive rules

- Measure the real available width and height at runtime, not device model checks.
- Default to a single column. Use two columns or side-by-side layouts only when width exceeds height and there is enough width (typical threshold 560 px for full pages; 440 px for a control group; 620 px for a media card with text).
- Wide hero layouts: media width ~300, gap 40, text expanded; below 620 stack with 28 gap.
- Grids: 3 columns by default; 4 at ≥460; 6 at ≥620. Content tile grids: 3 at ≥540, else 2; a special full-width tile spans all columns. Choose columns from panel width, not screen width.
- A fixed-gesture area and a controls area may sit side by side only when width > height; otherwise stack with the media/preview fixed/limited and controls scrolling below.
- Large single-line display text fits a measured column by scaling down (shared fit-to-width helper); do not clip. Scale headline/body size from available height and column width where a layout is height-constrained (for example clamp headline 28–52, body 12.5–16.5, ratios about 0.12 of height and 0.115 of column width).
- Support narrow screens down to 320 px. Section labels there must scale down rather than wrap; use the shared fit helper aligned to the start edge.
- Support short landscape phones (about 640 × 360 and 784 × 357) without clipped headings, lists or primary actions. Use compact/dense spacing modes based on height (for example height < 660 on portrait, < 300 on stacked landscape).
- List/scroll areas use a pixel-snapping scroll controller (section 6.5). Fade edges with the shared scroll-edge fade helper, not overlays.

### 4.4 Elevation

- Pages, cards, chips and tiles have **no shadow**. Use fill and/or a 1 px hairline border.
- Live preview surface shadow:
  - Light: black 12% alpha, blur 14, offset (0, 4), plus black 4%, blur 2, offset (0, 1).
  - Dark: black 50% alpha, blur 14, offset (0, 4), plus black 30%, blur 2, offset (0, 1).
- Preview cards inside a grid: no shadow; keep bitmap caching off for small grid previews.
- Overlay/coach card: black 22% alpha, blur 26, offset (0, 10).
- Dialogs use the theme's default dialog elevation/shape on a `paper` background.
- Do not add shadows to page sections or toolbar bars.

### 4.5 Iconography

- Use the rounded Material icon set throughout.
- Sizes: 11 (tiny indicator in compact cards), 15 (small chevrons/clear), 17 (tool/alignment/small arrow), 18–19 (checks, floating actions, switches, leading tool icons), 20 (download/expand), 21 (bar actions/back), 22 (dialog/preview close).
- Every icon-only control gets a tooltip and matching accessibility label.
- Default glyph colour: `ink`; quiet/secondary glyphs: `inkSoft`.
- Buttons/circles remain 44 × 44 even when the glyph is small.

---

## 5. Component rules

These are element-level specifications. Apply them wherever the element appears; do not create one-off variants for a single page unless the rulebook allows it.

### 5.1 Press feedback contract

- Wrap every tappable area in one shared press-feedback primitive.
- Press scale: **0.97** for buttons, tiles and cards; **0.98** for pills and segmented controls; **0.99** for long list rows. Animate scale over **120 ms** with an ease-out curve.
- While held, overlay a **6% ink** highlight and fade it in with the press. Never use ripple or ink indication.
- A disabled control has no active click handler and ignores input; it shows the disabled styling defined for that component.
- Give each control one clear hit area of at least **44 × 44**. Decorative children inside it must not take taps.
- A press must never fire twice from a double tap. Disable or lock the action while it runs.
- Every icon-only control also has a tooltip and a matching semantics label.

### 5.2 Buttons and actions

**Primary button**

- Fill `ink`, label `paper`, stadium shape.
- Height **56**, horizontal padding **24**. Compact form: height **40**, horizontal padding **18**.
- Label uses the `button` text style in UPPERCASE.
- Use for the single strongest action in a group. Do not place two primary buttons side by side.
- Disabled: fill `ink` at **45%** opacity; label stays `paper` and is not tappable.
- Busy: show a **13 × 13** circular spinner, stroke **1.4**, colour `marker`, 10 px gap before the busy label. Cross-fade label to busy label over **200 ms** with a padded fade transition. Animate the fill/size change over **200 ms**.
- Keep the button in place while busy. Never remove it and replace it with a centred page spinner.

**Text action (secondary button)**

- Fill `soft`, continuous corner **16**, padding **14 horizontal × 8 vertical**, minimum visual height **40** (hit area 44).
- Label uses `button` style, UPPERCASE, colour `ink`.
- Use for secondary actions in a row, dialog actions and inline text buttons.
- Disabled: no tap handling and the label drops to 45% emphasis.
- Busy: **14 × 14** spinner, stroke **1.4**, foreground `marker`, track `ink` at **15%**, followed by the busy label.

**Floating icon action**

- **44 × 44**, stadium shape, fill `soft`, icon **19**, colour `ink`, tooltip and semantics label.
- Disabled: **35%** opacity, no tap handling.
- Primary/save variant: fill `ink`, icon/check `paper`. Busy variant: **15 × 15** spinner, stroke **2**, colour `paper`.
- Use for compact actions beside a title or in a bottom action row. Keep destructive actions away from this position unless confirmed.

**Back and bar icon actions**

- Hit area **44 × 44**, background transparent, icon **21** `ink`.
- Back uses the standard rounded back-arrow icon and performs the normal back/pop action. If there is nothing to go back to, do nothing.
- Trailing bar actions use 10 px gaps between circles.
- Tooltip text is a short verb phrase (`Close preview`, `Save changes`).

**Dialog primary action**

- Fill `marker`, label `ink`, stadium, compact padding **18 horizontal × 10 vertical**, `button` style.
- Use for the one strong action in a dialog (for example the safe/primary choice). All other dialog actions are plain text buttons in `ink`.

### 5.3 Selection controls

**Segmented control**

- Height **34**, stadium inside a stadium container, equal-width segments.
- Selected: fill `ink`, label `paper`. Unselected: fill `soft`, label `ink`.
- Container/label colour animates over **180 ms**; text weight **500**, size **12** (use `valueStrong` sizing) and uppercase as rendered text.
- Every segment label uses the shared fit-to-width scale-down helper so long labels never clip.
- Disabled group: **40%** opacity, animate over **160 ms**, ignore taps.
- Semantics: each segment is a selectable button/tab with its name and selected state; the group has a label.
- Use for two to four mutually exclusive options that belong together.

**Toggle tile (switch row)**

- Height **44**, fill `soft`, continuous corner **11**, horizontal padding **10**.
- Layout: optional leading icon (18) → 10 px gap → label (12.5, weight 500–600) → mini switch.
- Mini switch: **38 × 22**, padding **3**, stadium. Thumb **16**. On: track `ink`, thumb `paper`, right side. Off: track `ink` at **16%**, thumb `ink` at **55%**, left side. Thumb moves over **160 ms** with an ease-out curve.
- The whole tile is the target; tapping the label or switch toggles it. Do not make the switch a second separate target.
- Semantics: button with toggled state; label is the row label. Disabled tile: 40% opacity.
- Use when a setting needs an explanation or a leading icon. For compact groups, a plain switch is acceptable if it still has a 44 px target and semantics.

**Choice tile / mark card**

- Height **44**, continuous corner **12**, padding **6 horizontal × 3 vertical**.
- Selected: fill `ink`, content `paper`. Unselected: fill `soft`, content `inkSoft`.
- Layout: glyph/icon then 6 px gap then label (10, weight 600, tracking 0.4, UPPERCASE).
- Animate background/border over **180 ms**; animate enabled opacity over **160 ms**.
- Disabled: **40%** opacity. Selected + disabled still shows the selected treatment, dimmed, and does not react.
- Use for small mutually exclusive visual presets (ornaments, border styles, corner styles). Do not use for destructive choices.

**Colour swatch / dot**

- Outer target **32 × 32** with **3** padding inside a 44 px hit area; outer continuous radius **11**.
- Inner swatch: continuous radius **8**, 1 px border using `ink` at **12%** so light swatches stay visible on light surfaces.
- Selected outer: **1.5 px** `ink` ring. No check mark; ring is the only selection signal.
- Unselected outer: transparent. Animate selection over **160 ms**.
- Every swatch needs its own semantics label and selected state. Swatches without names use a shared label plus index.
- A leading item can be a default swatch; keep it visually the same size. Place an optional trailing chevron on a horizontal strip only when more items exist off-screen.

**Icon choice button**

- **44 × 44**, continuous corner **11** (nested inside a 14-radius card with 3 px padding).
- Selected: fill `ink`, icon `paper`. Unselected: fill `soft` or transparent, icon `inkSoft`.
- Icon **17**; animate fill/icon over **160 ms**. Tooltip names the option; semantics reports selected state.
- Use for alignment, layout or tool presets that are best shown as icons.

**Text tile**

- Minimum height **44**, continuous corner **11**, fill `soft`, padding **10 left, 5 top, 4 right, 5 bottom**.
- Two lines: uppercase micro label (10, weight 500, tracking 1.4, `inkSoft`) above value (11.5, `ink`; use `inkSoft` when empty).
- Trailing chevron: standard rounded forward chevron icon, 15, `inkSoft`.
- Whole tile is pressable (0.97) and opens the edit sheet for that value. Long values ellipsize; the sheet gives the full value.
- Semantics: one label combining title and current value.

**Tool/info tile**

- Minimum height **46**, continuous corner **12**, fill `soft`, padding **10**.
- Leading icon **17** `ink`, 8 px gap, then two lines: label (10.5, weight 500, `ink`) above value (10, `inkSoft`).
- Optional trailing count/value right-aligned. Use for read-only metadata or compact pickers.
- Semantics: label and value as one sentence (`Label: value`).
- When an unavailable tab is shown, dim it to **40%** and disable it; never hide the tab and let the layout shift.

### 5.4 Fields and inputs

**Standard text field**

- Fill `soft` (no visible border at rest), continuous corner **12–14**, content padding **12–14**.
- Text style `value` (13.5) for compact fields, `body` (15) in sheets.
- Hint uses `inkSoft` at about 70%. Cursor, selection handle and focus underline/outline use `ink`.
- Focus state: a **1.4 px** `ink` outline appears over **160 ms**.
- Hide the character counter. Enforce the maximum length silently; do not truncate mid-grapheme.
- Single-line fields set the keyboard action to Done or Next; multiline fields grow to their max lines and then scroll inside.
- In modal text sheets, autofocus the field and select existing text when the user is replacing a value. Use sentence capitalisation for prose; use no autocorrect for codes/handles/measurements.

**Date and time field**

- Fill `soft`, continuous corner **11**, minimum height **44**, padding **14 horizontal × 10 vertical**.
- When empty: hint label `inkSoft`. When set: value `13.5` `ink`.
- Tap anywhere on the field: open the platform date picker first (sane first/last dates), then the platform time picker.
- Cancelling the date picker leaves the value unchanged. Cancelling the time picker still applies the picked date with the prior time.
- Trailing calendar/clock button: **44 × 44** target, icon **17**, tooltip `Edit date`, semantics label. If a clear action exists, give it a 44 px target and label `Clear date`.
- Show a mixed date-and-time label in local time, not UTC.

**Sheet-based text input**

- Use a bottom sheet when one value needs editing without leaving the page.
- Header: field title (`Field name`) plus optional source badge (`FILE`, `DEFAULT`) in micro style; current value in a soft field; helper/source line in `note`; footer action row.
- Save returns the trimmed value. Turning the entire field blank means "use fallback/default", not "save an empty string", unless the product explicitly supports clearing.
- For fields backed by file data, show a `Use the file` text action when a fallback exists. Hide it and show `Clear` when there is nothing to restore. Never show both.
- Disable Save while empty/no change; keep Cancel available. Dismissing with the keyboard open dismisses only the keyboard on first back press.

### 5.5 Surfaces, chips, cards and rows

**Chips / pills**

- Stadium shape, fill `soft` or `surface`, optional 1 px `hairline` border.
- Padding **8–12 horizontal × 6–8 vertical**; label `micro` or `button` UPPERCASE; icon (optional) 15–17.
- Selected chip: fill `ink`, content `paper`. Press scale 0.98. Disabled chip: 40% opacity.
- Use for filters, status stamps and small grouped actions.

**Cards**

- Radius **16–18**, fill `paper`, `surface` or `soft`, optional 1 px `hairline`, **no shadow**.
- Padding **16–20**; gap between internal blocks **10–14**.
- Title 20–22 tracking -0.4 to -0.6; supporting copy `note` `inkSoft`; leading/trailing icons 17–21.
- If the whole card performs one action, wrap it in the shared press-feedback primitive (0.97) and place its chevron/action at the trailing edge. If the card contains multiple actions, make each child a separate target and do not make the card itself pressable.
- Keep information cards flat. Only previews and floating coach cards carry shadows.

**List rows**

- Minimum height **44**, vertical padding **14–16**, horizontal **20**. Content text 13.5; optional leading tile/circle **34–36** with radius 12; trailing chevron 17 `inkSoft`.
- Divider: 1 px `hairline` aligned with the text edge, not the leading icon.
- Press scale 0.99. No ripple.
- Merge or clear the row's child accessibility labels and provide one composed label (for example `Open item details`), or let child labels merge cleanly. Never read every decorative child.
- Destructive rows use the normal ink palette and a confirmation dialog; do not use bright red text.

**App bar / top bar**

- Height about 56–64 plus safe area. Background `paper`; no shadow; no bottom border unless content scrolls directly beneath it.
- Left: 44 × 44 back/close or none. Center/left title 24 tracking -0.6 with ellipsis. Trailing actions 44 × 44 in a row with 10 px gaps.
- Title changes animate with a short fade/slide (240 ms); page body must not jump when the title length changes.
- Respect window insets so the bar clears the status bar and display cutout.

**Section header**

- Uppercase label in `label` style (`inkSoft`) with tracking 1.6; optional trailing 44 px round action (`add`, `filter`, etc.) with 15–19 px glyph.
- Expandable group header: title 20 tracking -0.4, optional count in `inkSoft`, optional chevron rotating 180 degrees over **200 ms**; use the shared fit-to-width helper on the title when the trailing control leaves little width.
- Keep the label and its controls in one baseline row; do not centre a label above controls.

### 5.6 Bottom sheets, dialogs, snackbars and overlays

**Bottom sheet**

- Use a modal sheet with a transparent barrier and background. Let it expand with its content and stay clear of the keyboard.
- Visual card: `paper`, continuous outer corner radius (the shell radius), top padding **20**, horizontal **16**.
- Respect side and bottom window insets; pad the bottom of the scroll content, not the outside of the sheet.
- Header: title (`title` style, 22, tracking -0.5) and optional uppercase micro badge; optional subtitle `note` `inkSoft`, max 2 lines.
- Footer: equal-width action row, 10 gap. Secondary action is a text action; primary action is the compact primary button. If one action is unavailable, disable it without removing it so the row does not reflow.
- Tap the scrim or press back to dismiss, unless a save/progress operation is locked. Do not add a drag handle unless drag-to-dismiss is implemented.
- Confirm before dismissing unsaved edits.

**Dialog**

- Standard Material dialog with `paper` background, continuous radius, title 22 `ink`, body `note` `inkSoft`.
- Actions right-aligned or in a row: plain text buttons for normal/cancel, and one `marker` compact primary action for the strong/safe action. Destructive confirmation uses the destructive verb as the primary label, not "OK".
- Title poses the question; body gives one or two sentences of consequence.
- Never stack dialogs. Do not mark a dialog non-dismissible unless closing early would lose data or interrupt a critical operation.
- Action dialogs: primary is the direct action, named with a clear verb; secondary is cancel or later; add a tertiary only for details. Never auto-dismiss except on an explicit user action.

**Snackbar**

- Floating snackbar, background `ink`, text `paper`, `note` 13.5, optional action `paper` in `button` style UPPERCASE.
- Hide the current snackbar before showing a new one. Dismiss on route change and on app resume.
- Copy is one short sentence. Use an action (for example `OPEN`, `VIEW`, `RETRY`) only when there is a clear next step. Do not use snackbars for errors the user did not trigger; use an inline message for field errors.
- Place above the safe area and above floating bottom actions; never cover the only primary action.

**Tooltip**

- Every icon-only action has a tooltip. Text is a short verb phrase; it matches the semantics label.
- Use Material defaults for shape, colour and wait time unless a product theme overrides them consistently. Do not put essential instructions only in a tooltip.

**Overlay / coach card**

- Optional coach-mark overlay. Use sparingly, ideally once per user.
- Scrim: `ink` at **55%**. Highlight hole: 7 px padding around the target, radius 20, ring 1.5 px `paper` at **90%**.
- Card: width `min(340, screenWidth - 28)`, fill `ink`, text `paper`, radius **18**, padding **20**, shadow black 22% blur 26 offset (0, 10).
- Content: step counter (micro, `paper` 55%), `Skip` text action on the right, title 22 weight 700, one or two short body sentences at `note` size, optional micro hint, and one pill action in the bottom-right (`NEXT` or `DONE`).
- Scrim blocks taps outside the hole; taps inside the hole pass through to the highlighted control. Finish/Dismiss ends and marks the tour seen; never trap the user.
- Animate the four mask blocks and ring over **280 ms**; use one controller for the whole tour. Re-measure the target on layout; retry twice at 80 ms intervals for late layout, and measure again when the tour ends.
- Only one overlay can exist at a time. Do not show it during startup, permission prompts, progress, or directly after another overlay.

### 5.7 Progress and waiting

- Circular progress: sizes **13, 14, 15, 18, 22**, stroke **1.4** unless noted. Colour depends on background: `marker` on soft/paper, `paper` on ink, `ink` on light marker.
- Local actions show busy state inside the control (spinner replaces or precedes the icon/label). Do not block the whole page for a local action.
- Disable the triggering control at the start of the action, not after it fails. If the action must be blocked for the whole page (save, export, submit or other blocking work), block input over the page and keep the triggered control's busy state visible.
- Do not show a new progress overlay while a route transition is running. Wait for the transition to settle first.
- Prefer no skeleton pulse. If content must load, show a quiet empty/skeleton state only after **500 ms**, and keep it flat and non-animated or use a slow opacity pulse no faster than 1200 ms.
- Minimum busy indicator time: none. Do not add fake delay to "enjoy" a spinner.

---

## 6. Motion and animation

### 6.1 Motion tokens

| Motion | Duration | Curve | Rule |
|---|---|---|---|
| Press scale | 120 ms | ease-out | 0.97 buttons/tiles; 0.98 pills; 0.99 rows |
| Highlight fade | 120 ms | linear | 6% ink overlay follows press |
| Small selection/state | 140–180 ms | ease-out | Chip colour, switch thumb, tab ink, icon choice, opacity |
| Standard control transition | 160–200 ms | ease-out | Container shape/colour, disabled fade, swatch ring |
| Tab indicator | 200 ms | ease-out cubic | Ink pill slides to selected segment |
| Title switch | 240 ms | ease-out cubic | Fade + 4 px vertical slide |
| Panel content fade-through | 240 ms total | ease-out / ease-in | Old content out about 110 ms, short hold, new content in about 110 ms; 4 px drift; fixed container height |
| Standard route push | 320 ms | ease-out cubic | Fade + slide in from 1.8% width; no custom hero |
| Standard route pop | 240 ms | ease-in cubic | Fade + slide out; interactive pop follows platform |
| Large modal/sheet route | 680 ms push / 360 ms pop | ease-out cubic / ease-in cubic | Fade + 5.5% slide for full-screen-feeling overlays |
| Stage/geometry tween | 460 ms | ease-in-out cubic | One layout tween for a changing preview/canvas ratio |
| First reveal | 720 ms | ease-out cubic | 26 px rise + fade, once per page visit; stagger 36 ms per item |
| Pull-spring return | 260 ms | ease-out | Return to rest after a cancelled hold/pull |
| Marquee/ticker | 30 s per loop | linear | Only when content overflows; pause off-screen |
| Optional brand wash | 1100 ms | linear progress | One-shot grain layer; energy `(1 - v)^2`; stop at 0; never loop |

Use shared curves and constants; do not invent new durations per page. If a new transition is needed, start from the nearest token above.

### 6.2 Motion principles

- Motion is short feedback, not decoration. Every animation must explain a change (pressed, selected, opened, moved, busy) or it must be removed.
- No bounce, elastic overshoot, rotation on press or looping attention seekers. The only spring is the return of a cancelled drag/hold.
- One-shot only: page reveals play once per visit and never replay on tab switch, theme switch or keyboard open.
- One persistent loop maximum per page (usually none). Loops/marquees pause or stop when off-screen; all controllers and timers are cancelled in lifecycle cleanup.
- Do not cross-fade live previews. Redraw the preview in place; tween its geometry as one layout; do not re-layout text on every frame.
- During a live canvas tween, avoid expensive filters and high-resolution bitmap rendering until motion settles. Keep bitmap caching off for tiny grid previews; draw the final output once after gestures end.
- Disable controls that would launch a route while a route transition is running. Never stack two pushes from one gesture.
- Respect the system animation scale and reduce-motion setting for any new decorative or long motion. Do not rely on motion alone to communicate state.

### 6.3 First-frame and startup motion

- Do not start an entrance animation before the first frame is painted. Gate on a one-shot post-first-frame callback (after the first frame is drawn), with a fallback timer of **2500 ms** so a missing callback cannot freeze the UI.
- After first paint, a short deliberate wait (about **150 ms**) is acceptable before a page entrance so the OS window transition finishes. Cancel these timers in lifecycle cleanup.
- Do not run an entrance animation on a page that opened while another route or dialog is already on top. Check that the page is the current destination before animating.
- Launch/splash sequences should be plain and short. Do not hold a splash screen just to play an animation; show the first real frame as soon as it is ready.

### 6.4 Fade-safe text and rendering

- Animate opacity/fade on a visual layer that does not clip a text line. If text is inside an opacity transition, place it on a separate drawing layer outside the fading layer or fade a non-text veil/sibling instead.
- Keep at least 1–2 px of vertical padding around text that will be transformed or clipped; never clip to the exact glyph box.
- Never isolate or cache a label in its own bitmap layer while its opacity animates unless the text layer is stable; an unstable bitmap cache can freeze glyphs or clip them.
- Use the shared fit-to-width helper for single-line display text, not an opacity/scale animation on the text itself.
- Do not fade text across two live layouts. If a title changes, switch to the new title after measuring; cross-fade only the final title, not the page body.
- For text inside animated panels, animate the panel's background/size and fade the text with a separate opacity layer. Do not clip glyph descenders.

### 6.5 Scroll behaviour

- Lists use a pixel-snapping scroll helper that keeps scroll positions on whole logical pixels (1:1, no half-pixel drift on high-DPI screens). New touch input takes over immediately; an active snap cancels on touch down.
- Use the shared edge-fade helper instead of hard clipping where content scrolls under a header or out of a fixed panel. Fade in page `paper`, extent about 24–28 px, top and bottom as needed.
- Horizontal strips with more content off-screen show a trailing edge fade and a small chevron hint (17 px `inkSoft`, 24 px area, opacity 160 ms) at the trailing edge. Hide the hint when the end is reached.
- Nested scrolling areas must not fight: outer page scrolls unless a region is explicitly fixed; inner controls scroll only their own content.
- Pull/drag release either completes the action or springs back over 260 ms. Never leave a component halfway between states.
- Do not use scroll-linked parallax, blur changes or continuous frame-callback effects.

---

## 7. Copy, tone and formatting

### 7.1 Voice

- Plain, quiet, specific and short. Write like a careful label on a well-made object, not like an advertisement.
- Prefer one idea per sentence. Use common words. Remove filler (`Please note`, `Oops`, `Simply`, `Just`, `Amazing`).
- No exclamation marks. No emoji in product UI. No jokes in errors, permissions or destructive confirmations.
- Say what the control does, not how it works. `Save changes`, not `Persist edits`.
- British spelling for visible copy (`Colour`, `centre`, `favourites`, `customise`, `recognise`). Pick one spelling variant for the product and keep it.

### 7.2 Capitalisation

| Element | Rule | Example pattern |
|---|---|---|
| Screen titles | Title case or sentence case as a proper name | `Account`, `Edit profile` |
| Dialog titles | Sentence case question or direct title | `Remove this item?` |
| Section labels, eyebrows, field labels | Store natural case; render UPPERCASE | `Look`, `Layout`, `Date` |
| Buttons, chips, text actions | Store natural case; render UPPERCASE | `Save`, `Use the file`, `Open item` |
| Body copy, helper text, errors | Sentence case with full stops | `This file has no date.` |
| Values, names, units | Preserve as entered/data; do not force case | `24°`, `12 × 8`, `1,024 px`, `v2.4` |
| Micro status/badges | UPPERCASE at render time | `FILE`, `CURRENT` |

- Use the ellipsis character `…` for progress/incomplete actions, not three periods. Do not use ellipsis on normal labels.
- Use the multiplication sign `×` with spaces for dimensions (`12 × 8`), the middle dot ` · ` with spaces between metadata items, and the degree sign directly after the number (`24°`).
- Use curly apostrophes in visible prose (`What's` may be stored with a straight apostrophe in code; render as the product prefers consistently). Pick one and keep it.

### 7.3 Labels, hints and errors

- Action labels use verb + object when the object is not obvious: `Choose a file`, `Remove item`, `Use the file`. A bare verb is acceptable when the context is unmistakable (`Save`, `Cancel`, `Done`).
- A button label must match the result: do not label a destructive action `Continue`.
- Hints are one short sentence and explain a format or consequence. Put examples in helper text, not in the hint itself.
- Field errors appear inline under the field in `error` colour at `note` size. Say what is wrong and what to do: `Enter a date in the past.`
- Action errors go in a snackbar or dialog only when the user triggered the action. Lead with the cause; technical details can follow on a second line after a newline, never replace the human message.
- Empty states: say why it is empty and show one next action. No illustrations that push the action off a short screen.
- Permission copy: say which capability is needed and what it enables. If the OS has blocked the permission, the action opens app settings; do not promise a system prompt will appear.
- Confirmation copy: title asks the question; body states the consequence; primary button repeats the verb; cancel is `Cancel`.

### 7.4 Formats and data display

- Metadata separators: single space, middle dot, single space (` · `). Do not use pipes, slashes or commas for this list.
- Dates in full form: `d Month yyyy · HH:mm` in 24-hour local time (`3 August 2026 · 14:05`). Short date: `Month d` (`August 3`). Year: four digits. Weekday: full name (`Saturday`). Do not convert a stored timestamp to another timezone unless the product explicitly promises it.
- Metadata lists: keep the product's declared field order, omit missing parts, and join with ` · `. If no parts exist, use one short fallback defined by the product (for example `No details`), never an empty string.
- Numeric formatting: round to a whole number when within 0.05 of an integer, otherwise one decimal. Keep units attached to the value with a non-breaking space where possible (`50 mm`), except symbols such as `°` that sit directly after the number (`24°`). Do not pad numbers with trailing `.0`.
- File sizes: bytes under 1024 show `B`; otherwise binary units `KB`, `MB`, `GB`, one decimal place for values under 100 and no trailing `.0` for whole numbers.
- Counts: digits for numbers; write `1` not `one` where the digit helps scanning. Use `No …` for zero states (`No favourites yet`).
- Identifiers, file names, URLs and technical values use the platform mono face if available; do not force uppercase on case-sensitive data.
- Truncate single-line names with an ellipsis, but keep the full value available in a detail sheet, tooltip or semantics label.

### 7.5 Semantics copy

- Every icon-only action has a tooltip and a semantics label built from the same verb phrase.
- Selection controls announce role and state: button/tab, selected, toggled, enabled/disabled. Do not rely on colour, ring or check mark alone.
- Composite rows (leading icon + title + value + chevron) expose one combined label. Decorative glyphs are excluded.
- Do not include colour names as the only difference (`Red`); pair with a label or position.
- Progress labels use `busyLabel` when present; otherwise keep the idle label and expose busy state through semantics.

---

## 8. States, interaction, accessibility and resilience

### 8.1 Every element must define its states

| State | Rule |
|---|---|
| Default | Resting fill, border, text colour and icon from the palette tokens |
| Pressed | Press scale + 6% ink highlight; no ripple/ink indication; release cancels cleanly |
| Focused | Visible `ink` 1.4 px outline or equivalent high-contrast focus ring for keyboard/accessibility focus |
| Disabled | No active click handler; documented dimming (typically 40%, 35% for floating actions, 45% for primary fill); never looks pressable |
| Selected | Ink fill/paper content, or ring/check/thumb; never colour-only; accessibility state says selected |
| Busy | Control stays in place; shows spinner/label swap; ignores repeat taps; page may be locked for blocking work |
| Error | Inline message near the cause or an error dialog/snackbar for direct actions; does not erase user input |
| Empty | Short explanation plus one next action if an action is possible; no dead end |
| Dirty/unsaved | Dirty marker or enabled Reset/Save as appropriate; leaving asks before discarding |

If an element can enter a busy state, its idle, busy and failure states must be designed before it is coded.

### 8.2 Guards and async safety

- Direct actions (save, share, delete, purchase, submit) guard against double entry. Lock at the start of the attempt; release in `finally` on failure or cancellation.
- Capture the values needed by an async job before the first suspension point. Never read destroyed controllers or UI state after a suspension point.
- After any suspension point, check that the screen or controller is still alive before updating UI, showing a snackbar/dialog, or touching a view reference. Tie work to lifecycle-aware scopes (for example a ViewModel or lifecycle scope in Kotlin).
- Cancel pickers, subscriptions, timers and animations in lifecycle cleanup (`onDestroy`, `onCleared` or scope cancellation). Fire-and-forget tasks must handle their own errors so no unhandled exception escapes.
- Cancelling a system picker or permission prompt is not an error. Return quietly.
- A failed direct action preserves the user's data and allows a retry. A cancelled or failed background job stays silent.
- Do not show a new dialog/snackbar/route when the page is no longer current. Queue nothing silently; show the result on the page the user returns to.
- Background work must not hold a page lock forever. Add a timeout or clear failure path for network or other background work.

### 8.3 Undo, reset and dirty state

- Mark a state dirty only when the rendered result differs from its baseline. Any text, style, geometry or data edit that changes output counts.
- Undo stack: push one snapshot per completed user edit, never per slider/frame tick. Skip identical snapshots. Cap history (for example 50 snapshots); drop the oldest.
- Reset is one undoable step. It restores the baseline for every editable property, but does not silently change the user's current navigation context (for example, it keeps the current tool/category unless explicitly part of reset).
- Disable Undo/Reset when there is nothing to undo/reset. Do not show a confirmation for undo; do confirm destructive exits with unsaved changes.
- Save/share use a snapshot of the current state so later edits cannot change the in-flight result.
- Do not persist drafts automatically unless the product promises it. If drafts are persisted, version the stored payload and tolerate corrupt/old data by falling back to defaults.

### 8.4 Navigation, overlays and keyboard

- One modal surface at a time: sheet, dialog or coach overlay. Never stack two dialogs or two sheets.
- Back closes the top overlay first. If no overlay exists, back follows the route stack. Intercept back only when unsaved edits or a locked operation require it, and explain why in a dialog.
- Tapping the scrim dismisses a sheet/dialog unless the operation is blocking or closing would lose unsaved data.
- Disable or guard route launches while a push/pop is in progress. Read router state at call time so a double tap cannot push the same destination twice.
- Keyboard: sheets scroll so the focused field stays visible; bottom padding includes the keyboard inset; first back press dismisses the keyboard, second closes the sheet. Do not let the keyboard cover the primary action.
- Restore the scroll position when returning to a preserved tab/page. Clear text-field focus when navigating away to avoid reopening the keyboard on return.
- Deep links and restore flows must land on a valid state: if a target no longer exists, fall back to the nearest parent and explain only if the user would be confused.

### 8.5 Accessibility

- Contrast: body text and essential labels must meet WCAG AA (4.5:1 for normal text, 3:1 for large text/icons needed to understand the control). Core token pairs pass on intended surfaces: `ink` on `paper` (21:1), `inkSoft` on `paper` (~5.7:1 light, ~7.5:1 dark), `paper` on `ink` (21:1), `ink` on `marker` (>12:1), `inkSoft` on `soft` (~5:1 light, ~6:1 dark). Always verify custom/image-derived colours.
- Touch targets: at least 44 × 44 px, even if the visible glyph or dot is smaller. Keep 8 px minimum between independent targets.
- Text scaling: support system text scale up to 200%. Body, notes and dialogs wrap or scroll instead of clipping. Single-line display/controls may use the shared fit-to-width helper only when scaling down is acceptable; never disable text scaling globally.
- Semantics: every actionable element is a button/tab/switch/link; icon-only actions have both tooltip and label; selection states are exposed; composite rows merge into one useful label; decorative images/icons are excluded.
- Reading order follows visual order. Do not place a visually hidden duplicate in front of its visible copy.
- Do not use colour alone for selection, error, missing data or status. Pair with fill, border, ring, icon, text or state description.
- Size and orientation: support 320 px-wide screens and short landscape phones without clipping. Respect window insets for cutouts, status bars and navigation bars.
- Motion: do not rely on animation for meaning; keep transitions short; honour platform reduce-motion for new decorative motion.

### 8.6 Platform, performance and privacy rules

- Android (Kotlin) shell: draw edge to edge with transparent status/navigation bars and set system-bar icon brightness from the current page brightness. Update the system-bar appearance per screen; do not leave a stale light/dark setting.
- Apply the explicit palette and colour roles; disable Material 3 dynamic/tinted colours and surfaces. Use the shared continuous-corner shape helper rather than default Material rounded shapes.
- Bundle all fonts and licences locally. Do not load fonts at runtime. Keep network use limited to explicit product features; never call the network for core shell UI.
- Request permissions just-in-time from the action that needs them. If permanently denied, route the user to system settings with clear copy. Do not request permissions during startup.
- Keep secrets and personal data out of logs and crash text. Do not send media or metadata to a server unless the feature clearly asks and the user consents.
- Update only the affected UI parts/state. Keep controllers, listeners and animation callbacks outside render/layout paths; cancel them in lifecycle cleanup. Do not animate large scroll lists; keep bitmap caching off for tiny previews.
- Cache decoded images and previews at sensible sizes; avoid decoding full-resolution images into small thumbnails. Release large byte buffers when leaving a page.
- Keep routes and overlays reachable with the keyboard and accessibility focus. A hidden route or invisible barrier is a bug.
- Use system back/escape conventions. Do not override the platform back gesture for cosmetic reasons.

---

## 9. Build checklists

### 9.1 New component checklist

- [ ] Uses only palette tokens and type scale styles (no one-off colours/sizes).
- [ ] Continuous corners from the shared helper; nested radii computed from outer radius minus gap.
- [ ] At least 44 × 44 hit target for every interactive area.
- [ ] Press scale + 6% ink highlight; no ripple; disabled ignores input.
- [ ] Default, pressed, focused, disabled, selected, busy and error states defined as needed.
- [ ] Busy state stays in place; repeat taps are guarded.
- [ ] One clear semantic role, label and state; icon-only controls have tooltip.
- [ ] Text wraps, ellipsizes or fits without clipping at 320 px and 200% text scale.
- [ ] Colour is not the only signal for state.
- [ ] Motion uses the standard tokens; no bounce; one-shot only.
- [ ] Copy follows tone and capitalisation rules; one idea per sentence.
- [ ] Sits on opaque paper/surface/soft fills; no shadow unless it is a preview or floating coach card.
- [ ] Works in light and dark themes.

### 9.2 New screen checklist

- [ ] The main content is the clear focus; the shell stays neutral.
- [ ] Uses the standard page gutter, section rhythm and reading width.
- [ ] Works at 320 px wide, at common phone sizes and in short landscape.
- [ ] Uses a single column unless width and height justify side-by-side; grids choose columns from panel width.
- [ ] Fixed live content never moves when controls scroll; panel height stays stable when tabs switch.
- [ ] Top/action bars use 44 px controls and clear the safe areas.
- [ ] Loading, empty, error, busy, disabled and unsaved states exist where relevant.
- [ ] Direct actions answer with snackbar/dialog/visible state; background failures are quiet.
- [ ] Back and scrim behaviour follow section 8.4; overlays do not stack.
- [ ] First entrance plays once after first paint; no animation on a covered route.
- [ ] All text passes contrast checks and does not clip at large text sizes.
- [ ] No screen-specific custom colour, font, curve or shadow was added.

### 9.3 Forbidden list

- No ripple/ink indication, default purple seed, dynamic colour or tinted grey surfaces.
- No gradient buttons, glass cards, neon glows, page/card shadows or coloured page backgrounds.
- No new accent colour beside `marker`; no semantic error colour used as decoration.
- No ordinary circular corner radius on primary shell surfaces when the continuous-corner shape helper exists.
- No animation longer than 720 ms for UI feedback; no bouncing; no automatic carousel; no looping attention seekers.
- No cross-fading previews, per-tick text layout or half-pixel scroll drift.
- No hidden primary actions, stacked dialogs/sheets, double-tap navigation, or non-dismissible dialogs without a blocking reason.
- No exclamation marks, emoji, jargon, blame words (`Invalid input`) or technical dumps without a human first line.
- No colour-only state, glyph-only icon control without a label, or target smaller than 44 × 44.
- No copying another app's screens, layouts, brand marks or product copy. Build new UI from the element rules above.

### 9.4 When no rule covers a new element

1. Start from the nearest component family in section 5.
2. Use existing tokens for colour, type, radius, spacing, motion and state.
3. Prefer composition over a new primitive: shared press-feedback primitive + surface + standard text/icon.
4. Add the new rule to the design-system notes only if it is reusable. Do not fork a one-off style for a single screen.
5. If a product requirement conflicts with a rule, name the conflict and choose the smallest exception; do not silently break the system.
