---
name: tech-debt
description: "Scan for, record, prioritize and report technical debt in the One Stroke code, kept in docs/tech-debt-register.md."
argument-hint: "[scan | add | prioritize | report]"
user-invocable: true
allowed-tools: Read, Glob, Grep, Write, Edit
model: sonnet
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# Tech Debt

Subcommands: `scan`, `add`, `prioritize`, `report`. None given: print usage and stop. Only write the register for `scan`, `add` and `prioritize`; `report` is read-only. The register is `docs/tech-debt-register.md`; update it, never overwrite, and keep it in the same commit as the work that changes it.

## scan

Search `scripts/`, `scenes/`, `tests/`, `tools/` and `data/` for: TODO, FIXME (bugs disguised as debt), HACK, `@deprecated`, duplicated blocks, files over 500 lines, functions over 50 lines, and this repo's rule slips:
- gameplay rules in views or in `scripts/net/`; a Node/Input/Time/OS/Engine touch in `scripts/sim/`
- floats, `Vector2`, float math or unseeded randomness in `scripts/sim/`; `# det-ok:` or `# not-tuning:` opt-outs whose reason is weak or stale
- magic numbers in the sim (anything but 0, 1, -1 without a `# not-tuning:` reason)
- sim state not covered by `save_state()` / `load_state()` / `checksum()`
- timing from `_process` deltas, frame rate, `AnimationPlayer` lengths or animation signals; Godot physics nodes used for gameplay
- view effects that become permanent on an unconfirmed (rollback-able) frame
- `get_node("../../X")` cross-scene paths, calling up the tree, a new autoload beyond Tuning
- untyped `var`, entries in `tools/gdtoolkit_exclude.txt` that no longer need to be there
- sim behavior with no GUT test, tuning values hard-coded outside `Tuning` or arena `.tres`

Categorize: Architecture, Determinism, Code Quality, Test, Documentation, Dependency (Godot version, GodotSteam, GUT, gdtoolkit), Performance.

Count the source files scanned first. Zero files means `NOT ASSESSED - no source files to scan` (stop; zero findings over zero files says nothing). State the denominator when reporting ("0 findings over 31 files"). Present findings; add them to the register. Match before appending: same file and category as an `Open` entry updates it. An `Open` entry whose pattern is gone is proposed as `Resolved YYYY-MM-DD`.

## add

Ask for description, files, category, effort (S under half a day, M 1-2 days, L 3-5 days, XL over a week), impact if never fixed (Low, Med, High, Critical), and why it was accepted. Show the entry, check for a match, then append. Any Determinism item that can cause a desync is at least High.

## prioritize

Read the register (missing: `NOT ASSESSED`, run `scan` first). Score = impact / effort with Low 1, Med 2, High 3, Critical 4 and S 1, M 2, L 3, XL 4, one decimal; higher first, ties go to the older `Added`. Items with `-` in a column are listed unscored. Recommend which items to fold into the current phase's next steps in `docs/ROADMAP.md`, never ahead of the phase's task order.

## report

Open items by category with total effort, items added vs resolved recently, trend (growing, stable, shrinking), and anything older than about a month untouched: fix it or mark `Accepted - reason`.

## Register format

```markdown
## Technical Debt Register
Last updated: <date>   Total items: N
| ID | Category | Description | Files | Effort | Impact | Priority | Status | Added |
| TD-001 | Architecture | what and why it was accepted | paths or - | S/M/L/XL | Low/Med/High/Critical | score or - | Open / Resolved YYYY-MM-DD / Accepted - reason | YYYY-MM-DD |
```

IDs are `TD-NNN`, one above the highest, never reused. Every entry says why it was accepted. Debt is a tool, not a sin: the register records conscious decisions. Never rewrite valid code to please a tool (see `CLAUDE.md`).
