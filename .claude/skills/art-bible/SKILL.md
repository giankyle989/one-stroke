---
name: art-bible
description: Draft or audit the visual direction (identity, mood, shapes, color, characters, UI, asset standards, references) for One Stroke's living sumi-e ink painting against PROJECT_CONTEXT and GDD section 6.
argument-hint: "[sections 1-9 | audit]"
user-invocable: true
allowed-tools: Read, Glob, Grep, Edit, Write
model: sonnet
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# Art Bible

The art bible is a constraint document: each section should let an artist rule options out. One Stroke's art direction lives in `docs/PROJECT_CONTEXT.md` (pillars, "Fixed decisions" Art row, "Technical setup") and `docs/GAME_DESIGN_DOCUMENT.md` section 6 (visual style, animation and feedback, kill sequence, audio, accessibility) and 7.3 (monetization rules). Read them first, plus the "Out of scope" list. Follow `CLAUDE.md`; edit only files the task needs. Never claim a look "feels right": the owner decides.

## Where it goes

PROJECT_CONTEXT is the single source of truth, so do not create a rival design doc. Default: draft into `docs/reports/art-bible-YYYY-MM-DD.md` and propose the lines to merge into PROJECT_CONTEXT (or the GDD section 6 the owner maintains). Edit PROJECT_CONTEXT itself only if the owner asks. A choice future sessions might reverse (palette lock, UI font, ink shader approach) gets an ADR in `docs/adr/` in the same commit.

## Modes

- `audit` (or an art bible already exists): list each of the 9 sections as Complete / Placeholder / Empty, then work only on the incomplete ones. Do not rewrite complete sections.
- Otherwise draft the sections asked for (default: 1-4, then 5-9 if requested). If a section needs a decision that is the owner's (style, palette), ask once with a recommendation; do not invent taste.

## Fixed inputs (do not re-decide)

Living sumi-e ink painting: paper white, black ink, one accent per player (vermilion and indigo by default). Characters are brush-stroke silhouettes, simple so poses read at small sizes. No gore: a defeated character splits along the cut and bleeds into the paper. 3/4 view, camera follows the local player, 1280x720 viewport, `canvas_items` stretch, linear filtering (painted art, not pixel art), Compatibility renderer (ADR 0004), Windows first. Phase 1 uses placeholder ink shapes until the art steps; the only Phase 1 arena is Bamboo Grove (Moon Bridge and Paper House are later). Animations follow the simulation frame counter; they never set gameplay timing. No hitstop or freeze frames.

Reserved and never sold or altered by a cosmetic: the player accent colours and the white timing flash (GDD 7.3). Cosmetics must never hide or alter an action's tell.

Silhouette-readable poses (GDD 6.2), each identifiable from silhouette alone:

| Action | Anticipation pose | Recovery pose |
|---|---|---|
| Strike | Brush swings back over the shoulder, body leans back | Brush trails low and drips ink |
| Heavy Stroke | Crouch, brush raised, ink gathering at the tip; ink turns white when fully charged | Body extended, brush resting on the floor |
| Ink Needle | Arm extends, brush lengthens toward the target | Arm stays extended |
| Barrier | Brush circles the body inside the dome | Dome breaks into fragments flying outward |
| Dash | Body leans into the dash, dry-brush smear on the floor | None |
| Creep / run | Creep crouches low; run leans forward and leaves footprints | None |

## How to draft every section

1. **Narrow the solution space.** "Elegant and calm" rules nothing out; "accent colour appears only on the two players and their ink, never in the arena" does.
2. **Trace to a pillar**: skill is the only advantage; every death is readable; acting reveals you; fast to learn, deep to master. Pillars 1 and 2 win any conflict. A principle no pillar needs is taste; drop it.
3. **Give a design test**: "when X is ambiguous, choose Y".
4. **Stay consistent** with locked sections: colour serves mood and shapes; characters read against bamboo and rock density and inside the ink-wash fog.
5. Never rewrite a pillar. Where one fights a visual goal, present it as a trade-off for the owner. A tell is never made harder to read for a cosmetic or for spectacle.

## The 9 sections (with checks)

1. **Visual Identity Statement**: one line that settles any visual argument, plus 2-3 principles, each with a design test and its pillar.
2. **Mood and Atmosphere**: per state (round start with the shakuhachi motif, stalking in fog, splash reveal, the clash, Burning Scroll with the single drum, kill sequence, trade/replay, match win, main menu, lobby): exact emotion, lighting (paper tone, ink density, contrast), 3-5 adjectives, energy, one visual element carrying the mood. States must differ at a glance. The Burning Scroll fire edge must be unmistakable as lethal at any zoom.
3. **Shape Language**: silhouette rule for the character (readable at 1280x720 at the camera's furthest framing), the decoy (identical to the player until struck, by design), obstacles (bamboo, rock; low edges vs tall), UI shape grammar, hero vs recede. Tell reads dominate: the anticipation poses above, the Heavy Stroke charge lane and the Needle trail must never be hidden by fog edges, ink splashes, scarf motion or cosmetics.
4. **Color System**: 5-7 palette colours with roles (meaning, not only hex): paper white, black ink, ink-wash greys for fog and depth, vermilion and indigo player accents, fire for the Burning Scroll, the white timing flash. Reserved colours: accents and the white flash belong to gameplay only; nothing in the arena or a cosmetic may use them. Semantic vocabulary: each tell (Strike, Heavy charge and full-charge white tip, Needle and its trail, Barrier dome, Reflect flash, Dash smear, splash reveal) needs a backup cue besides hue (shape, motion or sound; every visual tell has a matching audio cue, GDD 6.5). Accent colours are changeable for colour-blind players: name every pair that can fail (vermilion/fire, vermilion vs a red-green deficiency against indigo, indigo against black ink at low contrast); a pair with no backup cue is a defect. UI palette and how it diverges.
5. **Character Design Direction**: one shared brush-stroke silhouette for both players (identical kits, pillar 1), told apart by accent and scarf only; pose style per the table above; detail level at gameplay framing; scarf as the direction and dash-momentum read; which cosmetics (ink colours, brush trails, kill-split effects, scroll-frame borders, victory poses) may change what, and what they must leave untouched.
6. **Environment Design Language**: the scroll as the arena, mirror-symmetric layouts, texture philosophy (paper grain, wet and dry brush), prop density (about one third out of sight from any open position), cut bamboo as cosmetic debris that still blocks sight, footprints that fade in 1 s, storytelling without text. Backgrounds must never compete with a Strike arc, a Heavy Stroke lane or a Needle in flight.
7. **UI/HUD Visual Direction**: two blocks, art view then UX view. Art: diegetic vs screen-space, typography, icons, UI animation feel (Ink pips 0-3, round score to 5, burn timer). UX: Ink and round state read fastest in the moments that matter; text readable at minimum size; nothing relies on colour alone; no flashing without warning (white flashes on blocks, Reflects and kills need an intensity or reduce-flash consideration that never removes the timing information); works with keyboard and mouse and controllers. Show conflicts with both positions; do not silently pick one. Accessibility is not traded for looks unless the owner chooses it knowingly.
8. **Asset Standards**: two blocks. Art: brush-stroke textures and shaders, naming by subject and action (for example `player_heavy_anticipation`), consistent scale against the 3/4 camera, accent applied by tint or shader parameter so colour-blind swaps and cosmetics cannot touch reserved colours. Technical: linear filtering, mipmaps only where scaled down, Compatibility renderer limits for ink shaders and fog, atlas sizes, particle counts and overdraw for ink splashes and fire. Views must never depend on a rolled-back frame permanently. Use only budgets the project states; say "no budget set" otherwise. Check the Godot 4.7 docs; the model's knowledge may predate 4.7. State the ideal vs constrained standard on conflict.
9. **Reference Direction**: 3-5 sources (sumi-e masters, ink-wash games, films). Each: the specific thing to take (a technique, a colour rule), and what to avoid so it does not read as a copy. No two point the same way.

## Sign-off pass

Re-read the written bible (not memory). Check: every principle has a pillar and a test; a UI palette exists; every semantic colour has a backup cue; the reserved colours are reserved; every pose in the table is distinct in silhouette; budgets are present or marked unset; nothing implies out-of-scope content (gore, story or narrative, hitstop, extra hazards, non-Steam platforms). Report findings by section, hardest on what is missing. Verdict line first: `APPROVE`, `CONCERNS [sections]`, or `REJECT [inconsistencies]`. Whether it looks right is the owner's call.

## Close

List sections not authored this run and why, so a partial bible never reads as finished. Next steps: `/asset-spec` for per-asset specs, `/ux-design` for screen specs.
