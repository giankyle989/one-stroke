---
name: cut
description: "Propose what to cut or defer to finish the current One Stroke phase, plus a polish list; the owner picks every cut."
argument-hint: "[phase number | none for the current phase]"
user-invocable: true
allowed-tools: Read, Glob, Grep, Bash(git log *), Bash(git status *), Bash(powershell -NoProfile -ExecutionPolicy Bypass -File tools/check.ps1*)
model: sonnet
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# Cut

Finishing is choosing what not to build. `/cut` reads what exists, proposes cuts with a reason taken from it, and keeps a polish list. The owner picks every cut and every date; nothing is cut without their pick. Use it when asked what to cut, how to finish a phase, or for a polish list. For drift against the plan use `/scope-check`; for a pre-commit verdict use the `scope-reviewer` agent.

By default it reports in the reply. Edit `docs/PROJECT_CONTEXT.md` or `docs/ROADMAP.md` (move an item to a "Deferred" note or out of the phase) or write `docs/reports/polish-list.md` only when the owner picks and asks. Follow `CLAUDE.md` for commits.

## 1. Read what exists

- `docs/PROJECT_CONTEXT.md`: pillars, Fixed decisions, the Phases table and gates, "Current phase" task list, Out of scope. `docs/ROADMAP.md`: the current phase's steps and which are ticked.
- Build state: which steps are done (`git log --oneline`, files in `scripts/sim/`, `scripts/net/`, `scenes/`, `data/`, `tests/`), and `tools/check.ps1` status if the owner wants a fresh run.
- Open bugs and tech debt (`docs/bugs/`, `docs/tech-debt-register.md`), playtest reports and network measurements (rollback counts, desyncs) in `docs/reports/`.
- Item status: Built (done and tested), In progress, Not yet.

If PROJECT_CONTEXT has no task list for the phase, the result is `NOT ASSESSED`; name the missing input.

## 2. Propose, in this order, each with a reason from what exists

1. A Not-yet item that Out of scope or a Fixed decision already rules out.
2. A Built item that is failing its check or a playtest (offer: cut it, or put it on the polish list).
3. A Not-yet item that no pillar, no phase gate and no fixed decision needs. The four pillars (skill is the only advantage; every death is readable; acting reveals you; fast to learn, deep to master) and the phase gate are the filter: if the gate cannot pass without it, it stays. Phase 1's gate needs the owner's side-by-side sign-off against the prototype and a first-to-5 two-PC Steam P2P match with no desync.
4. Breadth or polish ahead of the phase gate: final art, music, extra arenas (Moon Bridge, Paper House), cosmetics, store page, anti-cheat, menus beyond what the gate needs in Phase 1.

Never propose cutting: any of the four actions or movement, Ink, the counter for any action, line of sight, Splash Reveal, Brush Decoy, Reflect, the Burning Scroll, a tell or its audio cue, determinism (save/load/checksum coverage and tests), rollback and desync detection, or anything the owner has marked as must-keep. The owner can still name any item.

For each proposal state the cost saved (use `/estimate` ranges) and the risk of cutting. Stage later-phase items as Deferred, not deleted.

## 3. Polish list

Rows come from what exists, never invented: failing checks, bugs, playtest pain points, measured rollback or desync problems, items the owner adds. Each row ends `from: <source and date>`. Rows about a cut item go away with it. Tick rows whose source now passes. Feel items are the owner's verdict; never mark one as "feels right".

## 4. Dates (only if the owner has a target)

This is a solo project with no committed dates. If the owner names a target, such as the Steam Playtest or a Next Fest, propose a feature freeze about 70% of the way from today to it: from then on only polish and fixes. Say it is advisory; nothing enforces it.

## 5. Present and pick

```
/cut - phase <n> - <phase name>
Cut or defer? You pick; nothing is cut without your pick.
 1. [ ] <item> - <reason> - saves ~<days> - risk <low/med/high>
Staying: <n> built, <n> in progress, never offered: the four actions, the signature mechanics, tells, determinism and desync detection
Polish: <n> rows from <sources>
Dates: target <date> / freeze <date>   (omit if none)
Would write: <files, if any>
```

Ask which to cut ("pick none to cut nothing"). Then, on the owner's yes, make the edits (PROJECT_CONTEXT or ROADMAP deferral notes, polish list) and say what was written. "Bring back <item>" reverses a cut. A cut item already built stays in the game until the owner says to take it out, as an ordinary change.

## 6. Next

Build what is left before the gate, in ROADMAP order, one feature per step, and work down the polish list. If a cut is a decision future sessions might reverse, record it in a new ADR in the same commit.
