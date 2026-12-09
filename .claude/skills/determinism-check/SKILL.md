---
name: determinism-check
description: Verify the One Stroke simulation is rollback-safe - determinism and magic-number stages, every state field in save_state/load_state/checksum, twin-run and save/load/re-tick tests - and guide bisecting a reported desync by per-frame checksum logs. Verdict PASS, FAIL or NOT ASSESSED.
argument-hint: "[full | quick | desync <log or seed>]"
user-invocable: true
allowed-tools: Read, Glob, Grep, PowerShell
model: sonnet
---

# Determinism Check

Rollback only works if both peers compute bit-identical state from the same inputs, and if a saved state restores exactly. This skill checks that the simulation in `scripts/sim/` meets ADR 0002 and `docs/ARCHITECTURE.md`. It reports; it never fixes. Fixes follow `CLAUDE.md`: failing test first, then code, then `tools/check.ps1` green.

Modes: `full` (default, sections 1-4), `quick` (section 1 only), `desync <log or seed>` (section 5, after a reported mismatch).

If `scripts/sim/` holds no simulation classes yet, stop: `NOT ASSESSED - no simulation code` (zero findings over zero files says nothing).

## 1. Static stages

Run the two static checks on `scripts/sim/`, each with its fixture self-test:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools/check_determinism.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File tools/check_magic_numbers.ps1
```

If a script is missing, run `tools/check.ps1 -Fast` and read its `determinism` and `magic-numbers` stages; if neither exists, that stage is NOT ASSESSED. Report each violation with file:line. Then review every `# det-ok:` and `# not-tuning:` opt-out in `scripts/sim/`: a reason that does not explain why the line is deterministic (or not tuning) is a FAIL row, not an exemption. Also grep `scripts/sim/` for what the static check may miss:

- Iteration over `Dictionary` keys or `Array` order that depends on insertion from non-deterministic sources; any `hash()` or `get_instance_id()` used in logic.
- Integer division and modulo on negative values (`-7 / 2`, `-7 % 2`) where the rule assumes floor: GDScript truncates toward zero.
- Overflow: products of sub-pixel units that could exceed 64-bit; squared distances are the usual suspect.
- Trig or square roots not from the integer tables; `Vector2i` methods that return float (`length()`, `angle()`).
- Reads of `Tuning` values that are not `const` (anything a view or setting could change at runtime).

## 2. State coverage

List every member variable of every class in `scripts/sim/` (including nested entities: players, Needles, decoys, footprints, burn zone, round and match state, the seeded RNG state, the frame counter, event queues that affect later ticks). For each, check three places:

| Field | In save_state | In load_state | In checksum | Verdict |

A field missing from any column is a FAIL, unless it is provably derived (recomputed from saved fields at load) or pure configuration fixed at construction (seed, arena) and the reason is written beside it. Check also: `load_state` deep-copies arrays and dictionaries instead of sharing references with the saved snapshot; entity lists keep a stable order; the checksum hashes integers in a fixed order and does not hash `str()` of a Dictionary.

## 3. Required tests

Grep `tests/unit/` for both, and read them:

- **Twin run**: one recorded input sequence (both players, a few hundred frames, every action used at least once, including a trade and a round end) fed to two fresh simulations with the same seed and arena; checksums asserted equal every frame or at least every `Tuning.CHECKSUM_INTERVAL_FRAMES` and at the end.
- **Save / restore**: run to frame A, `save_state()`, tick N, record the checksum; `load_state()`, re-tick the same N inputs, assert the same checksum and the same state as a straight run of A + N. N covers at least `Tuning.MAX_ROLLBACK_FRAMES`, and the window includes a frame where something is spawned or freed (Needle, decoy, round reset).

Each test asserts exact checksums or state equality, not "not null". Missing or weaker than above: FAIL. Then run GUT (`. tools/godot_path.ps1; & (Get-GodotExe) --headless --path . -s addons/gut/gut_cmdln.gd -gconfig .gutconfig.json -gexit`); zero tests run is NOT ASSESSED.

## 4. Net boundary (if `scripts/net/` exists)

The driver feeds input frames only and never writes sim state except through `load_state`; it does not decide outcomes. Predicted inputs repeat the last confirmed input. View effects from unconfirmed frames are cancellable or deferred. Report anything else as a finding.

## 5. Desync bisection

Given a desync report (two peers' logs, or a seed and input log that reproduces it):

1. Confirm both peers ran the same build (version string, commit) and the same arena and seed. A mismatch here is the answer.
2. Replay the recorded inputs locally in two simulations. If they agree, the bug is in input exchange or prediction (wrong frame, dropped or reordered input), not the sim: compare the per-frame input logs first.
3. If they disagree, or to localize a two-PC mismatch, enable per-frame checksum logging (frame, checksum, inputs) on both sides and find the first frame where checksums differ. The checksum interval only bounds the search; the per-frame log pins it.
4. At that frame, log each sub-checksum (per player, per entity list, round state, RNG) to find the first diverging field, then the line that writes it. Check section 1's list (float leak, iteration order, truncating division, overflow) and section 2 (a field missing from save/load, so a rollback restored stale data).
5. Write the regression test first: the recorded inputs, asserting the checksum at the diverging frame. Hand off the fix per `CLAUDE.md`, and register the test with `regression-suite`.

Never paper over a desync by resyncing state from the peer.

## 6. Verdict (first match wins)

- **FAIL**: any static violation or weak opt-out, a state field missing from save, load or checksum without a written reason, a required test missing or failing, or a net-boundary breach.
- **NOT ASSESSED**: no sim code, a stage or GUT could not run, zero tests ran, or a file could not be read. Name which. Ranks above PASS and below FAIL.
- **PASS**: all checks above pass. A `quick` run reads `PASS (quick - state coverage and tests not checked)`.

```
## Determinism Check - <date> - <mode>
Static: determinism <P/F/NA> | magic-numbers <P/F/NA> | opt-outs reviewed N (weak N)
State coverage: N fields, N complete, N missing (table)
Tests: twin run <found/missing/failing> | save-restore <found/missing/failing>
Net boundary: <ok | findings | n/a>
Verdict: <verdict>   Next: <what must be fixed>
```

Write a report file only if asked: `docs/reports/determinism-check-YYYY-MM-DD.md`. Never claim the netcode "feels" fine; report desyncs, rollback counts and latency as numbers.
