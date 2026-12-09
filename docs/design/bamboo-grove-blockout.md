# Bamboo Grove: blockout (P1.6)

Status: approved by the owner 2026-12-09, ported as-is from the prototype. Author: level-designer. Feeds P1.7 (arena `.tres`) and P1.8 (movement and collision).

Skill emphasis (GDD 5.2): close-range ambushes and decoy reads; dense bamboo and rock, many short blind corners.

Approach: this blockout ports the prototype layout exactly (`docs/prototype/one-stroke-prototype.html`, cited
below as `proto:<line>`). The Phase 1 gate is a side-by-side comparison with the prototype, so the Godot arena
should match it unless the owner decides otherwise (see open question 1: the prototype hides far more than one third).

Numbers marked "measured" are exact geometry from integer coordinates. Sightline shares in section 4 are
**hand estimates** (shadow polygons, about +/-10 points), not a tool measurement.

## 1. Units, size, axes, symmetry

- **Unit:** pixels (px), integers. The sim stores sub-pixels, `Tuning.SUBPX_PER_PX` = 256 per px.
- **Arena:** 680 x 1200 px (`W=680,H=1200`, proto:136) = 174 080 x 307 200 sub-px. Portrait: the two spawns face each other along y.
- **Origin and axes:** (0,0) is the top-left (north-west) corner; +x east (right), +y south (down the screen, toward the 3/4 camera). Matches the prototype (proto:151-160).
- **Playable bounds:** player centre clamped to [R, W-R] x [R, H-R] = [14, 666] x [14, 1186] (proto:156).
- **Symmetry:** the layout is symmetric about both axes x = 340 and y = 600, so it also has **point symmetry through the centre (340, 600)**: (x, y) -> (680 - x, 1200 - y); a rect {x, y, w, h} -> {680 - x - w, 1200 - y - h, w, h}.
  - **Required invariant: point symmetry.** The spawns (340, 80) and (340, 1120) are exchanged by it, with facings north/south swapped. A 180-degree rotation keeps handedness (each player's left lane is the other's left lane), so if player 1's camera is rotated 180 degrees (open question 4) both players see the identical arena. A single mirror axis would swap left and right.
  - The extra x = 340 mirror makes left and right lanes equal for each player. Not required, but it comes free and should be kept.
  - Integer exactness: both maps are integer and exact. In aim units, point symmetry maps direction d to (d + 128) mod 256 exactly. ADR 0005 truncation toward zero keeps negated inputs exactly negated. Suggested P1.8 test: a point-mirrored input stream gives point-mirrored positions every frame.
  - **Constraint:** every gap between two obstacles is at least 80 px and between an obstacle and a wall at least 40 px, both above 2R = 28. A player can never touch two obstacles at once, so the order of collision push-outs cannot break symmetry. Keep this property in any edit.

## 2. Blockout

Grid: 1 char = 20 px across, 1 row = 40 px down (34 x 30). A cell is marked when its centre lies in the shape
(edges inclusive), so edges are approximate; **the table is authoritative.**

Legend: `b` bamboo clump, `R` rock, `1`/`0` spawns (player slot 1 north, slot 0 south, proto:176),
`:` safe-area edge at 30 s, `#` safe-area edge at 40 s (final), `.` open. The whole arena is safe at 20 s.

```
      x: 0         200       400       600 680
y    0  ..................................
    40  ................11................      spawn 1 (340,80) faces south
    80  ..................................
   120  ...::::::::::::::::::::::::::::...      30 s edge y=135
   160  ...:..........................:...
   200  ...:bbbbbbbb..........bbbbbbbb:...      B1 / B2
   240  ...:bbbbbbbb##########bbbbbbbb:...      40 s edge y=271
   280  ...:...#..................#...:...
   320  ...:...#..................#...:...
   360  ...:...#..................#...:...
   400  ...:...#....RRRRRRRRRR....#...:...      R1
   440  ...:...#....RRRRRRRRRR....#...:...
   480  ...:...#..................#...:...
   520  ...:...#..................#...:...
   560  ..RRRRRR.......RRRR.......RRRRRR..      R3  R5  R4
   600  ..RRRRRR.......RRRR.......RRRRRR..  <-- y=600 axis; centre (340,600) is inside R5
   640  ...:...#..................#...:...
   680  ...:...#..................#...:...
   720  ...:...#....RRRRRRRRRR....#...:...      R2
   760  ...:...#....RRRRRRRRRR....#...:...
   800  ...:...#..................#...:...
   840  ...:...#..................#...:...
   880  ...:...#..................#...:...
   920  ...:bbbbbbbb##########bbbbbbbb:...      B3 / B4, 40 s edge y=929
   960  ...:bbbbbbbb..........bbbbbbbb:...
  1000  ...:..........................:...
  1040  ...::::::::::::::::::::::::::::...      30 s edge y=1065
  1080  ..................................
  1120  ................00................      spawn 0 (340,1120) faces north
  1160  ..................................
                         ^ x=340 axis
```

Obstacles (all axis-aligned rects; source `half` list and mirroring, proto:141-142; kind rule
"rock if min(w,h) >= 80", proto:365):

| id | kind | x0..x1 | y0..y1 | w x h | point twin | blocks move / sight / Needle | Strike crosses low edge |
|---|---|---|---|---|---|---|---|
| B1 | bamboo clump | 90..240 | 220..280 | 150 x 60 | B4 | yes / yes / yes | yes |
| B2 | bamboo clump | 440..590 | 220..280 | 150 x 60 | B3 | yes / yes / yes | yes |
| B3 | bamboo clump | 90..240 | 920..980 | 150 x 60 | B2 | yes / yes / yes | yes |
| B4 | bamboo clump | 440..590 | 920..980 | 150 x 60 | B1 | yes / yes / yes | yes |
| R1 | rock | 250..430 | 400..480 | 180 x 80 | R2 | yes / yes / yes | yes |
| R2 | rock | 250..430 | 720..800 | 180 x 80 | R1 | yes / yes / yes | yes |
| R3 | rock | 40..150 | 560..640 | 110 x 80 | R4 | yes / yes / yes | yes |
| R4 | rock | 530..640 | 560..640 | 110 x 80 | R3 | yes / yes / yes | yes |
| R5 | rock | 300..380 | 560..640 | 80 x 80 | itself | yes / yes / yes | yes |

Notes:
- **Low edges:** in the prototype, Strike and Heavy Stroke hitboxes ignore obstacles completely (`melee`, proto:216-229), so every obstacle is "low" and there are no tall ones. In practice a Strike reaches 62 + 14 = 76 px centre to centre. Through the 60 px depth of a clump the minimum distance is 88 px, through an 80 px rock 108 px. So Strikes cross obstacles only at corners and ends; a Heavy Stroke (150 px lane) reaches through any of them.
- Blocking: movement is circle-vs-rect push-out (proto:156); Needles die on entering a rect (proto:233); sight is blocked by rect interiors only, and touching an edge does not block (strict `inRect`, proto:152).
- Heavy Stroke cuts bamboo stalks as cosmetic debris only; the rect still blocks, and it resets each round (proto:177, 220). This matches GDD 5.2. Total obstacle area 88 800 px^2 (10.9%); open area 727 200 px^2.

## 3. Spawns

- Slot 1: (340, 80) facing south; slot 0: (340, 1120) facing north (proto:176). Point twins of each other.
- **Distance:** 1040 px straight. Shortest walkable path (measured on the rect corners, pushed out by R): spawn -> around R1's outer corner (236, 400..480) -> straight down x = 236 through the 150 px gap between R3 and R5 -> around R2's corner (236, 720..800) -> spawn. That is 336 + 400 + 336 = **about 1073 px**. At run speed 3 px/f (proto:138) this takes **358 f = 5.96 s** (target about 6 s). At creep speed 1.3 px/f it takes 13.8 s. The east route is the same length.
- **No sight at round start (proof):** any segment between the two spawn discs (radius 14) stays within x in [326, 354]. At y in (400, 480) that is inside R1 (x 250..430), so every such segment is blocked. This also covers the prototype's three-ray test (target +/- 11 px, proto:153).
- **One Dash at frame 0:** a Dash moves at most 144 px (12 px/f x 12 f, proto:138, 207), so the north player ends at y <= 224 with x in [196, 484]. To reach the south spawn a sightline must pass west of both R1 and R2 (or east of both). Passing west of R2 at y = 800 needs a start x < 88, and the closest reachable point is x = 196 (at least 108 px short). A line that goes west of R1 and east of R2 would have to bend, which a straight line cannot do. So the spawns are **not exposed by one Dash.**
- **One Needle at frame 0:** range 560 px (proto:138) < 1040, so it cannot reach the other spawn. Its trail and the Splash Reveal expose the thrower by rule (pillar 3), not by the layout.

## 4. Sightlines and cover

Share of **open** area out of sight from five sample points. Hand-estimated shadow polygons, +/-10 points:

| sample | position | hidden (est.) | main occluders |
|---|---|---|---|
| S1 spawn | (340, 80) | ~60% | R1 wedge hides most of the south half; B1/B2 hide the side strips |
| S2 centre pocket | (340, 520) | ~80% | R1 just north, R5 just south; sees only the y 480..560 cross-lane |
| S3 north centre | (340, 300) | ~65% | R1 100 px south hides everything south of y ~ 680 |
| S4 west lane | (60, 400) | ~70% | R3 160 px south, R1, R5, B1 |
| S5 west gap | (220, 600) | ~70% | R5 east, R1/R2 diagonals, B1/B3 |
| final 30% area | (200, 600) at 40 s | ~50% of the final area | R5, R1, R2 |

**Finding:** the prototype layout hides about **60-80%**, not about one third. The cause is a narrow arena (680 px)
and three wide central rocks (R1, R2 180 px; R5) that cast long wedges, because sight has no range limit. See open question 1.

Long lanes (Needles, Heavy Stroke lanes):
- Full-width horizontal bands: y 280..400, 480..560 (the main north cross-lane), 640..720, 800..920, and the spawn bands y < 220, y > 980.
- Full-height vertical slits: x 240..250 and 430..440 (between the clump ends and R1/R2 sides), plus the wall corridors x < 40. They are long but thin; Needle range (560 px) covers about half of them.

Blind corners (ambush and decoy reads):
1. **R1/R2 outer corners** (around (236, 400..480) and (444, 400..480), with mirrors): the shortest route from each spawn passes here, so this is the primary ambush.
2. **The R5 cross:** the four pockets where the y 480..560 and 640..720 lanes meet R5. They are short corners, and a Dash across the 150 px R3-R5 gap lands its decoy behind cover. This is the main decoy-read spot.
3. **Wall corridors behind R3/R4** (centre x 14..26, y 546..654): out of sight from nearly the whole centre; 12 px of clearance each side.
4. **Behind B1-B4 toward the walls and spawns** (for example (60, 250)): flanks onto the opponent's spawn band.

## 5. Burning Scroll shrink path

Shape: an **inset rectangle** with the arena's aspect ratio. The inset grows linearly from 0 at 20 s (`BURN_START_FRAMES`
1200) to its final value at 40 s (`BURN_FULL_FRAMES` 2400). The prototype uses inset = 0.226 x (W, H) (proto:158-160);
integerised here:

- Final inset (per arena, in the `.tres`): **(154, 271) px** -> final safe rect x 154..526, y 271..929 = 372 x 658 = 244 776 px^2 = **30.0%**. Symmetric about both axes (154 + 526 = 680, 271 + 929 = 1200).
- Inset at frame t: `final_inset_subpx * clamp(t - 1200, 0, 1200) / 1200` per axis, truncated. The same inset applies to both sides, so the shrink stays exactly symmetric.
- Lethal when the player **centre** leaves the safe rect (proto:160, 321). Needles also die on crossing it (proto:233).

| time | safe rect (px) | area |
|---|---|---|
| 20 s (f 1200) | 0..680 x 0..1200 | 100% |
| 30 s (f 1800) | 77..603 x 135..1065 | 59.9% |
| 40 s (f 2400) | 154..526 x 271..929 | 30.0% |

What burns:
- R3/R4 are entered at 25.2 s and fully burnt at 39.5 s.
- B1-B4 are entered at 31.7 s (x) and 36.2 s (y). At 40 s only a 9 px sliver (y 271..280) of each clump remains inside the safe rect, so the clumps are effectively burnt. The wall corridors become lethal at 21.8-23.4 s.
- **Kept:** R1, R5 and R2, a vertical column of cover in the final area with 80 px lanes between the rocks. Roughly half the final area is out of sight from a lane position: there is cover, but it is not a fortress (the side lanes x 168..236 / 444..512 stay open).

Trap check:
- The edges advance at 0.128 px/f (x) and 0.226 px/f (y), against 3 px/f running and 1.3 px/f creeping.
- No pocket is enclosed. The only narrow spaces, the wall corridors, open north and south, perpendicular to the advancing edge, with an exit at most 54 px away (18 f at run speed).
- Fire is one rectangle that nothing occludes, so no hiding spot is safe from it.

Round length: about 3 s of running to first contact through the centre; the burn forces the fight into the final
area at 40 s. The prototype stops shrinking at 30% and has no time limit, so a round can run past 45 s (open question 5).

## 6. Tuning proposals (do not edit `tuning.gd`; for game-designer / systems-designer)

| proposed constant | value | prototype source |
|---|---|---|
| `PLAYER_RADIUS_PX` | 14 | `R=14`, proto:136 |
| `RUN_SPEED_SUBPX` | 768 (3 px/f) | `RUN=3`, proto:138 |
| `CREEP_SPEED_SUBPX` | 333 (1.3 px/f is 332.8; rounded) | `WALK=1.3`, proto:138, 200 |
| `SLOW_SPEED_SUBPX` (moving while charging or holding Barrier) | 307 (1.2 px/f is 307.2) | `SLOW=1.2`, proto:202, 206 |
| `DASH_SPEED_SUBPX` | 3072 (12 px/f, 144 px over 12 f) | `DV=12`, proto:138, 207 |
| `NEEDLE_SPEED_SUBPX` / `NEEDLE_RANGE_PX` | 4864 (19 px/f) / 560 | `NV=19, NRANGE=560`, proto:138 |
| `STRIKE_RANGE_PX` | 62 (hit if centre within 62 + R) | `SR=62`, proto:138, 219 |

Existing constants agree: Heavy Stroke 150 x 36 (`HR=150, HW=18`); burn 1200/2400 f; 30% final area.
Per-arena values (size, obstacles, spawns, final burn inset) belong in `data/arenas/bamboo_grove.tres`, not `Tuning`.

## 7. Open questions and conflicts with PROJECT_CONTEXT

1. **Cover ratio conflict.** PROJECT_CONTEXT asks for about one third out of sight; the prototype layout hides about 60-80% (hand estimate).
   - Option A (recommended for P1.7): port as is to keep gate parity; measure exactly with a grid-sampling coverage test once sim line of sight exists (task 3); decide after playtests.
   - Option B: thin the cover now (for example narrow R1/R2 from 180 px or remove R5) and drift from the prototype.
   - Also clarify: is "one third" measured over the whole arena or over what is on screen? The prototype camera shows about 480 x 1020 px of world (proto:349, 351).
2. **Low vs tall edges.** The prototype has no tall obstacles: Strikes pass every obstacle (proto:216-229). Confirm that "all low" is intended for Bamboo Grove, and whether tall edges exist at all.
3. **Rock-heavy.** There are 5 rocks to 4 bamboo clumps, which fits the GDD's "dense bamboo" loosely. In the sim the kind is cosmetic (both block the same), so it only matters for art. Keep it as is?
4. **Camera and viewport.** The prototype view is portrait (720 x 1040 canvas, zoom 1.5, proto:136, 349); PROJECT_CONTEXT's viewport is 1280 x 720 landscape. At the same zoom the player sees about 853 x 706 px of world: wider than the arena and about 30% less ahead. The second point is recommended for the 3/4 view, and both need owner sign-off:
   - Zoom and framing (open question): the landscape viewport shows less of the arena ahead than the prototype did.
   - Recommendation: rotate player 1's camera 180 degrees, so that with point symmetry both players see the identical arena. Otherwise the 3/4 sprite occlusion differs for the north player.
5. **After 40 s.** The prototype holds the safe area at 30% indefinitely; the 20-45 s round target is not enforced. Continue shrinking, or something else? This decision belongs to systems-designer and the owner.
6. **Line-of-sight model** (for gameplay-programmer, task 3). The prototype samples rays every 10 px against three target points (centre and +/- 0.8R, proto:153-155). The sim should use an exact integer segment-vs-rect test, with rect edges not blocking, to keep the slits and corner behaviour in this document.

## 8. Owner decisions (2026-12-09)

Approved: port the prototype layout as-is.
1. Cover: keep the prototype's cover; measure the hidden share once line of sight exists (P1.16)
   and revisit only if play shows a problem.
2. All obstacles are low, as in the prototype.
3. The rock/bamboo mix stays (kind affects art only).
5. The safe area holds at 30% after 40 s, as in the prototype.
6. Line of sight uses the exact integer segment-vs-rectangle test.
4. Camera orientation (portrait vs the 1280 x 720 landscape viewport, and rotating player 1's view)
   is still open: decided before P1.21, the view step. The arena itself does not depend on it.
