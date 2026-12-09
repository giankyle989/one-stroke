# One Stroke — Game Design Document

Dec 9, 2026 · Gian Kyle Laguerta

This document defines the design, technical approach and production plan for One Stroke.

## 1. Executive summary

One Stroke is a free-to-play competitive duel game for PC in which every hit is lethal. Two players with identical abilities meet in an arena painted as a living sumi-e scroll, hide in the blind spots cast by bamboo and rock, and win each round with a single clean stroke. The game will be built in Godot 4, distributed on Steam, played over peer-to-peer connections and funded solely by cosmetic sales.

| Attribute | Specification |
| --- | --- |
| Working title | One Stroke (subject to name and trademark clearance) |
| Genre | Competitive reflex arena; one-hit kill; identical kits |
| Players | 1v1 only; team play deferred |
| Camera | Portrait 3/4 view; the camera follows the player's character |
| Session length | Rounds of 20–45 seconds; matches of 3–6 minutes |
| Platform | Steam: Windows first; Linux, Steam Deck and macOS later |
| Engine | Godot 4 |
| Business model | Free-to-play; revenue from cosmetic items only |
| Player fantasy | The calm master who reads the opponent, waits, and ends the round with a single clean stroke |

## 2. Design pillars

Every feature must serve at least one of the following pillars and must not violate any of them.

| Pillar | Definition |
| --- | --- |
| 2.1 Skill is the only advantage | All players receive the same kit, statistics and arena. Nothing purchasable or unlockable affects gameplay. |
| 2.2 Every death is readable | A defeated player must be able to identify what defeated them. Every attack has a distinct visual and audio tell, and correctly timed defence is fully reliable. |
| 2.3 Acting reveals you | Stillness is safe; action creates exposure. Every input is a trade-off between remaining hidden and committing. |
| 2.4 Fast to learn, deep to master | The four actions can be learned within one round. Depth comes from timing, spacing and reading the opponent, not from additional inputs. |

## 3. Gameplay

### 3.1 Match structure

The core mode is a one-versus-one duel played to five round wins. Ranked and team modes are deferred until dedicated servers are available (Section 3.2). Each round proceeds as follows:

1. Both players spawn at opposite ends of the arena, outside each other's line of sight.
2. Players stalk and bait from cover. Any action splashes ink and briefly reveals the acting player.
3. A single clean hit ends the round. If both players land a hit on the same frame, the round is declared a trade: no point is awarded and the round is replayed.
4. After 20 seconds the edges of the arena begin to burn inward, forcing engagement (Section 4).
5. The kill sequence plays (Section 6.3), followed by the next round.

### 3.2 Game modes

| Mode | Format | Win condition | Availability |
| --- | --- | --- | --- |
| Duel: Random match | 1v1 against an opponent found through Steam lobby matchmaking, filtered by region | First to 5 rounds | Launch |
| Duel: Invite | 1v1 against a Steam friend through an invite or a private lobby | First to 5 rounds | Launch |
| Practice | Solo against a training dummy or bot | Timing drills for Reflect and Dash | Launch |

Two further modes are deferred because they depend on dedicated servers, which are not part of the launch infrastructure:

| Deferred mode | Format | Reason for deferral |
| --- | --- | --- |
| Ranked Duel | 1v1, matched by rating; first to 5 rounds, win by 2 at 4–4 | Competitive integrity requires servers that hide an unseen opponent's position, which peer-to-peer play cannot provide |
| Pairs | 2v2; last team standing per round; first to 7 | Postponed until the duel is validated and server hosting can be funded |

### 3.3 Player actions

Each player has four action inputs in addition to movement. Every action has a counter, and none can be repeated without risk. All timings are initial targets at 60 frames per second (f) and remain subject to playtesting.

| Action | Input | Effect | Timing | Ink cost | Counters | Countered by |
| --- | --- | --- | --- | --- | --- | --- |
| Strike | Tap | Short-range slash in a 90° arc in front of the player | 8f startup (133 ms); 20f recovery | 0 | Any player not behind a Barrier | Barrier (blocked; never reflected) |
| Heavy Stroke | Hold Strike for 30f, then release | A thick ink slash painted straight ahead, approximately 150 px long and 36 px wide, drawn over 4f. The slash is the hitbox and breaks the Barrier. A faint lane shows its path while charging. | 30f charge (500 ms); 30f recovery | 0 | Barrier | Leaving its lane; Dash; any Strike during the charge |
| Ink Needle | Tap | Straight projectile with medium range | 12f cast (200 ms); approximately 300 ms to reach mid range | 1 | Players who are stationary, hidden or charging | Barrier (block or Reflect); Dash |
| Barrier | Hold | 360° barrier that blocks Strikes and Needles from any direction | Active 2f after input | 1 per second held | Strike; Needle | Heavy Stroke |
| Reflect | Barrier raised within 6f (100 ms) of a Needle impact | Returns the Needle to its thrower | 6f window | Refunds 1 | Needle | Heavy Stroke |
| Dash | Tap with a direction | Short burst, invulnerable for the first 8f; leaves a decoy. Any action cancels it from the third frame, with no recovery | 12f dash; 0f recovery | 1 | Heavy Stroke; Needle | A Strike or Needle aimed at the dash's end point |

### 3.4 Ink resource

Each player holds a maximum of 3 Ink. Ink regenerates at 1 unit every 2.5 seconds, and a successful Reflect refunds 1 unit. A player without Ink can only Strike and move, which makes wasted Ink a meaningful risk.

### 3.5 Timing rationale

Human visual reaction time is approximately 200–250 ms. The Strike startup of 133 ms is deliberately faster than this, so close-range exchanges depend on prediction. The Ink Needle at range and the Heavy Stroke are slower than reaction time and can therefore be answered on sight. Spacing consequently determines whether a player is reading or reacting.

## 4. Signature mechanics

All five signature mechanics derive from one principle: ink is both the player's weapon and the evidence of their position.

| Mechanic | Rule | Design purpose |
| --- | --- | --- |
| 4.1 Line of sight | Each player sees only what their character can see. Bamboo and rocks block vision and cast blind spots, rendered as ink-wash fog from the player's own viewpoint; an opponent inside a blind spot is invisible. Running while unseen leaves footprints that fade after 1 second; creeping leaves none. | Creates ambushes and information play |
| 4.2 Splash Reveal | Every action except walking reveals the player for 0.6 seconds, including from inside a blind spot. A Needle also leaves a trail back to its thrower. | Makes attacking from cover a trade-off and rewards baiting |
| 4.3 Brush Decoy | Dash leaves a painted silhouette that continues in the player's last direction for 0.8 seconds before dissolving. It is indistinguishable from the player until struck, and striking it reveals the attacker. | Primary tool for mind games |
| 4.4 Reflect | A Barrier raised within 6 frames of a Needle impact returns the Needle to its thrower and refunds 1 Ink. Strikes can be blocked but never reflected, so close range remains a contest of Strike against Heavy Stroke. | Rewards precise defensive timing |
| 4.5 Burning Scroll | After 20 seconds the arena edges burn inward, reducing the playable area to approximately 30% by the 40-second mark. Fire is lethal on contact, and the music shifts to a single drum. | Prevents stalling and guarantees a decisive finish |

## 5. Arenas

Three small, mirror-symmetric arenas are planned for launch. Each is sized so that the players spawn approximately six seconds of walking distance apart.

### 5.1 Layout rules

- Arenas are mirror-symmetric, so neither spawn point has an advantage.
- Neither spawn point has line of sight to the other at the start of a round.
- From any open position, approximately one third of the arena should be out of sight. Too little cover removes mind games; too much encourages waiting.
- Obstacles block movement, sight and Needles, but not Strikes over low edges, so a player can always attack an opponent standing against a wall.
- The Burning Scroll is the only environmental hazard, so every death is caused by the opponent.

### 5.2 Launch arenas

| Arena | Description | Skill emphasis |
| --- | --- | --- |
| Bamboo Grove | Dense bamboo and rocks with many short blind corners | Close-range ambushes and decoy reads |
| Moon Bridge | A long bridge over water with open banks | Needle spacing and reactions at range |
| Paper House | Sliding screens that a Heavy Stroke can tear open | Sightlines that change during the round |

## 6. Art, animation and audio

### 6.1 Visual style

The visual style is a living sumi-e ink painting. The palette is predominantly paper white and black ink, with a single accent colour per player (vermilion and indigo by default). Characters are brush-stroke silhouettes, deliberately simple so that poses remain legible at small sizes. A defeated character splits along the line of the stroke and bleeds into the paper; there is no gore, which supports a broad age rating.

### 6.2 Animation and feedback

Every action has a distinct anticipation pose and recovery pose, so that it can be identified from its silhouette alone. Hits resolve instantly without hitstop, because freeze frames made play feel laggy in testing. Blocks, Reflects and kills are communicated through sound, white flashes and ink splashes.

| Action | Anticipation pose | Recovery pose |
| --- | --- | --- |
| Strike | Brush swings back over the shoulder while the body leans back | Brush trails low and drips ink |
| Heavy Stroke | Crouch with the brush raised and ink gathering at the tip; the ink turns white when fully charged | Body remains extended and the brush rests on the floor |
| Ink Needle | Arm extends and the brush lengthens toward the target | Arm remains extended |
| Barrier | Brush circles the body inside the dome | The dome breaks into fragments that fly outward |
| Dash | Body leans into the dash and leaves a dry-brush smear on the floor | None |
| Creep and run | Creeping crouches low; running leans forward and leaves footprints | None |

### 6.3 Kill sequence and secondary motion

- **Kill sequence (approximately 2 seconds):** a white flash along the line of the killing blow; the defeated player's ink splits along the cut and bleeds into the paper; a brief slow-motion beat while the camera zooms in; then the next round begins.
- **Scarf:** each character wears a scarf in their accent colour that trails behind them, so direction and dash momentum read at a glance.
- **Bamboo:** a Heavy Stroke cuts through bamboo, and the stalks fall as cosmetic debris. Cut bamboo still blocks line of sight and regrows at the next round.

### 6.4 Audio

The soundscape is sparse and near-silent, with footsteps on paper and wind. A shakuhachi-style motif plays at the start of each round, and a single drum enters when the scroll begins to burn. Because sound carries gameplay information, sound cues are mixed above the music.

### 6.5 Accessibility

Accent colours can be changed for colour-blind players, and every visual tell has a matching audio cue.

## 7. Progression and monetization

### 7.1 Progression

All progression is cosmetic, in accordance with Pillar 2.1.

- **Rank:** deferred with Ranked Duel; it will be a ladder displayed as brush grades from Apprentice to Master.
- **Mastery:** profile statistics such as Reflect rate, decoy kills and burning-zone wins, together with titles earned through play.

### 7.2 Business model

One Stroke is free-to-play on Steam. Revenue comes only from cosmetic items sold directly through Steam's microtransaction and Inventory Service APIs. Steam retains 30% of revenue below $10 million.

### 7.3 Monetization rules

- Cosmetics include ink colours, brush trail styles, kill-split effects, scroll-frame borders and victory poses.
- Cosmetics must never hide or alter an action's tell. The player accent colours and the white timing flash are reserved and are not sold.
- No paid random items (loot boxes) will be sold. Such items would trigger a default PEGI 16 rating in Europe and are prohibited for minors in Brazil.

## 8. Technical design

### 8.1 Platform

One Stroke will ship as a native Godot 4 application on Steam, for Windows first and for Linux, Steam Deck and macOS later. It supports keyboard and mouse as well as controllers. Matches run peer-to-peer between the two players through Steam, so no game servers are required at launch.

### 8.2 Technology stack

| Layer | Selected technology | Rationale |
| --- | --- | --- |
| Engine | Godot 4 with GDScript (C# optional for performance-critical code) | Free under the MIT license with no royalties; strong 2D tooling (Y-sorting for the 3/4 view, shaders for ink effects, AnimationPlayer) |
| Steam integration | GodotSteam | Open-source Steamworks module for Godot 4 covering lobbies, P2P sockets, inventory, overlay and achievements |
| Matchmaking | Steam lobbies for random matches, filtered by region; Steam friend invites for private duels | Lobbies are hosted on Steam's back end, so no matchmaking server is required |
| Transport | Steam Networking Sockets (P2P) over Steam Datagram Relay | Valve relays the traffic, which conceals player IP addresses and avoids NAT issues |
| Netcode | Deterministic rollback, exchanging inputs only (Section 8.4) | Fair to both players; each client verifies the other |
| Anti-cheat | Easy Anti-Cheat through Epic Online Services in peer-to-peer mode, via a Godot EOS GDExtension | Free for all developers |
| Cosmetics | Steam Inventory Service and Item Store | Persistent items and a storefront without dedicated servers |
| Backend (optional) | One small VPS for match-result reports and reported replays | A few dollars per month |

### 8.3 System architecture

```
Player A PC  <--- Steam Datagram Relay (P2P, inputs only) --->  Player B PC
      |                                                              |
      +--------------------------+-----------------------------------+
                                 |
     +-----------------+-------------------+------------------+----------------------+
     | Steam Lobbies   | Steam Inventory   | Easy Anti-Cheat  | Our VPS (optional)   |
     | (matchmaking,   | (cosmetics, Item  | (EOS, P2P mode)  | (match reports,      |
     |  invites)       |  Store)           |                  |  reported replays)   |
     +-----------------+-------------------+------------------+----------------------+

Deferred (Phase 4): dedicated servers for Ranked Duel and Pairs
```

Game traffic flows only between the two players, through Valve's relay network. Lobbies, cosmetics and anti-cheat are hosted services, so the launch requires no game servers of its own. The dedicated servers shown in dashed outline are deferred to Phase 4 (Section 9), together with Ranked Duel and Pairs.

### 8.4 Netcode

The game uses deterministic rollback networking:

- Both clients run the same 60 Hz simulation, and the peers exchange only their inputs.
- Each input is delayed by 2 frames to absorb most latency. When a remote input arrives later than that, the client rewinds up to 8 frames, re-simulates and corrects the state.
- Positions and timers use fixed-point integers so that both clients compute identical results. The simulation is kept separate from rendering.
- Every second, the peers compare a checksum of the game state. A mismatch ends the match as a desync and flags it for review.

Because both clients simulate the full match, neither player controls the game state alone, which follows Valve's guidance for peer-to-peer games. The accepted trade-off is that each client holds the position of a hidden opponent, so map hacks remain possible; these are addressed in Section 8.5.

### 8.5 Anti-cheat and integrity

| Threat | Countermeasure |
| --- | --- |
| Reading memory to see through blind spots | Easy Anti-Cheat in peer-to-peer mode; behavioural flags such as repeated Needles thrown at hidden opponents |
| Speed hacks, teleportation and fake hits | Both clients simulate the same inputs, so tampering breaks the state checksum and ends the match |
| Falsified match results | Both peers report the result; mismatched reports are discarded and flagged |
| Lag switching and rage-quitting | A disconnection counts as a loss after a 10-second reconnection window; repeat offenders receive queue penalties |
| Repeat cheaters | Replays retained for reported matches; bans issued through Easy Anti-Cheat sanctions and Steam game bans |

## 9. Production plan

| Phase | Deliverables | Cost |
| --- | --- | --- |
| 1. Vertical slice | Godot port of the prototype: one arena, Duel mode and the bot, with Steam P2P tested through Valve's Spacewar test app (ID 480) | $0 |
| 2. Steam Playtest | Store page and a free Steam Playtest, with Easy Anti-Cheat integrated | $100 Steam Direct fee, refunded after $1,000 in sales |
| 3. Free-to-play launch | Duel (random match and invite), Practice and the cosmetics store | $0 per month for match servers; optional $4–6 per month VPS for reports |
| 4. Deferred modes | Ranked Duel and Pairs on dedicated servers that transmit an opponent's position only when it is visible | A small server fleet, funded by cosmetic revenue |

## 10. Open questions and risks

- [ ] **Deferred modes****:** define the player count and revenue level at which dedicated servers, and with them Ranked Duel and Pairs, become viable.
- [ ] **Barrier balance:** confirm that Heavy Stroke and Ink drain are sufficient to prevent players from holding the 360° Barrier indefinitely.
- [ ] **Strike cost:** decide whether Strike should cost Ink or remain free so that a player is never entirely without options.
- [ ] **Anti-cheat integration:** determine whether EOSG or GD-EOS exposes Easy Anti-Cheat's peer-to-peer client interface, or whether a small custom GDExtension is required.
- [ ] **Rollback limits:** validate the 2-frame input delay and 8-frame rollback window at 60–150 ms of latency.
- [ ] **Naming:** select the final title and complete trademark and store-name checks.

## 11. References

- [Godot Engine license](https://godotengine.org/license/)
- [GodotSteam](https://github.com/GodotSteam/GodotSteam)
- [Steamworks: Multiplayer](https://partner.steamgames.com/doc/features/multiplayer)
- [Steamworks: Steam Datagram Relay](https://partner.steamgames.com/doc/features/multiplayer/steamdatagramrelay)
- [Steamworks: Steam Inventory Service](https://partner.steamgames.com/doc/features/inventory)
- [Steamworks: Steam Playtest](https://partner.steamgames.com/doc/features/playtest)
- [Steam Direct fee](https://partner.steamgames.com/steamdirect)
- [Valve: anti-cheat guidance for peer-to-peer games](https://partner.steamgames.com/documentation/vac)
- [Epic Online Services: Easy Anti-Cheat availability](https://onlineservices.epicgames.com/en-US/news/epic-online-services-launches-anti-cheat-support-for-linux-mac-and-steam-deck)
- [Epic Online Services plugin for Godot (EOSG)](https://3ddelano.github.io/epic-online-services-godot)
