AGENTS.md — Orchestrator (WordShift)
This file tells the coding agent what this project is and which files to read and write. Read this file first, in every session, before doing any other work.
What this project is
WordShift is a two-player word ladder game. Two players share one device (pass-and-play). A round gives both players a start word and a target word of the same length, for example FIRE to SOUR. Players take turns. On a turn, the player changes exactly one letter of the current word to form a new valid English word, moving closer to the target. Letters that already match the target word in the exact position are underlined. The first player to play the target word wins the round.
The MVP is the core loop only: set up a round, play the ladder, win, rematch. No leaderboard, no online multiplayer, no accounts, no ads, no monetisation in the MVP. Those are later additions, not this build.
Name: WordShift, LOCKED by riv, 5 Dec 2026. Working title was "Word to Word".
This project follows the Riv–Marcus Workflow. Riv makes every final call on price, scope, timeline, and yes or no. Marcus writes the specs and audits the build. You build the code. You do not change the plan on your own.
The repo does not exist yet. Riv names it (D-012). Platform is proposed Flutter (D-009, open — confirm with riv before assuming it).
Files — read and write map
Read in this order, every session:
AGENTS.md — this file. How to work on this project.
rules.md — the fixed rules. Follow them in every change.
04-preferences.md — design preferences, recorded as riv decides them. Do not invent a look.
DECISIONS.md — read before building. This is the shared memory of decisions already made, with reasons. Do not repeat a decision that is already recorded, and do not contradict one without flagging it.
docs/mvp/word-ladder-mvp-spec.md — the MVP build spec. The exact build instructions for the current task.
Write to these files:
DECISIONS.md — whenever a decision is made, write it there in the same session, with a new unique ID (D-001, D-002, and so on, in order, never reused), the date, the decision, the reason, and what alternatives were rejected and why. Never invent a decision. If a decision has no source, flag it as a gap. To refer to a decision, use its ID only — for example D-004 — so Marcus and the coding agent can pinpoint it directly without reading through every decision.
04-preferences.md — whenever a design decision or preference is added or updated, update 04-preferences.md in the same session, automatically, so the file always shows the current preference. Also record the addition or the update in DECISIONS.md, with the old value, the new value, the date, and the reason. Do not leave a design preference only in chat or in a comment.
Code files — only the files the current spec names. Do not rebuild unrelated parts.
How to work
Build only what the current spec asks for. Nothing extra, nothing guessed.
If a spec is missing a location, a file, or a definition, stop and flag it. Do not invent a collection, field, page, or placement.
Work in dev first. Never push straight to production.
After finishing a session, update DECISIONS.md and report what was done, what was tested, and what is still open.
A task is done only when its QA gates pass. A file existing is not proof. A gate passing is.
Spec filing
Never put a feature spec in the repo root. The root holds only AGENTS.md, rules.md, DECISIONS.md, and the README.
Every spec goes inside docs/<module>/. The MVP spec goes to docs/mvp/word-ladder-mvp-spec.md.
When riv pastes a spec directly, first save it to docs/<module>/<name>-spec.md, creating the module folder if needed, and confirm the path before building.
Supersede rule
You may supersede a decision ONLY in DECISIONS.md. Keep the old entry, mark it superseded, and add a new entry with date, decision, reason, and source.
You must NEVER change rules.md or AGENTS.md on your own. Only riv, through a Marcus spec, can change them.
You must NEVER silently overwrite a spec in docs/. If a change contradicts a spec, record it in DECISIONS.md, flag the spec as needing an update by Marcus, and continue only with what was approved.
Hierarchy, highest first: rules.md > AGENTS.md > ratified decisions in DECISIONS.md > build spec > code comments. A lower file never overrides a higher one. On conflict, stop and flag it.
Zero-knowledge
Assume you know nothing about this project beyond the files listed above. If a spec uses a term you have not been given a definition for, flag it. Do not guess from riv and Marcus's private conversation — that conversation is not in your workspace.
