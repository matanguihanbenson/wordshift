# DECISIONS.md — WordShift

Shared memory of decisions already made, with reasons. New entries get the next unused ID (D-001, D-002, …), never reused, and record: date, decision, reason, alternatives rejected and why, and source.

Status: **no decisions are recorded yet.** This file contains no ratified entry, because none has a source in this workspace. It is created only so that IDs are not reused and so the gaps below are visible to Marcus.

## Gaps — referenced but unsourced

These IDs are cited in AGENTS.md, but no entry exists here and no source for them is in the workspace. They are **not** recorded as decisions. Do not treat them as ratified, and do not fill them in by guessing.

| ID | How it is cited | Gap |
| --- | --- | --- |
| D-009 | "Platform is proposed Flutter (D-009, open — confirm with riv before assuming it)." | Marked *open* in AGENTS.md itself. No entry, no date, no rejected alternatives. Platform is unconfirmed — do not assume Flutter. |
| D-012 | "Riv names it (D-012)." (the repo name) | No entry, no date, no reason, no rejected alternatives. The repo name is not decided. |
| D-016 | "Colours, fonts, and tile style are undecided (D-016)." (rules.md) | Cited in a draft document. No entry, no date, no rejected alternatives. Design is undecided — do not invent a theme, a colour, a font or a tile style. |

Also unsourced: the name "WordShift", described in AGENTS.md as "LOCKED by riv, 5 Dec 2026", carries no decision ID. Flagging for Marcus — if it is to be pinned, it needs an entry with an ID.

## Inputs status

- `rules.md` — **present, but a DRAFT, not ratified.** Pasted by riv on 4 Dec 2026 with the line "DRAFT for riv to discuss and confirm — do not treat a rule as locked until riv confirms it." Saved verbatim. It is treated as advisory until riv confirms it; confirmation is not assumed here.
- `04-preferences.md` — absent. Design preferences are undecided (D-016) and must not be invented.
- `docs/mvp/word-ladder-mvp-spec.md` — absent. rules.md requires QA gates from **§14 of the MVP spec**, which cannot be read, so no gate can be run and no task can be accepted as done.

Build is blocked on the MVP spec. The spec must also supply the exact structure (folder tree, file names, where shared components live, naming) that rules.md requires before any code is laid down — so no project scaffold exists and none was created.

Nothing was built.
