# DECISIONS.md — WordShift

Shared memory of decisions already made, with reasons. New entries get the next unused ID (D-001, D-002, …), never reused, and record: date, decision, reason, alternatives rejected and why, and source.

Status: **one decision is recorded (D-001).** Every other ID cited in the project files is either open or has no source in this workspace, and is listed below as a gap. IDs are allocated by riv and Marcus, not in the order they were first cited — D-001, D-009, D-010, D-011, D-012, D-013 and D-016 are all in play.

## D-001 — Product name is WordShift

- **Date:** recorded as 5 Dec 2026 in `04-preferences.md`. **Flag:** today is 4 Dec 2026, so the stated lock date is one day ahead of the current date. Not corrected, not assumed — riv to confirm which date is right.
- **Decision:** the product name is WordShift.
- **Old value:** "Word to Word" (working title).
- **Reason:** **not stated** in the source. Gap — Marcus to supply, or riv to confirm it was a taste call with no further reason.
- **Alternatives rejected:** **not stated.** Gap.
- **Source:** `04-preferences.md`, "Name: WordShift — LOCKED (riv, 5 Dec 2026). Was working title 'Word to Word'. (D-001)", pasted by riv on 4 Dec 2026. AGENTS.md referred to the locked name without an ID before this file supplied one.

## Open — cited, not decided

These are proposals only. None may be built on as if ratified.

| ID | Cited as | Source |
| --- | --- | --- |
| D-009 | Platform: Flutter proposed, "same as PencilPilot". Open. | `04-preferences.md`, AGENTS.md |
| D-010 | Word lengths: 3, 4 and 5 letters proposed for the MVP. Open. | `04-preferences.md` |
| D-011 | Rounds per match: one pair = one round, winner takes the round, rematch swaps who starts. Open. | `04-preferences.md` |
| D-013 | Input method: letter tiles proposed — tap a tile and type a letter. Open. | `04-preferences.md` |
| D-016 | Visual design (colours, fonts, tile style): nothing decided. Open. Do not invent a theme. | `04-preferences.md`, rules.md |

## Cited with no source at all

| ID | Cited as | Gap |
| --- | --- | --- |
| D-012 | "Riv names it (D-012)." (the repo name) | No entry, no date, no reason, no rejected alternatives anywhere in the workspace. The repo name is not decided, so the repo is not initialised. |

## Undefined terms — flagged, not guessed

- **PencilPilot** — cited by D-009 as the project Flutter is "same as". It is not defined anywhere in this workspace, and the zero-knowledge rule forbids inferring its structure, conventions or design from outside references. Flutter cannot be treated as settled by analogy; D-009 stays open on its own terms.

## Inputs status

- `rules.md` — **present, but a DRAFT, not ratified.** Pasted by riv on 4 Dec 2026 with the line "DRAFT for riv to discuss and confirm — do not treat a rule as locked until riv confirms it." Saved verbatim. Advisory until riv confirms it; confirmation is not assumed here.
- `04-preferences.md` — **present.** Current preferences: the name is locked (D-001); everything else listed, including all visual design, is open. No look is to be invented.
- `docs/mvp/word-ladder-mvp-spec.md` — **absent.** rules.md requires QA gates from §14 of the MVP spec, which cannot be read, so no gate can be run and no task can be accepted as done. rules.md also requires the exact structure (folder tree, file names, where shared components live, naming) to come from the build spec, so no project scaffold exists and none was created.

## Open question for the spec

rules.md asks every feature to cover add / view / edit / soft-delete-or-restore. The MVP has no saved entity named that could be deleted or restored — a round is played and then remade. No such entity was invented. The spec should say which entity that lifecycle applies to, or state plainly that the MVP has no such surface.

Nothing was built.
