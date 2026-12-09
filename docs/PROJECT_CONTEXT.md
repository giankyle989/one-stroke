# One Stroke — Project Context

One Stroke is a free-to-play competitive 1v1 duel game for PC in which every hit is lethal. Two
players with identical kits meet in an arena painted as a living sumi-e scroll, hide in the blind
spots cast by bamboo and rock, and win each round with a single clean stroke. Built in Godot 4,
shipped on Steam, played peer-to-peer over Steam Datagram Relay, funded only by cosmetics.

- **Player fantasy:** the calm master who reads the opponent, waits, and ends the round with one clean stroke.
- **Full design:** `docs/GAME_DESIGN_DOCUMENT.md` (the GDD). Playable reference: `docs/prototype/one-stroke-prototype.html`.

This file is the source of truth for design and scope. It summarizes the GDD and adds what the
GDD does not: phases, the current phase and what is out of scope. If this file and the GDD
disagree, this file wins until the owner updates one of them. Build what it says. Do not add
features, systems or content beyond the current phase.

## Design pillars

1. **Skill is the only advantage.** Same kit, statistics and arena for everyone. Nothing bought or unlocked affects play.
2. **Every death is readable.** Every attack has a distinct visual and audio tell; correctly timed defence is fully reliable.
3. **Acting reveals you.** Stillness is safe; every action splashes ink and exposes the actor.
4. **Fast to learn, deep to master.** Four actions plus movement, learnable in one round. Depth comes from timing, spacing and reads, never from more inputs.

When pillars conflict, 1 and 2 win. A tell is never made harder to read for a cosmetic or for spectacle.

## Fixed decisions

| Area | Decision |
|---|---|
| Engine | Godot 4.7 stable (latest 4.7.x patch). GDScript. C# only for a measured hot path, with an ADR. |
| Players | 1v1 only. Team play is deferred. |
| Camera | 3/4 view; the camera follows the local player's character. |
| Match | First to 5 round wins. Rounds 20-45 s, matches 3-6 min. A same-frame double hit is a trade: no point, round replayed. |
| Actions | Movement (run, creep) + Strike, Heavy Stroke (hold Strike), Ink Needle, Barrier (+ timed Reflect), Dash. No more. |
| Resource | Ink: max 3, +1 every 2.5 s, +1 on a successful Reflect. |
| Netcode | Deterministic rollback, inputs only, 60 Hz fixed-step simulation in integer (fixed-point) math. 2-frame input delay, up to 8 frames of rollback, state checksum every second (ADR 0002). |
| Transport | Steam Networking Sockets over Steam Datagram Relay via GodotSteam. No game servers at launch. |
| Matchmaking | Steam lobbies filtered by region (random match); Steam friend invites (private duel). |
| Art | Living sumi-e ink painting: paper white, black ink, one accent per player (vermilion, indigo by default). No gore. |
| Platform | Steam, Windows first; Linux, Steam Deck and macOS later. Keyboard + mouse and controllers. |
| Business | Free-to-play. Cosmetics only, through Steam Inventory Service. No loot boxes. Player accent colours and the white timing flash are never sold. |

## How to work in this repository

- Work in small steps: one feature per step, and the game must run after every step.
- Use static typing in GDScript.
- Every global rule number lives in `scripts/tuning.gd` (the `Tuning` autoload), expressed in
  simulation frames and integer sub-pixel units. Per-arena content lives in `data/arenas/*.tres`.
  Never hard-code a tuning value in gameplay scripts.
- The simulation is deterministic: same inputs, same state, on every machine. No floats, no
  wall-clock time, no unseeded randomness and no engine physics in `scripts/sim/` (ADR 0002).
- Timing comes from the simulation frame counter only, never from `_process` deltas, animation
  lengths or animation signals. Animations follow the simulation.
- Use placeholder shapes until Phase 1 task 5 (art and audio). Tooling and test work that serves the current
  phase is in scope. See `CLAUDE.md` for the workflow and `docs/ARCHITECTURE.md` for the layers.

## Technical setup

- **Viewport:** 1280 x 720, stretch mode `canvas_items`, aspect `expand`. Linear filtering (painted art, not pixel art).
- **Renderer:** Compatibility (ADR 0004).
- **Folder layout:**
  ```
  scenes/        main.tscn, match scenes, ui/
  scripts/       tuning.gd, main.gd, view scripts, ui/
  scripts/sim/   deterministic simulation (RefCounted, integers only, no Node/Input/Time)
  scripts/net/   rollback driver, input exchange, Steam transport, lobbies (Nodes allowed)
  scripts/data/  Resource scripts for .tres content
  data/          arenas/ (.tres)
  tests/         GUT tests (tests/unit/, tests/helpers/)
  tools/         check.ps1 and its stages, hooks, fixtures
  addons/gut/    vendored test framework (not project code)
  prototypes/    throwaway spikes, never imported by scripts/
  docs/          this file, GDD, ARCHITECTURE, ROADMAP, adr/, reports/, prototype/
  ```

## The duel (starting values from the GDD, at 60 f/s)

All timings are targets and stay subject to playtesting. Frames (f) are simulation ticks.

| Action | Input | Timing | Ink | Beats | Beaten by |
|---|---|---|---|---|---|
| Strike | Tap | 8f startup, 20f recovery; 90° arc in front | 0 | Anyone not behind a Barrier | Barrier (blocked, never reflected) |
| Heavy Stroke | Hold Strike 30f, release | Slash ~150 x 36 px drawn over 4f; breaks Barrier; 30f recovery; a faint lane shows while charging | 0 | Barrier | Leaving its lane; Dash; any Strike during the charge |
| Ink Needle | Tap | 12f cast; ~300 ms to mid range | 1 | Stationary, hidden or charging players | Barrier (block or Reflect); Dash |
| Barrier | Hold | Active 2f after input; 360° | 1 per second held | Strike, Needle | Heavy Stroke |
| Reflect | Barrier raised within 6f of a Needle impact | 6f window; Needle returns to its thrower | refunds 1 | Needle | Heavy Stroke |
| Dash | Tap + direction | 12f; invulnerable first 8f; 0f recovery; cancellable by any action from frame 3; leaves a decoy | 1 | Heavy Stroke, Needle | A Strike or Needle aimed at its end point |

Signature mechanics (GDD section 4): line of sight with ink-wash fog and fading footprints for
unseen runners (1 s; creeping leaves none); Splash Reveal (every action except walking reveals
for 0.6 s, and a Needle leaves a trail to its thrower); Brush Decoy (0.8 s, indistinguishable
until struck; striking it reveals the attacker); Reflect; Burning Scroll (edges burn inward from
20 s to about 30% of the area at 40 s; fire is lethal).

## Arenas

Small, mirror-symmetric, spawns about 6 s of walking apart and out of each other's sight; about
one third of the arena out of sight from any open position. Obstacles block movement, sight and
Needles, but not Strikes over low edges. The Burning Scroll is the only hazard. Launch arenas:
Bamboo Grove, Moon Bridge, Paper House (GDD section 5).

## Phases

A phase is done only when its gate passes.

| Phase | Contents | Gate |
|---|---|---|
| 1. Vertical slice | Godot port of the prototype: one arena (Bamboo Grove), Duel mode, Practice with the bot, first-pass sumi-e art, VFX, SFX and music, local rollback with simulated latency, Steam P2P through Valve's Spacewar test app (ID 480) | The owner signs off the Godot duel side by side with the prototype; two PCs finish a first-to-5 match over Steam P2P with no desync |
| 2. Steam Playtest | Store page, free Steam Playtest, Easy Anti-Cheat in P2P mode, random match and invites | Draft, approved at the end of Phase 1 |
| 3. Free-to-play launch | Three arenas, Practice drills, cosmetics store (Steam Inventory) | Draft |
| 4. Deferred modes | Ranked Duel and Pairs on dedicated servers that send an opponent's position only when visible | Draft; needs the player count and revenue the owner sets (GDD section 10) |

Costs: $100 Steam Direct fee (Phase 2); no match servers until Phase 4. `docs/ROADMAP.md` splits
each phase into commit-sized steps (current phase binding, later phases drafts).

## Current phase: 1 (Vertical slice)

Gate: the owner compares the Godot duel side by side with the prototype and signs off; two PCs
complete a first-to-5 match over Steam P2P (Spacewar, app 480) with no desync.

Tasks, in order (steps in `docs/ROADMAP.md`):
1. Project setup and development harness.
2. Deterministic simulation core: fixed-point math, Bamboo Grove map design and data, movement, the four actions, Ink, hits and trades, round and match flow, with exact-number tests.
3. Line of sight, Splash Reveal, Brush Decoy and the Burning Scroll in the simulation.
4. View with placeholder shapes: input, Bamboo Grove, 3/4 camera, fog, tells, HUD, kill sequence.
5. Art and audio: art bible, sourcing decision (ADR), character design and poses, Bamboo Grove art, VFX, SFX for every tell, music, readability and accessibility pass.
6. Practice: the bot, driving the simulation through the same input path as a player.
7. Rollback: input delay, rollback and re-simulation, checksums, desync handling, tested locally with simulated latency and loss.
8. Steam P2P: GodotSteam, lobbies and invites on Spacewar, Steam Datagram Relay transport, two-PC match.

## Out of scope (do not build)

Ranked Duel, Pairs or any team play, dedicated servers, gameplay that differs between players,
anything bought or unlocked that affects play, paid random items (loot boxes), more actions than
the four plus movement, environmental hazards other than the Burning Scroll, hitstop or freeze
frames, gore, story or narrative content, platforms other than Steam on PC. In Phase 1 also: the
cosmetics store, Easy Anti-Cheat, the store page, and the Moon Bridge and Paper House arenas.
