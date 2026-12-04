Flutter structure proposal — WordShift MVP

Status: **PROPOSAL — awaiting riv's approval.** Not a decision. While unapproved, no file listed here may be created, and `DECISIONS.md` records this as a gap, not an entry.

Written: 4 Dec 2026. Author: coding agent. Source of the requirement: `rules.md` ("The exact structure — folder tree, file names, where shared components live, and naming — must be written in the build spec. Follow that structure exactly. If a spec does not give it, stop and flag it.") and spec §17.

Platform: Flutter (D-009). Toolchain present: Flutter 3.47.7 stable.

## 1. What this covers

The five screens of the MVP (spec §7: Home, Setup, Game board, Round end, How to play), the rules engine (§6), the word list (§4), pair selection (§8), offline state (§12) and the two build-time checks the spec demands (G-12 pair verification, §4.2 list build).

It does not cover anything in §15 (post-MVP), and it does not decide any visual value (D-016 specifics are still riv's).

## 2. Conventions

- Directories and file names: `snake_case`. Classes: `PascalCase`. One public widget or class per file.
- Suffixes state the role, so a file's job is readable from its name: `_screen.dart` (a route's page), `_controller.dart` (state for one screen), `_repository.dart` (reads a data source), `_validator.dart` / `_highlighter.dart` (pure rules), `_store.dart` (persistence).
- Screens hold layout and wiring only. Rules live in plain Dart with no Flutter imports except where a widget needs them, so the rules can be reasoned about and exercised without a device.
- No `index.dart` barrel files in the MVP: they hide the dependency direction and make it harder to see what a screen imports.
- One `MaterialApp` (`app.dart`), routes declared in one place.

## 3. The tree

```
wordshift/
├── analysis_options.yaml            lint rules; flutter_lints pinned
├── pubspec.yaml                     SDK constraint; every dependency pinned exactly
├── README.md  AGENTS.md  rules.md  04-preferences.md  DECISIONS.md  docs/
├── assets/
│   └── words/
│       ├── word_list.txt            generated: ENABLE ∪ ESDB, lowercase, 3–8 letters, one per line
│       └── additions.txt            hand-curated words merged at build time (§4.2 step 5)
├── lib/
│   ├── main.dart                    entry point; runApp only
│   ├── app.dart                     MaterialApp, theme, route table
│   ├── core/
│   │   ├── constants/
│   │   │   ├── app_assets.dart      asset paths in one place, so a rename breaks one line
│   │   │   └── app_strings.dart     every user-facing string (D-015); one file to review copy in
│   │   ├── theme/
│   │   │   ├── design_tokens.dart   colour/spacing/radius placeholders — D-016 specifics go here when riv supplies them
│   │   │   └── app_theme.dart       assembles ThemeData from the tokens
│   │   ├── models/
│   │   │   ├── word_pair.dart       start, target, length
│   │   │   ├── ladder_word.dart     a word plus its per-letter match flags
│   │   │   ├── move_rejection.dart  enum of the §10 rejections; maps to a string key
│   │   │   └── game_snapshot.dart   the persisted shape (see §7)
│   │   ├── words/
│   │   │   └── word_list_repository.dart   loads the asset once, exposes a Set<String>
│   │   └── storage/
│   │       └── game_store.dart      save/load the snapshot (§12.2), no network
│   ├── features/
│   │   ├── home/
│   │   │   └── home_screen.dart
│   │   ├── setup/
│   │   │   ├── setup_screen.dart
│   │   │   ├── data/
│   │   │   │   └── starter_pairs.dart     the §8 curated pairs as a const list
│   │   │   └── widgets/
│   │   │       └── pair_choice_list.dart  length grouping + Random pair
│   │   ├── game/
│   │   │   ├── game_screen.dart
│   │   │   ├── game_controller.dart       ChangeNotifier: ladder, turn, submit, undo, concede
│   │   │   ├── rules/
│   │   │   │   ├── move_validator.dart    §6.2 checks 1–5, pure Dart
│   │   │   │   └── match_highlighter.dart §6.3 exact-position underlines, pure Dart
│   │   │   └── widgets/
│   │   │       ├── board_header.dart      target (fully underlined) + start word
│   │   │       ├── turn_banner.dart
│   │   │       └── message_bar.dart       §10 message area; clears on tile edit
│   │   ├── round_end/
│   │   │   └── round_end_screen.dart
│   │   └── how_to_play/
│   │       └── how_to_play_screen.dart
│   └── shared/
│       └── widgets/
│           ├── letter_tile.dart           one tile: glyph, underline flag, selected state
│           ├── word_row.dart              a word as tiles
│           ├── ladder_view.dart           the ladder list; used by game and round end
│           └── primary_button.dart        Play / Start / Submit / Rematch / New pair
└── tool/
    ├── build_word_list.dart         §4.2: fetch, union, lowercase, filter, write the asset
    └── verify_pairs.dart            G-12: every §8 pair has a path in the exact bundled list
```

## 4. Where shared widgets live

**`lib/shared/widgets/` holds a widget only when two or more features use it.** Until then it stays in `features/<feature>/widgets/`. Moving it up is one `git mv`, not a rewrite.

Applied to this MVP:

- `letter_tile`, `word_row`, `ladder_view` — shared, because the game board and the round-end screen both render the ladder with underlines. Building them twice would also risk the two screens disagreeing about §6.3, which is a correctness bug, not just duplication.
- `primary_button` — shared across Home, Setup, Game and Round end.
- `turn_banner`, `board_header`, `message_bar`, `pair_choice_list` — one consumer each, so they stay in their feature. Promoting them early would invent a "shared" folder that shares nothing.

`lib/shared/` deliberately has no second subfolder yet (`services/`, `utils/` and similar appear only when real shared code needs a home). Empty scaffolding is structure nobody reviews.

## 5. Which spec section each file answers

| Spec | File |
| --- | --- |
| §6.1 input, §6.2 validity | `features/game/game_controller.dart`, `features/game/rules/move_validator.dart` |
| §6.3 underlining | `features/game/rules/match_highlighter.dart`, `shared/widgets/word_row.dart` |
| §6.4 undo, §6.5 concede, §6.6 turn order | `features/game/game_controller.dart` |
| §4 word list | `core/words/word_list_repository.dart`, `assets/words/*` |
| §7.1–§7.5 screens | one `_screen.dart` per screen in `features/*` |
| §8 pairs | `features/setup/data/starter_pairs.dart` |
| §10 messages | `core/constants/app_strings.dart`, `features/game/widgets/message_bar.dart` |
| §12.1–§12.2 state | `core/storage/game_store.dart`, `core/models/game_snapshot.dart` |
| §13 edge cases | spread across the validator, controller and screens; no file of their own |
| G-12 | `tool/verify_pairs.dart` |

## 6. Dependencies

Pinned exactly, per `rules.md`.

- `flutter` (SDK), `flutter_lints` (dev) — nothing else assumed.
- **`shared_preferences`** — proposed for §12.2. One JSON string under one key; small, official, offline, no native setup beyond the plugin, and easy to replace. Alternative considered: `hive`/`sqflite` (more machinery than a single round + score needs) and a hand-rolled file (needs path handling and migrations for no gain). **This choice is the D-017 candidate** — the spec hands storage shape to the agent, so it becomes a recorded decision at build start, not silently here.

Not added, on purpose: no state-management package (one `ChangeNotifier` per screen is enough for five screens), no font or icon package (D-016 has no font), no network or HTTP package (D-007), no analytics, no crash reporting.

## 7. Storage shape (proposal, pending D-017)

One record, written on every completed move and on round end, under a single key:

```
{ schemaVersion: 1,
  inProgress: { pair: {start,target,length}, ladder: [ {word, matches:[bool]} ],
                turn: 1|2, startPlayer: 1|2, moveCount: n },
  score: { player1: n, player2: n },
  names: { player1: string, player2: string },
  history: [ { playerName, pair, moves, result, date } ] }   // §12.2 hook, write-only in MVP
```

`schemaVersion` exists so the post-MVP leaderboard work can migrate rather than guess. `history` is written and never read in the MVP — it is the §12.2 hook and nothing more.

## 8. Deliberately absent

- **No Settings page.** `rules.md` puts a feature's settings on its own page; the MVP has none.
- **No add / edit / soft-delete surface.** `rules.md` asks every feature to cover that lifecycle, but the MVP has no user-created entity: a round is played and remade, and `history` is write-only. This proposal treats "no such surface" as the honest answer and states it here rather than inventing a record manager to satisfy the checklist.
- **No network permission, no accounts, no ads, no analytics** (D-003, D-007, G-11, G-15).
- **No `test/` tree** in this proposal — the §14 gates are device gates. Unit tests for the validator and highlighter would be cheap and are worth adding if riv wants them; they are not proposed as required structure.

## 9. Open questions for riv

1. **Approve this structure, or change it?** Until approved it stays a gap in `DECISIONS.md`, and no file is created.
2. **`shared_preferences` for storage** — acceptable as D-017 when the build starts?
3. **Pairs as a Dart const list** (`starter_pairs.dart`) rather than a JSON asset — fine? It compiles the 27 pairs in, so there is no parse step and no second asset, at the cost of a rebuild to change a pair.
4. **No add/edit/delete surface** — confirm the MVP has none, so `rules.md`'s lifecycle rule is answered rather than dodged.
5. **`tool/` scripts** — the two build-time scripts are needed for §4.2 reproducibility and G-12. Keep them, or run those steps another way?
