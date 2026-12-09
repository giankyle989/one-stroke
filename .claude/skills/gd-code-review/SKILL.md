---
name: gd-code-review
description: Review GDScript files or the current diff against CLAUDE.md, docs/ARCHITECTURE.md, ADRs, the determinism rules and the Godot traps, and return a findings list. Not the built-in /code-review.
argument-hint: "[file | directory | omit for the staged/working diff]"
allowed-tools: Read, Glob, Grep, Bash(git diff*), Bash(git log*), Bash(git status*)
model: sonnet
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# GDScript Code Review

Read-only. Output is a findings list; do not edit files. Layer and scope questions (current phase, out-of-scope list) belong to the `scope-reviewer` agent; this skill reviews code quality and rule compliance.

## 0. Inputs

No target files: use `git diff --cached`, else `git diff HEAD`. If there is nothing to review, report `NOT ASSESSED - nothing to review` and stop. Read every target file in full, plus `CLAUDE.md` and `docs/ARCHITECTURE.md`. Scan `docs/adr/` filenames and read the ADRs that touch the code under review (Decision and Consequences sections; ADR 0002 for anything in `scripts/sim/` or `scripts/net/`). An ADR you could not read is `NOT ASSESSED`, not compliant.

Engine and GodotSteam API claims: check the Godot 4.7 and GodotSteam docs; the model's knowledge may predate 4.7. Mark any version-specific API claim you could not verify as unverified.

## 1. Layer and determinism rules (BLOCKING when violated)

- `scripts/sim/`: `RefCounted` only. No `Node`, `Input`, `Time`, `OS`, `Engine`, `get_tree()`. Integers only: no `float`, decimal literals, `Vector2`/`Vector3` (use `Vector2i`), float math (`sin`, `sqrt`, `atan2`, `lerp`...); trig from integer tables. No `randf`/`randi`/`randomize`; any randomness is a seeded generator whose state is part of the game state. One `tick(inputs)` per frame. A justified exception ends the line with `# det-ok: <reason>`; check the reason is real.
- Save/load/checksum coverage: every new or changed field of sim state is written by `save_state()`, restored by `load_state()` and folded into `checksum()`, with a test that saves, ticks, loads, re-ticks and compares. A missing field is a rollback bug and a desync waiting to happen.
- Order: no iteration over a Dictionary or Array whose order can differ between peers or after a load; both players resolve symmetrically on the same frame (trades).
- Magic numbers in the sim: only `0`, `1`, `-1`. Any other literal goes in `scripts/tuning.gd` or the line ends with `# not-tuning: <reason>`.
- `scripts/net/`: may use Nodes and GodotSteam, feeds input frames to the sim, never decides gameplay outcomes or writes sim state other than through `load_state()`.
- Views (`scenes/`, `scripts/*.gd`, `scripts/ui/`): read input into an input frame, draw sim state, play effects from sim events. No gameplay rules, no hit or Reflect judging, no timing measurement. Layout and drawing numbers may live here.
- Autoloads are only `Tuning` (constants only). A new one needs an ADR.

## 2. Godot traps (BLOCKING)

- Godot physics for gameplay: `CharacterBody2D`, `Area2D`, `RayCast2D`, `move_and_slide`, physics queries. Collision and line of sight live in the sim.
- Gameplay timing derived from `_process` deltas, frame rate, `AnimationPlayer` lengths or animation signals. Timing is the sim frame counter only.
- A view effect for a frame that can still roll back made permanent (sound, kill sequence, round score) instead of waiting for confirmation or being cancellable.
- Hitstop, freeze frames or pausing the sim for an effect.
- Hard-coded cross-scene paths (`get_node("../../X")`, `get_parent().get_parent()`). Use `@export` node references or `%UniqueName`.
- Calling up the tree. Call down, signal up.
- Untyped `var x = ...` (the engine rejects it). Untyped parameters and returns.
- Godot 3 syntax: `yield`, string-based `connect`, `onready` without `@`.
- Hand-edited `.tscn` / `.tres` beyond trivial changes.

## 3. Correctness and robustness

- Fixed-point: overflow of products in sub-pixel units, integer division rounding direction (consistent toward zero or floor), negative modulo.
- Window edges: Reflect 6f, Dash invulnerable 0-7 and cancellable from frame 3, Barrier active 2f after input, Heavy charge 30f; off-by-one against the `Tuning` value.
- Empty and edge states: 0 Ink, Barrier held as Ink runs out, Strike during a Heavy charge, decoy struck on the frame it dissolves, both players hit on the same frame, round end while a Needle is in flight, burn reaching a player mid-dash.
- Net: late, duplicate or out-of-order input packets; prediction mismatch beyond `MAX_ROLLBACK_FRAMES`; checksum compared on the same frame on both peers; disconnect handling.
- Lifetime: freed nodes checked with `is_instance_valid`; signals connected once, disconnected when the listener goes first; nothing fires after `queue_free()`.
- Hot paths: no allocation, `get_node()`, `$Path` or `instantiate()` inside per-frame code, and none in `tick()` (it runs up to 9 times a frame during rollback); cache in `_ready` or `@onready`.
- Methods that are long or deeply nested, or classes with more than one reason to change: note, do not nitpick.

Verify each finding before reporting: quote the code and, for a claimed bug, the input that triggers it. Enumerate inputs before calling a guarded pattern a defect. An unverifiable claim is reported as `UNVERIFIED` or dropped.

## 4. Testability (sim only)

- Are the seams a test needs public (`tick(inputs)`, input frames, events, `save_state()`/`load_state()`/`checksum()`)?
- Does each rule have a path a unit test can reach without a scene tree, with exact numbers?
- Is there a determinism test (same inputs twice give the same checksums; save/load mid-run then re-sim gives the same checksums)?
- Is a hard-coded value blocking a test? Per `CLAUDE.md`, sim changes get a failing test first; flag sim code with no test in `tests/unit/`.

## 5. Output

```
## GDScript Review: <target>
Verdict: APPROVED | APPROVED WITH SUGGESTIONS | CHANGES REQUIRED | NOT ASSESSED
Required changes
1. file:line - rule - quoted code - why
Suggestions
Not assessed: <ADR unread, API unverified, ...>
Positive notes: <one or two lines>
```

First match wins: any Required change gives CHANGES REQUIRED; else a skipped check gives NOT ASSESSED; else suggestions give APPROVED WITH SUGGESTIONS; else APPROVED. Never judge how the game feels; that is the owner's verdict. If a violation contradicts an existing ADR, fix the code or revise the ADR; if no ADR covers the pattern, suggest the `architecture-decision` skill. Run `tools/check.ps1` for the mechanical checks (format, lint, magic numbers, determinism) rather than redoing them by eye.
