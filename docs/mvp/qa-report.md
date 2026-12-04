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
| C-10 `flutter analyze` clean and the full test suite passes | **PASS** | `flutter analyze` → no issues. `flutter test` → **46 of 46 passed**, covering the ladder rules, rung 1, undo and concede, the stored shape and the guards against bad records, plus the generated-pair path proof inside the common-word set, the computer's legality, win-taking, closest-step and parity play, and the point rules for both modes. |

## A bug these checks caught

The word list was loaded **lowercase** while every move is **uppercase**, so every submitted word would have been refused as "not in the word list". `WordListRepository` now normalises to uppercase at load and `validateMove` documents that contract. Without this, no round could be played at all.

## Checks run outside the gates

- `flutter analyze` → no issues.
- `flutter test` → 46 of 46 passed across `test/features/game/rules/`, `test/features/game/`, `test/core/words/` and `test/core/storage/`, with shared fixtures in `test/support/`.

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
