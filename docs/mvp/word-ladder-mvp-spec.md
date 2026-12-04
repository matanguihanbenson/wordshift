WordShift — MVP Spec

Status: DRAFT — for riv to send to the coding agent herself. Marcus sent nothing.
Written: 5 Dec 2026
Name: WordShift (LOCKED by riv, 5 Dec 2026, voice call; was working title "Word to Word").
Genre: word ladder (two-player).
Workflow: Riv–Marcus Workflow, Phase 3 (Specification). This spec is Phase 3 only — no build, no repo changes.
Where it lives: this is a NEW standalone app. It is NOT part of the pr-axis CRM and NOT part of PencilPilot. It has its own repo (name OPEN, see D-012) and its own app listing when it ships. Nothing in this spec touches the CRM or PencilPilot code.

## 1. Overview

WordShift is a two-player word ladder game. Two players share one device (pass-and-play). A round gives both players a start word and a target word of the same length, for example FIRE to SOUR. Players take turns. On your turn you change exactly ONE letter of the current word to form a new valid English word, moving closer to the target. Letters that already match the target word in the exact position are underlined. The first player to play the target word wins the round.

The MVP is the core loop only: set up a round, play the ladder, win, rematch. No leaderboard, no online multiplayer, no accounts, no ads, no monetisation. Those are later additions (see §15).

The game is OFFLINE-FIRST (decided by riv, 5 Dec 2026). The MVP works fully offline: the word list is bundled in the app, every validity check is local, game state is stored on the device, no account and no internet connection are needed to play. See §12.

## 2. Decisions

| ID | Decision | Status |
| --- | --- | --- |
| D-001 | Name is WordShift. Was working title "Word to Word". | LOCKED (riv, 5 Dec 2026) |
| D-002 | Two-player, same device, pass-and-play. One shared ladder chain; players alternate adding a word. | DECIDED (riv, 5 Dec 2026) |
| D-003 | MVP scope is the core loop only (§5). No leaderboard, accounts, online play, ads or monetisation in MVP. | DECIDED (riv, 5 Dec 2026) |
| D-004 | Valid words come from the ENABLE + ESDB union (§4), bundled in the app, checked offline. | DECIDED (verified 5 Dec 2026) |
| D-005 | The Free Dictionary API (api.dictionaryapi.dev) is NEVER the validity judge. It is a frozen wordlist that returns 404 for real modern words (webhook, rizz, kubernetes). It may be used later only to show definitions, never to judge validity. | DECIDED |
| D-006 | The official Scrabble lists (TWL / CSW) are NOT used. ENABLE is the public-domain choice. | DECIDED |
| D-007 | Offline-first (§12): MVP plays fully offline; no account, no internet needed. | DECIDED (riv, 5 Dec 2026) |
| D-008 | Later score sync direction: when leaderboards arrive, scores sync when online and queue locally when offline; conflict rule is server keeps the best score per player. The leaderboard itself is NOT designed in this spec. | DECIDED direction (riv, 5 Dec 2026) |
| D-009 | Platform is Flutter (same as PencilPilot). | DECIDED (riv, 5 Dec 2026) |
| D-010 | Word lengths in MVP: 3, 4 and 5 letters. Players pick the length at match setup; default is 4 letters. 3 is quick and good for first rounds, 4 is the classic ladder length with the most pairs, 5 is the real challenge. 6+ stays out of MVP — ladders get long and thin. | DECIDED (riv, 5 Dec 2026) |
| D-011 | One round per match. One pair = one round; the player who reaches the target wins the round and the match. Rematch is the same pair with the other player starting (§11). No best-of series in MVP. | DECIDED (riv, 5 Dec 2026) |
| D-012 | Repo name and app listing name. | OPEN |
| D-013 | Input method: letter tiles — tap a tile to select it, then type a letter to replace it (§6.1). Only one tile can be changed per turn. | DECIDED (riv, 5 Dec 2026) |
| D-014 | Undo and concede buttons (§6.4, §6.5). | OPEN — proposed, riv to confirm |
| D-015 | All user-facing copy (button labels, error messages, win text). Proposed copy is in §10. | OPEN — riv to sign off |
| D-016 | Visual design direction: playful, fun, cartoon-like, energetic — the feel of Wordle and other casual word games. Bright colours, chunky rounded tiles, small lively motion (tile pop on a valid move, celebration on a win). Never boring, flat or dead. No specific colours or fonts chosen yet — the agent works in this direction and riv reviews the look. | DECIDED direction (riv, 5 Dec 2026) |
| D-017 | The start word is rung 1 of the ladder and is locked. It is shown as the first row, counts in the ladder for the duplicate check (start word included), and cannot be edited, replaced or removed. Only the current word is editable; the move count is the words added after the start word, so ladder length is move count + 1. | DECIDED (riv, 5 Dec 2026), from the coding agent's suggestion |

Rules for the coding agent (standing): read DECISIONS.md before building and update it after finishing. Record every decision from this spec in DECISIONS.md with its D-number. If a decision in this spec turns out to be wrong during the build, the agent records the change as a new decision in DECISIONS.md and does not silently rewrite this spec. Never claim the build is complete before the QA gates in §14 all pass. Riv provides AGENTS.md, rules.md, 04-preferences.md and DECISIONS.md alongside this spec. Read them first, in that order, before building, and follow them. Do NOT create your own versions of AGENTS.md or rules.md, and do NOT copy PencilPilot's or the CRM's versions: their rules are for tracing and billing, not for this game. Before every later build session, read AGENTS.md, rules.md, 04-preferences.md and DECISIONS.md.

## 3. The game in one paragraph

A round starts with a start word and a target word of equal length, shown side by side. The current word is shown as letter tiles. Player 1 goes first. On a turn, the player changes exactly one letter of the current word to make a new valid English word. The new word must be in the bundled word list, must differ from the current word in exactly one position, and must not already appear in this round's ladder. If the move is valid, the word is added to the ladder, any letters that now match the target in the exact position are underlined, and the turn passes to the other player. If the move is invalid, the turn does not pass and the player sees why (§10). The player who plays the target word wins the round. Then the round-end screen offers Rematch (same pair, other player starts) or a New pair.

## 4. Word list — ENABLE + ESDB union

### 4.1 What the list is

Base: ENABLE (Enhanced North American Benchmark Lexicon). Public domain, ~173,000 words, the de-facto standard word list for word games (Scrabble clones, Words With Friends, the Wordle guess pool).

ENABLE is FROZEN. It was compiled in the late 1990s and does NOT contain new words. Do not claim ENABLE is current on its own.

Supplement: ESDB (English Speller Database, formerly SCOWL v2). Actively maintained, permissive MIT-like licence, at https://github.com/en-wl/wordlist. Release 2026.02.25 added 1,500+ new high-frequency words plus modern words such as doomscrolling, influencer, neurodiversity, ChatGPT, LLM, codebase.

The game list is the UNION of ENABLE and ESDB, deduplicated, lowercased, filtered to the lengths the game supports.

Convenient ENABLE download: Puzzle Cottage publishes ENABLE as JSON at https://puzzlecottage.com/data/enable-word-list.json — 80,376 words of 1–8 letters. The ENABLE GitHub mirror is https://github.com/dolph/dictionary.

### 4.2 How the agent builds the list

1. Download ENABLE (Puzzle Cottage JSON or the GitHub mirror) and the current ESDB release from https://github.com/en-wl/wordlist. Record the exact versions used (ENABLE mirror date, ESDB release number) in DECISIONS.md so a rebuild is reproducible.
2. Union the two lists, deduplicate, lowercase everything.
3. Filter to word lengths 3–8 for the bundle. MVP play uses 3–5 letters (D-010); 6–8 are bundled now so later lengths need no list change.
4. Bundle the final list as a local asset in the app (for example assets/words/word_list.txt, one word per line). Load it at startup into a local set. Validation is a local set lookup. No network call is made to validate a word, ever.
5. Keep a small curated additions file (for example assets/words/additions.txt) that is merged into the list at build time. This is where words we add ourselves go between releases.
6. The bundled list only changes when the app updates. A new list ships with each release. There is no in-app list download in MVP.

### 4.3 What the list is NOT

Not the Free Dictionary API (see D-005). Not TWL/CSW (see D-006).

SCOWL/ESDB frequency data may be used LATER to rank word commonness for puzzle generation (for example a "common words only" mode). That is post-MVP work, not this spec.

## 5. Core loop, step by step

1. **Home.** Player opens the app. Home shows: Play, How to play, and the current round's score if a match is in progress (see §7.1).
2. **Setup.** Player 1 and Player 2 names are entered (defaults "Player 1" / "Player 2" if left blank). A word pair is chosen: for MVP the player picks from the curated starter list (§8) or taps Random pair. Player 1 starts.
3. **Round.** The game board shows the start word, the target word, the ladder so far, and whose turn it is. Players alternate moves (§6).
4. **Move.** Current player changes one letter, submits, and the app validates (§6.2). Valid: word joins the ladder, turn passes. Invalid: message shown, turn stays, no word added.
5. **Win.** The player who submits the target word wins the round. Round-end screen shows the winner, the full ladder, and the move count.
6. **Again.** Rematch (same pair, other player starts first) or New pair (back to setup with a new pair) or Home.

### 5.1 Rung 1 is the start word (D-017)

The start word is the first rung of the ladder and it is locked. It is shown in the ladder history from the moment the round starts, counts in the ladder for the duplicate check, and is never edited, replaced or removed during the round. The move count is the words the players added after it, so a six-word ladder such as FIRE → TIRE → TORE → TORR → TOUR → SOUR is 5 moves.

## 6. Rules

### 6.0 Rung 1 — the start word (D-017, DECIDED)

The ladder's first entry is always the start word. Construction of a round puts it in as rung 1 and no code path builds a ladder without it. Its tiles are display-only: the player cannot select the row, no action swaps it for another word, and a tap on it is not a move, so no §10 message appears. Undo never removes rung 1, and only the current word (the last row) is editable tiles.

### 6.1 Input (D-013, DECIDED)

The current word is shown as letter tiles, one tile per letter. The player taps a tile to select it, then types a letter to replace it. Only one tile can be changed per turn: selecting a second tile moves the selection, it does not change two letters. A Submit button sends the word.

### 6.2 A move is valid only if ALL of these hold

1. The submitted word is the same length as the current word (enforced by the tiles; a shorter or longer word cannot be submitted).
2. It differs from the current word in EXACTLY ONE letter position.
3. It is in the bundled word list (§4).
4. It does not already appear in this round's ladder (start word included).
5. It is not the current word itself (zero letters changed).

If any check fails, the move is rejected, nothing is added to the ladder, and the turn does NOT pass. The player sees the reason (§10) and tries again.

### 6.3 Underlining (riv's rule, from the call)

Every word shown on the board — the current word and every word in the ladder history — has its letters underlined wherever a letter matches the target word in the EXACT same position. Only exact-position matches count. Example: target SOUR, current word SIRE → the S is underlined (SOUR starts with S, SIRE starts with S). The I, R, E are not underlined. As the ladder gets closer to the target, more letters become underlined. The target word itself is shown with all letters underlined.

### 6.4 Undo (proposal, D-014 OPEN)

A word ladder can reach a dead end: a word with no valid one-letter neighbour that has not already been played. To keep every round finishable, the board has an Undo button. Tapping Undo removes the last word from the ladder, the turn returns to the player who played that word, and play continues from the word before it. Undo is available at any time during a round, not only at a dead end.

### 6.5 Concede (proposal, D-014 OPEN)

A Concede button ends the round immediately. The other player wins the round. The round-end screen shows the result as a concession.

### 6.6 Turn order and rematch

- Player 1 starts the first round of a match.
- On Rematch with the same pair, the player who did NOT start the previous round starts.
- There is no pass-and-play secrecy: the ladder is shared and both players see the whole board. "Pass-and-play" here means handing the same phone back and forth; the turn banner shows whose turn it is.

### 6.7 Worked example — FIRE to SOUR (verified)

Target: SOUR. The shortest valid ladder in the ENABLE list is 5 moves:

FIRE → TIRE → TORE → TORR → TOUR → SOUR

Each step changes exactly one letter and every word is in ENABLE. TORR is the one uncommon word in the path (a unit of pressure); the rest are everyday words.

Correction to riv's spoken example: on the call the path was described as FIRE → SIRE → SIGN. FIRE → SIRE is a legal move (F → S, one letter). But SIRE → SIGN is NOT a legal move: it changes TWO letters at once (R → G and E → N). Under rule §6.2 a two-letter change is rejected. The correct continuation from SIRE would be SIRE → SINE → SING, and so on — but that path does not reach SOUR in the shortest way, so the spec uses the verified path above as the worked example. The app must reject SIRE → SIGN with the "change exactly one letter" message.

## 7. Screens

Visual direction (D-016, DECIDED direction): playful, fun, cartoon-like, energetic — the feel of Wordle and other casual word games. Bright colours, chunky rounded tiles, small lively motion (tile pop on a valid move, celebration on a win). Every screen below follows this direction. Never boring, flat or dead. No specific colours or fonts are locked yet; riv reviews the look.

### 7.1 Home

- App name WordShift.
- Play button (goes to setup).
- How to play button (short rules screen: one letter per turn, valid words only, underline means the letter matches the target in that position, first to the target wins).
- If a match is in progress, a small line showing the current score (for example "Player 1: 1 — Player 2: 0") and a Resume button.
- Nothing else on Home in MVP. No leaderboard, no shop, no settings page.

### 7.2 Setup

- Two name fields (Player 1, Player 2). Blank means the default names.
- Pair choice: a list of the curated starter pairs (§8) grouped by length (3, 4, 5 letters), plus a Random pair button.
- Start round button. Player 1 starts unless this is a rematch (§6.6).

### 7.3 Game board

- Top: target word, with all letters underlined, and the start word for reference.
- Middle: the ladder so far, newest at the bottom, each word with matching letters underlined (§6.3). The current word is the last row, shown as editable tiles.
- Turn banner: "Player 1's turn" / "Player 2's turn".
- Below the tiles: Submit button, Undo button, Concede button.
- Invalid-move message area under the tiles (see §10). The message clears when the player edits a tile.
- Move count for the round (total words played so far).

### 7.4 Round end

- Winner name, large. "Player 1 reached SOUR!" or "Player 2 wins by concession."
- The full ladder, with underlines, so both players can see how the round went.
- Move count for the round and who played the winning word.
- Buttons: Rematch (same pair, other player starts), New pair (back to setup), Home.

### 7.5 How to play

- Plain-language rules, same content as §6 in short form, plus the FIRE → SOUR worked example.
- No video, no animation in MVP.

## 8. Word-pair selection (MVP)

Length selection (D-010, DECIDED): at match setup the players pick a word length — 3, 4 or 5 letters, default 4. The pair list below is grouped by length; the app only offers pairs of the chosen length.

### 8.1 Curated starter list

Every pair below was verified on 5 Dec 2026 by breadth-first search over one-letter changes in the ENABLE list (Puzzle Cottage JSON, 80,376 words, 1–8 letters). Each pair is solvable and the path shown is a shortest path in ENABLE. The agent MUST re-verify every pair against the final ENABLE + ESDB union list before shipping (QA gate G-12). The union can only add words, never remove them, so a pair verified in ENABLE stays solvable — but the re-check is still required because the build pipeline, not the word list, is what is being tested.

**3 letters**

| Pair | Moves | Verified path in ENABLE |
| --- | --- | --- |
| CAT → DOG | 3 | CAT → COT → DOT → DOG |
| CUP → MUG | 3 | CUP → DUP → DUG → MUG |
| PEN → INK | 5 | PEN → DEN → DON → ION → INN → INK |

**4 letters**

| Pair | Moves | Verified path in ENABLE |
| --- | --- | --- |
| TIME → LIFE | 2 | TIME → LIME → LIFE |
| LOVE → HATE | 3 | LOVE → HOVE → HAVE → HATE |
| LEAD → GOLD | 3 | LEAD → LOAD → GOAD → GOLD |
| BALL → GAME | 3 | BALL → GALL → GALE → GAME |
| COLD → WARM | 4 | COLD → CORD → WORD → WARD → WARM |
| HEAD → TAIL | 4 | HEAD → HEAL → HEIL → HAIL → TAIL |
| ROCK → ROLL | 4 | ROCK → ROOK → ROOF → ROLF → ROLL |
| DOOR → LOCK | 4 | DOOR → BOOR → BOOK → LOOK → LOCK |
| EYES → EARS | 4 | EYES → WYES → WAES → WARS → EARS |
| WET → DRY | 4 | WET → BET → BEY → DEY → DRY |
| FIRE → SOUR | 5 | FIRE → TIRE → TORE → TORR → TOUR → SOUR |
| MOON → STAR | 5 | MOON → BOON → BOOR → BOAR → SOAR → STAR |
| BIRD → FISH | 5 | BIRD → GIRD → GIRT → GIST → FIST → FISH |
| BOOK → PAGE | 5 | BOOK → BOCK → POCK → PACK → PACE → PAGE |
| HAND → FOOT | 5 | HAND → BAND → BOND → FOND → FOOD → FOOT |
| SHIP → BOAT | 5 | SHIP → CHIP → CHAP → CHAT → COAT → BOAT |
| NOSE → CHIN | 5 | NOSE → NONE → CONE → CONN → COIN → CHIN |
| WINE → BEER | 5 | WINE → BINE → BENE → BENS → BEES → BEER |
| JUMP → FALL | 5 | JUMP → PUMP → PULP → PALP → PALL → FALL |
| FIRE → COAL | 5 | FIRE → FORE → FORM → FOAM → FOAL → COAL |

**5 letters**

| Pair | Moves | Verified path in ENABLE |
| --- | --- | --- |
| SLEEP → DREAM | 6 | SLEEP → BLEEP → BLEED → BREED → DREED → DREAD → DREAM |
| STONE → HEART | 6 | STONE → STANE → STARE → STARS → SEARS → HEARS → HEART |
| HEART → BRAIN | 7 | HEART → HEARS → BEARS → BEADS → BRADS → BRAWS → BRAWN → BRAIN |
| WATER → STEAM | 9 | WATER → HATER → HAYER → SAYER → SHYER → SHEER → STEER → STEED → STEAD → STEAM |

Tutorial pairs (1 move — for the first round only, not a challenge): HOUSE → MOUSE, LIGHT → NIGHT. These exist so a brand-new player can win a round immediately and learn the loop. They are not listed with the main pairs.

### 8.2 Path friendliness

Shortest paths sometimes pass through uncommon words (TORR, WYES, WAES, HEIL, ROLF, STANE, DREED, BEY, DEY). That is acceptable in MVP: validity is judged by the list, not by commonness, and a player is never forced onto the shortest path — any valid ladder wins. The agent does NOT need to find friendlier paths for MVP. A future "common words only" mode can use ESDB frequency data to filter; that is post-MVP.

### 8.3 Pairs that were checked and EXCLUDED

- GOOD → EVIL: both words are in ENABLE, but NO ladder connects them (verified by exhaustive search). Do not ship this pair.
- BOY → GIRL: both words are in ENABLE, but NO ladder connects them (different lengths — BOY is 3 letters, GIRL is 4 — so it could never be a pair at all). Do not ship this pair.

The agent may re-check excluded pairs against the final union list; a pair ships only if a valid path is found in the union.

### 8.4 Random pair (MVP)

Random pair picks a pair from the curated list above. It does NOT generate new pairs in MVP. Random pair generation (pick two words, verify a path exists) is post-MVP work.

### 8.5 Pair rules the agent must enforce

- Start and target must be the same length.
- Start and target must be different words.
- Both must be in the bundled list.
- A valid ladder path must exist in the bundled list (verified before the pair is offered).

## 9. Turn flow and pass-and-play handoff

1. The board shows whose turn it is in the turn banner. There is no hidden information: both players see the full ladder, the start word and the target word at all times.
2. The current player taps a tile, types a letter, and taps Submit.
3. The app validates (§6.2). Valid: the word is added to the ladder, underlines update, the turn banner switches to the other player. Invalid: the message shows (§10), the word is not added, the turn does not pass.
4. The player physically hands the phone to the other player. No handoff screen is needed in MVP because nothing on the board is secret. (A "pass the phone" interstitial is post-MVP polish, not MVP.)
5. Play continues until a player submits the target word (§11) or a player concedes (§6.5).
6. If the app is closed mid-round, the round resumes where it left off when the app reopens (game state is stored on the device, §12). There is no "abandon round" button in MVP; Concede ends it, Home leaves it resumable.

## 10. Invalid-move feedback (proposed copy — D-015 OPEN, riv to sign off)

Each rejection shows one plain message under the tiles. The message names the exact problem and nothing else. Proposed copy:

| Rejection | Proposed message |
| --- | --- |
| Word not in the list | "That's not in the word list. Try another word." |
| Two or more letters changed | "Change exactly one letter." |
| Same word submitted (zero letters changed) | "That's the same word. Change one letter." |
| Word already played this round | "That word is already in the ladder." |
| Non-letter typed | Not possible with tile input (keyboard is letters only). If full-word typing is chosen instead (D-013), non-letters are stripped before validation and the length check applies. |

Rules for the messages: one message at a time, shown where the player is looking (under the tiles), cleared as soon as the player edits a tile. No pop-up dialogs for invalid moves. No sound is required in MVP.

## 11. Win state

One round per match (D-011, DECIDED): a match is a single round — one pair, one winner. There is no best-of series in MVP.

- The round ends the moment a submitted valid word equals the target word.
- The round-end screen (§7.4) shows the winner, the full ladder, and the move count.
- The match score updates: winner 1 point for the round. The score is shown on Home and on the round-end screen.
- Rematch: same pair, the player who did NOT start the previous round starts (see §6.6).
- New pair: back to setup (§7.2).
- A concession (§6.5) ends the round the same way, with the winner named as winning by concession.

## 12. Offline-first (DECIDED, riv 5 Dec 2026)

### 12.1 What offline-first means for the MVP

- The game works fully offline. No account, no sign-in, no internet connection is needed to play a round.
- The word list is bundled in the app (§4). All validation is a local lookup.
- Game state (current round, ladder, turn, match score, player names) is stored on the device. Closing and reopening the app resumes the round in progress (§9.6).
- The MVP makes NO network calls at all. QA gate G-11 verifies this.

### 12.2 The sync hook the MVP leaves open (leaderboards come later)

Leaderboards are NOT built in MVP and are NOT designed in this spec. But the MVP must not make them impossible later, so it leaves this hook:

- Every completed round writes a local score record on the device. Proposed record (proposal, not locked): player name, word pair, moves taken, result (win / loss / concession), date. The exact storage shape is the agent's choice; record it in DECISIONS.md.
- Later, when leaderboards are added as a separate piece of work, the app syncs these records when the player is online. When offline, records queue locally on the device and sync when connectivity returns.
- Identity for the leaderboard is undecided (account or device id) — that decision belongs to the leaderboard work, not this spec.
- Conflict rule, decided now so the later work has a fixed target: the server keeps the best score per player (fewest moves to complete a given pair wins; the exact "best" definition per pair is set when the leaderboard is designed).
- Nothing in MVP asks the player for an account, an email, or any permission. Do not add any.

## 13. Edge cases

| ID | Case | Required behaviour |
| --- | --- | --- |
| E-1 | Player submits a word that differs in two or more letters (for example SIRE → SIGN) | Rejected with "Change exactly one letter." Turn does not pass. |
| E-2 | Player submits the current word unchanged | Rejected with "That's the same word. Change one letter." Turn does not pass. |
| E-3 | Player submits a word not in the bundled list | Rejected with "That's not in the word list. Try another word." Turn does not pass. |
| E-4 | Player submits a word already in this round's ladder | Rejected with "That word is already in the ladder." Turn does not pass. |
| E-5 | Player submits the target word | Round ends immediately, that player wins (§11). |
| E-6 | The ladder reaches a dead end (current word has no valid unplayed neighbour) | Player taps Undo (§6.4) and play continues. The app must never trap a round with no legal move and no way out. |
| E-7 | Player taps Undo on the very first word (ladder is only the start word) | Undo does nothing — there is nothing to undo. No error shown. |
| E-8 | Player concedes | Round ends, other player wins, shown as a concession (§6.5, §11). |
| E-9 | App is closed mid-round and reopened | Round resumes exactly where it left off: same ladder, same turn, same score (§9.6, §12.1). |
| E-10 | Player types a lowercase letter | Treated as uppercase. Words are matched case-insensitively; display is always uppercase. |
| E-11 | Player types a non-letter | Not possible with tile input (letters-only keyboard). If D-013 goes to full-word typing, non-letters are stripped before validation. |
| E-12 | Start and target are the same word | Cannot happen: curated pairs are all different words, and §8.5 forbids equal pairs. If a future pair generator ever produces one, it is rejected at pair-selection time, not at play time. |
| E-13 | A pair has no valid path in the final union list | The pair is not offered. The agent's pre-ship re-verification (G-12) must catch this before release. |
| E-14 | The device is offline (airplane mode) for the whole game | Everything works. No feature in MVP needs the network (§12.1, G-11). |
| E-15 | Player names left blank | Defaults "Player 1" and "Player 2" are used. Blank is never an error. |
| E-16 | Both players choose the same name | Allowed. The turn banner still distinguishes them by Player 1 / Player 2 position. |

## 14. QA gates

Report pass/fail PER gate number. One failure blocks acceptance. An unrun gate is reported as "not run", never as passed. All gates run on a real device build, not only in unit tests.

| ID | Gate | How to check |
| --- | --- | --- |
| G-1 | A valid one-letter move is accepted, added to the ladder, and the turn passes | Play FIRE → TIRE. Ladder shows TIRE, banner says Player 2's turn. |
| G-2 | A word not in the list is rejected with the §10 message, ladder unchanged, turn does not pass | Submit a made-up word (for example FIRE → FIQE). Message shows, still Player 1's turn. |
| G-3 | A two-letter change is rejected | Submit SIRE → SIGN. "Change exactly one letter." Turn does not pass. |
| G-4 | Submitting the current word unchanged is rejected | Submit FIRE → FIRE. "That's the same word." Turn does not pass. |
| G-5 | A repeated word is rejected | In FIRE → TIRE → TORE, submit TIRE again. "That word is already in the ladder." |
| G-6 | Underlines are correct | Target SOUR, play FIRE → TIRE → TORE → TORR → TOUR → SOUR. S is underlined from the first move (SIRE/TIRE start with the target's first letter only where it matches — check each row: only letters in the exact target position are underlined, and the target row is fully underlined). |
| G-7 | Win detection | The player who submits SOUR wins immediately; round-end screen shows the winner, full ladder, move count. |
| G-8 | Rematch swaps the starter | Rematch after a round: the player who did not start the previous round starts. |
| G-9 | Undo works and cannot break the game | Play three words, tap Undo twice, ladder shortens by two, turn returns correctly. Tap Undo on the start word only: nothing happens, no crash. Deliberately steer into a dead end and confirm Undo escapes it. |
| G-10 | Concede ends the round | Player 2 concedes; Player 1 is shown as winner by concession. |
| G-11 | Fully offline play | Turn on airplane mode, force-stop the app, reopen, play a full round start to finish including a rematch. No error, no network prompt. Confirm with the device's network monitor (or the build's network log) that the app made zero network calls during the session. |
| G-12 | Every shipped pair re-verified against the final union list | Automated check: for each pair in §8, a valid ladder path exists in the exact bundled list shipped in the build. Any pair with no path is removed before release, not shipped. |
| G-13 | Resume after close | Mid-round, close the app completely, reopen: same ladder, same turn, same score. |
| G-14 | Setup defaults | Leave both name fields blank: game runs as Player 1 / Player 2. Same name in both fields: game runs, turn banner still distinguishes them. |
| G-15 | No accounts, no ads, no network permission use in MVP | The built app requests no account, shows no ad, and (where the platform allows it) the MVP build declares no network permission or makes no network call. |

## 15. Post-MVP (NOT in this spec — list only, do not build)

These are later additions, in no priority order. Riv decides the order later.

- Leaderboard — online scores, sync when online, queue locally when offline (§12.2). Identity (account or device id) and the exact "best score" definition are decided then.
- Online multiplayer — two players on different devices.
- Accounts — only if a later feature needs one. No account in MVP.
- Solo mode — one player against a move target or a par score.
- Random pair generation — generate new start/target pairs and verify a path exists, instead of only the curated list.
- Daily puzzle — one pair per day, same for all players.
- Hints — suggest a next word, or show how many moves the shortest path needs.
- Timer / timed rounds.
- "Common words only" mode — filter the ladder to frequent words using ESDB frequency data.
- Definitions — show a word's definition after it is played (Free Dictionary API may be used for this display-only purpose, never for validation — see D-005).
- Stats — wins, best (fewest-move) rounds, streaks, stored on device.
- Extra themes and polish beyond the MVP look — additional colours, fonts, animations, sounds, pass-the-phone interstitial.
- Ads and monetisation — only if riv decides to add them later. Nothing in MVP.
- More word lengths — 6–8 letters (already bundled in the list, §4.2 step 3).

## 16. Open decisions for riv

These are the only things the coding agent may NOT decide alone. Everything else in this spec is decided.

- **D-009 Platform** — Flutter (same as PencilPilot) is proposed. Confirm, or name another platform.
- **D-010 Word lengths** — proposal: 3, 4 and 5 letters in MVP. Confirm, or change the range.
- **D-011 Rounds per match** — proposal: one pair = one round, winner takes the round, rematch swaps the starter. Confirm, or set a match format (for example best of 3).
- **D-012 Repo name** — the repo for this app does not exist yet. Riv names it.
- **D-013 Input method** — proposal: letter tiles (tap a tile, type a letter). Alternative: type the whole word. Riv's call.
- **D-014 Undo and concede** — proposed in §6.4–6.5 so a dead end never traps a round. Confirm, or say how a dead end should be handled instead.
- **D-015 Copy** — the messages in §10 and the screen labels are proposed. Riv signs off or rewrites them.
- **D-016 Visual design** — direction decided: playful, fun, cartoon-like, energetic (Wordle-like feel). Specific colours and fonts are still riv's call when she reviews the build.

## 17. What the coding agent delivers (and does not claim)

- A playable MVP build of WordShift covering §5–§11, with the bundled list from §4 and the pairs from §8.
- A DECISIONS.md in the repo recording every D-number from §2, the exact word-list versions used (§4.2 step 1), and the storage shape chosen for local game state and score records (§12.2).
- AGENTS.md, rules.md and 04-preferences.md already in place in the repo, provided by riv in the handoff. The agent reads them first, in that order, and does not recreate them.
- A QA report listing every gate in §14 as pass/fail/not run, with the failing gate named if any. One failure blocks acceptance.
- The agent does NOT claim the game is complete, shippable, or store-ready until all §14 gates pass and riv has answered the open decisions in §16.
- The agent does NOT add any feature from §15, does NOT add accounts, ads, analytics, or network calls, and does NOT change the word list's validity rules.
