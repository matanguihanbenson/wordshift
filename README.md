# WordShift

A two-player word ladder game played pass-and-play on a single device. A round gives both players a start word and a target word of the same length, for example FIRE to SOUR. Players take turns changing exactly one letter of the current word to form a new valid English word. Letters that match the target in the exact position are underlined. The start word is the first rung of the ladder and is locked: it cannot be edited, replaced or removed, and only the current word is editable. The first player to play the target word wins the round.

The MVP is the core loop only: set up a round, play the ladder, win, rematch. No leaderboard, no online multiplayer, no accounts, no ads, no monetisation — those are listed as post-MVP in the spec and are not this build.

## Status

**Scaffolded — 5 Dec 2026. Core loop implemented, start word locked, not yet played.**

The tree approved as filed in [`docs/mvp/flutter-structure-proposal.md`](docs/mvp/flutter-structure-proposal.md) now exists (D-019), and `flutter analyze` reports no issues. The bundled list is built: 91,550 words from ENABLE ∪ ESDB, with the exact inputs recorded in `DECISIONS.md`.

Gate **G-12 passes** — all 29 curated pairs have a path in the exact bundled list — and **C-10 passes**: `flutter analyze` is clean and `flutter test` runs **27 checks** over the ladder rules, the start-word rule and the stored shape. The start-word gates **C-1 to C-9 are not run** (they need a device), as are the other fourteen §14 gates. See [`docs/mvp/qa-report.md`](docs/mvp/qa-report.md) — nothing there should be read as proof that a round plays correctly.

The platform is decided: **Flutter** (D-009), Flutter 3.47.7 / Dart 3.13.5. The app listing name in `core/constants/app_strings.dart` is still open with riv. How a pair is chosen was decided later: pairs are generated per round (D-022, D-035), and the old curated list was removed (D-077).

## Files — read in this order

| File | What it is |
| --- | --- |
| [`AGENTS.md`](AGENTS.md) | How to work on this project: what gets read and written, spec filing, the supersede rule, the file hierarchy, the zero-knowledge rule. |
| [`rules.md`](rules.md) | The fixed rules: code quality, game rules, scope and offline, structure, performance, decisions and specs, test-before-done. **Currently a draft** — its own first lines say "DRAFT for riv to discuss and confirm — do not treat a rule as locked until riv confirms it." |
| [`04-preferences.md`](04-preferences.md) | Design preferences as riv decides them. The agent applies this file rather than inventing a look. |
| [`DECISIONS.md`](DECISIONS.md) | Every decision with its reason, by D-number. Read before building, updated after every session. |
| [`docs/mvp/word-ladder-mvp-spec.md`](docs/mvp/word-ladder-mvp-spec.md) | The MVP build spec: word list, rules, screens, curated pairs, edge cases, QA gates. |

Authority runs highest first: `rules.md` > `AGENTS.md` > ratified decisions in `DECISIONS.md` > the build spec > code comments. A lower file never overrides a higher one; on conflict the work stops and the conflict is flagged.

## What the files establish

These are recorded as decided, each with its D-number in `DECISIONS.md`:

- **D-001** — the product name is WordShift. It was the working title "Word to Word".
- **D-002** — two players, one device, pass-and-play. One shared ladder chain; players alternate adding a word.
- **D-003** — MVP scope is the core loop only, with no leaderboard, accounts, online play, ads or monetisation.
- **D-004** — valid words come from the ENABLE + ESDB union, bundled in the app and checked offline.
- **D-005** — the Free Dictionary API is never the validity judge. It may later show definitions only.
- **D-006** — the official Scrabble lists (TWL / CSW) are not used; ENABLE is the public-domain choice.
- **D-007** — offline-first: the MVP plays with no account and no internet connection.
- **D-008** — direction only, for later work: when leaderboards arrive, scores sync when online and queue locally when offline, with the server keeping the best score per player. The leaderboard itself is not designed here.
- **D-009** — the platform is Flutter. PencilPilot is a separate project riv built; it is not a reference for this app and its code is not reused.
- **D-010** — word lengths are 3, 4 and 5 letters, default 4.
- **D-011** — one round per match: one pair = one round, the player who reaches the target wins round and match, and a rematch is the same pair with the other player starting. No best-of series.
- **D-012** — the repo is `wordshift`, at https://github.com/matanguihanbenson/wordshift.
- **D-013** — input is letter tiles: tap a tile to select it, then type the letter that replaces it. One tile per turn.
- **D-014** — Undo and Concede buttons on the game board, as specified in spec §6.4–6.5.
- **D-015** — user-facing copy: the §10 messages and the screen labels adopted as written, **provisionally** ("for now"); riv may rewrite any string later.
- **D-016 (direction only)** — the look is playful, fun, cartoon-like and energetic, in the feel of Wordle and other casual word games: bright colours, chunky rounded tiles, small lively motion. Specific colours and fonts are **not** chosen.
- **D-017** — the start word is rung 1 of the ladder and is locked: it cannot be edited, replaced or removed, its tiles are display-only, and the move count is the words added after it, so a six-row ladder is 5 moves.
- **D-018** — storage shape: one JSON document under one `shared_preferences` key, holding the resumable round, both scores, both names and a write-only history list for the later leaderboard.
- **D-019** — the build structure is approved as filed and exists in the repo.

Scope guards that flow from these: the MVP makes no network calls, adds no accounts, ads or analytics, and does not change the word list's validity rules. Every post-MVP feature is listed in §15 of the spec and must not be built.

## Not yet decided — do not invent these

- **App listing name** — the other half of D-012. The repo name is settled; the name it ships under is not.
- **D-016 specifics** — exact colours, fonts and tile style. Riv reviews the built look; no palette or font is to be invented and treated as locked.
- **How a pair is chosen** — see the open question below; the build implements one reading and flags it.
- **Any visual review** — nothing has been looked at on a screen, and D-016's specifics are still riv's to decide.

There is also no folder tree or file naming anywhere in the handoff. `rules.md` requires the exact structure to be written in the build spec before code is laid down, so it is a blocking gap, not something to improvise.

### Open question for riv

**How are pairs chosen?** Riv's answer on word lengths included "they are randomized". Spec §8.4 already says the Random pair button picks **from the 27 curated pairs**, while §15 lists pair **generation** as post-MVP. So this needs one line: (a) random over the curated list with the length still chosen at setup — already in scope; (b) the app invents new pairs — post-MVP, out of scope; or (c) the length is randomised too. Not interpreted by the agent.


## Known conflicts and gaps

- **The spec is stale against the ledger.** §2 still describes Flutter as "same as PencilPilot", §16 still lists D-009, D-010, D-011 and D-013 as open, D-016 still says no direction is decided, and §8.1 still files `WET → DRY` under "4 letters" although both words are 3 letters. The §2-versus-§16 conflict itself was closed on 4 Dec 2026 by riv ratifying all four directly — but the spec text needs updating by Marcus, and the agent does not edit specs.
- **No QA gate has been run.** §14 requires a real device build, a network monitor for G-11, and a re-verification of all 27 curated pairs against the final bundled list for G-12. All fifteen gates currently report "not run". No pair in §8 has been independently verified in this workspace.
- **`rules.md` is an unconfirmed draft**, yet it ranks above every other file. It is treated as advisory until riv confirms it.
- **Lifecycle has no entity.** `rules.md` asks every feature to cover add / view / edit / soft-delete-or-restore, but the MVP names no saved entity that could be deleted or restored.
- **D-001's lock date reads 5 Dec 2026** while the current date is 4 Dec 2026. Recorded as written, not corrected.

## How work is done here

The project follows the Riv–Marcus Workflow: riv makes every final call on price, scope, timeline and yes/no; Marcus writes the specs and audits the build; the coding agent builds the code and does not change the plan on its own. Work happens in dev first and is never pushed straight to production.

A task is done only when its QA gates pass and are reported gate by gate. A file existing is not proof; a passing gate is. No feature from §15 of the spec is built, and nothing is claimed as complete, shippable or store-ready while any gate fails or any decision above remains unanswered.
