WordShift — Responsive layout rule spec
Status: DRAFT, for the product owner to send to the coding agent.
Date: 5 Dec 2026
For: the WordShift app, repo matanguihanbenson/wordshift, private, branch main.
Applies to: rules.md, DECISIONS.md, and every screen already built.

## 0. What is missing
The repo's rules.md (SHA 9a410cc0, at commit 75e8277) holds 23 fixed rules. None of them covers responsive layout. The word "responsive" appears nowhere in rules.md or AGENTS.md, and no rule tells the agent how sizes, buttons, or fonts must behave on different screens.
The reason this matters is a real complaint the product owner saw: users of another app complained that buttons were too big on some screen sizes and fonts too small on others, because the layout was built for one screen and never adapted. WordShift must not repeat that. The app has to feel right on every device the players use: a standard Android phone, a small phone, a large phone, a tablet, a flip or foldable phone, and a dual-screen device (for example Surface Duo), in portrait and in landscape.
This spec adds the missing rule and applies it to the screens already built. It is a separate spec, sent on its own, so the specs already sent stay untouched.

## 1. The decision (D-033)
D-033 — Responsive layout is a fixed rule (DECIDED, product owner, 5 Dec 2026). Layout must adapt to every screen size and shape. No fixed pixel size and no fixed positioning for anything layout-critical. Relative sizing only. The app must work on standard phones, small phones, large phones, tablets, flip and foldable phones, and dual-screen devices, in portrait and in landscape. Reason: players use all of these, and a layout built for one screen produces the exact complaints the product owner saw — oversized buttons on small screens, unreadably small text on large ones, and clipped or unreachable controls. Alternatives rejected: building for one reference phone size and fixing complaints later (that is the failure mode being avoided); a separate layout per device (unmaintainable for an MVP).

## 2. The rule to add to rules.md
Add a new section, "Responsive layout", as rule 24, after rule 23. Do not renumber the existing 23 rules. The rule text:
24. Responsive layout is a fixed rule. Never use a fixed pixel size or fixed positioning for anything layout-critical — relative sizing only. The layout must adapt to phones, tablets, foldables and flip phones, and dual-screen devices, in portrait and in landscape. Buttons, tiles, and text must stay fully visible, reachable, and tappable on every size. Text must respect the device text-size setting and never clip or overflow when the player enlarges it. Nothing may sit under a notch, a cutout, or a fold hinge.

## 3. What the rule requires, screen by screen
The screens in scope are every screen already built: Home, Setup, Game (the ladder), Win / Rematch, and the Leaderboard, Matchmaking, and Room previews.
### 3.1 Sizing
Tile, button, and card sizes come from the available width, never from a hard-coded number of pixels. In Flutter terms: LayoutBuilder or MediaQuery for the available size, Expanded / Flexible / FractionallySizedBox for sharing space. A fixed width or height is allowed only for a decorative detail that cannot break the layout (for example a thin divider), never for a tile, a button, a text field, or a row of tiles.
The ladder tile row is the critical case. Five tiles plus their gaps must fit in one row on the narrowest target width (360 logical pixels, see §4). Tile size is computed from the available width minus gaps, divided by the word length. The same formula covers 3, 4, and 5 letters. If the row cannot fit, the layout is wrong — never shrink the tiles below a tappable size and never let the row scroll sideways.
Buttons keep a minimum tappable size on every screen and never grow to fill a small screen. A full-width button on a phone must not become a giant block on a tablet; cap its width and centre it.
### 3.2 Text
No fixed font size that ignores the device text-size setting. Text must scale with the player's setting and must not clip, overlap, or overflow at larger sizes. Test at 1.0x, 1.3x, and 2.0x (see §8).
Where text can grow beyond the space (for example a long word or a button label at 2.0x), the layout must give it room — wrap, shrink the surrounding spacing, or scroll — never cut it off mid-word.
### 3.3 Overflow and reachability
No screen may overflow on any target size: no yellow-and-black overflow strip, no clipped text, no button cut off at the edge, no control that can only be reached by scrolling when the design does not intend scrolling.
Content that can exceed the viewport (for example the ladder history on a short screen) scrolls vertically inside its own area. The current word row and the Submit control stay reachable without the player hunting for them.
Nothing sits under a notch, a status bar, a navigation bar, a cutout, or a fold hinge. Use the safe area on every screen.
### 3.4 Foldables and dual-screen
On a foldable, the layout must work folded (phone-sized) and unfolded (tablet-sized). No assumption about one fixed width.
On a dual-screen device, no tile row, button, or line of text may straddle the hinge gap. Content lives on one screen or the other, never across the seam.
### 3.5 Orientation
Portrait and landscape both work on every screen. Rotating the device must never lose the game state, hide the current word, or push Submit off-screen. Landscape may rearrange (for example tiles on one side, controls on the other) but must not drop anything.

## 4. Device and size matrix
The agent tests the gates in §8 against this matrix. Widths are logical pixels.

| Target | Width | Notes |
| --- | --- | --- |
| Small phone | 360 | Narrowest. The 5-tile row must fit here. |
| Standard phone | 390 | The reference most players carry. |
| Large phone | 430 | Buttons must not balloon. |
| Tablet | 768 | Layout widens, it does not stretch. Content caps and centres. |
| Foldable, folded | 360 | Same as a small phone. |
| Foldable, unfolded | 800+ | Same as a tablet. |
| Dual-screen | 540 per screen | No content across the hinge gap. |
| Each of the above | Portrait and landscape | Both orientations on every target. |

Where a real device is not available, the agent tests with the matching emulator or simulator size, and says so in the report. A size tested on an emulator is reported as tested on an emulator, never as tested on a real device.

## 5. What changes in the repo
rules.md — add rule 24 exactly as written in §2, under a new "Responsive layout" section. Do not renumber rules 1–23.
DECISIONS.md — add D-033 exactly as written in §1, with the date, the decision, the reason, and the rejected alternatives. Next decision ID after D-033 is D-034.
Code — apply rule 24 to every screen in §3. Fix every fixed-size layout that breaks a gate in §8. Do not redesign any screen, do not change colours, fonts, or the tile style (those are D-016, still open for the product owner), and do not add a screen.
Report — pass or fail per gate number in §8. One failure blocks acceptance. An unrun gate is reported as "not run", never as passed.
The agent must never change rules.md or AGENTS.md on its own — this spec is the authorisation for this one change. If a fix contradicts another spec, record it in DECISIONS.md, flag the spec as needing an update by the maintainer, and continue only with what was approved.

## 6. Out of scope
No new screen, no new feature, no redesign.
No change to colours, fonts, or the tile style (D-016).
No platform work. The app is web-only today with no android/ folder; adding an Android target is a separate job.
No change to game rules, pair generation, scoring, or the computer player. Those live in their own specs.
No change to the leaderboard, matchmaking, or room previews beyond making their existing layout follow rule 24. They stay UI-only previews.

## 7. Edge cases
E-1 — 5-letter word on a 360px screen. Five tiles plus gaps fit in one row. If the computed tile size falls below the minimum tappable size, the layout is wrong and the gate fails.
E-2 — Text size 2.0x. Every label, button, and tile letter stays fully visible. Nothing clips or overlaps.
E-3 — Landscape on a small phone. The ladder, the current word, and Submit are all visible and reachable. No control is pushed off-screen.
E-4 — Tablet width. Content does not stretch edge to edge. It caps at a readable width and centres.
E-5 — Foldable unfolded mid-game. Rotating or unfolding keeps the round, the ladder history, the scores, and the current word exactly as they were.
E-6 — Dual-screen hinge. No tile row, button, or text line crosses the hinge gap.
E-7 — A screen with more content than fits. The content scrolls; the current word row and Submit stay reachable.
E-8 — Notch or cutout. No content sits under it on any target.

## 8. QA gates
Run every gate on every target in §4, in portrait and in landscape, at text sizes 1.0x, 1.3x, and 2.0x, unless a gate says otherwise. Report pass or fail per gate number. One failure blocks acceptance. An unrun gate is "not run", never passed.
R-1 — Small phone, portrait. Home, Setup, Game, and Win render with no overflow, no clipped text, and every control reachable.
R-2 — 5-tile row. On a 360px width, five tiles plus gaps fit in one row for a 5-letter word, and the same formula fits 3- and 4-letter words.
R-3 — Standard and large phones. No overflow, no clipped text. Buttons do not balloon on the large phone.
R-4 — Tablet. Content caps at a readable width and centres. No edge-to-edge stretch, no giant buttons.
R-5 — Foldable folded and unfolded. Both sizes render with no overflow and no clipped text.
R-6 — Dual-screen. No content crosses the hinge gap.
R-7 — Landscape. Every screen renders in landscape with the current word and Submit visible and reachable, and no control off-screen.
R-8 — Text size 1.3x. No clipped or overlapping text on any screen.
R-9 — Text size 2.0x. No clipped or overlapping text on any screen.
R-10 — Rotation keeps state. Rotating or unfolding mid-round keeps the round, ladder history, scores, and current word unchanged.
R-11 — Scrolling. On a short screen, content that exceeds the viewport scrolls, and the current word row and Submit stay reachable.
R-12 — Safe area. Nothing sits under a notch, status bar, navigation bar, cutout, or hinge on any target.
R-13 — Rules and decisions filed. rules.md carries rule 24 exactly as in §2, and DECISIONS.md carries D-033 exactly as in §1.
R-14 — No regressions. flutter analyze is clean and the full test suite passes. A file existing is not proof. A gate passing is.

## 9. Sources
Repo rules.md at commit 75e8277 (SHA 9a410cc0): 23 rules, none on responsive layout. Read directly from the repo on 5 Dec 2026.
Product owner, 5 Dec 2026: the app must stay responsive across all screen sizes — standard Android device, flip phone, dual-screen device, and others — because users of another app complained about UI bugs where buttons were too big on some screen sizes and fonts smaller on others.
PencilPilot precedent: the same rule exists there as rules §12 / D-047 (relative sizing only, adapts to phones, tablets, foldables and flip phones, portrait and landscape). WordShift adopts the same rule, written for this app.
