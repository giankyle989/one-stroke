---
name: ux-design
description: Author a UX spec for a One Stroke screen (main menu, lobby, invite, Practice setup, pause, round and match end, settings), the duel HUD, an interaction-pattern list, or the project accessibility requirements, section by section.
argument-hint: "[screen name | hud | patterns | accessibility]"
user-invocable: true
allowed-tools: Read, Glob, Grep, Write, Edit
model: sonnet
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# UX Design

Specs describe what the player sees and does; views implement them. Follow `CLAUDE.md`; edit only files the task needs; refuse anything on PROJECT_CONTEXT's "Out of scope" list (Ranked, Pairs, team play, loot boxes, anything bought that affects play, hitstop, gore, story, non-Steam platforms; in Phase 1 also the cosmetics store). Never claim a layout "feels right": that is the owner's verdict. When layout comes down to taste, present 2-3 options with a recommendation and let the owner choose. Pillar 2 wins every conflict: no UI ever makes a tell harder to read.

## Modes

| Argument | Output |
|---|---|
| a screen or flow (`main-menu`, `lobby`, `invite`, `practice`, `pause`, `round-end`, `match-end`, `settings`, `desync`) | UX spec |
| `hud` | the duel HUD spec |
| `patterns` | interaction patterns (focus, buttons, lists, modals, toasts) |
| `accessibility` | project-wide accessibility requirements and tier |
| none | ask which |

Files go to `docs/reports/ux-<name>-YYYY-MM-DD.md` (accessibility: `docs/reports/ux-accessibility-YYYY-MM-DD.md`). Create the file with all headings and `[To be designed]`, then fill sections in place so work survives interruptions. If the file exists, list each section as Complete / Placeholder / Empty and work only on incomplete ones. A decision future sessions might reverse (HUD layout lock, accessibility tier) gets an ADR in `docs/adr/` in the same commit.

## Read first

`docs/PROJECT_CONTEXT.md` (pillars, actions, fixed decisions, phases), `docs/GAME_DESIGN_DOCUMENT.md` sections 3, 6 and 7, `docs/ARCHITECTURE.md`, existing `docs/reports/ux-*` specs (match their entry and exit points), the art bible if any, and the accessibility spec if any. Input is keyboard and mouse plus controllers on Windows (KBM: WASD move relative to the screen, aim at the ground under the cursor, Strike left mouse or F, Needle right mouse or E/G, Barrier hold Space, Dash Shift, creep hold C, pause Esc; controller bindings TBD). Viewport 1280x720, stretch `canvas_items`, aspect `expand`, linear filtering, sumi-e palette (paper white, black ink, one accent per player). Summarize context in a few lines, then proceed.

## Layering rules for specs

- Views read input into input frames, hand them to the net driver, and draw simulation state and events. A spec may state what is shown and when; it never invents gameplay rules or timing. Timing comes from the simulation frame counter and `Tuning`, never animation lengths or `_process`.
- UI never owns game state. Data tables name the owner: simulation, net driver, Steam (lobby, friends), settings, or `Tuning`. Flag any UI that would write sim state.
- Effects from frames that can still roll back are cancellable or wait for confirmation (kill sequence, sounds). A spec says which.
- Online, pause cannot stop the simulation; Esc opens an overlay menu while the duel runs. Only Practice may pause.
- Reference nodes by `@export` or `%UniqueName`, never cross-scene paths; call down, signal up. Numbers that are gameplay values point to `Tuning`; layout numbers stay in the view.

## UX spec sections (in order)

1. **Purpose and Player Need**: "The player arrives wanting to ___." Player perspective. Ties to a pillar.
2. **Player Context on Arrival**: when, what they just did, emotional state (round end after a clean kill vs after a trade; lobby while waiting for a stranger).
3. **Navigation Position**: root > parent > this screen, alternate entries (Steam invite while in game, overlay join).
4. **Entry and Exit Points**: two tables (source, trigger, carried context; destination, trigger, irreversible changes such as leaving a lobby or forfeiting a match).
5. **Layout**: information hierarchy first, then zones (2-3 options), component inventory (type, content, interactive, pattern), optional ASCII wireframe at 1280x720.
6. **States and Variants**: default, empty (no friends online, no lobbies in region), error (Steam not running, connection lost, desync, version mismatch), loading/searching, opponent disconnected (10 s reconnect countdown), KBM vs controller variants. Table of state, trigger, what changes.
7. **Interaction Map**: per component, action, keyboard/mouse/controller input, immediate feedback, outcome. Note where UI reuses game actions. Nothing needs mouse precision on a controller.
8. **Data Requirements**: data, owner, read/write, update trigger, null handling.
9. **Events Fired**: player action to signal or "none" with reason; flag anything touching Steam (lobby create/join/leave, invites) or saved settings.
10. **Transitions and Animations**: enter, exit, at least one state change, in ink-wash style; reduced-motion alternative for anything flashing or shaking.
11. **Input Method Completeness**: per method: reachable, focus order, visible focus, Esc/back, modal focus trap, hit-target size at 1280x720, controller disconnect. Tick only what the Interaction Map specifies; list the rest under Open Questions.
12. **Accessibility**: keyboard-only and controller-only paths, contrast on paper white, minimum text size at 1280x720, nothing by colour alone (accent colours are changeable, GDD 6.5), every visual cue has an audio cue, reduced motion, no flashing without a setting except the white timing flash, which is a tell.
13. **Localization**: longest strings and fit; flag any element that breaks at 40% text expansion. Note if PROJECT_CONTEXT puts localization later.
14. **Acceptance Criteria**: at least 5 checkbox criteria a tester can verify without other docs: one navigation, one empty/error state, one accessibility, one specific to the screen's purpose (performance only with a number the owner supplied).
15. **Open Questions**.

Per section: state what it must contain, ask only what you cannot derive, offer options where a real choice exists, draft, get the owner's go-ahead, write it.

## HUD mode

Order differs: start with philosophy, then information architecture, only then layout.

1. **HUD Philosophy** in 1-2 sentences. The arena is the HUD: tells, fog and the players must read at a glance, so the overlay stays minimal.
2. **Information Architecture**: inventory what the duel must show (own Ink 0-3 and regen progress, round score to 5, round clock and burn warning, Heavy Stroke charge, reveal state of self, Needle trails, opponent when visible, connection quality and rollback indicator online, pause/forfeit prompt). Categorize each as Must Show, Contextual, On Demand or Hidden (done by sound or world). Step through in groups of 3-4. Surface conflicts with a minimal philosophy.
3. **Layout Zones** (2-3 options): the area around both players, the Heavy Stroke lane and Needle paths are never covered; the HUD never competes with tells.
4. **Element Specifications**: name, category, content, form (brush strokes, pips, number), update behavior (sim-state or event driven), contextual trigger, animation.
5. **States by Context**: round intro, stalking, revealed, charging, burn active, kill sequence, trade, round end, match end, opponent reconnecting, Practice paused. Table of state, trigger, what changes.
6. **Information Hierarchy**: MUST KEEP / SHOULD KEEP / CAN HIDE / ALWAYS HIDE per element, with what carries it when hidden (sound, world).
7. **Visual Budget**: max simultaneous elements and screen share; what drops first.
8. **Feedback and Notifications**: Block, Reflect, trade, round won/lost, burn starting, connection warnings; position, duration, priority and queue when two arrive at once; which wait for frame confirmation.
9. **Platform Adaptation**: KBM and controller glyph swapping on device change. Windows first; Steam Deck later, note its 1280x800 screen as an Open Question.
10. **Accessibility**: every tell has a non-colour cue (shape, pose, sound); accent colour option for colour-blind players; reduced-flash and reduced-shake options that never hide a tell.
11. **Tuning Knobs**: player-adjustable settings (shake, flash intensity outside tells, HUD scale, accent colours) with range and default. These are settings, separate from the gameplay `Tuning` autoload.
12. **Acceptance Criteria** (5+): Ink readable at a glance, each tell distinguishable without colour, notification queueing, a screen-share criterion, an accessibility criterion.

## Patterns mode

Catalog patterns already used in existing specs, formalize each (name, category, used in, description, behavior/input/feedback/accessibility, when to use, when not), then list gaps and inconsistencies. Work in batches.

## Accessibility mode

Author the Tier Definition first, since the owner commits it (ask; recommend a baseline: colour-independent tells, changeable accent colours, remappable keys and controller buttons, reduce flash and shake, text size option). Then sections: visual, motor (holds required for Barrier and Heavy Stroke, timing-critical by design: say so under Known Intentional Limitations), cognitive, auditory (every audio cue has a visual counterpart and vice versa, GDD 6.5), per-feature matrix, test plan, known limitations. Frame windows are game design and stay in PROJECT_CONTEXT; pillar 1 means no setting may change them for one player.

## Cross-reference check before calling a spec ready

1. Every UI requirement in PROJECT_CONTEXT and the GDD for this screen has an element in the spec.
2. Patterns used are named; new ones flagged for the pattern list.
3. Entry and exit match related specs.
4. The committed accessibility tier is addressed, or its absence is an Open Question.
5. Every data-dependent element has an empty state.

Report counts for each. Next: `/ux-review <file>` to validate, then `ui-programmer` implements with the `ux-designer` and `accessibility-specialist` as consultants. Never contradict an approved spec without flagging the conflict. Never silently drop a requirement or silently expand the layout.
