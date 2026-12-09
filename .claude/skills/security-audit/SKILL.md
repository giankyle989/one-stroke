---
name: security-audit
description: Audit the One Stroke build for peer-to-peer trust, malformed network input, Steam lobby data, unsafe resource and settings loading, data exposure and addon supply chain before a public release.
argument-hint: "[full | net | local | quick]"
allowed-tools: Read, Glob, Grep, Write, Agent
model: sonnet
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# Security Audit

One Stroke is a 1v1 peer-to-peer duel on Steam: both clients run the same deterministic simulation and exchange inputs only, over Steam Networking Sockets and Steam Datagram Relay (no game servers). The surface: packets from the other peer (input frames, checksums, handshake), Steam lobby metadata and invites, local files (settings, any replay or report data), resource loading, anything shipped in the build, vendored addons (GodotSteam, GUT, later the EOS plugin), and Steam Inventory (Phase 3). The other peer is untrusted: the audit protects against a hostile or buggy peer crashing the game, desyncing it on purpose without detection, or deciding outcomes, and against leaking secrets.

Run before a public release (the Steam Playtest in Phase 2, launch in Phase 3), after any code in `scripts/net/` or that reads disk, and when a security bug is reported. If the current phase has no such code yet, say so; a scan over almost no code is `NOT ASSESSED`, never clean.

If the `security-engineer` agent can be started, delegate the scan to it with the scope, the engine (Godot 4.7, GDScript, GodotSteam), the categories below copied as written, and this severity table, and add no opinions of your own to the brief. If not, run the scan here and say so in the report.

## Scope

`full` (default), `net` (categories 1-3), `local` (categories 4-6), `quick` (HIGH and above only). Dedicated servers and Ranked are out of scope per PROJECT_CONTEXT: if server code appears, report it as a scope violation.

## Categories

**1. Peer input and packet handling (`scripts/net/`)**
- Every received packet is length-checked and type-checked before decoding; unknown message types are dropped, not crashing.
- Input frames are bounded: frame numbers within the rollback window (`Tuning.MAX_ROLLBACK_FRAMES`) of the current frame, movement and aim within `Tuning.AIM_DIRECTIONS`, button bits masked to known bits. A far-future or far-past frame cannot force unbounded buffering or a rollback beyond the limit.
- Decoding never uses `bytes_to_var` with objects allowed, `str_to_var` or anything that can instantiate objects. Prefer fixed binary layouts (`PackedByteArray.decode_*`) with explicit sizes.
- Rate limits: a flood of packets cannot stall the frame or grow memory without bound.
- The net layer never accepts an outcome from the peer (hit, round win, match result); outcomes come only from the local simulation (ARCHITECTURE: net never decides outcomes).

**2. Determinism as integrity**
- Checksums cover all simulation state (cross-check `determinism-check`); a tampered client must fail the checksum compare within `Tuning.CHECKSUM_INTERVAL_FRAMES`.
- A desync ends the match and is logged with frame, both checksums and the input history needed to replay it; it is not silently resynced from the peer's state.
- Disconnect and lag-switch handling: 10 s reconnection window, then a loss (GDD 8.5). Stalling input delivery cannot freeze the other player indefinitely.

**3. Steam lobbies, invites and identity**
- Lobby metadata and member data are strings from strangers: length-checked, never used in paths, never shown unescaped (BBCode in a `RichTextLabel`), never executed.
- Joining from an invite or lobby confirms the app ID and game version before starting a match.
- Steam IDs come from GodotSteam, never from packet contents. Player IP addresses stay hidden behind Steam Datagram Relay: flag any direct-IP fallback.

**4. Local files and resource loading**
- Settings and any local data load through `FileAccess` + `JSON.parse_string` with explicit field checks; bad, truncated or empty files fall back to defaults without crashing.
- `.tres` from `data/` are shipped content and trusted; `.tres`, `.tscn` or scripts loaded from `user://` or any user-writable path are not (they can run code). Flag any such load, including replays.
- `load()` or `preload` with a path built from external strings; `OS.execute`, `OS.shell_open`, `Expression` on external data.

Grep (Godot 4 names; `File.open` and `NetworkedMultiplayerPeer` are Godot 3 and match nothing, which would falsely read as clean): `FileAccess`, `JSON`, `parse_string`, `get_var`, `store_var`, `var_to_str`, `str_to_var`, `bytes_to_var`, `ResourceLoader`, `load(`, `DirAccess`, `user://`, `Steam.`, `sendMessageToUser`, `receiveMessagesOnChannel`, `getLobbyData`. Verify GodotSteam and Godot 4.7 API names against their docs; the model's knowledge may predate them.

**5. Data exposure**
- No Steam publisher Web API keys, EOS client secrets, tokens or credentials in the repo, `project.godot`, export presets, `steam_appid.txt` beyond the app ID, or `data/` (case-insensitive grep: `api[_-]?key`, `secret`, `password`, `token`, `private[_-]?key`, `BEGIN PRIVATE KEY`). Never include a found secret in the report; give file and line only.
- Debug output (`print(`), debug-only keys, desync-injection or latency-simulation switches and cheat shortcuts in a release build; error messages exposing local paths. Export presets exclude `tests/`, `tools/`, `docs/`, `.githooks/`, `addons/gut/`.
- Developer paths such as `C:\Users\<name>` in committed files.

**6. Cheats and dependencies**
- Map hacks (reading the hidden opponent's position from memory) are a known P2P trade-off (GDD 8.5): Accepted Risk until Easy Anti-Cheat lands in Phase 2. Never promise client-side detection beyond what EAC provides.
- Glob `addons/`: list each (GodotSteam, GUT 9.7.1 dev-only, EOS plugin when added) with version and source. Check vendored code for `OS.execute`, unexpected network calls or other surprises; known CVEs need a web check, so mark that column `NOT ASSESSED` if you did not check. Also list `gdtoolkit` 4.5.0 as a dev dependency only.

## Severity

| Level | Definition |
|---|---|
| CRITICAL | Code execution from a peer packet, lobby data or user-writable file; committed credentials; peer can decide outcomes |
| HIGH | Crafted packet crashes or freezes the other client, undetected desync, unbounded memory from peer input, unsafe resource loading, secrets in the build |
| MEDIUM | Missing validation with limited impact, information disclosure, debug features in release |
| LOW | Hardening only, no direct exploit |

Status: Open, Accepted Risk, Out of Scope.

## Report

```markdown
# Security Audit - <date> - <scope>
Audited by: security-engineer via /security-audit | this session (reason)
Files scanned: N source, N data/config
| Severity | Count | Fix before release |
Release recommendation: NOT ASSESSED | CLEAR TO SHIP | FIX BEFORE SHIPPING | DO NOT SHIP
## Findings
### SEC-001: <title>
Category, file:line, description, attack scenario (a hostile peer, a crafted lobby or a corrupt file), remediation, effort
## Accepted Risk
## Dependency inventory
| Addon | Version | Source | Known CVEs |
## Remediation order
```

Recommendation, first match wins: **DO NOT SHIP** (open CRITICAL); **FIX BEFORE SHIPPING** (open HIGH); **NOT ASSESSED** (too little code to audit, an unsourced API name, or a category not scanned; it ranks below the failure values and above CLEAR); **CLEAR TO SHIP** (no open CRITICAL or HIGH). A zero-hit grep for an API name that does not exist is not a clean result: say which names were checked.

Present the executive summary and CRITICAL/HIGH findings in chat. Write `docs/reports/security-audit-YYYY-MM-DD-<scope>.md` only when asked. Fixes follow the `CLAUDE.md` workflow, with a failing test first for sim or packet-decoding code. After remediation, re-run `security-audit quick`. This is not a penetration test.
