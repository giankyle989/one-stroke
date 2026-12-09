---
name: test-helpers
description: "Create GUT 9.7.1 test helpers (a sim test case: build a sim from a seed and arena, feed input frames, tick N, assert exact integers; input-frame and event builders) under tests/helpers/ for the deterministic simulation."
argument-hint: "[system-name | all | scaffold]"
user-invocable: true
allowed-tools: Read, Glob, Grep, Write
model: sonnet
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# Test Helpers

Reduce boilerplate for tests of `scripts/sim/` (RefCounted, integers only, one `tick(inputs)` per frame, `save_state()` / `load_state()` / `checksum()`). Modes: `scaffold` (base helpers only; default when none exist), `<system>` (for example `strike`, `barrier`, `dash`, `ink`, `sight`, `burn`, `round`), `all`.

## Ground rules

- Helpers live in `tests/helpers/` and are plain `RefCounted` classes with `class_name`. They must not extend `GutTest`. `.gutconfig.json` scans `res://tests/unit/` for `test_*.gd` only, so helpers are never run as suites; do not name a helper `test_*`.
- Never overwrite an existing file; report "Skipping <path> - already exists".
- Helpers must pass `tools/check.ps1` (gdformat, gdlint, static typing: no untyped `var`, tabs). The magic-number and determinism checks apply to `scripts/sim/` only, but keep helpers integer-only and build values from `Tuning` so a retune does not silently break tests.
- Helpers that assert take the running test as a parameter and call GUT's assertion on it (`t.assert_eq(...)`), because a static helper has no assertions of its own and a bare `assert()` aborts instead of failing and is stripped from release builds. Check the GUT 9.7.1 API in `addons/gut/` before using any method; if you cannot confirm it, write the helper without it.
- Time is the frame counter only: advance by ticking, never with real time, `await get_tree().create_timer`, or `_process`.

## 1. Read first

- `CLAUDE.md`, `docs/ARCHITECTURE.md` (inputs, events), `scripts/tuning.gd`.
- Existing `tests/unit/test_*.gd` for style (tabs, `extends GutTest`, `before_each`).
- `scripts/sim/*.gd` for the real class names, the input-frame type, the event shape and the constructor. If the sim core does not exist yet (Phase 1 task 2), the result is `NOT ASSESSED`: say the API is not there to build helpers against, and offer only an outline. The names below are placeholders; rename to the real API.

## 2. Scaffold set

`tests/helpers/sim_case.gd`: one duel under test.
```gdscript
class_name SimCase
extends RefCounted
## Builds a simulation from a seed and arena, feeds input frames, ticks, asserts exact integers.

var sim: DuelSim
var events: Array = []


static func make(sim_seed: int, arena_path: String) -> SimCase:
	var c := SimCase.new()
	c.sim = DuelSim.new(sim_seed, load(arena_path))
	return c


## Tick `n` frames; `script_a` and `script_b` map frame offset -> InputFrame (missing = idle).
func tick_n(n: int, script_a: Dictionary = {}, script_b: Dictionary = {}) -> void:
	for i: int in n:
		var a: InputFrame = script_a.get(i, InputFrame.idle())
		var b: InputFrame = script_b.get(i, InputFrame.idle())
		events.append_array(sim.tick([a, b]))


func assert_int(t: GutTest, actual: int, expected: int, what: String) -> void:
	t.assert_eq(actual, expected, "%s at frame %d" % [what, sim.frame])
```

`tests/helpers/input_script.gd`: builders that return the frame-offset dictionary: `press(action, at)`, `hold(action, from, frames)`, `move(dir, from, frames)`, `aim(dir, at)`, `creep(...)`, `merge(a, b)`. Actions map to the input-frame bits (strike held, needle, barrier held, dash); aim is one of `Tuning.AIM_DIRECTIONS`.

`tests/helpers/event_assert.gd`: find events by type, count them, assert their frame and player, assert order, assert none. Fail messages name the type, the frame and the count found.

## 3. System helpers

For a named system, read its `scripts/sim/` class and its PROJECT_CONTEXT row, then write `tests/helpers/<system>_factory.gd`: builders for a duel in a known state (players at chosen integer positions facing each other at a given distance, a given Ink, a Needle in flight that lands on a chosen frame, the round clock at a chosen frame), and constants derived from `Tuning`, for example `reflect_last_frame()` returning `Tuning.REFLECT_WINDOW_FRAMES`. Typical scenarios (all exact integers): Strike connects on its startup frame and not one earlier; Strike blocked by a Barrier raised 2f before; Heavy Stroke released at 29f vs 30f; Heavy Stroke breaks Barrier; Reflect on the last and first-outside frame with the Ink refund; Dash hit on frame 8 vs 9 and cancelled from frame 3; Ink at the cap and regen after 150f; same-frame double hit is a trade; reveal and decoy lifetimes; burn edge position at 20 s and 40 s; round reset and match end at 5. Values trace to PROJECT_CONTEXT, never invented.

## 4. Output

List the files to create, create only new ones, then tell the owner: run `tools/check.ps1`, and use helpers via their `class_name` in `tests/unit/test_*.gd`. Generated code is a starting point; adapt to the real class shapes once they exist. For rollback-safety tests (twin runs, save/tick/load/re-tick), see `determinism-check`.
