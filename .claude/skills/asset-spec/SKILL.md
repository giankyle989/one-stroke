---
name: asset-spec
description: Produce per-asset visual specs (dimensions, naming, description, optional AI generation prompt) for a One Stroke character action set, VFX, arena prop, UI element or audio cue, anchored to PROJECT_CONTEXT, GDD section 6 and the art bible.
argument-hint: "[character | vfx:<name> | arena:<name> | ui:<name> | sfx:<name>]"
user-invocable: true
allowed-tools: Read, Glob, Grep, Write, Edit
model: sonnet
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# Asset Spec

Turns a need ("Heavy Stroke charge", "Barrier shatter", "Ink pips") into specs an artist (or Claude writing shaders and drawing code) can build without guessing. Follow `CLAUDE.md`; edit only files the task needs. Refuse specs for anything on PROJECT_CONTEXT's "Out of scope" list (gore, story content, hazards other than the Burning Scroll, a fifth action, team play) and say why.

## Inputs (read before asking anything)

- `docs/PROJECT_CONTEXT.md`: pillars, Art row in "Fixed decisions", the duel table, signature mechanics, arenas, the current phase. Spec only content in the current phase's scope; Moon Bridge, Paper House and cosmetics are later phases and noted as "later", not specced unless asked. Phase 1 uses placeholder ink shapes until the art steps; say so if the request is for final art.
- `docs/GAME_DESIGN_DOCUMENT.md` section 6 (poses per action, kill sequence, scarf, bamboo, audio, accessibility) and 7.3 (cosmetic rules).
- The art bible (a report under `docs/reports/art-bible-*.md`). If none states colours, shapes and asset standards, say so at the top: "no art bible; rules below are proposals, not constraints", and offer `/art-bible` once.
- Existing specs: Glob `docs/reports/asset-spec-*.md` and the asset folders under `art/`, `audio/` so you reuse shared assets instead of duplicating.

If no argument is given, list the entities PROJECT_CONTEXT implies for the current phase (character poses per action, decoy, VFX for each tell and the kill sequence, Bamboo Grove props, fog, Burning Scroll edge, HUD elements, sound cues) with a status of Needed or Specced, and ask which to spec next.

## Fixed constraints

1280x720 viewport, linear filtering, 3/4 view with the camera following the local player, Compatibility renderer. Both players share one silhouette; the accent colour (vermilion, indigo by default, swappable for colour blindness) comes from a tint or shader parameter, never baked in. The accents and the white timing flash are reserved. Animations follow the simulation: specs list poses, states and frame counts for art, never gameplay durations; the anticipation pose is cosmetic and the real timing comes from `Tuning` (for example 8f Strike startup, 30f Heavy charge). Every action needs its distinct anticipation and recovery pose (GDD 6.2) and a matching audio cue (GDD 6.5). Effects tied to a frame that may still roll back must be cancellable or wait for confirmation. No hitstop, no gore.

## Per-asset format

```
## ASSET-NNN - <name>
| Field | Value |
| Category | Character / VFX / Environment / UI / Audio |
| Dimensions | e.g. 256x256 per pose at gameplay framing; texture or shader |
| Format | PNG / WebP lossless, shader (.gdshader), WAV/OGG for audio |
| Naming | `<subject>_<action>_<phase>` (for example `player_heavy_anticipation`) |
| Source | Original / third-party (licence, THIRD_PARTY_NOTICES entry) |
Visual description: 2-3 sentences, specific enough that two artists agree.
Tell anchors: which action it tells, the silhouette rule, the backup audio cue, what must stay readable in fog and under cosmetics.
Art bible anchors: the shape, colour and reserved-colour rules applied (cite section).
Godot notes: linear filter, mipmaps or not, atlas or separate, shader cost on Compatibility; check the Godot 4.7 docs, the model's knowledge may predate 4.7.
Generation prompt (optional): style keywords (sumi-e, wet/dry brush, paper grain), composition, palette anchors, negative prompts (gore, colour outside the palette). Text only; never call an image API.
Status: Needed
```

Audio entries describe sonic character only (brush whip for a Strike, ink gathering for the Heavy charge, a thin hiss for a Needle, a bell-like ring for a Reflect, footsteps on paper, wind, the shakuhachi motif, the single drum of the Burning Scroll), mixed above the music because sound carries gameplay information. No prompts.

## Process

1. Confirm the asset list with the owner before speccing, unless the request named one asset.
2. Reuse: if an equivalent exists (ink splash, white flash), reference its ASSET-ID instead of duplicating.
3. Assign IDs sequentially project-wide: Grep `ASSET-` in `docs/reports/`, start at highest + 1 (else `ASSET-001`).
4. Flag any conflict between art wishes and readability or technical limits (a lush splash hiding a Strike arc, fog overdraw on Compatibility) with both positions; pillars 1 and 2 win, but do not silently resolve.
5. Output in conversation. Write a file only when asked, to `docs/reports/asset-spec-<target>-YYYY-MM-DD.md`; if a spec file for that target exists, update it in place and keep its IDs.

Next: `/asset-audit` to check delivered assets against the specs. Whether an asset looks right is the owner's verdict.
