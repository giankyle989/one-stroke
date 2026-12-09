# 0007 2D first; 3D only if view-only depth is not enough

Status: Accepted, 2026-12-09

## Context

The owner considered making One Stroke 3D. The browser prototype already proves the duel as a 2D
top-down game, and Phase 1 is built on that: integer 2D simulation (ADR 0002, 0005), canvas
shaders on the Compatibility renderer (ADR 0004), a 3/4 camera. Switching now would delay the
vertical slice before anyone has played the Godot version.

## Decision

1. Finish the Phase 1 slice in 2D as planned.
2. Play it. If it feels flat, try cheap view-only depth first: a tilted camera, parallax layers,
   lighting. These change only the view layer; the simulation stays 2D.
3. If that is still not enough, run a short 3D spike with `prototyper` to compare, and record the
   outcome in a new ADR that supersedes this one.

## Consequences

- No 3D work (3D nodes, meshes, Forward+ renderer) before step 3 is reached; scope reviews treat
  it as out of scope until then.
- Even a 3D view would keep the integer 2D simulation: gameplay stays on a plane, so ADR 0001,
  0002 and 0005 hold either way. A 3D view would revisit ADR 0004 (renderer) and the art pipeline.
- The check happens at roadmap step P1.45, after the two-PC match.
