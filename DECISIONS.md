DECISIONS.md — WordShift
Every decision with its reason. Every decision has a unique ID (D-001, D-002, and so on, in order, never reused). To refer to a decision, use its ID only — for example D-004 — so Marcus and the coding agent can pinpoint it directly without reading through every decision.
To supersede a decision: keep the old entry, mark it superseded, and add a new entry with the date, the new decision, the reason, and the source (riv, Marcus, or a spec). Never delete an old decision.

| ID | Decision | Status |
| --- | --- | --- |
| D-001 | Name is WordShift. Was working title "Word to Word". | LOCKED (riv, 5 Dec 2026) |
| D-002 | Two-player, same device, pass-and-play. One shared ladder chain; players alternate adding a word. | DECIDED (riv, 5 Dec 2026) |
| D-003 | MVP scope is the core loop only. No leaderboard, accounts, online play, ads or monetisation in MVP. | DECIDED (riv, 5 Dec 2026) |
| D-004 | Valid words come from the ENABLE + ESDB union, bundled in the app, checked offline. | DECIDED (verified 5 Dec 2026) |
| D-005 | The Free Dictionary API (api.dictionaryapi.dev) is NEVER the validity judge. It is a frozen wordlist that returns 404 for real modern words (webhook, rizz, kubernetes). It may be used later only to show definitions, never to judge validity. | DECIDED |
| D-006 | The official Scrabble lists (TWL / CSW) are NOT used. ENABLE is the public-domain choice. | DECIDED |
| D-007 | Offline-first: MVP plays fully offline; no account, no internet needed. | DECIDED (riv, 5 Dec 2026) |
| D-008 | Later score sync direction: when leaderboards arrive, scores sync when online and queue locally when offline; conflict rule is server keeps the best score per player. The leaderboard itself is NOT designed in this spec. | DECIDED direction (riv, 5 Dec 2026) |
| D-009 | Platform is Flutter. PencilPilot is a separate project built by riv and is not a reference for this app. | DECIDED (riv, 4 Dec 2026) |
| D-010 | Word lengths in MVP: 3, 4 and 5 letters, default 4. | DECIDED (riv, 4 Dec 2026) — how a pair is chosen is still open, see gaps |
| D-011 | One round per match: one pair = one round, the player who reaches the target wins round and match, rematch is the same pair with the other player starting. No best-of series. | DECIDED (riv, 4 Dec 2026) |
| D-012 | Repo name: wordshift — https://github.com/matanguihanbenson/wordshift. App listing name: not yet given. | Repo DECIDED (riv, 4 Dec 2026) — app listing name OPEN |
| D-013 | Input method: letter tiles — tap a tile to select it, then type a letter to replace it. Only one tile can be changed per turn. | DECIDED (riv, 4 Dec 2026) |
| D-014 | Undo and Concede buttons on the game board, as specified in §6.4–6.5 of the MVP spec. | DECIDED (riv, 4 Dec 2026) |
| D-015 | All user-facing copy (button labels, error messages, win text): the proposed copy in §10 and the screen labels, adopted as written. | DECIDED provisionally (riv, 4 Dec 2026, "for now") |
| D-016 | Visual design direction: playful, fun, cartoon-like, energetic — the feel of Wordle and other casual word games. Bright colours, chunky rounded tiles, small lively motion (tile pop on a valid move, celebration on a win). Never boring, flat or dead. No specific colours or fonts supplied. | Direction DECIDED (riv) — specifics OPEN, riv reviews the built look |
| D-017 | The start word is rung 1 of the ladder and is **locked**: shown as the first row, counted in the duplicate check, never editable, replaced or removed, and its tiles are display-only while only the current word is editable. The move count is the words added after it, so ladder length is move count + 1 — FIRE → TIRE → TORE → TORR → TOUR → SOUR is 5 moves and 6 rows. Ratifies spec §6.2 check 4 and E-7. | DECIDED (riv, 4 Dec 2026; formalised 5 Dec 2026 from the start-word rule change spec, confirming the coding agent's suggestion) |
| D-018 | Storage shape: one JSON document under one key (`wordshift.game.snapshot`) via `shared_preferences` 2.5.6, read and written only by `core/storage/game_store.dart`. Shape: `schemaVersion` 1, `inProgress` (pair, ladder rows with their per-letter matches, startPlayer, moveCount) or null when no round is playable, per-player score, both names, and a write-only `history` list for the §12.2 hook. Missing, unreadable or older-schema state is treated as "no game yet"; there is no migration in the MVP. | **SUPERSEDED by D-020 (5 Dec 2026)** — kept as written |
| D-020 | Storage shape, simplified: the same one JSON document and key, but the stored ladder is a list of **words only**. The §6.3 underlines and the move count are derived on load — matches from the target, moves from the ladder length (D-017) — so neither can drift from what the board draws. `moveCount` is no longer stored. | DECIDED (riv's simplification request, 5 Dec 2026) |
| D-022 | Pairs are **generated per round**, not read from the curated 27: the generator picks a start word of the chosen length, searches outward with BFS over the bundled list and takes a target whose shortest path falls in a per-length range (3 letters: 2–4 moves, 4: 3–5, 5: 4–6). A pair is only used once a path is proven; if none is found the round does not start. Supersedes spec §8.4 (which said Random chose from the curated list) and moves §15 pair generation into scope. The curated 27 stay in the repo, unused by play. | DECIDED (riv, 5 Dec 2026) |
| D-023 | Two offline modes on one device: **Play computer** and **Play a friend**. Points are local: beating the computer adds a **solo** point; winning a two-player round adds a **PvP** point. Online random matchmaking and room codes are **not** built — they need a server, accounts and a change to `rules.md`'s offline-only MVP, so they are filed as a proposal, not implemented. When ranked play exists, **only random matchmaking awards PvP points**; room-code games between friends are casual and never feed a leaderboard, because collusion can farm them. | DECIDED (riv, 5 Dec 2026) |
| D-024 | The computer opponent obeys the same §6.2 rules a player does — one letter, in the list, not already played — and never sees a word the list does not contain. Difficulty changes only which legal word it picks: **Easy** any legal word, **Normal** a word that gets closer to the target, **Hard** the word closest to it. If it has no legal word it concedes the round instead of inventing a move. | DECIDED (riv, 5 Dec 2026) |
| D-025 | Storage shape **v2**, extending D-020: the two point totals (`soloPoints`, `pvpPoints`) are stored, and the resumable round also stores its mode and, for computer rounds, its difficulty. `schemaVersion` is now 2, so a v1 record is discarded like any older shape; there is still no migration. | DECIDED (agent, recorded 5 Dec 2026 — shape follows D-020) |
| D-026 | Riv chose "propose three themes, then pick" for the visual direction, and animated tile feedback with a win celebration. The three options were proposed and **riv picked A, Chalk & Chai**; the palette is now D-027. | DECIDED (riv, 5 Dec 2026; superseded in part by D-027) |
| D-027 | **Chalk & Chai is the app's visual design.** Palette: paper `#FBF7EF` background, `#FFFDF8` surfaces, ink `#1F2933`, marigold `#E9A23B` (primary action and selection), teal `#2F9E8F` (matched letters and the win), coral `#D9534F` (refusals), line `#E3DACB`. Type: **Space Grotesk** for headings and tiles, **Inter** for body, both bundled as variable fonts in `assets/fonts` with weights from the `wght` axis — no runtime font fetch, so the offline gate is not broken by typography. Tiles: 14 px radius, 1.5 px warm border, soft shadow, teal underline for a match, marigold ring for the selected tile, so "picked" and "right" never look alike. Motion: tile pop on a new rung, decaying shake on a refusal, teal wash and scale-in on a win. Alternatives rejected: **B, Arcade Cabinet** (deep indigo and lime) and **C, Paper Receipt** (mono, flat, one red stamp) — both were offered and not chosen. | DECIDED (riv, 5 Dec 2026) |
| D-021 | Test suite lives in `test/`, mirroring `lib/`: `test/features/game/rules/`, `test/features/game/`, `test/core/storage/`, with shared fixtures in `test/support/`. It covers the §6.2 checks, §6.3 underlines, rung 1 and the move count, undo and concede, the stored shape and the guards against bad records. Added because C-10 requires the full suite to pass; the approved structure (D-019) had no test tree. | DECIDED (riv, 5 Dec 2026) |
| D-019 | Build structure is approved as filed in `docs/mvp/flutter-structure-proposal.md`, and that tree now exists in the repo. Flutter 3.47.7 / Dart 3.13.5. Shared widgets (`lib/shared/widgets/`): letter_tile, word_row, ladder_view, primary_button. Feature widgets stay inside their feature. | APPROVED (riv, 4 Dec 2026) |

---

## Ratified and preference updates — 4 Dec 2026

One record for D-009 to D-017. These changes were previously listed twice — once as ratifications, once as preference updates — and are merged here so each decision appears once, with its old value, new value, date and reason together. Source for every row: riv's answers to the nine questions put to her in this session. "Old value" is what `04-preferences.md` or the ledger above said before; "new value" is what they say now. Where riv gave no reason beyond confirming, the row records that rather than inventing one.

| ID | Old value | New value | Date | Reason | Alternatives not taken |
| --- | --- | --- | --- | --- | --- |
| D-009 | `04-preferences.md`: "Platform: Flutter proposed, same as PencilPilot. (D-009, open.)" — ledger: PROPOSAL, OPEN | "Platform: Flutter. PencilPilot is a separate project riv built; it is not a reference for this app and its code is not to be reused." DECIDED | 4 Dec 2026 | **Stated:** "use flutter, disregard pencilpilot, because that is a separate project i did." | Another platform — not taken. The PencilPilot analogy is dropped, not reinterpreted, so Flutter no longer depends on a project that is not in this workspace. |
| D-010 | "Word lengths: 3, 4 and 5 letters proposed for the MVP. (D-010, open.)" | "Word lengths: 3, 4 and 5 letters, default 4. DECIDED" — how a pair is chosen left open | 4 Dec 2026 | **Not stated** — riv answered "yes" to the proposal. Default 4 was part of that proposal and was not restated separately. Her added phrase "and they are randomized" raised a new open question, recorded under gaps. | A different length range — not taken. |
| D-011 | "Rounds per match: one pair = one round, winner takes the round, rematch swaps who starts. (D-011, open.)" | Same wording, one round per match. DECIDED | 4 Dec 2026 | **Not stated** — "yes" to the proposal. | A best-of series — not taken. |
| D-012 | Ledger: repo name and app listing name OPEN | Repo name `wordshift`; remote `https://github.com/matanguihanbenson/wordshift.git` already configured in this workspace. **App listing name still open.** | 4 Dec 2026 | **Stated:** "i already created a repo for this <url>" | No app listing name was offered — that half of D-012 remains open. |
| D-013 | "Input method: letter tiles proposed — tap a tile and type a letter. (D-013, open.)" | "Input method: letter tiles — tap a tile to select it, then type the letter that replaces it. One tile per turn. DECIDED" | 4 Dec 2026 | **Not stated** — riv restated the proposal: "tap a tile then type the letter". | Full-word typing, the §10/E-11 fallback — not taken. |
| D-014 | Not present in 04-preferences.md — an **addition**, not a status change | "Undo and Concede: both buttons on the game board, as specified in §6.4–6.5. DECIDED" | 4 Dec 2026 | **Not stated** — "confirm the undo and concede button". | Handling a dead end another way — not taken; Undo is how a dead end is escaped. |
| D-015 | Not present in 04-preferences.md — an **addition**, not a status change | "User-facing copy: the §10 messages and screen labels adopted as written 'for now'. DECIDED provisionally" | 4 Dec 2026 | **Not stated** — "use the proposed copies for now" sets the limit of the sign-off, not a reason for it. Provisional because of "for now". | A rewrite now — deferred. A later rewrite is a new decision, not a silent spec edit. |
| D-016 | "Visual design (colours, fonts, tile style): nothing decided. (D-016, open.) Do not invent a theme. Riv decides per project." | Direction DECIDED: "playful, fun, cartoon-like, energetic — the feel of Wordle and other casual word games. Bright colours, chunky rounded tiles, small lively motion. Never boring, flat or dead." Specifics stay OPEN: exact colours, fonts and tile style not supplied; riv reviews the built look. | 4 Dec 2026 (direction; source spec §2/§16, riv, 5 Dec 2026) | Direction: **stated** — spec §2/§16. Specifics: **not stated** — "do what is decided"; no colours or fonts were given, and no reason was given for deferring them. | Locking a palette or font now — not taken. No palette or font is to be invented and treated as locked. |
| D-017 | The ledger and gaps recorded this as unconfirmed: "Q3 was not answered — the start word", while spec §6.2 check 4 already said "start word included" | "The start word is rung 1 of the ladder and is locked: display-only tiles, never edited, replaced or removed, and the move count is the words added after it (ladder length = move count + 1)." Now also written into spec §2, §5 and §6 | 5 Dec 2026 | **Stated:** "yes, the start word counts as part of the ladder and cannot be replayed" | Allowing the start word to be replayed — not taken. (Consequence, an agent note rather than riv's reason: that would let players loop between two words and a round could never end.) |

Only D-009, D-012 and D-017 carry reasons in riv's own words. The rest are confirmations without stated justification, which is recorded as such rather than filled in.

**Conflict resolved.** Spec §2 recorded D-009, D-010, D-011 and D-013 as decided while §16 listed them as open. Riv has now confirmed all four directly, so §2's statuses stand and the conflict is closed by ratification, not by the agent choosing a section. The spec itself still needs updating by Marcus: §16 still lists these as open, §2 still says "same as PencilPilot", and D-016 still says no direction is decided. Per AGENTS.md the agent does not edit the spec.

## Open gaps — flags only, NOT decisions

Next unused ID: **D-028**.

- ~~**"Randomized" is ambiguous.**~~ **Closed by D-022** (5 Dec 2026): riv asked for generated pairs directly, so the ambiguity is settled in favour of generation. Spec §8.4 and §15 now contradict the build and need Marcus to update them; the agent did not edit the spec.
- **Online PvP, room codes and leaderboards are outside the current rules.** Riv described random matchmaking, room-code rooms with copyable codes, and a leaderboard fed only by random PvP. `rules.md` says the MVP is offline-only with no network calls, and D-003/D-007 repeat that. A leaderboard also needs accounts and a hosted database, i.e. a hosting decision. Nothing of this is built; it needs a Marcus spec and a change to `rules.md` before any code exists. The ranking rule riv asked about is recorded in D-023: random matchmaking only, never room codes.
- ~~**Three themes were chosen and none proposed.**~~ **Closed:** three options were offered and riv picked **A, Chalk & Chai**; the look is D-027 and lives in `core/theme/`.
- **App listing name (half of D-012)** — not given. Needed before any store listing; not needed to build.
- **Structure was a gap and is now closed by D-019.** Riv approved the proposal as filed on 4 Dec 2026 and the tree exists; rules.md's structure requirement is met by that approved tree, not by the spec.
- **`WET → DRY` is filed under "4 letters"** in spec §8.1; both words are 3 letters. Spec content, not corrected by the agent. Alternatively the pair moves to the 3-letter group.
- **Storage shape** is decided as **D-020** (it supersedes D-018); it is no longer a gap.
- **Pairs are now verified, and the spec's move counts are wrong for two of them.** G-12 ran against the exact bundled list: 29 pairs, 0 failed. Two §8.1 rows do not match the shortest path in the list — **PEN → INK is 4 moves and BIRD → FISH is 4 moves**, while the spec says 5 for both. Both pairs stay solvable, so nothing breaks; the "shortest path" label and those two counts need Marcus to update in the spec. Spec content — not edited by the agent.
- **§11 "match score" contradicts D-011.** §11 adds a point per round and shows the score on Home and Round end, but D-011 makes a match a single round, so a match score can only ever be 1–0. The build keeps a running per-player total across rematches and shows the Home line whenever either player has a win; the contradiction is flagged for Marcus rather than settled here.
- **Refusal-message precedence is an agent choice.** §6.2 lists the checks but never says which message wins when a word fails two at once (two letters changed *and* missing from the list). The build reports the structural problem first. Marcus to confirm or move the order.
- **§14 gates need a real device build**; G-11 needs a network monitor. Only G-12 could run without a device, and it passed. All fourteen other gates report **not run**, so nothing here is accepted as done.
- **§14 gates need a real device build**; G-11 needs a network monitor. All fifteen gates currently report **not run**.
- **`rules.md` is still a draft** — its own header says not to treat a rule as locked until riv confirms it.
- **Lifecycle has no entity.** rules.md asks every feature to cover add / view / edit / soft-delete-or-restore; the MVP names no saved entity that could be deleted or restored.
- **D-001 lock date** reads 5 Dec 2026 against today's 4 Dec 2026 — recorded as written.

## Modes and generated pairs — 5 Dec 2026

Built from riv's request: generated pairs (D-022), Play computer / Play a friend (D-023), the three-strength computer (D-024), local solo and PvP points (D-025), and the win animation (D-026).

New code: `core/words/word_graph.dart` (the one search both the generator and the computer use), `core/words/pair_generator.dart`, `features/game/ai/computer_player.dart`, `core/models/game_mode.dart`, `core/models/computer_difficulty.dart`. The controller gained `mode`, `difficulty`, `isComputerTurn`, `playComputerTurn()` and the two point totals; Setup now generates and previews a pair instead of listing curated ones; Home offers both modes and shows `Solo N · PvP M`; Round end shows the points earned.

**Checks run:** `flutter analyze` → no issues. `flutter test` → **40 of 40 passed**, now including the generator's proven-path test, the computer's legality and shortest-step tests, the stuck-computer concession, and the point rules for both modes.

**Not done:** no device, no widget or visual review, and the online modes are not built.

## Spec filed — 4 Dec 2026 (Phase 3)

`docs/mvp/word-ladder-mvp-spec.md` — saved verbatim from riv's paste; path confirmed before any build. Its header reads "Status: DRAFT" and "Phase 3 only — no build, no repo changes", so no app code was written.

Flags closed by the spec: the start word's ladder membership is now stated in §6.2 and confirmed by riv on 4 Dec 2026 (**D-017**), "same as PencilPilot" is answered by "Where it lives", and the spec itself now exists.

## Build scaffolded — 4 Dec 2026

Riv approved the structure proposal (D-019) and the tree was created exactly as filed: `lib/main.dart`, `lib/app.dart`, `core/constants`, `core/theme`, `core/models`, `core/words`, `core/storage`, the five `features/` screens with `game/rules` and `game/widgets`, the four shared widgets, and `tool/`. `pubspec.yaml` pins `shared_preferences 2.5.6` and `flutter_lints 6.0.0`; both word assets are declared.

**Word list built** (§4.2, §17): `tool/build_word_list.dart` read ENABLE (Puzzle Cottage JSON, downloaded 4 Dec 2026, 1,346,912 bytes, 80,376 words) and ESDB (rel-2026.02.25, hunspell `en_US-large`, 74,771 words) and wrote `assets/words/word_list.txt`: **91,550 words**, 1,719 of 3 letters, 4,965 of 4, 10,452 of 5, 17,804 of 6, 25,865 of 7, 30,745 of 8. The hunspell dictionary rather than a SCOWL source file was used because that is what the release publishes; the exact inputs are recorded above so the build is reproducible.

**Checks run:** `flutter analyze` → no issues. `dart run tool/verify_pairs.dart` (G-12) → 29 pairs, 0 failed, against the exact bundled list.

**Not done:** no gate that needs a real device has been run, the app has not been launched, and no visual review has happened.

## Current state

Repo files: `AGENTS.md`, `rules.md`, `04-preferences.md`, `DECISIONS.md`, `README.md`, `docs/mvp/` (spec, structure proposal, QA report), the Flutter tree above, and `assets/words/`. Remote is `matanguihanbenson/wordshift`, branch `main`.
