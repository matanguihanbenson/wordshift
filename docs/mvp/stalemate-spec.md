WordShift Stalemate Rule Spec — Detection, Detours, and Round End

## 0. How to read this spec
The coding agent reads the repository's own files first, in this order: AGENTS.md, rules.md, 04-preferences.md, DECISIONS.md, then this spec. The repository's documents are the source of truth for rules and past decisions. The agent does not create its own AGENTS.md or rules.md.
This spec is written in the third person. The product owner is the person who owns the product; the maintainer is the person who maintains the specification and reviews the work.
This spec is separate from the gameplay fixes spec (wordshift-gameplay-fixes-spec.md), which the product owner has already sent to the coding agent. The agent must not edit the fixes spec. This spec extends Fix 4 (§7) of the fixes spec: the fixes spec states the stalemate rule, and this spec defines exactly how stalemate is detected, including the detour case, and how the round ends. Where this spec and the fixes spec disagree on detection, this spec governs detection. Every other point of the fixes spec stands unchanged. Any conflict found is flagged in the build report, not silently resolved by editing the fixes spec.
New decisions from this spec are logged in DECISIONS.md with the next free D-numbers. This spec's own decision labels (S-01, S-02, ...) are cross-referenced to those D-numbers in the build report.
Terms, as defined in the fixes spec §0: ladder, rung, par, Hamming distance, distToTarget, downhill move, protected move, matched letter. Additional terms used here: neighbour = a word in the bundled dictionary (ENABLE + ESDB) that differs from a given word in exactly one position. Legal move = a neighbour that has not already been played in this round. Detour move = a legal move that breaks a matched letter and/or increases distToTarget.

## 1. Purpose
The fixes spec says a round in stalemate ends immediately, but the product owner asked how the system can know it is a real stalemate: from the current word, a player can always change a matched (underlined) letter to reach a new word, and that new word can open a fresh path. If the system only counted "good" moves, it would wrongly end rounds that still have moves.
This spec answers that question in code: stalemate is a test of whether any legal move exists at all, not whether a good move exists. A detour is a legal move, so it prevents stalemate. The check is one question, asked after every move.

## 2. Decisions
All DECIDED by the maintainer on the product owner's behalf; the product owner may overrule any of them.
S-01 Stalemate detection is the unused-neighbour test in §3.1: the legal-move set is all dictionary neighbours of the current word minus words already played this round. Stalemate holds only when that set is empty. Reason: a test of existence cannot wrongly end a round that still has a move.
S-02 A detour counts as a legal move. A neighbour that breaks a matched letter, or that increases distToTarget, still prevents stalemate. Reason: the detour the product owner described (changing the matched letter to open a new path) is a real move under the one-letter rule, and the round must continue from the new word.
S-03 The distance map (distToTarget) is never used for stalemate detection. It is used for scoring and hints only. Reason: stalemate is about whether a next word exists, not about progress toward the target; using distance would end rounds that still have moves.
S-04 The check runs after every move and before the player to move acts, using the same neighbour computation as move validation, so the detector and the validator can never disagree about what can be played.
S-05 The stalemate offer is Undo (one move, −10 points) or end the round. A hint is offered only when a legal move exists — that is, when the player feels stuck but the round is not in stalemate — because in a confirmed stalemate there is no word to hint at. Reason: this clarifies F-08 of the fixes spec, which lists Undo or a hint without saying when each applies.
S-06 The round ends by the fixes spec §7.3 rule: winner by score, tie-breaks in order, no finishing bonus, and a computer with no move is recorded as result 'stuck'. Reason: restated here so this spec is buildable on its own; the fixes spec governs if the two ever disagree on the ending.

## 3. Detection — the one question
### 3.1 The test
After every move, and before the player to move acts, compute legal = neighbours(current word) − words already played this round.
If legal is empty and the current word is not the target, the round is in stalemate. If legal has even one word, the round is not in stalemate and play continues.
The current word being the target never counts as stalemate: the round already ended by finishing (fixes spec §6.2).
### 3.2 Why the detour does not break the test
A neighbour is a neighbour regardless of which position it changes. Changing a matched (underlined) letter to reach a new word is a legal move, and that new word becomes the current word. The check then runs again from the new word, with its own neighbours.
The system does not look ahead and does not judge whether a move is good. It only asks whether a next word exists. One step of "does a move exist" is enough, because the game only ever needs the next move to exist. That is what keeps the rule simple: the apparent complication (a detour opening a new path) is already handled, because the detour is itself a move.
Example: target WALL, current word WALK, all of WALK's neighbours already played except TALK. TALK breaks the matched W, but it is an unused neighbour, so legal is not empty, the round is not in stalemate, and TALK may be played. From TALK, the check runs again.
### 3.3 The two causes
Cause A — all neighbours already played. The usual case: the ladder has been walked into a corner. Every one-letter word from the current word was played earlier in the round. The current word always has at least one neighbour (the word it was reached from), so this cause means every neighbour, including that one, is used.
Cause B — the current word has no neighbours in the dictionary at all. This can only be the start word, because any word reached by play has at least the previous word as a neighbour. Pair generation prevents it (fixes spec §4.2: a start must have a neighbour on the path and degree ≥ 1). If it ever occurs, setup refuses to start, with the existing message "No pair could be generated for that length".
The stalemate notice names the cause (§4), so the players can see which one happened.
### 3.4 What the check must never do
Never use distToTarget, Hamming distance, or any score to decide stalemate. A position far from the target with an unused neighbour is not a stalemate.
Never declare stalemate because the player to move cannot see a move, or because the only moves look bad. The declaration comes only from the computed legal-move set.
Never let the detector and the move validator disagree: both use the same neighbour function over the same bundled dictionary and the same played-words set. If a word is accepted as a move, it counts for the detector; if the detector says no move exists, no word is accepted.

## 4. What the player sees
When stalemate is detected, play pauses and a notice appears on the game screen, naming the cause:
Cause A: "No word can be made from {word} — every word one letter away has already been played."
Cause B: "{word} has no words one letter away in the dictionary."
The notice shows the current word, whose turn it is, and the two scores at that point, so the players can see the position before choosing.
No new screen. The notice is a panel on the game screen; the round-end screen gains the stalemate wording and the cause.

## 5. Safety valve — Undo first, then end
Before the round ends, the stuck player is offered one Undo: retract the last move (the move that led to the current word), at a cost of −10 points to the player who takes the Undo, and play continues from the earlier word. The stalemate check runs again from there.
Undo retracts the last move regardless of who played it. In pass-and-play that means the opponent's word is taken back; that is the accepted cost of the safety valve, and the offer text says so plainly ("Undo takes back the last word").
One Undo per stalemate declaration. If the round reaches stalemate again later, a fresh offer is made.
A hint is offered only when a legal move exists (the player feels stuck but the round is not in stalemate). In a confirmed stalemate there is no word to hint at, so the offer is Undo or end the round only.
If the stuck player declines the Undo, or no Undo is possible, the round ends by §6.
Concede during a stalemate offer is a concession as today; scores stand as they are.

## 6. Ending the round
End the round immediately once the safety valve is declined or unavailable. The player who cannot move does not automatically lose: the ladder is shared, and the previous player may have led them into the dead end.
Declare the winner by score: the highest total score at stalemate wins the round. Tie-breaks in order: (i) fewer total moves made; (ii) smaller distToTarget of the current word (whoever left the ladder closer to the target); (iii) smaller Hamming distance to the target; (iv) draw.
No finishing bonus (+50) and no par bonus (+25) on a stalemate end: nobody played the target word. Scores stand as they are; the round points count toward the session score as usual.
A computer with no legal neighbour is a win for the human by the same detection, recorded as result 'stuck' and displayed as "The computer has no move." — never as a concession. A human with no legal neighbour against the computer is decided by the same score rule, not by automatic loss.
A draw on all tie-breaks is recorded as a draw; both players keep their points.

## 7. Where it lives
Detection: the move validator or the game controller — wherever the legal-move computation lives. The detector and the validator share one neighbour function over the bundled dictionary and the round's played-words set.
Distance map: the word graph helper (already computed once per round under the fixes spec §5.1). Used for scoring and hints only; never for detection.
UI: the game screen (stalemate notice panel, Undo/end-round offer) and the round-end screen (stalemate wording, cause, score breakdown).
Records: ScoreRecord result 'stuck' (added by the fixes spec §8); the stalemate cause is stored with the round record.
No new screens. No admin or settings surface. No change to the word lists.

## 8. Edge cases
E-1: The current word's only unused neighbour breaks a matched letter — not a stalemate; the move is accepted and play continues from the new word.
E-2: The current word's only unused neighbour increases distToTarget — not a stalemate; the move is accepted.
E-3: All neighbours already played — stalemate, cause A, notice names it.
E-4: Start word with no neighbours — prevented at generation; setup refuses with the existing message.
E-5: Undo from the stalemate offer — rewinds one move, −10 points, play continues, check re-runs; one Undo per declaration.
E-6: Hint requested while a legal move exists — the hint reveals a downhill word if one exists; this is not a stalemate and the round does not end.
E-7: Computer with no legal neighbour — round ends, result 'stuck', "The computer has no move."
E-8: Human with no legal neighbour against the computer — same score rule; the human does not automatically lose.
E-9: Tie on all tie-breaks — draw, both players keep their points.
E-10: Concede during the stalemate offer — concession stands, scores stand.
E-11: Offline play — all computation is local; no network is needed for detection, scoring or the round end.

## 9. QA gates
Every gate is reported pass/fail by its number. One failure blocks acceptance. An unrun gate is reported as "not run", never as passed.
S-1: Scripted dead end (all neighbours of the current word already played) — stalemate is declared, the notice names cause A, and the round ends by §6.
S-2: Scripted position with exactly one unused neighbour that breaks a matched letter — the round is not in stalemate; the move is accepted and play continues.
S-3: Scripted position with exactly one unused neighbour that increases distToTarget — the round is not in stalemate; the move is accepted.
S-4: Undo from the stalemate offer — rewinds one move, costs −10 points, play continues from the earlier word, and the check re-runs.
S-5: Stalemate end — winner by score, tie-breaks applied in order, no +50 and no +25 awarded.
S-6: Computer with no legal neighbour — round ends with result 'stuck' and the message "The computer has no move."
S-7: Property test over the whole dictionary — for every word, the detector's legal-move set equals the move validator's accepted set (no disagreement between what can be played and what the detector sees).
S-8: Play full rounds on a device at each length (3, 4, 5) against the computer — no false stalemate is declared, and a genuine dead end is caught.
S-9: flutter analyze clean; full test suite passes; build succeeds.
S-10: DECISIONS.md updated with the new decisions (S-01–S-06 mapped to new D-numbers), the fixes spec §7 cross-referenced, and this spec filed under docs/.

## 10. Build report (what the agent sends back)
The D-numbers assigned to S-01–S-06 in DECISIONS.md.
Gates S-1–S-10 each reported pass/fail/not run by number.
The exact files changed.
Any conflict found between this spec and the fixes spec, with the resolution taken — detection conflicts resolved in this spec's favour, all other conflicts flagged for the product owner rather than silently changed.
Anything in this spec that could not be built as written, with the reason, before changing it.
