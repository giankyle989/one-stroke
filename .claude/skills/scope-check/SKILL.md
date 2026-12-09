---
name: scope-check
description: "Compare what has been built against the current phase in docs/PROJECT_CONTEXT.md, flag scope creep, and recommend cuts. Read-only."
argument-hint: "[task number | feature name | commit range]"
user-invocable: true
allowed-tools: Read, Glob, Grep, Bash(git log *), Bash(git diff *), Bash(git status *)
model: haiku
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# Scope Check

Read-only. For a pre-commit verdict on a staged diff, the `scope-reviewer` agent is the gate; this skill is the wider look at drift across many commits or a whole phase.

## 1. Baseline

Read `docs/PROJECT_CONTEXT.md`: the "Current phase" task list, "Phases" table and gate, "Fixed decisions", and "Out of scope"; and `docs/ROADMAP.md` for the phase's steps. The baseline is the current phase's tasks in order (or the task/feature named in the argument). If the baseline lists no items for it, the result is `NOT ASSESSED`, never 0%.

## 2. Current state

`git log --oneline` (limit to the range or phase), `git diff --stat`, files under `scripts/`, `scenes/`, `data/`, `tools/`. Grep for TODO/FIXME that mark unfinished extras. If nothing can be read, `NOT ASSESSED`.

## 3. Compare

```
## Scope Check: <phase/task>
### Planned (phase tasks)  / ### Built or in progress
### Additions not in the plan
| Addition | Where (commit/file) | Justified? | Effort S/M/L |
### Out-of-scope hits (binding)
### Dropped or skipped planned items
### Bloat: planned N, added N (+X%), dropped N, net X%
### Layering and rule slips (sim purity, floats or Node in scripts/sim/, net deciding outcomes, magic numbers, autoloads beyond Tuning)
### Recommendations: Cut / Defer to a later phase / Keep (discovered requirement) / Owner decision
```

Hits on the out-of-scope list (Ranked Duel, Pairs or any team play, dedicated servers, gameplay that differs between players, anything bought or unlocked that affects play, loot boxes, more than the four actions plus movement, hazards other than the Burning Scroll, hitstop or freeze frames, gore, story, platforms other than Steam on PC) are violations regardless of percentage. Content from a later phase counts as creep: in Phase 1 that is the cosmetics store, Easy Anti-Cheat, the store page, the Moon Bridge and Paper House arenas, and Practice drills. Tooling and tests that serve the current phase are in scope.

## 4. Verdict

Net change by items: <=10% PASS, >10-25% CONCERNS, >25% FAIL; any out-of-scope hit is FAIL. NOT ASSESSED (empty baseline, unreadable current state, zero denominator) outranks PASS and ranks below CONCERNS and FAIL.

```
Scope Verdict: PASS / CONCERNS / NOT ASSESSED / FAIL
Net change: +X% - <label>   (or NOT ASSESSED: which side was unreadable)
```

Prioritize cuts that protect the phase gate (a deterministic duel that matches the prototype and finishes first-to-5 over Steam P2P without desync). Quantify: "+35% items" is actionable, "feels bigger" is not. Recommend `/cut` for what to drop and `/estimate` to re-baseline.
