WordShift — Visual style spec: level-map reference style
Status: DRAFT — for the product owner to send to the coding agent. Nothing in this spec is built until the agent reports it done.
Date: 5 Dec 2026
Reference image: wordshift-style-reference-level-map.png (sent with this spec — a level-map screen from another word game, used as the visual reference only; no art, text, or branding is copied from it).
Read first: the repo's own AGENTS.md, rules.md, 04-preferences.md, and DECISIONS.md. The repo's docs are the source of truth for rules and decisions, not any template copy. After finishing, update DECISIONS.md per the repo's rules.

1. Decisions
D-034 — Visual direction (DECIDED — product owner, 5 Dec 2026): the game's visual language follows the reference image: bright, chunky, cartoon-like, glossy, with thick dark outlines, big rounded shapes, saturated colour, and a bold rounded font. This is the concrete form of the direction already decided in D-016 (playful, fun, cartoon-like, energetic, Wordle-like); it does not replace D-016, it gives it exact tokens. If D-034 is already taken in DECISIONS.md, the agent uses the next free ID and records the mapping here and in DECISIONS.md.
D-035 — Font (DECIDED — product owner, 5 Dec 2026): headings, numbers, and buttons use Fredoka Bold; body text uses Fredoka Medium. Fredoka is OFL-licensed. The font files are bundled in the app under assets/fonts/ and listed under assets: in pubspec.yaml (never under fonts: for the google_fonts package, and never fetched over HTTP at runtime — the app must not make a network request for fonts).
D-036 — Scope is style only (DECIDED — product owner, 5 Dec 2026): this spec changes how the existing MVP screens look. It does not add screens, features, or navigation. The level-map screen, Daily Reward, Spin Wheel, Daily Quest, Shop, Leaderboard, coins, and currency in the reference image are not built by this spec — they are progression and meta features for a later spec. The bottom navigation and hexagon level node are defined as patterns in §5 for that later work, but no widget for them is built now, and no MVP screen gains a bottom navigation bar in this spec.
D-037 — Bottom navigation order (DECIDED — product owner, 5 Dec 2026): left to right: Leaderboard — Home — Profile, with Home in the centre, raised and highlighted when active. This replaces the Shop / Home / Leaderboard order of the original reference image. The order applies to the Home / Leaderboard / Profile shell that lands with the progression update; it does not add a bottom navigation bar to the MVP (D-036 still holds). If D-037 is already taken in DECISIONS.md, the agent uses the next free ID and records the mapping here and in DECISIONS.md.

2. How this style is achieved — no plugin, no new package
No plugin or package is needed for this style. Everything in the reference is built with Flutter's built-in widgets:
Hexagon nodes: a small custom clipper (CustomClipper<Path>) or CustomPaint — roughly 30 lines. No package.
The double-line path between nodes: two thin Container dividers in a Column, or a CustomPaint line. No package.
Gradient background with faint oversized letters: a Stack — a Container with a LinearGradient, plus large Text widgets at low opacity behind the content. No package.
Chunky buttons, pills, and cards: Container with BoxDecoration (border radius, border, gradient, box shadow). No package.
Rounded font: the bundled Fredoka files (§6). No package, and the google_fonts package must not be added — it fetches over HTTP at runtime by default.
The pop on a move and the win celebration already exist (D-016); this spec only restyles them, it does not add an animation package.
The agent must not add any dependency to pubspec.yaml for this spec. If a component cannot be built with built-ins alone, the agent stops and asks instead of adding a package.

3. Design tokens
Values below were sampled from the reference image. The agent verifies each against the supplied reference image file and uses the sampled value where it matches; where a value cannot be sampled exactly, the agent picks the closest value in the same family and records it in the build report.

3.1 Colour
Token
Value
Used for
backgroundTop
#2F69C7
Top of the screen gradient
backgroundMid
#5481E4
Middle of the screen gradient
backgroundBottom
#8AEFFD (pale cyan)
Bottom of the screen gradient
primaryBlue
#3D84F0
Locked level nodes, primary surfaces
goGreen
#81E612
Current/unlocked node edge, primary button fill
goGreenSoft
#CBE6B1
Light green fill, highlights
coinGold
#F9C411
Score pill coin icon, accents
creamPill
#F7E1C4
Label pills under icon buttons
inkOutline
dark navy #1C3A5E (verify against reference)
All thick outlines, button borders, tile borders
white
#FFFFFF
Button text, tile faces, label text on dark fills
The background is a vertical gradient backgroundTop → backgroundMid → backgroundBottom on every screen.
Behind the content, faint oversized letters (the game's own words — e.g. the letters of the current start and target words, or the word SHIFT) render at ~8–10% opacity as a watermark. Never use the reference image's own letters or words.
Every chunky shape carries a thick inkOutline border. The border width is relative (see §3.4), never a fixed pixel value.

3.2 Typography
Display (level numbers, big buttons, headings): Fredoka Bold, white on coloured fills, dark navy on light fills.
Body and labels: Fredoka Medium.
Minimum body size follows the platform's readable minimum; text must remain legible at 1.3x and 2.0x system text scaling (gate G-S4).
Letter spacing: default (no tight tracking on the rounded font).

3.3 Shape and depth
Corner radius: 16–24 logical units, scaled relatively (§3.4). Big primary buttons use the large end of the range; small pills use the small end.
Outlines: 2–3 logical units of inkOutline on chunky shapes (buttons, nodes, tiles, avatar frame). Thin dividers use 1.
Shadows: one soft drop shadow per chunky shape — offset straight down, low blur, dark navy at ~20% opacity. No hard shadows, no glow except the current-node highlight.
Current/unlocked node: the same hexagon as a locked node, but green fill with a soft outer glow in goGreen at ~35% opacity.

3.4 Sizing — relative only (rule 24)
Rule 24 from the repo's rules.md applies to everything in this spec: no fixed pixel sizes or fixed positioning for anything layout-critical — relative sizing only. All sizes derive from the screen width (MediaQuery.sizeOf(context).width) or from fractions of a parent, never from literal pixel constants. The agent must not introduce a fixed-size value to match the reference. The 5-tile row on a narrow 360-unit phone is gate G-S5.

4. Components (applied to the existing MVP screens)
4.1 Top bar
Left: mascot avatar in a rounded-square frame with a thick inkOutline border and a soft shadow.
The game has no mascot art yet. The agent builds the slot with a placeholder: a chunky tile showing the game's initial (a bold Fredoka "W" on primaryBlue). The agent does not generate or invent mascot art. The product owner supplies the art later as assets/images/mascot.png; the slot swaps to it with no code change beyond the asset path.
Centre/right: a gold score pill in the reference's coin-pill treatment — the gold-coin.png asset from the icon pack (§6) as the coin image, the current match score in Fredoka Bold, on a cream pill with an inkOutline border. There is no currency in the MVP, so no coin count and no "+" button is shown.
Far right: a settings gear button using the settings-gear.png asset from the icon pack (§6) — a transparent cut-out, placed directly on the gradient at button size, with no badge or background behind it.
The top bar appears on Home and on the Game screen. It does not appear on Setup or Result unless the existing layout already carries it — layout and flow do not change in this spec.

4.2 Primary button
Fill: goGreen gradient (lighter at the top, full green at the bottom), thick inkOutline border, large radius, white Fredoka Bold text, soft drop shadow.
Pressed state: the button sinks — shadow shortens and the fill darkens slightly. No colour change beyond that.
The existing buttons keep their labels and behaviour (Submit, Undo, Concede, Play, and so on); only their visual treatment changes.
Secondary actions use a cream pill (creamPill fill, inkOutline border, dark navy Fredoka Bold text).

4.3 Letter tiles
The existing chunky rounded tiles (D-016) keep their shape and pop animation. This spec sets their treatment: white face, inkOutline border, Fredoka Bold letter in dark navy, soft drop shadow.
A matched letter (correct letter in the exact target position) keeps the existing underline treatment from the game rules; the underline colour follows the existing status tones, unchanged by this spec.
The selected tile (tap a tile and type) gets a goGreen border and a slight lift (shadow grows) so the active tile is obvious at a glance.

4.4 Background
Every MVP screen uses the §3.1 gradient and the faint-letter watermark. The watermark letters come from the current game state where one exists (start and target words on the Game screen; the word SHIFT on Home), never from the reference image.
No screen gains a new background image asset in this spec.

4.5 Patterns defined now, built later (do not build in this spec)
Bottom navigation (order per D-037: Leaderboard / Home / Profile): a light bar with three tabs; the active tab is raised, with a lighter rounded highlight behind its icon and label. The tab icons already exist as assets in the icon pack (§6: leaderboard-podium.png, home-house.png, profile-user.png). Defined here so the later progression spec reuses them. Not built, not wired, and no MVP screen gains it in this spec.
Hexagon level node and path (reference: locked blue hexagons with padlocks, current green hexagon, double-line connectors): node states are locked (blue fill, padlock badge, number), current (green fill, glow, number), completed (green fill, check mark). The connector is a pair of vertical lines in inkOutline at low opacity. Defined here; the widget is built only when the level-map screen spec lands.

5. Per-screen application
Screen
What changes
Home
Gradient background + watermark; top bar (§4.1); primary button treatment (§4.2) on the main call to action; no new buttons, no new navigation.
Setup (length pick, mode pick)
Gradient background + watermark; option cards restyled as chunky cards (cream/white fill, inkOutline border, large radius); selected option gets the goGreen border. Options, order, and defaults do not change.
Game
Gradient background + watermark from the current words; top bar with the score pill; tiles per §4.3; Submit / Undo / Concede buttons per §4.2. Board layout, tile count, and tap-to-type behaviour do not change.
Result
Gradient background + watermark; score and winner text in Fredoka Bold; primary button (Play again) per §4.2. Scoring numbers and rules do not change.
Nothing else changes. Screen order, navigation flow, game rules, scoring, word lists, and the profanity filter are all untouched by this spec.

6. Assets
assets/fonts/Fredoka-Bold.ttf and assets/fonts/Fredoka-Medium.ttf (OFL). The agent obtains the OFL files from the Fredoka release, places them under assets/fonts/, and lists them under assets: in pubspec.yaml. No runtime font fetching.
assets/icons/ — the icon pack (20 files, redone 5 Dec 2026; see wordshift-icons/README.md): daily-reward-gift.png, spin-wheel.png, daily-quest-calendar.png, shop-storefront.png, home-house.png, leaderboard-podium.png, settings-gear.png, gold-coin.png, lock-padlock.png, profile-user.png, star.png, heart.png, medal-ribbon.png, crown.png, check-circle.png, cross-x.png, lightbulb-hint.png, undo-arrow.png, play-button.png, flame-streak.png. Flat vector casual-game style (flat solid colours, thick black outline, thin white sticker border), transparent PNG, 1600×1600, no background — the generator cannot output transparency, so the backgrounds were stripped by hand after generation; the glossy v1 tiles are superseded. Use the cut-out as-is with Image.asset('assets/icons/<name>.png'), scaled proportionally, placed directly on any background. Never put a tile, a circle, or any background behind an icon, never clip, recolour, redraw, or crop it. The top bar uses settings-gear.png and gold-coin.png (§4.1). The bottom navigation uses leaderboard-podium.png, home-house.png, and profile-user.png (§4.5, D-037). The gameplay and reward icons (check-circle.png, cross-x.png, lightbulb-hint.png, undo-arrow.png, play-button.png, star.png, heart.png, medal-ribbon.png, crown.png, flame-streak.png) are for the game and profile screens. The other five are assets only — their screens do not exist in the MVP, and the files being present does not build those features.
assets/images/mascot.png — placeholder only (§4.1). The agent does not create this file; the slot falls back to the "W" tile until the product owner supplies the art.
Launcher icon wordshift-app-icon.png (1600×1600, supplied with this spec): the words WORD and SHIFT in bold rounded white letters with thick black outlines on a full-bleed bright blue background, with a yellow shift-key cap carrying the up-arrow (⇧) beside SHIFT. Full-bleed — no white edges, no padding. The agent wires it as the launcher icon (via flutter_launcher_icons or the platform mipmap/icon sets directly) and generates all required sizes from this one file; it never redraws, recolours, or crops it.
Game logo wordshift-logo.png (square 1600×1600, transparent PNG, supplied with this spec): four warm cream letter tiles spelling WORD, lined up horizontally with playful overlapping and orange outlines, and the word SHIFT in cream letters with a thick dark brown outline stroke, plus a cream up-arrow (⇧) with the same stroke, stuck right to the word — no rectangle behind SHIFT. The stroke is thick enough that it reaches up and meets the WORD tiles, so the whole lockup reads as one container holding the letters. Used as the title on Home (in place of plain title text) and for the store listing. The agent uses the file as-is; it never redraws, recolours, or crops it.
Game logo, yellow-background variant wordshift-logo-yellow-bg.png (square 1600×1600, supplied with this spec): the same logo lockup on a full-bleed background that runs from the PencilPilot sunny yellow #FCD515 at the top to a warm orange at the bottom — the PencilPilot treatment, energetic yellows and oranges, the logo itself recolored to match. The background carries only very subtle word-game details so it stays calm: a few faint floating letters, tiny sparkles and confetti dots, barely visible, in the margins. Used for the store listing and anywhere the logo needs its own background. The transparent wordshift-logo.png stays the Home title; this variant is never used on Home.
The reference image wordshift-style-reference-level-map.png is a build reference only. It is not bundled into the app and must not appear under assets/.

7. Out of scope
Level-map screen, Daily Reward, Spin Wheel, Daily Quest, Shop, Leaderboard, coins, currency, and any progression or meta feature in the reference image.
Any new package or dependency.
Any change to layout, flow, navigation, game rules, scoring, word lists, or the profanity filter.
Any change to the responsive rule (rule 24) or the responsive-layout spec — this spec complies with them, it does not amend them.
Mascot art, logo art, or any other image art — supplied by the product owner later, never generated by the agent.

8. Edge cases
E-S1: 360-unit-wide phone, 5-letter game — all five tiles, the top bar, and the buttons fit without overflow or clipping.
E-S2: system text scaling 1.3x and 2.0x — no text clips, no button label wraps to a second line, no tile overflows.
E-S3: landscape orientation — gradient and watermark cover the full screen; the board stays usable without scrolling the tiles off-screen.
E-S4: foldable / dual-screen and tablet widths — layout scales relatively; no fixed-size breakage (rule 24).
E-S5: the mascot asset is absent — the "W" placeholder renders; nothing crashes and no broken-image icon appears.
E-S6: font files fail to load (for example a bad asset path) — the app falls back to the system font and still renders; the failure is reported in the build report, not silently hidden.
E-S7: a long target word watermark (5 letters) at large size — the watermark never overlaps a tile or a button in a way that hurts readability; it stays behind the content at low opacity.

9. QA gates
One failure blocks acceptance. An unrun gate is reported as "not run", never as passed.
G-S1: pubspec.yaml has no new dependency added by this spec. The agent lists the diff to prove it.
G-S2: Fredoka files exist under assets/fonts/, are listed under assets:, and the app renders with them with the device offline (no network font fetch). Proven by an offline run, not by inspection alone.
G-S3: Home, Setup, Game, and Result each render in the reference style — gradient, watermark, top bar, buttons, tiles — verified by one screenshot per screen attached to the build report.
G-S4: text scaling 1.3x and 2.0x on the Game screen — no clipping, no overflow, no wrapped button labels (E-S2).
G-S5: 360-unit-wide phone, 5-letter game — all tiles, top bar, and buttons fit (E-S1).
G-S6: landscape and tablet-width renders of the Game screen — no fixed-size breakage (E-S3, E-S4).
G-S7: mascot asset absent — the "W" placeholder renders, no crash, no broken-image icon (E-S5).
G-S8: no screen gains a bottom navigation bar, a level map, a Shop tab, a Leaderboard tab, Daily Reward, Spin Wheel, Daily Quest, or a coin count (D-036). The icon files for those features may be present under assets/icons/, but none is wired to any screen in this spec. The agent lists every screen's widget tree change to prove it.
G-S9: game rules, scoring, word lists, and the profanity filter behave exactly as before this spec — the existing test suite passes in full with no test changed to fit the new style.
G-S10: flutter analyze is clean and the full test suite passes before commit, per the repo's rules.

10. Build report
On completion the agent reports: the token values actually used (and any that differ from §3.1, with the reason), the screenshot per screen (G-S3), the pubspec.yaml diff (G-S1), confirmation that no new screen or navigation was added (G-S8), and the DECISIONS.md entries added (D-034, D-035, D-036, D-037, or the next free IDs actually used).
