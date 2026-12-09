---
name: reverse-document
description: Recover missing documentation from existing code or the browser prototype - a design note for PROJECT_CONTEXT, an ADR for an architectural decision, or a concept note - without inventing intent.
argument-hint: "<design|architecture|concept> <path>"
allowed-tools: Read, Glob, Grep, Write, Edit, Bash(git log*), Bash(git rev-parse*)
model: sonnet
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# Reverse Document

Documents what the code does, then asks the owner why. Code records what was built, never what was intended, so inferred intent is always labeled.

## Types and outputs

| Type | Output |
|---|---|
| `design` | A proposed amendment to `docs/PROJECT_CONTEXT.md` (shown as a diff, never applied unasked), or a section for a doc the owner names |
| `architecture` | An ADR via the `architecture-decision` skill: `docs/adr/NNNN-kebab-title.md` (Context, Decision, Consequences) |
| `concept` | `docs/reports/concept-<name>-YYYY-MM-DD.md` for a prototype (for example `docs/prototype/one-stroke-prototype.html`), only when asked |

Path is a file or folder under `scripts/`, `scenes/`, `data/` or `docs/prototype/`. `docs/PROJECT_CONTEXT.md` is the source of truth: if code and PROJECT_CONTEXT disagree, report the disagreement as a finding; do not decide which is right. Out-of-scope behavior found in code (team play, a fifth action, a second hazard, hitstop, anything bought that affects play, non-Steam paths) is flagged, not documented as intended.

## 1. Analyze

Read the code (large files by range, not whole; the prototype HTML is large). Extract:

- **design**: mechanics and rules, frame windows and formulas, tuning values and their use sites (`Tuning` constants, `data/arenas/*.tres`, or the prototype's constants in ms and px with their 60 f/s frame equivalents), state machines (action lifecycle, Dash cancel, Barrier hold, round flow, Burning Scroll), edge cases handled (same-frame trade, Reflect timing), dependencies on other systems.
- **architecture**: layer and pattern used (sim `RefCounted` vs net vs view, the `Tuning` autoload), how time, randomness and floats are handled, what is in save/load/checksum, input-frame shape, event confirmation under rollback, trade-offs, constraints. Check against `docs/ARCHITECTURE.md` and the ADRs (0001 sim/view split, 0002 deterministic rollback sim, 0003 GUT, 0004 Compatibility renderer).
- **concept**: the core mechanic, what the prototype shows works, what it did not answer (netcode, controllers, arena variety).

## 2. Sufficiency check

If the path holds no named mechanic, no formula and no tuning value, or under about 20 lines of real code, stop: "`<path>` does not contain enough to reverse-document. Found: N mechanics, N formulas, N values. Anything I wrote would be invention." Suggest the `quick-design` skill if the design exists only in the owner's head. A partial count is documented as partial: `none found in the source` under the heading, never an omitted heading and never filled from what such systems usually have.

## 3. Present findings, ask intent

```
MECHANICS IMPLEMENTED: ...
FORMULAS DISCOVERED: ... (file:line)
TUNING VALUES: name = value (unit: frames, sub-pixels, ms, px), file:line
CODE vs PROJECT_CONTEXT: matches | differs: ...
UNCLEAR INTENT: 1. ... 2. ...
```

Ask about intent, not what the code does: is this value a design choice or a prototype placeholder; is this mechanic a pillar ("skill is the only advantage", "every death is readable", "acting reveals you", "fast to learn, deep to master") or support; is this pattern chosen or inherited. Wait for answers. Anything unanswered goes into the document verbatim as `INTENT UNKNOWN - inferred from implementation, not confirmed`.

## 4. Draft

Put this banner under the title of any document you write:

```markdown
> Reverse-documented from `<path>` on <date> at commit `<short sha>` (from `git rev-parse --short HEAD`).
> Records what the code does; lines marked INTENT UNKNOWN are inferred, not confirmed. Where this and the code disagree, do not assume this is the requirement.
```

Capture what exists, why (owner's answers), what is missing, and follow-up work. For an ADR, hand the draft to `architecture-decision` format and number rules. Never claim something feels right; feel is the owner's verdict.

## 5. Write

Show the key sections and what you added beyond the code, then write only the output file the task needs, following the `CLAUDE.md` workflow (`tools/check.ps1` for any code-adjacent change, stage, `scope-reviewer`, commit). Suggest follow-ups without doing them: a test for an untested rule (`test-helpers`), an ADR, a tuning pass (`balance-check`), a rollback-safety pass (`determinism-check`).

The prototype is JavaScript with float time in milliseconds; when documenting it, convert to frames and integer units and label each conversion, since the Godot simulation may not use floats.
