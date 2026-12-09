---
name: build-loop
description: Work through docs/ROADMAP.md steps back to back - for each step analyze the requirements, get a design review, write failing tests, build, verify with tools/check.ps1, review in parallel, fix, commit - until a stop condition (an owner step, an open decision, a red gate, or the step limit).
argument-hint: "[N | until P1.x | only P1.x] [--push]"
---

# Build Loop

Runs the `CLAUDE.md` workflow on one roadmap step after another, without waiting between steps,
and stops the moment the next move belongs to the owner. One step = one commit, so the loop can
stop anywhere and resume cleanly. `CLAUDE.md`, PROJECT_CONTEXT, ARCHITECTURE and the ADRs win over
anything here.

## Arguments

- none: run until a stop condition.
- `N`: at most N steps. `until P1.x`: stop after that step. `only P1.x`: just that step.
- `--push`: push `develop` after each commit. Without it, commits stay local and the final report
  asks the owner whether to push.

## 0. Start

1. `git status --porcelain` must be clean. If not, stop: list the files and ask the owner what to
   do with them. Never stash, discard or commit work you did not make in this loop.
2. Run `tools/check.ps1 -Fast`. A red gate before any change is a stop: report it.
3. Open (or create) today's log `docs/reports/build-loop-YYYY-MM-DD.md`; every step appends to it.

## The cycle (per step)

### 1. Pick

The first unticked `- [ ]` step of the current phase in `docs/ROADMAP.md`. Stop instead of
starting it if it is tagged `[owner]`, or if it is a `[design]` step whose spec or blockout the owner
has not approved (draft the spec with the specialist, then stop for approval).

### 2. Analyze

Read the step, the PROJECT_CONTEXT sections and ADRs it touches, and the code it builds on.
Write a short plan in the log:
- **Goal** in one sentence, and the **acceptance criteria** as a list of exact, testable
  statements (numbers from `Tuning` or the design docs, never invented).
- **Files** to add or change, and the layer of each (sim, net, view, data).
- **Open questions.** If a criterion depends on a design decision the docs do not settle (for
  example which side of the impact the Reflect window covers), stop and ask the owner. Do not pick.
- **ADR needed?** Yes if a future session might reverse a decision made here.

### 3. Design review (before code)

Brief the specialist `CLAUDE.md` routes the step to, with the plan, and tell it not to edit files:
`network-programmer` for sim, rollback and transport; `game-designer`/`systems-designer` for rules
and numbers; `level-designer` for arenas; `godot-specialist`/`lead-programmer` for scenes and
autoloads; art and audio specialists for `[art]`/`[audio]`. Skip for small mechanical steps and say
so in the log. Fold real findings into the plan; a finding that changes design intent is a stop.

### 4. Test first

`[sim]` and `[net]` steps: write the GUT tests for every acceptance criterion with exact integers
(see the `test-helpers` skill), run them, and confirm they fail for the right reason (missing
behaviour, not a typo). New sim state needs a determinism test: save, tick, load, re-tick equals a
straight run, and `checksum()` covers the field. `[view]`/`[art]`/`[audio]` steps: write the manual
check list instead.

### 5. Build

Smallest change that makes the tests pass, inside the step's layer rules. No work from later
steps, even if it is "right there".

### 6. Verify

Run `tools/check.ps1` (full, with boot). Fix and re-run until green. After 3 failed attempts on the
same problem, stop and report the failure output. Never weaken a test, a lint rule or a check stage
to get green; never add a `# not-tuning`/`# det-ok` opt-out without a reason that would convince the
owner.

### 7. Review (in parallel, one message)

Stage the change (`git add` only this step's files), then run together:
- `scope-reviewer` on the staged diff.
- A coverage reviewer: `qa-tester` for sim/net (asks for concrete missing assertions with expected
  values), or `ux-review`/`accessibility-specialist` for UI and tells.
- For `scripts/sim/` or `scripts/net/` changes: `network-programmer` for determinism and rollback
  safety (or the `determinism-check` skill).

Verify each finding before acting (reproduce it or reason it through); fix the real ones, note the
rejected ones with the reason. Any fix goes back through step 6, then re-run `scope-reviewer` on the
final staged diff. Unresolved `VIOLATIONS` is a stop.

### 8. Try it

Launch the game without blocking (`tools/godot_path.ps1`, then
`Start-Process (Get-GodotExe) -ArgumentList '--path','.'`) when the step changes anything visible or
audible, and log what the owner should try. Feel is the owner's verdict: a step whose acceptance
depends on feel is committed, then the loop stops for the owner to play it.

### 9. Commit

Tick the step in `docs/ROADMAP.md`, add the ADR if one is needed, stage, and commit with a clear
message naming the step (`... (P1.x)`). No `Co-Authored-By` or any AI attribution. The pre-commit
hook re-runs the check; never `--no-verify`. `--push`: `git push origin develop`.

### 10. Log and continue

Append to the log: step, commit hash, tests added, findings fixed or rejected, what the owner
should try, open questions. Then go to step 1 for the next step, unless a stop condition holds.

## Stop conditions (stop, report, do not start the next step)

- The next step is `[owner]`, an unapproved `[design]`, or the phase gate.
- An open design question, or a reviewer finding that changes design intent or scope.
- The gate stays red after 3 attempts, or unresolved scope `VIOLATIONS`.
- A step needs a feel verdict, a second PC, an account, a purchase or a licence decision.
- The step limit from the arguments is reached, or the owner interrupts.
- Context is getting long: finish the current step's commit first, then stop with a resume note
  (the next step id) so a fresh session can continue with `/build-loop`.

## Final report

```
## Build loop - <date>
Steps done: P1.x <hash> <one line>, ...
Stopped at: P1.y - <reason>
Owner to do: <decisions, things to try, approvals>
Pushed: yes | no (ask)
Log: docs/reports/build-loop-<date>.md
```
