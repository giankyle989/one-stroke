---
name: ux-review
description: Read-only validation of a One Stroke UX spec, HUD design or pattern list for completeness, accessibility, data ownership, rollback safety and PROJECT_CONTEXT alignment, ending in a verdict.
argument-hint: "[file path | all | hud | patterns]"
user-invocable: true
allowed-tools: Read, Glob, Grep
model: sonnet
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# UX Review

Read-only: reports findings, never edits. Run after `/ux-design` and before `ui-programmer` implements. The verdict is advisory; the owner decides whether to proceed. Whether it looks or feels right is not judged here.

## Verdicts

- **APPROVED**: complete, consistent, implementation-ready.
- **NOT ASSESSED**: a dimension had no criterion to check against, or the file could not be read; name each. Ranks above APPROVED and below the two revision verdicts. Only new inputs change it, so do not re-run on the same missing inputs.
- **NEEDS REVISION**: specific gaps; fix before handoff.
- **MAJOR REVISION NEEDED**: fundamental problems with scope, player need or completeness.

## Arguments and checklist choice

A path validates that file; `all` globs `docs/reports/ux-*` and gives a summary table (file, verdict, main issue) then detail; `hud` and `patterns` pick those specs; none: ask. Pick the checklist from the file's `Template` header line (UX Spec, HUD Design, Interaction Pattern Library); with none, classify by name (hud, patterns, else UX spec) and say which you assumed.

## Context to load

`docs/PROJECT_CONTEXT.md` (actions, pillars, fixed decisions, out of scope, phases), `docs/GAME_DESIGN_DOCUMENT.md` sections 6 and 7, `docs/ARCHITECTURE.md`, the accessibility requirements report and tier if one exists, the pattern list if one exists. Supported inputs: keyboard and mouse, controllers, Windows first. The input list comes from PROJECT_CONTEXT and `project.godot`, not the spec header.

## Checklist A: UX spec

Completeness (all present): header with status, author, platform target; Purpose and Player Need; Player Context; Navigation Position; Entry and Exit; Layout (zones, component inventory); States (default, empty, error, loading/searching); Interaction Map covering every input method; Data Requirements; Events Fired; Transitions; Input Method Completeness; Accessibility; Localization; Acceptance Criteria (5+).

Quality:
- Purpose is written from the player's perspective; arrival context is specific.
- Error and empty states documented, including the online ones that apply (Steam not running, no lobbies in region, connection lost, opponent reconnecting with the 10 s window, desync, version mismatch); timers and auto-dismiss have durations.
- Keyboard-only and controller paths specified; focus order defined; nothing needs mouse precision on a controller.
- No data element lists "UI" as owner; update trigger and null handling given.
- Accessibility: tier matched; no colour-only information; contrast and minimum text size at 1280x720; reduced motion/flash for anything pulsing, without hiding a tell.
- PROJECT_CONTEXT alignment: no UI element implies gameplay not in the document; nothing on the "Out of scope" list (Ranked, Pairs, loot boxes, paid advantages, cosmetics store in Phase 1); gameplay values point to `Tuning`; no timing derived from animations.
- Layering and rollback: no step makes a view own gameplay rules or measure timing; effects from unconfirmed frames are cancellable or wait; online pause does not stop the simulation.
- Monetization: no cosmetic hides or alters a tell; accent colours and the white timing flash are not offered for sale.
- Pattern consistency: new patterns flagged; none re-specified.
- Localization: character limits, 40% expansion flags.
- Acceptance criteria testable by someone who has not read the design docs; none requires another document.

## Checklist B: HUD

Philosophy defined; information architecture covers every item the duel shows (own Ink and regen, score to 5, round clock and burn, Heavy Stroke charge, own reveal state, connection and rollback indicator online); layout zones; every element specified (zone, trigger, data source, priority); states cover round intro, stalking, revealed, charging, burn active, kill sequence, trade, round and match end, opponent reconnecting, Practice paused; hierarchy tiers; visual budget; platform adaptation (KBM and controller glyphs); tuning knobs; 5+ criteria.
Quality: nothing covers the players, the Heavy Stroke lane or Needle paths without a hide rule; every tell (Strike, Heavy Stroke, Needle, Barrier, Reflect, Dash, decoy, reveal) has a non-colour cue and an audio cue; notifications have queue/priority rules and say which wait for frame confirmation; reduced flash/shake options never remove a tell; budget respected; every information item in PROJECT_CONTEXT is in the HUD or explicitly Hidden/On Demand.

## Checklist C: patterns

Catalog current; standard controls present (button, toggle, slider, list, modal, dialog, tooltip, progress bar, tab bar, scroll) plus game-specific ones in use (lobby list, invite toast, countdown); each pattern has when/when-not, states, accessibility; animation and sound standards; consistent Back/Esc behavior.

## Output

```
## UX Review: <doc>
Date, document path, checklist used (and why if assumed), platform target, accessibility tier
Completeness: X/Y sections; missing items
Quality issues: N, each [BLOCKING/ADVISORY]: what, where (section), fix
PROJECT_CONTEXT alignment: ALIGNED / GAPS (list)
Accessibility: COMPLIANT / GAPS / NON-COMPLIANT / NOT ASSESSED
Pattern library: CONSISTENT / INCONSISTENCIES / N/A / NOT ASSESSED
Verdict: <one of four>; blocking N, advisory N, dimensions not assessed N (name each and what would make it checkable)
```

Rules for the dimensions:
- With no committed accessibility tier, Accessibility is `NOT ASSESSED - no committed tier`, never COMPLIANT. A tier stated in the spec header is carried forward as an assumption and labeled so. Recommend `/ux-design accessibility`.
- Pattern Library is N/A for a HUD review. For a UX spec with no pattern list: N/A when the project has no pattern list at all yet and the spec does not claim to use one; otherwise NOT ASSESSED.

## After the verdict

APPROVED: hand to `ui-programmer`. NOT ASSESSED: name the missing input per dimension and offer to help produce it. NEEDS REVISION: offer to draft the missing sections, but do not auto-fix. MAJOR: return to `/ux-design` with the specific sections. Never block the owner from proceeding; a NEEDS REVISION spec taken forward carries the documented risk.
