---
name: patch-notes
description: Turn the changelog or git history for a One Stroke version into player-facing patch notes (Steam news post) in brief, detailed or full style.
argument-hint: "[version] [--style brief|detailed|full]"
user-invocable: true
allowed-tools: Read, Glob, Grep, Write, Bash(git log *), Bash(git tag --list*), Bash(git diff *)
model: sonnet
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# Patch Notes

Translates developer changes into player language. Follow `CLAUDE.md`; edit only files the task needs. Never claim a change "feels" better; state what changed. Network changes are stated with measured numbers, not impressions.

## Provenance check (before reading history)

Sample `git log --oneline -20`. If empty or unavailable, skip this check and use the no-data stop in Gather. Classify each commit in the range: **Game** (duel rules, frame data, Ink, sight and reveal, decoy, Burning Scroll, arenas, netcode behaviour players notice, matchmaking and invites, Practice and the bot, cosmetics, art, audio, UI, balance, or bugs in those), **Tooling** (`tools/`, `.claude/`, `.githooks/`, `CLAUDE.md`, docs, ADRs, tests-only, lint, check scripts), **Unclear** (counts as tooling). At least one Game commit: proceed using only Game commits and say "N of M used". Zero: stop with `BLOCKED` and "0 of M commits change the game; they describe <what>". Tooling commits rendered as player copy read as real changes ("determinism check fixture" becomes "fixed desyncs"): fluent, plausible and false. Do not do that. Game commits should name systems that exist in `scripts/`, `data/` or PROJECT_CONTEXT; otherwise stop.

## Arguments

`version` (ask if missing); `--style` brief (bullets), detailed (default, with context), full (adds developer commentary).

## Gather

- Entry for the version in `docs/CHANGELOG.md` (from `/write-changelog`).
- Fallback: `git log` between the previous tag and the target.
- Tuning and data diffs for before/after numbers (`git diff <range> -- scripts/tuning.gd data`); convert frames to frames and milliseconds at 60 f/s (8f = 133 ms). Unverified numbers are labeled so.
- Bug records in `docs/bugs/` and network measurements in `docs/reports/` if any.
- No changelog entry and no usable git log: `BLOCKED`, "run `/write-changelog <version>` first".

## Tone and template

Look for tone guidance in `docs/PATCH-NOTES-STYLE.md` or a `docs/patch-notes-template.md`; if a template exists, use its structure and headers/footers and mention that it replaced `--style`. Otherwise: calm, precise, respectful of competitive players' skill; the voice of a solo dev; no hype. Use the game's terms (Strike, Heavy Stroke, Ink Needle, Barrier, Reflect, Dash, Ink, Brush Decoy, Splash Reveal, Burning Scroll, trade).

## Categorize and translate

Categories: New Content (arenas, Practice drills, cosmetics, modes), Gameplay Changes (frame data, Ink, rules, balance), Netcode and Matchmaking (rollback, input delay, desync handling, lobbies, invites, regions), Quality of Life (UI, controller, remapping, accessibility, settings), Bug Fixes (by area: duel, netcode, matchmaking, Practice, UI, audio), Performance, Known Issues. Translate: "Refactored hit resolution" becomes "Hits on the same frame now always resolve as a trade" only if behaviour truly changed; internal-only changes are dropped and listed for the owner's review. Keep exact numbers for balance ("Heavy Stroke recovery 30f -> 34f (500 ms -> 567 ms)"; "Ink regen every 2.5 s -> 2.2 s"). Both players always get the same change; never phrase a change as favouring a side. Describe symptoms, not causes ("Fixed a Reflect not registering when the Needle hit on the last frame of the window"). Cosmetics notes must state they do not affect play.

## Styles

Brief: `# Patch <version> - <title>` then New, Changes, Netcode, Fixes, Known Issues bullets.
Detailed: title and date; Highlights (1-2 sentences); New Content (a short paragraph per feature); Gameplay Changes with a table (Change, Before, After, Reason); Netcode and Matchmaking; Quality of Life; Bug Fixes by area; Performance; Known Issues with workarounds. Note that both players need the same version to match.
Full: Detailed plus Developer Commentary in first person, only from reasons the owner or ADRs stated (never invent intent).

## Review pass

No internal jargon, file names, ticket ids or ADR numbers; balance changes carry before/after in frames and ms; fixes describe player experience; tone consistent; no claim about feel; no netcode claim without a measurement behind it.

## Save

Show the notes with counts per category and the internal changes you left out. Ask: "May I write these to `docs/patch-notes/<version>.md`?" Write only on yes. Verdict `COMPLETE` (saved or shown). Next: `/release-checklist` before publishing; the owner posts them (Steam news, Playtest announcement), never you.
