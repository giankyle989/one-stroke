# 0003 GUT as the test framework

Status: Accepted, 2026-12-09

## Context

The simulation needs headless unit and determinism tests. Candidates were GUT and gdUnit4. Both
run headless.

## Decision

Use GUT 9.7.1 (supports Godot 4.7), vendored in `addons/gut/` so the project works offline.
Tests live in `tests/unit/test_*.gd` with shared helpers in `tests/helpers/`; config in
`.gutconfig.json`. GUT is plain GDScript and widely documented.

## Consequences

- `tools/check.ps1` runs GUT headless as a stage and fails on any test failure or on zero tests.
- `addons/` is excluded from lint, format and compile checks.
- Upgrading GUT is a deliberate change (pinned version); switching frameworks needs a new ADR.
