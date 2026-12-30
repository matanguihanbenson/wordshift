rules.md — Fixed rules (WordShift)
These are the fixed rules for WordShift. DRAFT for riv to discuss and confirm — do not treat a rule as locked until riv confirms it.
Code quality
Clean, modular, scalable, and reusable. Follow the stack's conventions (platform proposed Flutter, D-009). The exact structure — folder tree, file names, where shared components live, and naming — must be written in the build spec. Follow that structure exactly. If a spec does not give it, stop and flag it. Do not invent your own structure.
Comments explain WHY, not WHAT. No commented-out code. Comments stay because they give context, but a comment is intent only — never a standard. Do not copy an old pattern from a comment. Read the actual code and DECISIONS.md and check the facts each time, instead of reusing a past fix just because a comment mentions it.
No workarounds without a root cause. If something needs a workaround, write down why in DECISIONS.md.
Pin versions. Do not upgrade a dependency silently.
No secrets in code. No API keys, passwords, or tokens in the repo.
Game rules (fixed)
A move changes exactly one letter of the current word, in exactly one position. The new word must be in the bundled word list, must differ from the current word in exactly one position, and must not already appear in this round's ladder. If the move is invalid, the turn does not pass and the player sees why.
Word validity comes from the bundled ENABLE + ESDB word list only. The Free Dictionary API is NEVER the validity judge. It may later show definitions only, never judge validity.
Letters that match the target word in the exact position are underlined.
The first player to play the target word wins the round.
Scope and offline
MVP is the core loop only: set up a round, play the ladder, win, rematch. No leaderboard, no online multiplayer, no accounts, no ads, no monetisation in the MVP.
Offline-first: the MVP plays fully offline. The word list is bundled in the app, every validity check is local, game state is stored on the device. No network calls in the MVP.
Do not invent a design. Colours, fonts, and tile style are undecided (D-016). Do not invent a theme.
Structure
Settings live on the feature's own page, where the thing is used — not buried in a Settings page.
Every feature states where it lives and who can see and change it. If it has no surface, say so plainly instead of inventing one.
Cover the full lifecycle: add, view, edit, and soft-delete or restore. Do not build only the happy path.
Performance
Fast, optimized, and efficient comes first. Prioritize the speed and efficiency of the game over adding a feature that looks good on paper but makes it slow. Do not blindly add features. If a feature would slow the game down, flag it and propose a faster way, instead of building the slow version. In practice: reuse components instead of rebuilding the same piece, do not fetch the same data twice, do not load what the screen does not need yet, and keep each screen light so it loads fast.
Decisions and specs
Read AGENTS.md, rules.md, 04-preferences.md, and DECISIONS.md before building. Update DECISIONS.md after finishing a session. Every decision has a unique ID (D-001, D-002, and so on, in order, never reused). Refer to a decision by its ID only, for example D-004, so it can be pinpointed directly.
One concern, one spec. Finish one spec fully before starting the next.
Write specs and code in zero-knowledge language: define every term, name every file and page exactly, no private shorthand.
Do not invent a decision, a collection, a field, or a placement. Flag the gap instead.
Specs live in docs/<module>/, never in the repo root. Save a pasted spec there first, then build.
You may supersede a decision only in DECISIONS.md, keeping the old entry marked superseded. You must never change rules.md or AGENTS.md on your own, and never silently overwrite a spec in docs/. Hierarchy: rules.md > AGENTS.md > ratified decisions > build spec > code comments.
Test before claiming done. Run the QA gates (§14 of the MVP spec) and report what passed and what did not. One failure blocks acceptance. A file existing is not proof. A gate passing is.
Responsive layout
24. Responsive layout is a fixed rule. Never use a fixed pixel size or fixed positioning for anything layout-critical — relative sizing only. The layout must adapt to phones, tablets, foldables and flip phones, and dual-screen devices, in portrait and in landscape. Buttons, tiles, and text must stay fully visible, reachable, and tappable on every size. Text must respect the device text-size setting and never clip or overflow when the player enlarges it. Nothing may sit under a notch, a cutout, or a fold hinge.
