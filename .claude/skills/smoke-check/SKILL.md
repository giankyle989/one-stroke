---
name: smoke-check
description: Run tools/check.ps1, report each stage, launch the game, and list the manual things the owner should try before a step is called done.
argument-hint: "[quick]"
allowed-tools: Read, Glob, Grep, PowerShell
model: sonnet
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# Smoke Check

A change that fails smoke check is not done. This skill runs the automated gate, checks coverage of what changed, launches the game without blocking, and hands the owner a short list to try. It never fixes failures and never claims anything feels right; feel is the owner's verdict.

`quick`: use `-Fast` (skips the boot stage) and skip the coverage scan.

## 1. Automated gate

Run, from the repo root:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools/check.ps1
```

(add `-Fast` for `quick`). It runs every stage and reports each: `godot` (4.7.x), `compile` (import + `tools/compile_all.gd`), `lint` (`gdformat --check`, `gdlint` on `scripts/` and `tests/`), `magic-numbers` (`scripts/sim/`), `determinism` (`scripts/sim/`: no float, `Vector2`, float math, `Time`, `OS`, `Engine`, `Input`, `Node`, unseeded rand; opt-out `# det-ok: <reason>`), `tests` (GUT), `boot` (skipped by `-Fast`). Use a timeout; a timeout is a FAIL, not a pass.

Read the output stage by stage:

| Result | Verdict for that stage |
|---|---|
| Stage passes | PASS |
| Stage fails | FAIL: list the failing test, lint or determinism rows (up to 10) with the line |
| GUT ran zero tests | NOT ASSESSED - no tests found. Exit 0 over zero tests is not a pass |
| Godot not found, gdtoolkit missing, script could not run | NOT ASSESSED, with the fix: set `$env:GODOT` or install Godot 4.7.2 to `%USERPROFILE%\tools\godot-4.7.2\`; `py -3.13 -m pip install --user gdtoolkit==4.5.0` |

If gdtoolkit cannot parse a file Godot accepts, the answer is `tools/gdtoolkit_exclude.txt` with a reason, never rewriting valid code. A `# det-ok:` or `# not-tuning:` added only to silence the check, without a real reason, is a FAIL.

## 2. Coverage of the change (skip on `quick`)

For files changed (`git diff --stat HEAD`, or the staged diff):

- Each changed file in `scripts/sim/` has a matching `tests/unit/test_*.gd` that exercises the change with exact integers: COVERED, or MISSING (advisory warning). A new sim state field without a save/load/checksum test is MISSING too.
- Changes in `scripts/net/`: COVERED by a local rollback test with simulated latency, or MISSING.
- View, scene and data changes (`scenes/`, view scripts, `scripts/ui/`, `data/`): MANUAL, covered by Section 3.
- Tooling and docs: EXPECTED.
- A changed file you cannot read: UNKNOWN, which makes the verdict NOT ASSESSED.

## 3. Launch and manual checks

Launch without blocking (a blocking launch hangs the session):

```powershell
. tools/godot_path.ps1
Start-Process (Get-GodotExe) -ArgumentList '--path','.'
```

Then give the owner a short checklist tailored to the change. Always include core stability (Batch 1), limited to what exists at the current step:

- The game launches without a crash and Practice vs the bot starts.
- Each action responds with its tell: WASD moves relative to the screen and C creeps; aim follows the ground under the cursor; Strike (left mouse or F) swings; holding Strike charges a Heavy Stroke with its faint lane; Needle (right mouse, E or G) casts; holding Space raises the Barrier; Shift dashes. Esc pauses.
- Ink drains on Needle, Dash and Barrier hold, and refills at +1 every 2.5 s up to 3.
- Acting reveals: an action from a blind spot shows the actor for 0.6 s; a Needle leaves a trail to its thrower.
- A Dash leaves a decoy that runs on for 0.8 s; striking it reveals the attacker.
- The burning scroll starts at 20 s and closes in.
- Round and match flow: a hit ends the round, the next round starts, the match ends at 5 wins.

Add items for what changed, for example:

- Timing: Reflect only within 6f of a Needle impact; Heavy Stroke breaks a Barrier; Dash is invulnerable for its first 8f. Report what the owner saw, never whether it feels right.
- Trade: a same-frame double hit gives no point and replays the round.
- Line of sight: fog hides the opponent behind bamboo and rock; running unseen leaves footprints, creeping leaves none.
- Rollback (net steps): run with simulated latency; report rollback counts, desyncs and latency from the debug readout, not impressions.
- Regression: one neighboring feature from an earlier step still works.
- Performance: only if drawing, fog or per-frame code changed; hitches the owner notices are reported, not measured by feel.

Ask the owner what failed. Not launched or not answered: the manual rows are NOT RUN, and the verdict cannot be PASS.

## 4. Verdict (first match wins)

- **FAIL**: any automated stage failed or timed out, a Batch 1 stability item failed, or the changed feature's manual check failed.
- **NOT ASSESSED**: gate could not run, ran zero tests, a coverage row is UNKNOWN, or the owner has not yet launched and answered. It ranks above PASS and below FAIL.
- **PASS WITH WARNINGS**: automated stages pass and manual checks pass, but a sim or net file has MISSING test coverage.
- **PASS**: all stages pass, no MISSING coverage, manual checks passed. A `quick` run reads `PASS (quick - coverage and boot not checked)`.

## 5. Report

```
## Smoke Check - <date>
Gate: godot <P/F> | compile | lint | magic-numbers | determinism | tests <N passing> | boot
Coverage: <table or "not checked (quick)">
Manual (owner): <items and answers, or NOT RUN>
Verdict: <verdict>   Next: <what must be fixed>
```

Write a report file only if asked: `docs/reports/smoke-check-YYYY-MM-DD.md`. The pre-commit hook re-runs `check.ps1 -Fast`; never `git commit --no-verify`.
