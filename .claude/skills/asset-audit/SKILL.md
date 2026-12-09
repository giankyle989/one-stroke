---
name: asset-audit
description: Read-only audit of art/ and audio/ assets for naming, format, size, import settings, licensing, orphans and missing references in the One Stroke Godot project.
argument-hint: "[art|audio|data|all]"
user-invocable: true
allowed-tools: Read, Glob, Grep, Bash(stat *), Bash(file *), Bash(od *), Bash(wc *), Bash(du *)
model: sonnet
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# Asset Audit

Read-only: produces a report in conversation, changes nothing. Write a file only if asked, to `docs/reports/asset-audit-YYYY-MM-DD.md`. Never run anything but the read-only measuring commands above.

## Rule zero: no invented numbers

File sizes, PNG dimensions, sample rates and modified times need `stat`, `file`, `od` or `wc`. If you cannot measure it, the cell is `NOT ASSESSED`, never an estimate. Audio duration is not measurable with these tools: `NOT ASSESSED - duration not measurable here`.

Before reporting, list each input as FOUND or ABSENT: the standards source, the asset folders, the code that references assets. A section whose input is ABSENT is `NOT ASSESSED - NO DATA`. If everything is absent, the whole verdict is `NOT ASSESSED - NO DATA`, naming what is missing. A scan of zero files verified nothing; say which case happened. `NOT ASSESSED` is a valid, successful answer. In Phase 1 the view uses placeholder ink shapes, so empty asset folders are expected.

## 1. Standards

Read the asset standards: the art bible (a `docs/reports/art-bible-*.md`, or PROJECT_CONTEXT's Art row and GDD section 6) and any `asset-spec` reports. Size budgets, formats and naming come from there. With no stated size budget, Size is `NOT ASSESSED - no size budget set`; suggest `/art-bible`.

## 2. Scan

Glob `art/**/*`, `audio/**/*`, `data/**/*` (skip `*.import` sidecars when counting assets, but read them for import settings; skip `.uid` files). Count is `Total assets scanned`. With zero assets, the file checks are `NOT ASSESSED - no assets`; the missing-asset search still runs.

## 3. Checks

- **Naming**: art `<category>_<name>_<variant>_<nn>.<ext>`, audio `<category>_<context>_<name>_<variant>.<ext>`, all lowercase with underscores, unless the standards say otherwise.
- **Format**: textures PNG (lossless) or WebP lossless; no JPG for brush-stroke art with alpha. Audio WAV or OGG for SFX, OGG for music and ambience. Data: arena `.tres` files load, valid headers, sizes and positions in integer units (no floats in arena data the simulation reads).
- **Import** (read the `.import` sidecar or `project.godot`): texture filter linear (painted art, not pixel art), mipmaps only for textures drawn scaled down, no lossy compression that bands paper-white gradients or ink washes. Dimensions suit the 1280x720 viewport and the spec'd sizes; PNG dimensions come from the header via `od -An -tu1 -j16 -N8`. Do not demand power-of-two unless an atlas standard says so.
- **Reserved colours**: flag any arena or cosmetic texture that bakes in a player accent (vermilion, indigo) or the white timing flash instead of taking it from a tint or shader parameter; accents must stay swappable for colour-blind players and never sold (GDD 6.5, 7.3). Flag as a finding to check, not proof.
- **Size**: against the stated budget only.
- **Licensing**: flag any third-party asset (audio, fonts, brushes, shaders) with no `THIRD_PARTY_NOTICES.md` entry, and any asset whose source is unstated.
- **Orphaned**: Grep `scenes/`, `scripts/`, `data/` for each asset path (`res://art/...`). No reference found is a candidate, not proof: assets can be loaded from a built path string or only by an animation resource, so say "no reference found". If there is no code yet, Orphaned and Missing are `NOT ASSESSED - no code to search`.
- **Missing**: every `res://art/...` or `res://audio/...` path found in `.tscn`, `.tres` and `.gd` must exist.
- **Layer and timing hygiene**: no asset is referenced from `scripts/sim/` (the simulation never loads art or audio); flag any asset spec or data that ties gameplay timing to an animation length or audio length (CLAUDE.md trap); timing comes from the simulation frame counter and `Tuning`.

## 4. Report

```
# Asset Audit - <category> - <date>
Summary: scanned N; naming N; size N; format N; import N; reserved colours N; licensing N; orphaned N; missing N; not assessed: <sections and why>
Per check: table of file, expected, actual/issue
Recommendations: one fix per violation, naming the change
Verdict: NOT ASSESSED / COMPLIANT / WARNINGS / NON-COMPLIANT
```

First match wins: NON-COMPLIANT (any size violation, a referenced asset that does not exist, or an asset referenced from `scripts/sim/`); WARNINGS (only naming, format, import, reserved-colour, licensing or orphan findings); NOT ASSESSED (scope not covered: no data, zero assets, or any section not assessed, naming which); COMPLIANT (at least one asset scanned, every section assessed, no findings).

Next: fix names, set import options in the editor (do not hand-edit `.tres`/`.import` beyond trivial changes), delete confirmed orphans only after the owner reviews them.
