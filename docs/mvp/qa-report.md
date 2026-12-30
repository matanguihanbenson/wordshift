QA report — WordShift MVP (5 Dec 2026)

Every gate from §14 of `docs/mvp/word-ladder-mvp-spec.md` and from the start-word rule change, reported one by one. One failure blocks acceptance, and an unrun gate is reported as **not run**, never as passed.

## §14 gates

| Gate | Status | Evidence |
| --- | --- | --- |
| G-1 valid move accepted and turn passes | **not run** | Needs a device build and a played FIRE → TIRE. |
| G-2 unknown word rejected, turn stays | **not run** | Needs a device build. |
| G-3 two-letter change rejected | **not run** | Needs a device build. |
| G-4 unchanged word rejected | **not run** | Needs a device build. |
| G-5 repeated word rejected | **not run** | Needs a device build. |
| G-6 underlines correct | **not run** | The rule is exercised headlessly; the rendered rows have not been seen. |
| G-7 win detection | **not run** | Needs a played round on a device. |
| G-8 rematch swaps the starter | **not run** | Needs two played rounds. |
| G-9 undo works and cannot break the game | **not run** | Exercised headlessly; the button has not been tapped on a device. |
| G-10 concede ends the round | **not run** | Needs a device build. |
| G-11 fully offline play | **not run** | Needs a device network monitor. The app has no network package, no permission and no HTTP call, but "no call was observed" is not the gate. |
| G-12 every shipped pair re-verified against the final union list | **PASS** | `dart run tool/verify_pairs.dart` → `checked 29 pairs, 0 failed` against the exact `assets/words/word_list.txt` that ships. |
| G-13 resume after close | **not run** | Needs a device build and a forced close. |
| G-14 setup defaults | **not run** | Needs a device build. |
| G-15 no accounts, no ads, no network use | **not run** | Needs the built app's manifest inspected. |

## Start-word rule change gates

The change was implemented in rung 1 of the ladder, the board and the stored shape. C-1 to C-9 need a device; C-10 is the only one that could be checked here.

| Gate | Status | Evidence |
| --- | --- | --- |
| C-1 start word is rung 1 with its underlines | **not run** | Logic checked headlessly (rung 1, `moveCount` 0, matches all false for FIRE); not seen on a device. |
| C-2 tapping the start word row does nothing | **not run** | The start row gets no tap handler on the board, but no device tap was made. |
| C-3 tapping an earlier played word does nothing | **not run** | Same — history rows are drawn without a handler. |
| C-4 the first valid move adds rung 2 and keeps rung 1 | **not run** | Checked headlessly: ladder `[FIRE, TIRE]`, `moveCount` 1. |
| C-5 the start word is rejected as "already in the ladder" | **not run** | Checked headlessly: rejection `alreadyInLadder`, ladder length 2, turn stayed on Player 2. |
| C-6 undo on only the start word does nothing | **not run** | Checked headlessly: no error, no change. |
| C-7 three undos return to the start word, a fourth does nothing | **not run** | Checked headlessly: ladder back to one row, `moveCount` 0. |
| C-8 round end shows the full ladder and move count = length − 1 | **not run** | Checked headlessly: FIRE → SOUR is 6 rows and 5 moves. |
| C-9 restored ladder starts with the start word, still locked | **not run** | Restore repairs a stored ladder that lost rung 1; not exercised through a real close and reopen. |
| C-10 `flutter analyze` clean and the full test suite passes | **PASS** | `flutter analyze` → no issues. `flutter test` → **64 of 64 passed**, covering the ladder rules, rung 1, undo and concede, the stored shape and the guards against bad records, plus the generated-pair path proof inside the common-word set, the computer's legality, win-taking, closest-step and parity play, and the point rules for both modes. |

## Gameplay fixes gates — 5 Dec 2026

The gates of `docs/mvp/gameplay-fixes-spec.md` §12. They reuse the same G-numbers as the MVP spec above, so this table is read as that spec's list, not as a second §14.

| Gate | Status | Evidence |
| --- | --- | --- |
| G-1 computer with WALK and target WALL plays WALL | **PASS** | `computer_player_test.dart`, "plays the target one letter away (G-1)". |
| G-2 every word one move from the target plays it | **PASS** | `dart run tool/check_gameplay.dart`: 139 words at distance 1 from 6 sampled targets, 0 failures. Exhaustive for each sampled target (the words one move from it), not for every target in the list. |
| G-3 never breaks a matched letter while a protected forward move exists | **PASS** | Same tool, re-run after D-045: 30,683 states offered an equally close move that keeps the underlines, 0 breaks. Fixture-level version in `computer_player_test.dart`. |
| G-4 never increases the distance while a forward move exists | **PASS** | Same tool: 31,164 states had a forward move, 0 increases. |
| G-5 200 pairs per length, all BFS-verified, first move on the path, degree 1 and 90% degree 2 | **PASS** | Same tool, 200 per length (3, 4, 5): 600 of 600 emitted and verified in range, 600 with a first move on a shortest path, **100.0%** with two or more first moves, 0 failures. |
| G-6 no pair without an in-range BFS distance, no fixed list read | **PASS** | Every emitted pair was re-measured from the *target* (independent of the generator's own search) and landed inside 2–4, 3–5, 4–6. `pair_generator.dart` reads no list: the only inputs are the bundled word sets. |
| G-7 scoring arithmetic | **PASS** | `game_controller_test.dart`: a move that is downhill and matches a new letter is 15 + 5; finishing in par is 15 + 5 + 50 + 25; a sideways move is 10 with no match bonus; a position already paid for is not paid again; six moves instead of five loses the 25. |
| G-8 stalemate ends at once, winner by score, tie-breaks in order | **PASS** | `game_controller_test.dart`: the valve is offered instead of ending, declining ends on score, the paid Undo retracts and charges 10, and a draw is recorded when no tie-break separates the players. |
| G-9 bookkeeping | **PASS** | `game_modes_test.dart`: a local two-player win adds 0 PvP points, a computer win adds 0, a human win over the computer adds 1 solo point. |
| G-10 computer stuck | **PASS** | `game_modes_test.dart`: result `stuck`, `endedByConcession` false, message "The computer has no move." |
| G-11 a played round for 3, 4 and 5 letters on a device | **not run** | No device build exists (the repo has no `android/` or `ios/` folder), and no round has been played in the web preview. |
| G-12 analyze, full suite, build | **PASS** | `flutter analyze` → no issues. `flutter test` → **64 of 64 passed**. `flutter build web --release` → `√ Built build/web`. |
| G-13 decisions and spec filed | **PASS** | D-033–D-044 in `DECISIONS.md` (F-01–F-12 in order), D-031 marked superseded, spec at `docs/mvp/gameplay-fixes-spec.md`. |

## Profanity filter gates — 5 Dec 2026

The gates of `docs/mvp/profanity-filter-spec.md` §10. P-1, P-2, P-3, P-5, P-6, P-8 and P-10 run in `test/core/words/word_list_repository_test.dart` against the **real bundled assets** through the real `WordListRepository`; P-4, P-7 and the P-8 timing run in `tool/check_profanity.dart` so the sample can walk the whole dictionary without a Flutter binding.

| Gate | Status | Evidence |
| --- | --- | --- |
| P-1 the 26 named words are absent from both loaded sets | **PASS** | Test asserts each of the 26 is absent from `load()` and `loadCommon()`. The premise was re-checked first: all 26 were in `word_list.txt` before the filter, 19 of them in `common_words.txt`, so this is not passing on a list that never contained them. |
| P-2 no bundled word survives the filter | **PASS** | Test: 91,401 valid words and 5,924 common words (post-filter) checked against the 196 blocklist entries; both intersections are empty. |
| P-3 every named variant is listed or absent | **PASS** | All 18 named variants are listed: FUCKS, FUCKED, FUCKING, FUCKER, SLUTS, SLUTTY, SHITS, SHITTY, SHITTING, BITCHES, BITCHING, BITCHY, CUNTS, DICKS, PUSSIES, DAMNED, DAMNS, HELLS. None needed the "absent from the dictionary" route. |
| P-4 generation sample, 500 pairs per length | **PASS** | `dart run tool/check_profanity.dart 3`, `4`, `5`: **1,500 pairs, 1,500 in range, 0 refused, 0 blocked words** in any start or target. Path words are covered once rather than per pair: the generator only walks the filtered set, and the run asserts that set contains no blocklist word, so no path word can be blocked. |
| P-5 a blocked word is refused as "not in the list" | **PASS** | All 26 refused with `MoveRejection.notInList` at one letter from the current word, and the message is exactly "That's not in the word list. Try another word." The turn-keeping behaviour of a refusal is the existing contract covered by the controller suite (D-044). |
| P-6 innocent words unaffected | **PASS** | All nine (HELLO, SHELL, CLASS, GRASS, TITLE, LITTLE, PASSAGE, ASSIST, COCKPIT) still in the valid set and accepted as moves; the five 5-letter ones are still in the filtered common set, so they can still be pair endpoints. |
| P-7 the computer never plays a blocked word | **PASS** | Tool: 91,401 words checked for blocked neighbours, **0 leaks**. Scripted position: in the raw dictionary the neighbours of SHIP are `[SHIT, SHOP]`; filtered they are `[SHOP]`, and the computer played SHIP → SHOP → SHOT → SOOT, never SHIT. |
| P-8 the filter runs once at load, never per move | **PASS** | Test scans `lib/features/game/rules/` and `lib/core/words/` and finds no blocklist reference outside `word_list_repository.dart`. Timings from the tool: 91,550 valid and 5,964 common words parsed in **108–127 ms**; the subtraction itself **18–27 ms**; 149 valid and 40 common words removed. |
| P-9 full rounds on a device at 3, 4 and 5 letters | **not run** | No device or emulator exists in this workspace. |
| P-10 fail closed | **PASS** | Test with an injected bundle: a missing blocklist asset throws `FlutterError` and a comments-only file throws `StateError`, from both `load()` and `loadCommon()`; Home already renders its existing error state for a failed load. A failed read is not cached, so a retry re-reads. |
| P-11 analyze, full suite, build | **PASS** | `flutter analyze` → no issues. `flutter test` → **125 of 125 passed**. `flutter build web --release` → built. |
| P-12 decisions and spec filed | **PASS** | D-054–D-063 map to B-01–B-10 in order (filed under those IDs because the spec's D-034–D-043 were taken), spec at `docs/mvp/profanity-filter-spec.md`. |

### Not built or not verified

- **P-9 has no device behind it**, so no round was played on hardware with the filter in place.
- **The blocklist is 196 entries and is not provably complete** (D-062). Three ambiguous short forms were deliberately left off — ASS (a donkey), TIT (a bird), CRACKER (a biscuit) — because whole-word blocking would remove ordinary words from the game; that, and the rest of the list line by line, is the maintainer's content decision, not an engineering one.
- The spec's own decision IDs (D-034–D-043) and its reference to the computer's "tier rule" (D-031/D-033, replaced by D-045) are stale; neither was followed literally, and both are flagged in `DECISIONS.md`.

## Responsive layout gates — 5 Dec 2026

The gates of `docs/mvp/responsive-layout-spec.md` §8. Every size below was produced by resizing the Flutter test surface to the spec's own logical width and height — the same number an emulator would report, but **not an emulator and not a device**. All sizes were run in portrait and landscape at text sizes 1.0x, 1.3x and 2.0x. The harness fails a size if any screen reports a layout overflow or throws.

| Gate | Status | Evidence |
| --- | --- | --- |
| R-1 small phone portrait: Home, Setup, Game, Win with no overflow, no clipped text, controls reachable | **PASS** | `test/features/layout/responsive_layout_test.dart`, matrix 360×640 at all three text sizes, every screen; tile widths asserted at or above the 44 px tap floor in R-2. |
| R-2 5-tile row fits 360, same formula for 3 and 4 | **PASS** | R-2 test: at the board's real 336 px content width, a 5-letter row draws five tiles on one line, each ≥ 44 px, the row ≤ 336 px; 3 and 4 letters pass the same assertions. |
| R-3 standard and large phones, no overflow, buttons do not balloon | **PASS** | Matrix 390×844 and 430×932; the button width is capped by the frame (`contentMaxWidth`) and asserted on a phone in the R-4 button test. |
| R-4 tablet caps and centres, no edge-to-edge stretch, no giant buttons | **PASS** | R-4 tests: at 768×1024 the content box is ≤ 520 px wide and its centre is the screen centre; the primary button is ≤ 520 px. |
| R-5 foldable folded and unfolded | **PASS** | Matrix 360×720 and 800×1000, all screens, all text sizes, both orientations. |
| R-6 dual-screen: nothing crosses the hinge gap | **PASS (harness)** | R-6 test: a synthetic 12 px vertical hinge at 540 px width, and the content rect is asserted to sit entirely on one side. **No dual-screen hardware or emulator was available**; the seam is simulated through `MediaQuery.displayFeatures`. |
| R-7 landscape: current word and Submit visible and reachable | **PASS** | Every matrix size is also run with width and height swapped; Submit is pinned outside the scroll area and R-11 asserts it inside the viewport on a 320 px-tall screen. |
| R-8 text 1.3x | **PASS** | Matrix at 1.3x on all seven sizes, both orientations. |
| R-9 text 2.0x | **PASS** | Matrix at 2.0x on all seven sizes, both orientations. Letter glyphs scale down inside their tile rather than clipping. |
| R-10 rotation keeps round, ladder, scores and current word | **PASS** | R-10 test: two rungs played, surfaces swapped 390×844 → 844×390, ladder, current word, player and rung count all unchanged. |
| R-11 short screen scrolls, current word and Submit reachable | **PASS** | R-11 test at 360×320: Submit's rect is inside the viewport and the board owns a scroll view. |
| R-12 safe area: nothing under a notch, bar or cutout | **PASS (harness)** | R-12 test with a 44 px top and 34 px bottom inset: the title starts below the notch inset; every screen is wrapped in `SafeArea`. Not a real cutout. |
| R-13 rules.md rule 24 and DECISIONS.md decision filed | **PASS** | R-13 test reads `rules.md` and `DECISIONS.md` from the repo and asserts the rule text and the decision row. Note: the decision is **D-053**, not the spec's D-033, which was taken — see the conflicts below. |
| R-14 analyze clean, full suite passes | **PASS** | `flutter analyze` → no issues. `flutter test` → **117 of 117 passed**. `flutter build web --release` → built. |

### Conflicts found

- **The spec's decision ID is already used.** The spec asks for D-033 and says the next ID is D-034; the log has run to D-052. The rule is filed once, as **D-053** (D-054 is next free), with the spec flagged for an ID update. Reusing D-033 was not possible without breaking the one-ID-per-decision rule.
- **The spec calls D-016 still open.** The theme was settled by D-027 and has shipped since; no colour, font or tile style was changed here, so nothing conflicts in the build, but the reference should point at D-027.
- **The 520 px content cap and the 96 px tile ceiling are agent-chosen.** The rule requires relative sizing but names no numbers; these two were picked to keep a tablet readable and a phone's tiles tappable, and are one constant each in `design_tokens.dart`.

### Not built or not verified

- No device, emulator, foldable or dual-screen hardware was used. Every size is a resized test surface, and R-6/R-12 use a synthetic hinge and synthetic safe-area insets.
- Setup's generated-pair card was only laid out in its "generating" state: pair generation runs in an isolate, which does not complete under the test's fake clock. The card contains wrapping text, but that one state was not measured at 2.0x.
- The rebuilt screens have not been looked at in a browser; the preview answers 200 but was not opened.

## Stalemate gates — 5 Dec 2026

The gates of `docs/mvp/stalemate-spec.md` §9. S-gates only; they do not reuse the G-numbers.

| Gate | Status | Evidence |
| --- | --- | --- |
| S-1 scripted dead end: stalemate declared, cause A named, round ends by §6 | **PASS** | `game_controller_test.dart`, "a dead end offers the valve and names cause A (S-1)": TIRE with its only neighbour (FIRE) played → `isStalemate`, `stalemateCause` `allPlayed`, notice sentence compared to the spec's wording, then declining ends the round on score with result `win`. |
| S-2 one unused neighbour that breaks a matched letter → not a stalemate | **PASS** | Same file, "a move that breaks an underline is still a move (S-2)": XOT (keeps the T of CAT, par 4) with XOX the only neighbour, which breaks that T → not stalemate, XOX accepted, ladder `[XOT, XOX]`. |
| S-3 one unused neighbour that increases distToTarget → not a stalemate | **PASS** | Same file, "a move that goes further from the target is still a move (S-3)": ABBB (2… 3 moves out) with only BBBB left, four moves out → not stalemate, BBBB accepted. |
| S-4 Undo from the offer: one move back, −10, play continues, check re-runs | **PASS** | Same file, "the paid Undo rewinds one move and re-runs the check (S-4)": ladder loses the word, the stuck player is charged 10, the turn returns to the player who played it, the notice clears, and a legal move is accepted from the earlier word. |
| S-5 stalemate end: winner by score, tie-breaks in order, no +50 and no +25 | **PASS** | Same file: winner by score, the move-count tie-break and the draw case are covered by the existing stalemate tests; the new assertion checks every move score has `finishBonus == 0` on a stalemate end. |
| S-6 computer with no legal neighbour → result `stuck`, "The computer has no move." | **PASS** | `game_modes_test.dart`: result `stuck`, `endedByConcession` false, message "The computer has no move." (unchanged by this spec; the same detector now raises it). |
| S-7 property test over the whole dictionary: detector set = validator set | **PASS** | `dart run tool/check_stalemate.dart`: 91,550 words with nothing played and 15,515 words with one neighbour already played, **0 disagreements**, exit 0. Sampled every fourth word for the played-word pass. |
| S-8 full rounds on a device at 3, 4 and 5 letters | **not run** | No device build exists (no `android/` or `ios/` folder), and no round has been played in the preview. |
| S-9 analyze clean, full suite passes, build succeeds | **PASS** | `flutter analyze` → no issues. `flutter test` → **67 of 67 passed**. `flutter build web --release` → built. |
| S-10 decisions and spec filed | **PASS** | D-046–D-051 map to S-01–S-06 in order, D-052 covers the notice and the stored cause, fixes-spec §7 is cross-referenced in D-046/D-050/D-051, spec at `docs/mvp/stalemate-spec.md`. |

### Conflicts found

- **Fixes-spec §7.2/F-08 offers a hint at a dead end; S-05 removes it.** Detection conflicts resolve in this spec's favour, but this is not a detection point, so it is flagged rather than settled: built to S-05 (Undo, Concede, End round at the notice; Hint during play), fixes spec left unedited. D-050.
- **Everything else is consistent.** The ending rule, the −10 Undo, the `stuck` result and the absence of bonuses are the same in both specs; S-06 restates them.

### Before and after


Before this change the generator had no start-word gate at all: the only recorded generation evidence was a one-off sample of 10 pairs per length with 0 failures, with no measurement of a first move on the path and no degree requirement. After it, the same tool emits 200 per length and measures all four properties: 600 of 600 verified, 600 with a first move on a shortest path, 100% with two or more first moves.

### Not built as the spec says

- ~~**§5.2 (keep the difficulty setting)**~~ — dropped at riv's direction (D-045): no difficulty is kept or restored, and the computer plays the closest legal word. E-14 (the Relaxed difficulty) goes with it. The filed spec still contains both, so it needs Marcus to strike them.

The pick rule itself was settled after the first build. Riv directed that the computer "just pick the closest move to the target, with no difficulty levels" (D-045), which also removed the old order that held a distance ahead of a forward move that breaks an underline. The gates below were re-run against that rule.
- **F-06's rule change is built, but `rules.md` still says the first player to play the target wins.** `rules.md` outranks the spec and the agent may not edit it, so this is flagged for Marcus rather than settled.
- **F-12's turn-passing** — `rules.md` says an invalid move does not pass the turn; the build keeps the turn and scores nothing for the refused word.

## A bug these checks caught

The word list was loaded **lowercase** while every move is **uppercase**, so every submitted word would have been refused as "not in the word list". `WordListRepository` now normalises to uppercase at load and `validateMove` documents that contract. Without this, no round could be played at all.

## Checks run outside the gates

- `flutter analyze` → no issues.
- `flutter test` → 47 of 47 passed across `test/features/game/rules/`, `test/features/game/`, `test/core/words/` and `test/core/storage/`, with shared fixtures in `test/support/`.

The suite is the one C-10 asks for: it is committed, so it runs on every future change rather than being a script this session used once.

## Not run, and why

The app has never been launched. G-12 proves the pairs are solvable in the shipped list, and the unit suite proves the rules and the stored shape behave as specified; neither proves a round can be played on a device. C-1 to C-9 and the fourteen §14 device gates remain unrun.

## Web target run — 5 Dec 2026

The web platform files were added with `flutter create . --platforms=web --no-pub` (only `web/` kept; the template `test/`, `.metadata`, `.gitignore`, `.idea/` and `wordshift.iml` were removed, and `pubspec.lock` was restored after `flutter create` truncated it). `README.md` was byte-compared before and after and is unchanged.

Served with `flutter run -d web-server --web-hostname=127.0.0.1 --web-port=8080` and loaded in a Chromium browser.

**Renders:** Home (title, Play, How to play). Setup (two name fields, 3/4/5 length selector with 4 selected, all twenty 4-letter pairs as radio rows, Random pair, Start round). Assets resolve: `assets/assets/words/word_list.txt` 200 and `additions.txt` 200. No console errors or failed requests during load.

**Not verified:** the board, round end and How to play screens. Input stopped reaching the engine after the first navigation — the preview tab is hidden, so Chromium pauses the animation frames Flutter needs, and synthetic DOM events are not a substitute for real input. Nothing here says those screens are broken; they were simply not seen.

**Finding — the web build is not offline.** Loading fetches `https://fonts.gstatic.com/s/roboto/...` for the default Material font. D-007 and G-11 require no network use, so the web target fails that gate until Roboto is bundled as an asset (and D-016's font choice is made).

**Finding — no accessibility tree.** Flutter's semantics placeholder sits at 1x1 off-screen (-1, -1), clicking it did not attach semantics, and no `flt-semantics` nodes were created. Screen readers therefore get nothing from the web build, and scripted/automated clicking cannot address widgets.
