# 0004 Compatibility renderer

Status: Accepted, 2026-12-09

## Context

One Stroke is 2D: ink-wash fog, paper and brush effects are canvas shaders and blending. It ships
on Windows first and later on Linux, Steam Deck and macOS, and a free-to-play duel should run on
low-end PCs.

## Decision

Use the Compatibility renderer (OpenGL 3.3 / WebGL 2 level) for desktop and mobile settings.
Shaders are written as `canvas_item` shaders that the Compatibility renderer supports.

## Consequences

- Widest hardware reach and the simplest path to Steam Deck and macOS.
- Effects needing Forward+ or Mobile-only features (compute shaders, some post-processing) are
  unavailable; a switch needs a new ADR and a performance check on the lowest target hardware.
- Shaders are view-only and never feed gameplay (ADR 0001).
