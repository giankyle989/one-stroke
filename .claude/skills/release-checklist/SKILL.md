---
name: release-checklist
description: Generate a pre-release checklist (build verification, quality gates, netcode health, Steam depots and Playtest, store metadata) for a One Stroke build such as the Phase 1 two-PC build, the Steam Playtest or the free-to-play launch.
argument-hint: "[version or target: slice | playtest | launch]"
user-invocable: true
allowed-tools: Read, Glob, Grep, Write, Bash(powershell -NoProfile -ExecutionPolicy Bypass -File tools/check.ps1*), Bash(git status *), Bash(git log *), Bash(git tag --list*)
model: sonnet
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# Release Checklist

Scope the list to what this build is. Dumping every item trains the reader to skip the list. Follow `CLAUDE.md`; edit only files the task needs. The owner makes the go/no-go call; never claim the game "feels ready". Network quality is measured: report rollback counts, desyncs and latency figures, not impressions.

## Scope first

Read `docs/PROJECT_CONTEXT.md`: platform (Steam, Windows first), the "Phases" table with each gate, and "Out of scope". Items for phases not yet reached are out of scope: say so instead of listing them unchecked.

- `slice` (Phase 1 gate): Windows build run on two PCs over Steam P2P through Spacewar (app 480). No store page, no depots, no anti-cheat, no cosmetics.
- `playtest` (Phase 2): free Steam Playtest under the game's own app ID. Store page, depots and branches, Easy Anti-Cheat in P2P mode, random match and invites.
- `launch` (Phase 3): free-to-play release. Three arenas, Practice drills, cosmetics through Steam Inventory.

If the target is unclear, ask once. If PROJECT_CONTEXT does not settle an item for the target (Linux, Steam Deck, macOS are "later"), mark it `NOT ASSESSED - not decided` rather than inventing it. No console or mobile rows.

## Evidence rules

State the denominator with every count: `scanned N files: M TODO, M FIXME, M HACK`. A bare `0` is ambiguous (nothing found vs nothing to search). With no files, `NOT ASSESSED - no source files found`. An item nobody could check is `- [?]` ("not assessed: the input was absent"), not `- [ ]` (work remains). Never tick from assumption.

## Gather

1. Run `powershell -NoProfile -ExecutionPolicy Bypass -File tools/check.ps1` for the real gate result (godot, compile, lint, magic-numbers, determinism, tests, boot). Report each stage. If you could not run it, `NOT ASSESSED`.
2. Grep `scripts/`, `scenes/`, `tests/` for `TODO`, `FIXME`, `HACK`, stray `print(`, `placeholder`, `temp_`, debug flags, simulated-latency or debug-desync switches left on.
3. Open bugs: Glob `docs/reports/bug-*` if bug reports exist and read their severity and status lines; open means not closed or verified fixed. No records: `NOT ASSESSED - no bug records` (never zero).
4. `git status --porcelain` clean? Tag or commit the build is made from? (`git log -1`, `git tag`.)
5. Read `project.godot` and `export_presets.cfg` if present: version string, Windows export preset, icon, window settings (1280x720 base, stretch `canvas_items`, aspect `expand`, linear filter, Compatibility renderer), GodotSteam present and the app ID it uses. No preset: `NOT ASSESSED - no export preset`.

## Checklist

```
## Release Checklist: <version/target> - Windows - Steam
Generated: <date>

### Codebase health
- Scanned N files; TODO, FIXME, HACK counts (list all FIXME and HACK)
- tools/check.ps1: each stage pass/fail

### Build verification
- [ ] Clean Windows export from a clean tree at the tagged commit
- [ ] Exported build boots to the main menu, no errors in the log
- [ ] Version string set and matches the tag; both peers refuse a match on a version mismatch
- [ ] All data (data/arenas/*.tres) loads in the exported build; no missing resource paths
- [ ] Build size within budget (if one is stated)
- [ ] Placeholder shapes replaced where the target requires; THIRD_PARTY_NOTICES.md covers GodotSteam, GUT and any bought audio or fonts

### Quality gates
- Open bugs: N S1, N S2, N S3, or NOT ASSESSED
- [ ] Zero open S1 (crash, desync, softlock, wrong hit or trade resolution)
- [ ] S2/S3 listed in Rationale as risks unless the owner requires zero
- [ ] Owner has played a full first-to-5 match on the exported build
- [ ] Timing comes from the simulation frame counter only: verify at 60 Hz and at the monitor's refresh rate (144 Hz)
- [ ] No regression: tests for each fixed bug and desync exist (GUT); `/determinism-check` PASS
- [ ] Performance: stable frame rate on the owner's minimum target hardware (no number invented; ask for the target); re-simulating MAX_ROLLBACK_FRAMES fits in one frame

### Netcode (measured, every target)
- [ ] Two-PC first-to-5 match over Steam P2P with no desync (Phase 1 gate)
- [ ] Rollback counts, max rollback depth, checksum mismatches and round-trip latency recorded per match
- [ ] Behavior tested at 60-150 ms simulated latency and with packet loss; disconnect handled (10 s reconnect window, then loss)
- [ ] Soak result (`/soak-test`) with checksum stability and memory: PASS or listed as risk

### Content complete (per target's phase row)
- [ ] Arenas match the target (slice and playtest: Bamboo Grove; launch: Bamboo Grove, Moon Bridge, Paper House)
- [ ] Every action shows its tell and plays its sound cue; accent colours and the white timing flash unchanged
- [ ] All player-facing text proofread
- [ ] Credits and third-party attributions complete

### Windows device
- [ ] Keyboard and mouse fully usable; controllers (Xbox, PlayStation, generic) incl. menus and lobby
- [ ] Windowed, fullscreen and resolution scaling at 1080p, 1440p, 4K, ultrawide (keep aspect, expand)
- [ ] Settings save and load; input rebinding if offered; colour-blind accent option (GDD 6.5)

### Steam (playtest and launch only; slice uses Spacewar 480)
- [ ] App ID set to the game's own (not 480) in the export
- [ ] Depots built and uploaded with SteamPipe; build set live on the right branch; installs cleanly from a fresh account
- [ ] Steam Playtest app configured (access, signup limits) for `playtest`
- [ ] Lobbies (region filter), friend invites and Steam Datagram Relay tested between two accounts on different networks
- [ ] Easy Anti-Cheat in P2P mode integrated and tested (Phase 2 onward)
- [ ] Store page: capsule art, trailer, screenshots, short and long descriptions, system requirements, content descriptors, free-to-play tag
- [ ] Steam Inventory item definitions and Item Store (launch only); no paid random items
- [ ] Steam content and microtransaction rules reviewed

### Legal and launch (launch)
- [ ] EULA and privacy policy (Steam ID, match reports, crash logs if collected)
- [ ] Third-party licenses (Godot, GodotSteam, EOS plugin, GUT, fonts, music, SFX)
- [ ] Day-one patch plan, rollback plan, patch notes drafted (`/patch-notes`, `/write-changelog`)

### Go / No-Go: READY / NOT ASSESSED / NOT READY
First match wins: NOT READY if any blocking item fails; else NOT ASSESSED if any section or item is `[?]` (name each); else READY. Never bury a blocker behind NOT ASSESSED.
Rationale: blockers, risks, what remains.
Sign-off: owner.
```

Present item counts and blockers, then ask whether to save. Write only with a yes, to `docs/reports/release-checklist-<version>.md`. Next: `/write-changelog`, `/patch-notes`, then `/launch-checklist` for the launch.
