# One Stroke - Roadmap

The phases, contents and gates come from `docs/PROJECT_CONTEXT.md`, which wins if the two ever
disagree. This file splits each phase into steps of about one commit each: one feature, the game
still runs, and `tools/check.ps1` is green. Work top to bottom. Tick a box in the same commit that
finishes the step.

- **Phase 1** is the binding plan. Its steps break down tasks 1-7 of "Current phase".
- **Phases 2-4 are drafts.** Each is reviewed and approved by the owner when the previous phase
  closes. A draft step is not permission to build early.
- **Tags:**
  - `[sim]`: test first, in `scripts/sim/`, integers only.
  - `[net]`: `scripts/net/`, tested with simulated latency where possible.
  - `[view]`: scenes, view scripts, `scripts/ui/`.
  - `[data]`: Resource scripts and `.tres` files.
  - `[design]`: a design spec or blockout from a specialist, approved before it is built.
  - `[art]` / `[audio]`: art, VFX, sound and music, made to the art bible and asset specs.
  - `[owner]`: needs the owner's hands, eyes or a second PC.

## Phase 1 - Vertical slice (current)

Gate: the owner signs off the Godot duel side by side with `docs/prototype/one-stroke-prototype.html`;
two PCs finish a first-to-5 match over Steam P2P (Spacewar, app 480) with no desync.

### Task 1 - Project setup and harness
- [x] P1.1 Godot 4.7 project, `CLAUDE.md`, check gate (compile, lint, magic numbers, determinism,
  GUT, boot), edit and pre-commit hooks, specialist agents and skills, ADRs 0001-0004.
- [x] P1.2 `Tuning` with the GDD's starting values in frames and integer units, with invariant tests.
- [ ] P1.3 [owner] Read through `CLAUDE.md`, PROJECT_CONTEXT and the ADRs; first commit on `develop`.

### Task 2 - Deterministic simulation core
- [x] P1.4 [sim] Fixed-point helpers: integer sin/cos table for `AIM_DIRECTIONS`, integer length and normalize, with exact tests.
- [x] P1.5 [sim] Input frame type, game state with `save_state`/`load_state`/`checksum`, `tick(inputs)`; determinism tests (same inputs twice; save/tick/load/re-tick).
- [x] P1.6 [design] Bamboo Grove map design (`level-designer`): top-down blockout of bamboo clumps and rocks, mirror line, hidden spawns about 6 s apart, sightline map showing about one third out of sight, low edges that Strikes cross, Burning Scroll shrink path. [owner] approves the blockout.
- [x] P1.7 [data] Arena Resource script and the Bamboo Grove `.tres` from the approved blockout.
- [x] P1.8 [sim] Movement: run and creep, arena bounds and obstacle collision from arena data.
- [x] P1.9 [sim] Ink pool: max, regen, costs.
- [x] P1.10 [sim] Strike: startup, arc hitbox, recovery; kill and same-frame trade.
- [x] P1.11 [sim] Heavy Stroke: charge, lane, slash hitbox, Barrier break, recovery.
- [ ] P1.12 [sim] Ink Needle: cast, projectile, obstacle blocking.
- [ ] P1.13 [sim] Barrier and Reflect: activation delay, Ink drain, 6f Reflect window and refund. Includes the Heavy Stroke breaking the Barrier (deferred from P1.11).
- [ ] P1.14 [sim] Dash: invulnerability, cancel window, decoy spawn.
- [ ] P1.15 [sim] Round and match flow: spawn, kill sequence, trade replay, first to 5.

### Task 3 - Stealth and pressure
- [ ] P1.16 [sim] Line of sight from obstacles (integer geometry), visibility per player.
- [ ] P1.17 [sim] Splash Reveal, Needle trail, footprints for unseen runners.
- [ ] P1.18 [sim] Brush Decoy behaviour and the reveal on striking it.
- [ ] P1.19 [sim] Burning Scroll: inward burn from 20 s to about 30% at 40 s; fire kills.

### Task 4 - View (placeholder shapes)
- [ ] P1.20 [view] Input map (keyboard and mouse; controller), input frames from the view.
- [ ] P1.21 [view] Bamboo Grove placeholder drawing, 3/4 camera following the local player.
- [ ] P1.22 [view] Placeholder fog for blind spots, footprints and reveal markers.
- [ ] P1.23 [view] Placeholder tells: one distinct shape per action state, readable without art.
- [ ] P1.24 [view] HUD (Ink pips, round score), round banners, kill-sequence timing, burn edge.

### Task 5 - Art and audio
- [ ] P1.25 [owner] Art bible (`art-bible` skill, `art-director`): sumi-e palette, brush language, reserved colours (player accents, white timing flash), silhouette rules, references. Owner approves.
- [ ] P1.26 [owner] Asset sourcing decision for art and audio (made in code and shaders, hand-painted, commissioned or licensed), recorded as an ADR with licences in `THIRD_PARTY_NOTICES.md`.
- [ ] P1.27 [art] Character design (`asset-spec` skill): one brush-stroke silhouette for both players, accent scarf, and a pose sheet per action: idle, creep, run, Strike, Heavy Stroke charge (ink whitening at full charge) and release, Needle, Barrier, Dash, death split (GDD 6.1-6.3).
- [ ] P1.28 [art] Character in engine: poses driven by simulation state (never by animation length), scarf secondary motion, accent tint and colour-blind accent swap.
- [ ] P1.29 [art] Bamboo Grove art: paper ground, bamboo and rocks matching the blockout, Heavy Stroke cutting bamboo into falling debris that still blocks sight and regrows next round.
- [ ] P1.30 [art] VFX (`technical-artist`, `godot-shader-specialist`): ink-wash fog, reveal splashes, fading footprints, Needle and its trail, Heavy Stroke lane and slash, Barrier dome and shatter, Reflect flash, Dash dry-brush smear and decoy dissolve, white kill flash, kill split and bleed, burning scroll edge. All rollback-safe.
- [ ] P1.31 [audio] SFX (`sound-designer`): a distinct cue for every tell (Strike, Heavy Stroke charge and release, Needle cast and flight, Barrier up, hold and break, Reflect, Dash), block, kill, footsteps on paper, wind, fire. Cues mixed above music; rollback-safe playback.
- [ ] P1.32 [audio] Music (`audio-director`): shakuhachi-style round-start motif, single drum when the scroll burns, near-silent bed; audio buses and mix.
- [ ] P1.33 [art] Readability and accessibility pass (`accessibility-specialist`, `ux-review` skill): every tell readable by silhouette alone and by sound alone; colour-blind accents; flash intensity option that keeps timing information.
- [ ] P1.34 [owner] Art and audio review, then the side-by-side check against the prototype.

### Task 6 - Practice
- [ ] P1.35 [sim] Bot that produces input frames from what it can see; seeded and deterministic.
- [ ] P1.36 [view] Practice menu: duel the bot.

### Task 7 - Rollback
- [ ] P1.37 [net] Rollback driver: input delay, prediction, state ring buffer, re-simulation.
- [ ] P1.38 [net] Local loopback transport with simulated latency, jitter and loss; rollback and desync tests.
- [ ] P1.39 [view] Confirmed-versus-predicted events: no permanent effect, sound or VFX from a rolled-back frame.
- [ ] P1.40 [net] Checksum exchange and desync handling; disconnect counts as a loss after 10 s.

### Task 8 - Steam P2P
- [ ] P1.41 [net] GodotSteam GDExtension for Godot 4.7 (ADR on version pinning), Spacewar app 480.
- [ ] P1.42 [net] Lobbies (region filter) and friend invites.
- [ ] P1.43 [net] Steam Networking Sockets over SDR as the rollback transport.
- [ ] P1.44 [owner] Two-PC first-to-5 match with no desync; latency and rollback figures recorded.
- [ ] P1.45 [owner] Play the slice for depth (ADR 0007): if it feels flat, try view-only depth (tilted camera, parallax, lighting); if still not enough, a short 3D spike with `prototyper` and a new ADR.
- [ ] P1.46 Write the Phase 2 steps for owner approval.

## Phase 2 - Steam Playtest (draft)

Store page, free Steam Playtest, Easy Anti-Cheat in P2P mode (GDD 10: EOSG or GD-EOS, or a small
GDExtension), random match and invite polish, match-result reporting. Art and audio: polish from
Phase 1 feedback, menu and lobby screen art, store capsule art, screenshots and trailer.

## Phase 3 - Free-to-play launch (draft)

Moon Bridge and Paper House (map design, then art: bridge, water and banks; sliding screens a
Heavy Stroke tears open), Practice timing drills, cosmetics through Steam Inventory (ink colours,
brush trails, kill-split effects, scroll-frame borders, victory poses; each checked that it never
alters a tell), mastery statistics and titles.

## Phase 4 - Deferred modes (draft)

Ranked Duel and Pairs on dedicated servers that send an opponent's position only when visible.
Rank brush-grade insignia art (Apprentice to Master).
