---
name: test-evidence-review
description: Review the quality of GUT tests (not just their existence) for a simulation or net system or the current phase task, and report ADEQUATE, INCOMPLETE, MISSING or NOT ASSESSED.
argument-hint: "[test file | sim class | phase task number]"
allowed-tools: Read, Glob, Grep
model: sonnet
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# Test Evidence Review

`tools/check.ps1` proves tests exist and pass. This skill judges whether they would catch a real bug or a real desync. It is read-only: report gaps, never edit tests.

## 1. Scope

Argument is a test file under `tests/unit/`, a class under `scripts/sim/` or `scripts/net/`, or a task number from "Current phase" in `docs/PROJECT_CONTEXT.md`. No argument: the current phase's tasks that touch `scripts/sim/` or `scripts/net/`. If nothing in scope exists (no tests, no sim classes yet), stop with `NOT ASSESSED - nothing in scope` and name what was searched. Never emit a clean-looking empty report.

## 2. Classify each item and find its evidence

| Kind | Evidence expected |
|---|---|
| Sim logic (`scripts/sim/*`, `Tuning` values) | `tests/unit/test_*.gd`, GUT 9.7.1, exact integers |
| Net (`scripts/net/*`: rollback driver, input exchange) | Tests with two local instances, simulated latency and loss, asserting rollback and checksum behavior |
| View / feel (ink splashes, tells, kill sequence, camera, sound) | Not automatable. Evidence is the owner's playtest note; only the owner can mark feel as good. Never mark ADEQUATE on feel. |
| Data (`data/arenas/*.tres`, `scripts/data/`) | A load-and-validate test (mirror symmetry, spawns out of sight), or `tools/check.ps1` boot stage |

Check the requirement's source first (PROJECT_CONTEXT rule or ROADMAP step), then locate tests by class name or system in `tests/unit/`.

## 3. Review sim and net tests

For each test file, read it and check:

- **Assertions**: each `test_*` function asserts something specific. Zero asserts passes vacuously: BLOCKING. One weak assert (`assert_not_null`, `assert_true(x > 0)`) on a rule with numbers: thin.
- **Exact numbers**: frames, sub-pixel positions, Ink, scores asserted with exact integers derived from `Tuning` (for example Strike hits on frame `STRIKE_STARTUP_FRAMES` and not before, Ink is 2 after one Needle from 3). "Moved forward" is not a test.
- **Boundaries**: for every window or threshold, a test on the edge frame and one frame outside it: Strike startup 8f and recovery 20f; Heavy Stroke charge at 29f vs 30f and the 4f draw; Barrier active 2f after input and Ink drain per second held; Reflect at 6f vs 7f; Dash invulnerable through 8f, hittable at 9f, cancellable from frame 3; Ink regen at 2.5 s (150f) and the cap of 3; reveal 0.6 s; decoy 0.8 s; burn start at 20 s and about 30% area at 40 s; same-frame trade; match end at 5.
- **Determinism**: a test runs a recorded input sequence twice from the same seed and asserts equal checksums; a test saves state, ticks N, loads, re-ticks N and asserts the same checksum as a straight run (see `determinism-check`). Every state field affects `checksum()`.
- **Time and randomness**: time enters only through `tick(inputs)`; randomness is a seeded generator inside sim state. A test that reads `Time`, uses `await get_tree()`, depends on real `_process` or wall-clock time is flaky: flag it.
- **Naming**: `test_<scenario>_<expected>`. Flag `test_1`, `test_basic`.
- **Traceability**: every action row and signature mechanic in PROJECT_CONTEXT has a test that names it in its name or comment.
- **No magic numbers in the sim**: expected values in tests may be literals, but the code under test must pull from `Tuning`.

## 4. Verdicts

| Verdict | Meaning |
|---|---|
| ADEQUATE | Tests exist, pass the checks above, every rule in scope covered. Adequate for shipping, not perfect: do not nitpick. |
| INCOMPLETE | Tests exist with gaps (thin asserts, missing boundary frames, no determinism test, untraced rule) |
| MISSING | A sim or net rule in scope has no test |
| NOT ASSESSED | Could not check (type unclear, file unreadable, nothing in scope). Say which. Not the same as MISSING. |

Overall = worst item; NOT ASSESSED outranks ADEQUATE but not INCOMPLETE or MISSING.

## 5. Report

```
## Test Evidence Review - <scope> - <overall verdict>
| Item | Kind | Verdict | Issues |
BLOCKING: <gap that leaves a rule unverified>
ADVISORY: <should fix>
Feel items needing the owner: <list>
```

BLOCKING means a rule in the current phase is unverified. Write a file only if asked: `docs/reports/test-evidence-review-YYYY-MM-DD.md`. To scaffold missing tests, use `test-helpers`. Follow `CLAUDE.md`: sim changes get the failing test first, then `tools/check.ps1` green.
