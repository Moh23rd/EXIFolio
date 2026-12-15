# General UI/UX Rules

**Scope:** reusable rules for interface elements, states, motion and copy in any Kotlin Android app.

**Platform:** Android with Kotlin. The rules work with Jetpack Compose or Android Views.

**Not included:** app-specific screens, page layouts, product copy or brand styles.

This is a baseline, not a fixed visual style. If the app already has a theme, design system or component library, use its tokens and components first. If it does not, define the tokens in section 1 before building elements. Values in ranges are starting points. When a rule conflicts with the platform, accessibility or the app's brand, follow the platform or brand and tell the user which rule you did not follow.

Do not copy another app's screens, layouts, brand marks or product copy. Build new UI from these element rules.

---

## 1. Tokens and foundations

### 1.1 Colour

- Define colour roles as semantic tokens: `background`, `surface`, `surfaceMuted`, `onBackground`, `onSurface`, `onSurfaceMuted`, `primary`, `onPrimary`, `outline`, `error`, `onError`. Keep hex values in the theme, not in components.
- Support light and dark themes unless the app has a clear single-theme identity. Follow the system theme when both exist. Test every screen and state in each theme. Dark themes use dark neutral surfaces, not inverted light colours.
- Meet WCAG AA contrast: 4.5:1 for normal text, and 3:1 for large text, icons, controls and focus indicators. Check custom and image backgrounds. Put text on a solid surface or scrim when contrast is not guaranteed.
- Use one accent colour for primary actions, selection and emphasis. Reserve error colour for errors and destructive actions. Do not use colour as the only signal for state, selection or error.
- Keep content surfaces opaque enough to read. Avoid decorative gradients, glass, blur behind text and loud glows.
- Follow the project's colour roles when it uses a theme such as Material. Keep dynamic colour only if the brand allows it.
- Define a disabled token. Disabled controls must be clearly different but still readable enough to understand.

### 1.2 Typography

| Role | Starting size | Use |
|---|---|---|
| Display | 28–40sp | Short hero or main headline; line height 1.1–1.2 |
| Headline | 22–28sp | Screen or section title; line height 1.2 |
| Title | 18–22sp | Card, dialog or list title; line height 1.25 |
| Body | 14–16sp | Paragraphs, inputs and long text; line height 1.4–1.6 |
| Label | 12–14sp | Buttons, tabs and field labels; line height 1.2–1.4 |
| Caption | 12–13sp | Helper text, metadata and stamps; line height 1.3–1.5 |

- Use one font family, or one for headings and one for body text. Use system or bundled fonts. Do not fetch fonts from the network for core UI.
- Use sp for text. Do not set readable text below 12sp. Follow the app's existing type scale when it has one.
- Use two or three font weights. Build hierarchy with size, weight and colour, not with many fonts or tight tracking.
- Support system font scaling up to 200%. Let text wrap or scroll, and avoid fixed heights for text containers. Do not disable font scaling.
- Single-line labels may end with an ellipsis, but keep the full value available on another surface or in the accessibility label. Never clip glyphs.
- Sentence case is a safe default. Keep one capitalisation style across the app. Short labels may use uppercase only when the brand defines it.
- Left-align body text. Do not justify text. Centre only short headings or empty-state copy.
- Limit long text columns to about 600–720dp on wide screens.
- Use tabular figures for numbers that align in columns. Format dates, times, numbers and units for the user's locale.

### 1.3 Spacing, layout and shape

- Use a 4dp or 8dp spacing system. Common steps: 4, 8, 12, 16, 24, 32 and 48dp. Start screens with about 16dp horizontal padding (12dp on compact screens, 24dp on wide screens).
- Group related items with 4–12dp. Separate groups with 16–24dp and major sections with 24–32dp. Keep spacing consistent across screens. Use the app's spacing tokens when they exist.
- Build layouts from available width and height, not from device names. Default to one column. Add columns or side-by-side panels only when width allows. Cap content width on large screens.
- Support 320dp-wide screens, large text, landscape, tablets, foldables and split-screen windows without clipping. Let content scroll when height is short.
- Respect window insets: status bars, navigation bars, display cutouts, gesture areas and the keyboard. Content and controls must not sit under them. Use edge-to-edge when the target SDK or theme requires it, and pad content safely.
- Use a small shape scale: small 8dp, medium 12dp, large 16–24dp, and full pill. Use shapes from the theme. A nested corner radius is the outer radius minus the padding, not less than zero. Do not mix random corner values.
- Use touch targets of at least 48 × 48dp, never below 44 × 44dp. Keep at least 8dp between separate targets. A small icon or dot can sit inside a larger hit area.
- Do not set fixed heights or widths on text controls. Use minimum heights and wrap content so larger text does not clip.
- Give each screen one clear main focus. Avoid dense layouts with many competing actions.

### 1.4 Elevation and surfaces

- Use consistent levels: page background, flat cards or sections, and floating controls, menus, dialogs, sheets and snackbars. Overlays sit above a scrim.
- Keep cards and sections flat by default. Separate them with spacing, a surface fill or a 1dp hairline border. Do not add shadows to every container.
- Use a consistent shadow or tonal elevation for floating elements. Use platform defaults for dialogs, menus and sheets when they fit the app.
- Do not rely on shadow alone to show a boundary. Pair it with a surface colour or outline. Keep one elevation scale across the app.

### 1.5 Icons

- Use one icon family and one style, such as Material icons, Material Symbols or the project set. Keep stroke weight, fill style and optical size consistent.
- Use 20–24dp icons for controls. Use 16–18dp only for compact metadata or chips, and never below 16dp. Keep the touch target larger than the icon.
- Use familiar icons for common actions: back, close, search, menu, add, edit, delete, settings and share. Pair an icon with a text label when the action is not obvious. Do not invent unclear symbols.
- Icon-only controls need an accessibility label and a tooltip on long-press or hover where the platform supports it. Decorative icons get no accessibility label.
- Do not use emoji as UI icons. Auto-mirror directional icons, such as back and next, in right-to-left layouts.

---

## 2. Interaction and states

- Every interactive element must define the states it can enter before coding: default, pressed, focused, disabled, selected or checked, busy and error.
- Use one press-feedback style across the app: the platform ripple or state layer, or one custom overlay or scale. Do not mix both or stack them.
- Press feedback starts on touch down, cancels when the user drags or scrolls away, and releases cleanly. It must not move the surrounding layout.
- Disabled controls ignore input, show a clear disabled style and give no press feedback. Do not dim them so far that they become unreadable.
- Show a visible focus indicator for keyboard, D-pad and switch access. Focus moves in visual order. A modal keeps focus inside it and returns focus to the trigger when it closes.
- Prevent double taps on direct actions such as save, send, submit, delete and purchase. Lock or disable the control at the start, show a busy state, and release it on failure. Ignore repeated navigation while a screen transition is in progress.
- Keep a busy control in place and show progress inside or near it. For blocking work, block conflicting input but keep the triggered control visible. Do not block the whole screen for a small local action.
- Do not use fake delays to show a spinner. Background work stays quiet unless a failure needs the user to act.
- Never make an essential action available only through long-press, swipe, double-tap or hover. Provide a visible control for it.
- Use haptics or sound only as extra feedback, never as the only signal.
- Preserve user input and scroll state after errors, refreshes and configuration changes where practical.

---

## 3. Components

### 3.1 Buttons and actions

- Use a clear hierarchy: one filled primary action per group or screen, secondary options such as tonal, outlined or text buttons, and a distinct destructive style. Avoid two competing primary buttons.
- Primary and secondary buttons are usually 48–56dp high. A compact button may be 40dp high if its hit area stays at least 48dp. Use 16–24dp horizontal padding and a shape from the theme.
- Keep labels short and specific. Use a verb or verb plus object: `Save changes`, `Delete file`, `Add item`. The label must match the result. Avoid vague labels such as `OK` or `Submit` when a clear verb exists.
- In dialog actions, name the result. A destructive confirmation repeats the destructive verb, such as `Delete`, not `OK`.
- Full-width buttons suit a main form action on a phone. Do not stretch every small action across the screen.
- While busy, keep the button in place and its width stable. Show a small spinner with a busy label or keep the label visible, and block repeat taps. On failure, restore the control and show the error.
- Icon buttons need a 48dp target, a 20–24dp icon, an accessibility label and a tooltip. Toggle icon buttons must show their selected state.
- Use a floating action button for the main action on a screen, usually one per screen. Do not let it cover content, primary actions, the keyboard or system bars. Use an extended floating button with text when the icon is not clear enough.
- Inline text actions still need a comfortable touch target. Underline them or use clear link styling so colour is not the only cue.
- Separate destructive actions from normal actions so a mis-tap is less likely.

### 3.2 Inputs and forms

- Always show a visible label. Do not use placeholder text as the label. Placeholders may show an example or format.
- Put helper text below the field when needed. Show an error below the field in error style with a non-colour cue such as an icon or border, and say what is wrong and how to fix it.
- Preserve the entered value after an error. Validate on blur or submit unless live validation clearly helps, such as for a password rule.
- Use the right keyboard type, autofill hint, capitalisation and input action. `Next` moves to the next field; `Done`, `Search`, `Go` or `Send` matches the task.
- Use single-line fields for short values and multiline fields for long text. Let multiline fields grow to a sensible limit and then scroll.
- If a field has a length limit, show a counter near the limit or explain the rule. Do not silently discard user text.
- Use a platform picker or a clear menu for dates, times and option lists when it prevents typing errors. Format values for the user's locale.
- Give clear and remove actions an accessibility label and a full touch target. Disabled and read-only fields must look different from editable fields.
- Keep the focused field and primary action visible above the keyboard. Move or resize content when the keyboard opens.
- Put form actions near the fields. Do not disable submit without explaining what is missing; validate on attempt and show clear errors instead.
- On submit failure, keep all input, focus or scroll to the first error, and show a summary near the action when several fields fail.
- During submit, block repeat taps and show a busy state. Do not clear the form on failure.

### 3.3 Selection controls

- Use checkboxes for multiple choices and radios for one choice in a form. Use a switch for a setting that takes effect immediately. Use segmented controls or tabs for two to five related views or options, and chips for filters, options or status labels.
- Use a menu or dropdown for longer option lists. Follow the platform control unless the brand has a complete custom version.
- Let the whole label or row toggle the control. Keep at least a 48dp target and group related controls under a clear group label.
- Show selection with a check, thumb, fill, border or text, not colour alone. Expose the selected or checked state to accessibility services.
- Keep disabled options visible when their presence explains the screen. Give them a clear disabled style and ignore taps.
- Use sensible defaults. Never pre-select a destructive option.
- A removable chip needs a clear remove action with a label, not a tiny icon-only target. Segmented labels must not clip when text grows.

### 3.4 Cards, lists and empty states

- Cards group related content. Use consistent padding, usually 12–24dp, and spacing between inner blocks. Keep cards flat unless they are floating surfaces. Do not nest cards without a clear need.
- If a card runs one action, the whole card may be tappable with a visible cue such as a chevron. If a card holds several controls, make only those controls tappable, not the whole card.
- List rows are at least 48dp high; two-line rows are usually 56–72dp. Use a clear title, optional supporting text and optional leading or trailing elements. Add a chevron only when the row opens another screen.
- Keep dividers subtle and aligned with the text. Show the current or selected row with a clear state, not colour alone.
- Swipe actions are shortcuts only. Always provide a visible or accessible alternative. Never make delete or other important actions swipe-only.
- Long-press may open a secondary menu, but never hide the only way to do a primary task there.
- Badges show short counts or status. Include the count or state in the accessibility label. Do not use a red dot alone.
- Avatars need a fallback such as initials and a description when the image carries meaning.
- Empty states say why the screen is empty and offer one clear next step when possible. Keep them short. Do not let a large illustration push the action off a small screen.
- Avoid flashing an empty state before the first load finishes. Show a quiet loading state after a short wait, and preserve existing content during refresh. Errors need a clear message and a retry action when recovery is possible.

### 3.5 Navigation and bars

- Use a top app bar with a clear title, a standard 48dp back or menu control, and up to a few 48dp trailing actions with 4–8dp spacing. Keep the title on one line with an ellipsis. Do not hide all actions in an overflow menu.
- Use the standard back arrow for navigation. Use a close icon for dismissing a modal or overlay. Do not make the two icons do the same job.
- Keep the top bar flat. Add a border only when content scrolls directly under it. Respect the status bar, cutout and toolbar insets.
- Use a bottom navigation bar for three to five top-level destinations. Show icons with text labels and a clear selected state. Do not use it for actions or for a single destination. On wide screens, use a navigation rail, drawer or another adaptive pattern when a bottom bar would stretch too far.
- Use tabs for two to five sibling views. Keep tab labels visible and preserve scroll position for each tab. Swiping between tabs is optional, not required.
- Use a drawer for many top-level destinations. It needs accessible labels, a clear trigger and proper focus handling. Close it after a selection.
- Follow the platform back button and back gesture. Close the top modal first. Ask before discarding unsaved changes. Do not intercept back for ads, rating prompts or other cosmetic reasons.
- Deep links and restored screens must open a valid state. If the target is gone, fall back to a sensible parent screen and explain only when needed.

### 3.6 Dialogs, sheets, menus and snackbars

- Use a dialog for a short decision or confirmation. Use a bottom sheet for a short contextual task or form. Use a full screen for a complex form. Do not put long scrollable content in a dialog.
- Show one modal at a time. Never stack dialogs or sheets. Make the purpose clear in the title, use a scrim, and provide a clear dismiss path.
- Do not make a dialog non-dismissible unless closing it would lose data or interrupt work that must finish. Ask before discarding unsaved edits.
- Dialog actions are clear and few: one primary action, a cancel or dismiss action, and a destructive action only when needed. Destructive actions use explicit text and destructive styling. Do not auto-dismiss except after a user action.
- Size dialogs and sheets to their content, with a maximum height and inner scrolling. Keep actions visible above the keyboard and system bars. Return focus to the trigger after closing.
- Bottom sheets still work with drag-to-dismiss when they show a drag handle. If a sheet cannot be dragged, do not show a handle. Pad the inside of scrollable content for insets and the keyboard.
- Menus hold a short list of contextual actions. Open them from the control that owns them, close after a choice, keep them inside the screen, and separate destructive items.
- Snackbars give brief feedback for a direct action, with one optional action such as `Undo` or `Retry`. They are not for form errors, critical decisions or long messages. Show one at a time, dismiss on navigation, and place them above bars, insets and the keyboard without covering the primary action.
- Keep a snackbar visible long enough to read and use its action. Announce it to accessibility services without interrupting the user.

### 3.7 Tooltips, progress and onboarding

- Icon-only controls need a tooltip on long-press or hover where supported, with the same wording as the accessibility label. Keep tooltip text to a short verb phrase. Never put essential instructions only in a tooltip.
- Show loading feedback if work takes more than about 300–500ms. Use a local indicator inside or near the control for local work. Use a screen-level indicator only when the whole screen is blocked. Use a determinate bar when progress is known.
- Keep layout stable during loading. Skeletons or placeholders should match the final layout. Do not use fake delays or minimum spinner times.
- Loading and failure states must let the user recover. Preserve their input and provide a retry when it can succeed.
- Coach marks or onboarding tours are optional. Use them only when first-run guidance is truly needed. Keep them short, one at a time, always dismissible, and never over a critical task, permission prompt, error or startup screen.
- Provide `Skip` or `Close` on every onboarding step. Remember the dismissal. Do not auto-advance tours or carousels. Do not hold a splash screen to play an animation.

---

## 4. Motion and animation

- Use motion to explain a change: feedback, selection, opening, closing or progress. If an animation does not explain a change, remove it.
- Keep durations short. Use about 100–150ms for press and small state feedback, 150–250ms for small fades and moves, and 200–300ms for screen or modal transitions. Use platform defaults where they fit. Rare large-surface transitions should stay under about 400ms.
- Never make the user wait for an animation before they can interact. Content can load while an entrance animation runs.
- Use the platform's standard easing. Ease out for entering or settling motion and ease in for exiting motion. Avoid bounce, elastic overshoot and wobble except a small spring back after a cancelled gesture.
- Animate alpha, scale, translation and colour instead of width, height and layout. Avoid animating long lists, huge images or heavy blur. Do not use continuous scroll-linked effects that hurt performance or readability.
- Play an entrance animation once per screen visit, after the first frame is ready. Do not replay it on tab switches, back navigation, theme changes or configuration changes. Do not animate a screen that is covered or in the background.
- Show real content quickly. Do not hold a splash screen for decorative motion.
- Guard route changes while a transition runs. Do not allow one gesture to push or open the same destination twice.
- Respect the system animation scale and reduce-motion setting. Show state changes without motion when needed. Never rely on motion alone to show state.
- Cancel animations, timers and animation listeners when the screen or lifecycle ends. Keep one or zero continuous loops per screen, and stop loops when they are off-screen.

---

## 5. Copy and formatting

### 5.1 Voice and labels

- Write plain, short, specific copy in the active voice. One idea per sentence. Use common words. Remove filler such as `Please note`, `Simply`, `Just` and `Amazing`.
- No exclamation marks or emoji in errors, permissions or destructive confirmations. Avoid jokes in serious messages and avoid blame such as `Invalid input`.
- Say what the control does. Use `Save changes`, not `Persist edits`. Use the same word for the same concept everywhere.
- Choose one spelling variant and one capitalisation style for the app, and keep them. Sentence case is a safe default. Uppercase short labels only when the brand defines it.
- Button labels start with a clear verb. Add the object when it is not clear from context: `Save`, `Choose a file`, `Delete item`. The label must match the result.
- Keep the app's visible text in string resources. Use plural resources and named placeholders instead of joining sentences in code.

### 5.2 Messages and states

- Field errors appear inline under the field. Say what is wrong and what to do: `Enter a date in the past.` Errors must not erase the entered value.
- Direct action errors go in a snackbar, dialog or inline message near the action. Lead with the cause and a next step. Technical details may follow as secondary text, never as the only message.
- Background failures stay silent unless the user needs to act. Cancelling a picker or permission prompt is not an error.
- Confirmations: the title asks the question, the body states the consequence, the primary button repeats the action verb, and cancel says `Cancel`.
- Empty states say why the screen is empty and show one next action when possible. Keep them useful on a short screen.
- Permission copy says which capability is needed and what it enables. Request it from the action that needs it. If the system blocks it permanently, explain and offer the app settings path.
- Use `…` for actions in progress or incomplete states, not three periods. Do not put an ellipsis on normal labels.
- Use locale-aware dates, times, numbers, currency and units. Use local time unless the product explicitly promises another zone. Do not hard-code date formats.
- Keep units attached to values, use tabular figures for aligned numbers, and avoid unnecessary decimals. Use a mono style only for technical values, identifiers, file names or code, and never force uppercase on case-sensitive data.
- Truncate single-line names with an ellipsis, but keep the full value available in a detail view, tooltip or accessibility label.

### 5.3 Accessibility copy

- Every icon-only action needs an accessible label and a tooltip built from the same verb phrase. For example: `Close`, `Delete item`, `Open settings`.
- A form field needs a label, and its hint or error must be linked to that field. Do not use placeholder text as the only label.
- Selection controls announce their role and state, such as selected, checked, on or off. Do not rely on colour, rings or check marks alone.
- Composite rows such as icon, title, value and chevron expose one useful label, or clean child labels without repeating decorative text.
- Do not use a colour name as the only difference between options. Pair it with a name, pattern or label.
- Progress and busy controls keep a clear label and expose their busy state. Do not change the label so often that screen readers repeat the same message.

---

## 6. Accessibility

- Meet WCAG AA contrast: 4.5:1 for normal text and 3:1 for large text, icons, control boundaries and focus indicators. Check every theme, state and custom background.
- Do not use colour alone for selection, errors, status, missing data or required fields. Pair colour with text, a border, icon, fill or state description.
- Use touch targets of at least 48 × 48dp, never below 44 × 44dp, with at least 8dp between separate targets.
- Support system text scaling up to 200%. Text must wrap, scroll or ellipsize without clipping. Do not disable font scaling globally. Avoid fixed-size text containers.
- Give every control the correct accessibility role: button, tab, checkbox, radio, switch, link or text field. Expose its label and state, including disabled, selected, checked, expanded, busy and error.
- Give meaningful images and icons an accessibility label. Hide decorative images and icons from accessibility services.
- Mark screen titles and section headings as headings when the platform supports it. Keep reading and focus order aligned with the visual order.
- Keep focus inside a modal while it is open, and return focus to the trigger when it closes. Show a visible focus indicator for keyboard, D-pad and switch access.
- Announce important status changes, snackbars and loading results politely without interrupting. Do not spam announcements on every small update.
- All actions must work with TalkBack, keyboard, D-pad and switch access. Do not make gestures the only way to do a task.
- Provide captions or transcripts for speech in media when the app includes media. Avoid autoplaying audio or video. Avoid flashing more than three times per second.
- Respect reduce-motion settings. Do not rely on animation to explain state. Test the app in light and dark themes, with large text, with TalkBack, and on a small screen.

---

## 7. Android platform and resilience

- Follow the project's Kotlin and Android setup, theme, architecture and libraries. Use Jetpack Compose or Android Views as the project uses. Prefer standard platform components before custom ones. Do not add a large library for a basic element without a clear need.
- Respect window insets for status bars, navigation bars, cutouts, gesture areas and the keyboard. Set system-bar icon contrast to match the screen background. Support gesture and button navigation, portrait and landscape, resizing, split-screen and foldables where the app allows them.
- Do not lock orientation without a product reason. Let layouts respond to available space.
- Keep UI state across configuration changes. Store screen state with `ViewModel`, `SavedStateHandle`, `rememberSaveable` or the project's equivalent. Preserve form input, scroll position and selection where expected.
- Cancel coroutines, listeners, animations and timers when the screen or lifecycle ends. Do not update UI after the screen is gone. Do not leak Activity or View references. Use an application context where a long-lived object needs a context.
- Do not block the main thread with file, database or network work. Run it on a background dispatcher or worker and return results safely to the UI.
- Give direct actions a clear busy state and a recoverable error. Keep user data on failure. Do not lock a screen forever; add a timeout or failure path for network work. Handle offline states when the app uses the network.
- Request permissions only when an action needs them. Explain the capability and what it enables. Handle denial and permanent denial with a clear path to app settings. Do not ask for permissions at startup.
- Keep secrets and personal data out of logs. Collect and send only the data the feature needs. Use secure storage for tokens and sensitive values. Ask for consent before sending private data or media.
- Use lazy lists for long content and stable item keys. Avoid heavy work in item binding, composition or drawing. Decode and cache images at the size they are shown. Release large buffers when leaving a screen.
- Keep animations light. Avoid huge blur layers, heavy shadows and continuous work that drains the battery.
- Use string and plural resources so the app can be translated. Allow text to grow in other languages. Support right-to-left layout and mirror direction-sensitive icons.
- Keep deep links, notifications and restored state landing on a valid screen. If the target is gone, fall back to a safe parent. Do not leave the user on a blank screen.

---

## 8. Checklists and fallback

### 8.1 New element checklist

- [ ] Uses theme tokens for colour, type, spacing, shape and elevation.
- [ ] All needed states are defined: default, pressed, focused, disabled, selected, busy and error.
- [ ] Touch target is at least 48 × 48dp, never below 44 × 44dp.
- [ ] Text and controls meet contrast requirements in light and dark themes.
- [ ] Text scales up to 200% without clipping, overlap or lost actions.
- [ ] Control has a clear role, label and state for accessibility.
- [ ] Icon-only controls have a tooltip and an accessibility label.
- [ ] State is not shown by colour alone.
- [ ] Direct actions block double taps and show a busy state.
- [ ] Motion is short, purposeful and follows reduce-motion settings.
- [ ] Copy is clear, short, localised and stored in string resources.

### 8.2 New screen checklist

- [ ] Main content has one clear focus and the layout is not cluttered.
- [ ] Content sits inside window insets and stays clear of bars, cutouts and the keyboard.
- [ ] Back, close and system navigation follow section 3.5 and section 7.
- [ ] Loading, empty, error and offline states exist where they apply.
- [ ] Works at 320dp wide, in landscape, at large text size and on wider screens.
- [ ] Primary actions remain visible and reachable on short screens.
- [ ] Forms preserve input after errors and configuration changes.
- [ ] Dialogs and sheets do not stack and can be dismissed safely.
- [ ] Permissions are requested only from the action that needs them.
- [ ] No placeholder text, hard-coded visible strings or one-off colours remain.
- [ ] The screen works without copying another app's layout, brand or copy.

### 8.3 When no rule covers a new element

1. Use existing tokens and components from the project first.
2. Start from the nearest standard platform component or component family in section 3.
3. Compose the element from simple, accessible parts before adding a new custom control.
4. Define its states, touch target, contrast, accessibility label and keyboard behaviour.
5. If a requirement conflicts with the platform, accessibility or the app's brand, follow the platform and accessibility needs, make the smallest exception, and tell the user which rule you did not follow.
6. Do not invent a one-off style for one screen. Add a new reusable rule only when the element will be reused.
