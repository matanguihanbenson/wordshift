WordShift Gameplay Fixes Spec — Pair Generation, Computer Play, Scoring, Stalemate

## 0. How to read this spec
The coding agent reads the repository's own files first, in this order: AGENTS.md, rules.md, 04-preferences.md, DECISIONS.md, then this spec. The repository's documents are the source of truth for rules and past decisions. The agent does not create its own AGENTS.md or rules.md.
This spec is written in the third person. The product owner is the person who owns the product; the maintainer is the person who maintains the specification and reviews the work.
New decisions from this spec are logged in DECISIONS.md with the next free D-numbers. This spec's own decision labels (F-01, F-02, ...) are cross-referenced to those D-numbers in the build report.
Terms used in this spec: ladder = the sequence of words from the start word to the target word; rung = one word in the ladder; par = the shortest-path length from the start word to the target word (BFS distance); Hamming distance = the number of positions where two words differ; distToTarget[word] = the BFS shortest distance from that word to the target; downhill move = a move that reduces distToTarget by 1; protected move = a move that changes only a position that is currently mismatched against the target (it never breaks a matched/underlined letter); matched letter = a letter already equal to the target in the same position (underlined in the UI).

## 1. Purpose
Three problems were found in playtesting, plus two bookkeeping defects found in a code audit:
The computer opponent breaks letters that already match the target, moving away from the target instead of finishing, and does so repeatedly. The worst observed case: target WALL, the player played WALK (three letters matched, one move from winning), and the computer answered TALK, breaking the matched W instead of playing WALL and winning.
Generated start words sometimes leave the player with no playable first move: every familiar one-letter change is rejected, so the round cannot start.
There is no per-move or per-letter scoring, and no rule for what happens when a player has no legal move.
Bookkeeping defects: local pass-and-play wins add leaderboard points that only random online matches should add; a computer with no move is recorded as a concession.
This spec fixes all five. Online matchmaking and room-code play are out of scope.

## 2. Decisions
All DECIDED by the maintainer on the product owner's behalf; the product owner may overrule any of them.
F-01 Parity play removed. Decision D-031 (the computer plays for the last word by parity) is superseded. Reason: the straying the product owner experienced is the parity play working as designed — it breaks matched letters on purpose to keep the last word. That reads as the computer wandering away from the target, and it is the direct cause of the reported bug.
F-02 Computer move selection is the tiered rule in §5. Reason: a strict tier order (win first, then protected downhill, then protected sideways, then unprotected-but-downhill) makes straying structurally impossible, while still allowing a matched-letter break when it is genuinely the only way forward.
F-03 Pair generation is method B in §4, from the full dictionary, with BFS verification before any pair is emitted. No fixed curated list of pairs and no fixed bank of precomputed paths. Reason: a fixed list runs out for a frequent player; generating fresh pairs from the full dictionary gives an effectively inexhaustible supply, and BFS verification guarantees every pair is solvable.
F-04 Start-word guarantees in §4.2 (a neighbour on the path, degree of at least 2 preferred, a common-word neighbour preferred). Reason: a round must never start in a position where the first turn has no playable move.
F-05 Scoring is the points scheme in §6.1 (15 downhill, 10 sideways, +5 per newly matched position, +50 finishing, +25 par bonus). Reason: it is the only published scheme that rewards both visible progress and finishing, and it makes straying visible in the points (a straying move scores low).
F-06 Round winner is the highest total score; a tie goes to the finisher (§6.2). Reason: in a shared ladder, first-to-finish alone makes the second player's earlier good moves irrelevant, while highest-score alone has no natural end. The finishing bonus ties the two together.
F-07 Stalemate ends the round immediately and the winner is decided by score with the tie-breaks in §7.3. Reason: a game must never hang with no legal move; the stuck player does not automatically lose, because the ladder is shared and the previous player may have led them into the dead end.
F-08 Undo safety valve before a stalemate is declared (§7.2): one Undo at −10 points, or a hint. Reason: most dead ends should convert back into play rather than end the round.
F-09 PvP points are added only by random online matches (D-023). Reason: the code currently awards them for local pass-and-play wins too, which contradicts the recorded decision.
F-10 A computer with no legal neighbour is recorded as result 'stuck', not 'concession'. Reason: a concession describes a player giving up; a computer with no move is a different event and must be labelled honestly.
F-11 A match is a single round (D-011); the running total across rematches is the session score. Reason: this resolves the contradiction the code itself flags between the match score and the single-round match.
F-12 An invalid word or illegal move scores 0 points and the turn passes to the other player. Reason: the rule must be fixed before play, not decided mid-round.

## 3. Background the agent must respect (from the code audit, 5 Dec 2026)
Pair generation already verifies paths with BFS (lib/core/words/pair_generator.dart, D-022/D-032): a random start is picked, BFS runs outward, and a target is accepted only if its distance is in range (3 letters 2–4, 4 letters 3–5, 5 letters 4–6). An unsolvable pair can never start a round. Keep this; this spec changes how the start is chosen and checked, not the BFS verification.
The win-first fix is already in the computer player (lib/features/game/ai/computer_player.dart): if the target is a neighbour, the computer plays it. An earlier incident (TAPE → TAPS → MAPS, computer answered HAPS instead of MAGS) was fixed by D-030. The remaining straying comes from D-031 parity play, which this spec removes.
The stuck first turn is not a neighbourless start (the BFS implies at least one neighbour). The cause found in the audit: 382 five-letter common words have neighbours only outside the common-word set (for example HELLO, whose only moves are rare words such as CELLO and JELLO). Every familiar attempt is rejected, which feels like no move at all. The fix is in §4.2.
The underlines are display-only (lib/features/game/rules/match_highlighter.dart). Scoring today is round-based only (lib/features/game/game_controller.dart): 1 match point per round won, +1 solo point when the human beats the computer, +1 PvP point on any non-computer round win.
No dead-end detection exists for the human player. The only escapes are Undo and Concede.
Only two play modes exist in the code (lib/core/models/game_mode.dart: computer and twoPlayers). Online matchmaking and room screens are UI previews with a Preview badge; the room-code join button is disabled. This spec does not build online play.

## 4. Fix 1 — Pair generation (method B, unlimited supply)
### 4.1 Method
The generative pool is the full length-filtered dictionary (the bundled ENABLE + ESDB list), never a fixed curated list of pairs and never a fixed bank of precomputed paths. A fixed list runs out for a frequent player; the pool here is combinatorial and inexhaustible.
Primary method (B): pick a random start word from the full pool, run one BFS from it, and choose the target among words at exactly distance d, where d is in the per-length range in §4.2. The BFS parent pointers give the reference shortest path. One BFS yields a guaranteed pair on almost every attempt; no regeneration loop is needed.
Alternative method (A) is acceptable where B is awkward: draw a random start and a random target from the full pool, run BFS, keep the pair only if a path exists and its distance is in range; otherwise discard and redraw. Method A wastes most draws at 5 letters (most random 5-letter pairs are disconnected) and must not be the primary method at 5 letters.
A common-word preference is allowed only as a sampling weight (for example frequency weighting), never as a restriction of the pool.
Keep the current distance ranges: 3 letters 2–4 moves, 4 letters 3–5, 5 letters 4–6. Reject distance-1 pairs (the target must never be a direct neighbour of the start).
### 4.2 Start-word guarantees (the stuck-first-turn fix)
The start word must have at least one neighbour that lies on a shortest path to the target (a neighbour at distToTarget = par − 1). Method B gives this by construction; method A must check it explicitly.
The start word must have at least two legal neighbours in the full list (degree ≥ 2), so the first turn is a choice, not a forced move. If no degree-2 start is found in 24 attempts, fall back to degree ≥ 1 (never to degree 0).
Prefer starts that have at least one neighbour in the common-word set on a shortest path to the target, so the first turn has a familiar option. This is a preference, not a hard gate: if no such start is found in 24 attempts, accept any start that passes the two hard gates above. This is the fix for the 382-word trap in §3.
Generation runs off the UI thread (isolate / compute()) so a 5-letter BFS never blocks the UI.
If no pair can be generated, setup refuses to start, as today (pair == null disables start; message "No pair could be generated for that length").

## 5. Fix 2 — Computer move selection (tiered rule; D-031 superseded)
### 5.1 The rule
D-031 (parity play) is SUPERSEDED by this spec. The computer no longer plays for the last word by parity, and no longer breaks a matched letter to hold the distance. Delete the parity branch and its test expectations; record the supersede in DECISIONS.md.
The computer selects its move in strict tiers, evaluated in order. It always takes the first non-empty tier:
Tier 0 — Win first: if the target is a legal neighbour, play it. This tier is exempt from difficulty randomisation. (This alone fixes the WALK → WALL case.)
Tier A — Protected downhill: neighbours that change only a mismatched position and reduce distToTarget by 1.
Tier B — Protected sideways: neighbours that change only a mismatched position and keep distToTarget the same.
Tier C — Unprotected but downhill: neighbours that break a matched letter but still reduce distToTarget by 1. Allowed only when Tiers A and B are empty. This is the legitimate detour: it is needed when no protected forward move exists, for example when the direct route is closed because the word that would fix a mismatched letter is not a real word. Diagnostic: par > Hamming distance means at least one letter must change twice, which is the signal a detour is needed.
Tier D — Last resort: any legal neighbour (only when Tiers A–C are all empty).
Protection is a filter, not a score penalty. A soft penalty can be outvoted by another term and reproduce the bug; a tier cannot be outvoted.
The computer needs the distance map: compute distToTarget once per round (one BFS from the target over the full word list) and reuse it for move selection, scoring, hints and stalemate detection.
If the computer has no legal neighbour at all, it returns null and the human wins by the rule in §7.3.
### 5.2 Difficulty
Keep the existing difficulty setting. The tier rule applies at every level. Difficulty only varies the pick inside the highest non-empty tier: Relaxed picks a random move from within that tier; Standard picks the move with the smallest distToTarget, random among ties. Difficulty never picks outside the tier and never overrides Tier 0.

## 6. Fix 3 — Scoring and winner
### 6.1 Points (per move, both players)
Event
Points
Downhill move (reduces distToTarget)
15
Sideways move (does not reduce distToTarget)
10
Each newly matched position on that move (a position that was mismatched and becomes matched)
+5, once per position per round
Playing the target word (finishing)
+50
Finishing in exactly par total moves (either player, shared ladder)
+25 "par bonus" to the finisher
Invalid word / illegal move
0 points, turn passes to the other player
A move that both goes downhill and matches a new letter scores both (15 + 5).
Points for a position are awarded once per round, the first time it becomes matched, and are never removed. A later detour that temporarily breaks a matched letter does not take the points away.
The points breakdown per move is stored with the round record, so a points audit shows straying (for example TALK scores 10 with no underline bonus, while WALL scores 15 + 5 + 50).
### 6.2 Winner
The round ends the moment a player plays the target word. That player receives the finishing bonus (+50, plus +25 if the round finished in exactly par total moves).
The round winner is the player with the highest total score. If scores are tied, the finisher wins. If neither player finished, §7 applies.
A match is a single round (D-011). The running total across rematches is the session score. The round-end screen shows the round score and the session score separately.

## 7. Fix 4 — Dead-end detection and stalemate
### 7.1 Detection
After every move (and before the player to move acts), compute legal = neighbours(current word) − words already played. If legal is empty and the current word is not the target, the round is in stalemate. Do not let the game hang.
The stuck-from-turn-one case is not handled by this rule; it is prevented at generation time (§4.2). A round must never start in a position with no legal move.
### 7.2 Safety valve
Before declaring stalemate, offer the stuck player one Undo (retract the last move, at a cost of −10 points) or a hint (reveal a downhill word). Only if the player declines, or no Undo is possible, apply §7.3.
### 7.3 Ending the round
End the round immediately. The player who cannot move does not automatically lose: the ladder is shared, and the previous player may have led them into the dead end.
Declare the winner by score: the highest total score at stalemate wins the round. Tie-breaks in order: (i) fewer total moves made; (ii) smaller distToTarget of the current word (whoever left the ladder closer to the target); (iii) smaller Hamming distance to the target; (iv) draw.
The computer having no legal neighbour is a win for the human by the same detection, recorded as result 'stuck' and displayed as "The computer has no move." — never as a concession.

## 8. Fix 5 — Score bookkeeping corrections
PvP points: only random online matches add PvP points (D-023). Local two-player pass-and-play wins and computer-mode wins do not add PvP points. Fix the branch in GameController that awards PvP points on any non-computer round win.
Solo points: keep the existing rule (+1 when the human beats the computer).
ScoreRecord: keep one record per round (player, pair, moves, result, date); add the per-move points breakdown. Result values are 'win', 'concession' and the new 'stuck'.

## 9. What does not change / out of scope
Online matchmaking, room codes, leaderboard sync, accounts, ads: not in this spec.
The word lists (ENABLE + ESDB bundled assets): unchanged. No fixed curated pair list is added, and no bank of precomputed paths is added.
The dictionary page: not added (already decided).
The start-word rule (D-017): unchanged — the start word stays locked as rung 1.
The one-letter-per-turn rule, the validity rule (bundled lists only), the underline rule: unchanged.
Visual design (D-016): unchanged.

## 10. Where it lives
Pair generation: lib/core/words/pair_generator.dart (start choice and checks); the word graph / BFS helper it uses.
Computer play: lib/features/game/ai/computer_player.dart (tiered selection; delete the parity branch); the word graph helper (distToTarget computation, reused across the round).
Scoring: lib/features/game/game_controller.dart (per-move points, winner rule, PvP/solo points, stalemate end); lib/core/models/game_snapshot.dart (round score vs session score; ScoreRecord with points breakdown).
Dead-end detection: the move validator or the controller (legal-move computation after each move and before each turn); the round-end and Undo UI in the game screen.
No new screens. The round-end screen gains the score breakdown and the stalemate wording; the game screen gains the stalemate Undo/hint offer. No admin or settings surface.

## 11. Edge cases
E-1: Target is a direct neighbour of the start — prevented by generation (distance ≥ 2); if it ever occurs, Tier 0 wins immediately.
E-2: A move matches a new letter and goes downhill — scores 15 + 5.
E-3: A move unmatches a previously matched letter — points already awarded for that position are kept, not removed.
E-4: A move breaks a matched letter while a protected downhill neighbour exists — must never happen (property test G-3).
E-5: The computer's only downhill move breaks a matched letter — Tier C, allowed.
E-6: No legal neighbour for the human at the start of their turn — stalemate path in §7 (Undo offer first).
E-7: No legal neighbour for the computer — human wins, result 'stuck'.
E-8: Generation finds no pair in 24 attempts — setup refuses to start, existing message.
E-9: A 5-letter start whose only neighbours are rare words — prevented by the common-neighbour preference in §4.2; the hard gates still guarantee a playable first move.
E-10: Concede — existing behaviour; scores stand as they are at concession.
E-11: Undo after the stalemate offer — costs −10 points; Undo is otherwise unchanged (D-014).
E-12: Draw on all stalemate tie-breaks — recorded as a draw, both players keep their points.
E-13: Par bonus when the round finishes in exactly par total moves — awarded to the finisher only.
E-14: Difficulty set to Relaxed — the computer may pick randomly within the highest tier, but never outside it and never skips Tier 0.
E-15: Offline play — all computation is local; no network is needed for generation, AI, scoring or stalemate.

## 12. QA gates
Every gate is reported pass/fail by its number. One failure blocks acceptance. An unrun gate is reported as "not run", never as passed.
G-1: Replay test — computer with current WALK and target WALL plays WALL.
G-2: Property test over the whole dictionary — for every word with distToTarget == 1, the computer plays the target.
G-3: Property test — the computer never breaks a matched letter while a protected downhill neighbour exists.
G-4: Property test — the computer never increases distToTarget while a downhill neighbour exists.
G-5: Generation simulation — 200 pairs per length (3, 4, 5): every pair BFS-verified, every start has a neighbour on the path, every start has degree ≥ 1, and at least 90% of starts have degree ≥ 2.
G-6: Generation simulation — no pair is emitted without a BFS-measured distance in range; no fixed list is read.
G-7: Scoring — a scripted round (downhill + new match + finish in par) scores 15 + 5 + 50 + 25 as expected; an unmatching move scores no underline bonus.
G-8: Stalemate — a scripted dead end ends the round immediately, winner by score, tie-breaks in order.
G-9: Bookkeeping — a local pass-and-play win adds no PvP points; a computer win adds no PvP points; a human win over the computer adds +1 solo point.
G-10: Computer stuck — the round ends with result 'stuck' and the message "The computer has no move."
G-11: Play a full round on a device for each length (3, 4, 5) against the computer: no stuck first turn, no straying move, scores update per move.
G-12: flutter analyze clean; full test suite passes; build succeeds.
G-13: DECISIONS.md updated with the new decisions (F-01–F-12 mapped to new D-numbers), D-031 marked superseded, and this spec filed under docs/.

## 13. Build report (what the agent sends back)
The D-numbers assigned to F-01–F-12 in DECISIONS.md, with D-031 marked superseded.
Gates G-1–G-13 each reported pass/fail/not run by number.
The exact files changed, and the before/after numbers for the generation simulation (G-5/G-6).
Anything in this spec that could not be built as written, with the reason, before changing it.
