---
name: architecture-decision
description: Write a new ADR in docs/adr/ for a technical decision that future sessions might reverse, or retrofit/accept/supersede an existing one.
argument-hint: "[title | retrofit <adr path> | accept <NNNN> | supersede <NNNN>]"
allowed-tools: Read, Glob, Grep, Write, Edit
model: sonnet
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# Architecture Decision

Per `CLAUDE.md`: a decision that future sessions might reverse gets an ADR in the same commit as the change. ADRs are short. Prior ADRs: `docs/adr/0001-sim-view-split.md`, `0002-deterministic-rollback-sim.md`, `0003-gut-test-framework.md`, `0004-compatibility-renderer.md`. Layers, inputs and rollback flow: `docs/ARCHITECTURE.md`. Scope: `docs/PROJECT_CONTEXT.md`.

No argument: ask for a short title (for example `input-frame-encoding`).

## 1. Number and file

Glob `docs/adr/[0-9][0-9][0-9][0-9]-*.md`; the new number is the highest plus one, four digits. File: `docs/adr/NNNN-kebab-title.md`. If a file name does not match the pattern, say so rather than guess a number.

## 2. Gather context (bounded)

1. Read `docs/PROJECT_CONTEXT.md` sections the decision touches, and "Fixed decisions" and "Out of scope". If the decision would break either, stop and say so; do not write an ADR that smuggles in out-of-scope work (dedicated servers, team play, a fifth action, anything bought that affects play).
2. Read `docs/ARCHITECTURE.md` and any ADR in the same area. If the new decision contradicts an accepted ADR, surface it now: align with it, supersede it explicitly, or justify an exception. Never write a competing ADR silently.
3. For engine and GodotSteam API choices, check the Godot 4.7 and GodotSteam docs; the model's knowledge may predate 4.7. Mark what you could not verify.
4. A new autoload needs an ADR (the only autoload is `Tuning`). So does a change to the sim/view split, the determinism rules (integer-only sim, seeded RNG in state), input delay, rollback window or checksum interval, the input-frame or event format, the transport (Steam Networking Sockets / SDR), the renderer, C# for a hot path, a new addon, or a new folder in the layout.

## 3. Decide with the owner

Before drafting, state your best guess for: the problem in one sentence, 2-3 real alternatives, constraints (phase, scope, determinism, rollback cost, tests), and what it depends on. If a dependency scan is inconclusive, write `unknown, please confirm`, never "none". Ask the owner to confirm or adjust; the decision is theirs. Do not draft until confirmed.

## 4. Template

```markdown
# NNNN Title

Status: Accepted, YYYY-MM-DD

## Context

What problem, why now, which rule in PROJECT_CONTEXT or ARCHITECTURE forces it. Constraints.

## Decision

The specific decision, detailed enough to implement. State mandates as "must / must never". Name the files, classes, autoload, input-frame fields or events it creates.

## Consequences

- What this makes easy, what it costs, what it rules out.
- Alternatives considered and why each was rejected (one line each).
- How we will know it was right: the test, check, desync/rollback measurement or owner playtest that confirms it.
```

Match the existing ADRs: `Status: Accepted, YYYY-MM-DD` (today's date), `## Context`, `## Decision`, `## Consequences`, no extra headings required. Keep it to roughly one screen. Use `Status: Proposed, YYYY-MM-DD` only while the owner has not yet agreed; acceptance (the owner says yes) changes it to `Accepted` with that date. Today's date for new ADRs comes from the session, not memory.

## 5. Check before writing

- Contradicts nothing in "Fixed decisions" or "Out of scope".
- Uses no API you could not verify against 4.7; unverified claims are labeled.
- Keeps the simulation deterministic (ADR 0002): no floats, wall-clock time, engine physics, `Node`, `Input` or unseeded randomness in `scripts/sim/`; every new piece of sim state is covered by `save_state()` / `load_state()` and `checksum()`.
- No gameplay timing from `_process` deltas, frame rate, `AnimationPlayer` lengths or animation signals; timing is the simulation frame counter only.
- If the decision changes a doc (`PROJECT_CONTEXT.md` folder layout or fixed decisions, `ARCHITECTURE.md`), name the doc and amend it in the same commit, as ADR 0001 did.

Then write the file (only the files the task needs) and follow the `CLAUDE.md` workflow: `tools/check.ps1`, stage, `scope-reviewer`, commit with the ADR in the same commit as the change.

## Other modes

- **retrofit `<adr path>`**: read the ADR, list which of Status, Context, Decision, Consequences are missing, and append only the missing sections. Never rewrite existing text. If Status is missing, ask the owner for it.
- **accept `<NNNN>`**: find `docs/adr/NNNN-*.md` (stop if zero or several match). Refuse if already Accepted, or Superseded (that needs a new ADR). Read its Context for dependencies on other ADRs; refuse if one is still Proposed. Confirm with the owner, then change the Status line to `Accepted, <today>`.
- **supersede `<NNNN>`**: write the new ADR (steps 1-5) and add `Superseded by NNNN` to the old ADR's Status line. Never delete or rewrite old decision text.

## Report

ADR path, status, what it depends on, and any doc that must be amended alongside it. Do not run `architecture-review`-style validation in the same session as authoring; ask the `network-programmer` or `lead-programmer` agent, or the owner, for an independent read when the decision is large.
