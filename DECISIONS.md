# DECISIONS.md — WordShift

Shared memory of decisions already made, with reasons. New entries get the next unused ID (D-001, D-002, …), never reused, and record: date, decision, reason, alternatives rejected and why, and source.

Status: **no decisions are recorded yet.** This file contains no ratified entry, because none has a source in this workspace. It is created only so that IDs are not reused and so the gaps below are visible to Marcus.

## Gaps — referenced but unsourced

These IDs are cited in AGENTS.md, but no entry exists here and no source for them is in the workspace. They are **not** recorded as decisions. Do not treat them as ratified, and do not fill them in by guessing.

| ID | How it is cited | Gap |
| --- | --- | --- |
| D-009 | "Platform is proposed Flutter (D-009, open — confirm with riv before assuming it)." | Marked *open* in AGENTS.md itself. No entry, no date, no rejected alternatives. Platform is unconfirmed — do not assume Flutter. |
| D-012 | "Riv names it (D-012)." (the repo name) | No entry, no date, no reason, no rejected alternatives. The repo name is not decided. |

Also unsourced: the name "WordShift", described in AGENTS.md as "LOCKED by riv, 5 Dec 2026", carries no decision ID. Flagging for Marcus — if it is to be pinned, it needs an entry with an ID.

## Missing inputs

The following files are required by AGENTS.md's read order but do not exist in this workspace:

- `rules.md` — highest authority in the hierarchy. Absent.
- `04-preferences.md` — design preferences. Absent. Must not be invented ("Do not invent a look").
- `docs/mvp/word-ladder-mvp-spec.md` — the MVP build spec. Absent, so there is no approved build instruction for this session.

Build is blocked until the spec exists. Nothing was built.
