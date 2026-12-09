---
name: launch-checklist
description: Generate a full launch-readiness checklist for One Stroke's free-to-play Steam launch (code, netcode, content, QA, Steam, legal, community, day-one plan) with owner go/no-go, or a dry run.
argument-hint: "[launch date | dry-run]"
user-invocable: true
disable-model-invocation: true
allowed-tools: Read, Glob, Grep, Write, Bash(powershell -NoProfile -ExecutionPolicy Bypass -File tools/check.ps1*), Bash(git status *), Bash(git log *), Bash(git tag --list*)
model: sonnet
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# Launch Checklist

Broader than `/release-checklist`, which covers build and store items for one build; run that first and do not repeat its rows here: reference its result. This one covers the people and day-one side for the free-to-play launch (Phase 3, or the Phase 2 Steam Playtest if asked). One owner; no teams, on-call rotations or moderation staff. No game servers at launch: matches are P2P over Steam Datagram Relay, lobbies and cosmetics are Steam services. Follow `CLAUDE.md`; the owner decides go/no-go. Never claim the game feels ready.

## Scope

Read `docs/PROJECT_CONTEXT.md`: Steam on PC, Windows first (Linux, Steam Deck, macOS later), 1v1 P2P with deterministic rollback, cosmetics only through Steam Inventory, Easy Anti-Cheat in P2P mode from Phase 2, phases and gates. Skip anything for dedicated servers, Ranked Duel, Pairs, auto-scaling, console or mobile (out of scope or Phase 4). Items for a phase not yet reached in the plan are `NOT ASSESSED - phase <n> not started`. Dry-run: generate the checklist, write nothing, ask nothing, status NOT ASSESSED. No argument: target date is `not set`.

## Evidence rules

Every scan states its denominator (`scanned N files, M hits` or `NOT ASSESSED - <reason>`); a bare 0 or tick is not a result. Items nobody could check are `- [?]` ("not assessed: input absent"), distinct from `- [ ]` (work remains). Network items need measured numbers (rollbacks, desyncs, latency); impressions do not tick them.

## Gather

1. Latest `/release-checklist` report in `docs/reports/`, if any.
2. `tools/check.ps1` result (run it); `git status`, last tag.
3. Grep `scripts/`, `scenes/`, `data/` for `TODO`, `FIXME`, `HACK`, `print(`, `placeholder`, `temp_`, debug flags, Spacewar app ID 480 or other dev values, simulated-latency toggles left on.
4. Bug reports in `docs/bugs/` (open S1, S2, any desync), playtest and network reports in `docs/reports/`.

## Checklist

1. **Code**: clean tagged build; `tools/check.ps1` green (including determinism and magic-number stages); zero FIXME; each HACK justified; no debug output, dev flags or Spacewar app ID; Windows export boots; GUT tests all pass.
2. **Netcode and integrity**: zero open desync bugs; two-PC matches across regions at 60-150 ms with rollback counts, max rollback depth and desync count recorded (GDD 10); checksum mismatch ends the match and flags it; disconnect counts as a loss after the 10 s reconnection window; Easy Anti-Cheat in P2P mode integrated and tested; both peers report results and mismatches are discarded; no credentials or keys in the repo (run `security-audit` if available).
3. **Content**: no placeholder art or audio; three launch arenas (Bamboo Grove, Moon Bridge, Paper House) mirror-symmetric with no spawn sight line; Practice with the bot and Reflect/Dash drills; every action's tell readable with its audio cue; reserved colours (player accents, white timing flash) untouched by every cosmetic; credits complete; text proofread; localization status noted if relevant.
4. **QA**: full regression passed; zero open S1; S2 either zero or documented exceptions; the owner played full first-to-5 matches online and against the bot; soak test passed if one exists; edge cases (window loses focus, alt-tab, controller unplugged mid-round, resolution change, 60/144/240 Hz monitors giving identical sim timing, Steam overlay open mid-round, lobby host leaving).
5. **Steam**: Steamworks app (not Spacewar) configured; store page final (capsule, trailer, screenshots, descriptions, system requirements, tags, free-to-play flag); depot installs from a fresh account; lobbies filtered by region and friend invites work; Steam Inventory item definitions and Item Store live, no loot boxes, nothing that affects play; content survey and age rating (no gore); achievements and mastery stats if planned; Playtest history; Deck compatibility only if targeted.
6. **Legal**: EULA and privacy policy (anti-cheat and match reports collect data: state what and where); third-party licences (GUT, GodotSteam, EOS plugin, fonts, audio) in `THIRD_PARTY_NOTICES.md` and credits; trademark and store-name check on the title (GDD 10); paid random items absent (PEGI, Brazil); GDPR/CCPA for any data collected.
7. **Community and marketing**: launch trailer, press and creator outreach, launch-day post, social posts, Steam news post, known-issues/FAQ, support contact, how players report cheaters, patch notes for launch (`/patch-notes`).
8. **Day-one plan**: day-one patch ready if needed; hotfix path from commit to Steam depot tested and timed; rollback plan for a bad build (a sim change splits peers on different builds: version check in lobbies); who watches reviews, crash reports, desync reports and forums during the first 72 hours (the owner, said plainly); what is a launch-day stop-ship (any reproducible desync, matchmaking down, a cosmetic that affects play).
9. **Accessibility**: remapping for keyboard and controller, colour-blind accent options, every visual tell paired with an audio cue, flash reduction that keeps timing information, text size.

## Confirm what only the owner can

Many items cannot be settled from the repo (Steam page, EULA, keys, pricing, anti-cheat sign-off). For each section ask once, listing numbered unsettled items; answers are yes / no / not yet / N/A. Yes ticks `- [x]` "(confirmed by the owner)"; no and not yet go to Blocking (or Conditional if a workaround or accepted risk is named); N/A is `- N/A` and leaves the status; unanswered items stay unconfirmed and are named. Never answer for the owner. Dry-run skips this.

## Go / No-Go

```
Overall Status: READY / CONDITIONAL / NOT ASSESSED / NOT READY
```

First match wins: NOT READY if Blocking Items is non-empty; else NOT ASSESSED if any `[?]`, any section not assessed or any item unconfirmed (name each); else CONDITIONAL if Conditional Items is non-empty; else READY. Blocking: every failed check with no workaround and no accepted risk. Conditional: shortfalls with a named workaround or an owner-accepted risk. Sign-off: the owner.

Present summary (status, item count, blocking, conditional, not-assessed). Unless dry-run, ask whether to save, then write `docs/reports/launch-checklist-<date>.md`. Create nothing before the yes. Next: confirm `/release-checklist` and gates pass, then launch.
