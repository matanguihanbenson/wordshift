04-preferences.md — Design preferences (WordShift)
Design preferences for WordShift, recorded as riv decides them. The coding agent reads this file before building and applies it, so it does not invent its own look.
When a design decision or preference is added or updated, it goes to this file automatically in the same session, so the file always shows the current preference, and the addition or update is also recorded in DECISIONS.md, with the old value, the new value, the date, and the reason.
Decided
Name: WordShift — LOCKED (riv, 5 Dec 2026). Was working title "Word to Word". (D-001)
Visual design direction: playful, fun, cartoon-like, energetic — the feel of Wordle and other casual word games. Bright colours, chunky rounded tiles, small lively motion (tile pop on a valid move, celebration on a win). Never boring, flat or dead. (D-016, direction DECIDED by riv; "do what is decided".) Exact colours, fonts and tile style are not supplied — riv reviews the built look.
Platform: Flutter. (D-009, DECIDED by riv, 4 Dec 2026. PencilPilot is a separate project riv built; it is not a reference for this app and its code is not to be reused.)
Input method: letter tiles — tap a tile to select it, then type the letter that replaces it. One tile per turn. (D-013, DECIDED by riv, 4 Dec 2026.)
Word lengths: 3, 4 and 5 letters, default 4. (D-010, DECIDED by riv, 4 Dec 2026.) How a pair is chosen is still open — see the "randomized" gap in DECISIONS.md.
Rounds per match: one pair = one round, the winner takes the round, rematch swaps who starts. (D-011, DECIDED by riv, 4 Dec 2026.)
Undo and Concede: both buttons on the game board, as specified in §6.4–6.5 of the MVP spec. (D-014, DECIDED by riv, 4 Dec 2026.)
User-facing copy: the §10 messages and the screen labels, adopted as written "for now". (D-015, DECIDED provisionally by riv, 4 Dec 2026.)
Start word: the round's start word counts as part of the ladder and cannot be replayed — FIRE → TIRE → FIRE is rejected as "already in the ladder". (D-017, DECIDED by riv, 4 Dec 2026.)
Open — riv to decide
Visual specifics (exact colours, fonts, tile style): not supplied. (D-016.) Build in the decided direction above and riv reviews it. Do not invent a palette or font and treat it as locked.
