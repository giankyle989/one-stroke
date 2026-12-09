---
name: estimate
description: "Estimate effort for a One Stroke task as an optimistic / expected / pessimistic range with confidence, risks and a breakdown. Read-only."
argument-hint: "[task description]"
user-invocable: true
allowed-tools: Read, Glob, Grep, Bash(git log *)
model: sonnet
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# Estimate

Solo developer, part-time-sized tasks. Read-only; output goes in the reply. Judge fit to the plan, not just size: check the task against PROJECT_CONTEXT's current phase, `docs/ROADMAP.md` and the out-of-scope list and say so if it is out of phase or out of scope (then the estimate is moot).

## 1. Understand

If the task is too vague to estimate, ask. Read `CLAUDE.md`, the relevant `docs/PROJECT_CONTEXT.md` section, `docs/ARCHITECTURE.md`, and ADRs that touch it.

## 2. Measure the code it touches

Per affected file, Grep for counts (non-blank lines: pattern `[^[:space:]]`, output_mode count; branch lines: `\b(if|elif|for|while|match)\b|\band\b|\bor\b`). Report them as approximations. Find dependencies (`preload`, `load(`, `@export` references, signals, `class_name` uses), what references the file, and existing GUT tests. Note unreadable files rather than dropping them. For history, `git log --oneline` for similar past steps; if none, say the estimate is uncalibrated to this developer's pace and let that lower confidence.

## 3. Complexity factors

- Layer: sim rule (failing test first, exact-number tests, integer-only math, no magic numbers, new state added to `save_state()` / `load_state()` / `checksum()` with a round-trip test) vs net (rollback, input exchange, Steam transport: needs simulated latency/loss tests and two-PC runs) vs view effect vs data (`.tres`) vs tuning only. Sim and net work cost most; data and tuning cost least.
- Systems touched, new vs modified code, integration points (input frames, events, confirmed vs predicted frames), test count.
- Risk: determinism traps (integer trig tables, fixed-point overflow, iteration order), rollback cost of re-simulating 8 frames, feel needing iteration with the owner (feel is the owner's verdict; budget playtest-and-retune rounds), GodotSteam or Steamworks behaviour you cannot confirm, needing two PCs and Spacewar (app 480) to test, Godot 4.7 behaviour you cannot confirm (check the docs; knowledge may predate 4.7), gdtoolkit unable to parse something, art/audio dependencies, undecided requirements, a needed ADR.
- Each workflow step also costs a `tools/check.ps1` run, scope-reviewer pass and commit; small.

## 4. Output

```
## Task Estimate: <name>
Task: <1-2 sentences>   Phase fit: <current phase task N, ROADMAP step / later phase / out of scope>
| Factor | Assessment | Notes |   (systems, files, branch/size counts, new vs modified, integration, tests, patterns available)
Key files: path - what changes
| Scenario | Days | Assumption |   Optimistic / Expected / Pessimistic
Recommended budget: <expected>
Confidence: High / Medium / Low - why
Risks: | Risk | Likelihood | Impact | Mitigation |
Dependencies: | Dependency | Status | If delayed |
Breakdown: | # | Sub-task | Estimate | (spike if needed, failing test, sim, save/load/checksum, net, view, data, feel iteration, two-PC test, docs/ADR)
Assumptions
```

Rules: always a range, never one number; budget = expected, not optimistic; round to half days; do not pad silently, name the risk; Low confidence whenever the approach or requirements are undecided. Low confidence: suggest a time-boxed spike (the `prototyper` agent). Over 10 days: split it into steps of one feature each, per `CLAUDE.md`.
