---
name: localize
description: Prepare and check One Stroke localization (scan hardcoded UI strings, extract a Godot translation table, validate, status, translator brief, cultural review, string freeze, QA) when localization is in scope.
argument-hint: "[scan|extract|validate|status|brief|cultural-review|freeze|qa|rtl-check]"
user-invocable: true
allowed-tools: Read, Glob, Grep, Write, Edit
model: sonnet
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# Localization

Making the game read natively in other languages: string extraction and readiness first, translation second. No subcommand: print the mode list and stop (`FAIL - missing subcommand`). Follow `CLAUDE.md`; edit only files the task needs; refuse anything on PROJECT_CONTEXT's "Out of scope" list. Check the Godot 4.7 docs for translation APIs; the model's knowledge may predate 4.7.

## Check scope first

Grep `docs/PROJECT_CONTEXT.md` and `docs/ROADMAP.md` for localization and languages. If they do not mention localization or place it in a later phase, say so in one line ("not in the current phase; running as readiness work only") and keep to `scan`, `extract` and `status`, which are cheap and stop new hardcoded strings from piling up. Do not translate or add languages the owner has not asked for.

## Godot conventions

- Source locale is English (`en`). Keep `tr("key")` or `Control` auto-translate with keys; message keys follow `<category>.<subcategory>.<name>` (`ui.match.round_won`, `ui.lobby.invite_friend`, `practice.drill.reflect.desc`).
- Table: one CSV or `.po` source under `data/translations/` (propose the path; check the repo first). Each entry carries a context note: screen, max characters, placeholder meaning. Do not hand-edit generated `.translation` files, and do not hand-edit `.tscn`/`.tres` beyond trivial changes; set text from code or the editor.
- Use named or ordered placeholders via `tr("...").format({score = ...})`, never string concatenation for sentences.
- View layer only. The sim (`scripts/sim/`) emits event ids and integers, never display text, and the net layer sends input frames, never text; text lives in views, `scripts/ui/` and data resources. If the sim holds a user-facing string, that is a layering bug to report.
- Steam-facing text (store page, achievements, Inventory item names and descriptions, rich presence, lobby error messages) is localized in Steamworks, not in the game table: list it separately.
- Content data (`data/**/*.tres` arena names, drill text, cosmetic names) is where strings may live: extract these too.

## Modes

**scan** (read-only). Grep `scripts/`, `scenes/`, `data/` for user-facing string literals not wrapped in `tr()`: `Label.text`, `Button.text`, round and match messages ("Round 3", "Trade - round replayed", "Desync - match ended"), lobby and invite prompts, connection and disconnect messages, Practice drill text, settings, arena names. Also: concatenated sentences, `%s`/`%d` where named placeholders fit, locale-blind number formatting, dates, text baked into textures in `art/`, layout that assumes left-to-right, plural or gender assumptions, hardcoded punctuation. Report file:line. If `scripts/` and `scenes/` hold no files, `NOT ASSESSED - no source to scan`, never zero hits.

**extract**. Compare the code and data strings against the existing table. Propose new keys with a context note (where, max characters, placeholder meaning, plurality). Show the diff of new entries only, then ask whether to write it. Write only the diff, never a full replacement. If a freeze is ACTIVE (see below), append the new keys to its Post-Freeze Changes and warn that these are freeze violations.

**validate** (read-only). Per locale: missing keys, placeholder mismatches (source has `{score}` and translation drops or adds one), length over the recorded limit, plural-form count, orphaned keys (nothing references them), stale translations (source changed after), glyph coverage. Group by locale and severity. Important for this game: a brush-style display font may not cover CJK, Cyrillic or diacritics; each target script needs a covering font that keeps the sumi-e look. Flag as BLOCKING if uncertain.

**status** (read-only). Count strings per locale: translated, missing, stale, coverage. Every cell is counted from the table; never pre-fill the source row as 100%. With no table: `NOT ASSESSED - no string table found`. Also list hardcoded strings (from scan), over-limit strings, placeholder mismatches, orphans, freeze violations.

**brief**. Translator context document per locale: game overview (a free-to-play 1v1 duel where every hit is lethal, painted as a living sumi-e scroll), tone (calm, spare, focused; the calm master, not trash talk), player address, do-not-translate list (game name, Steam terms), a glossary of game terms (Strike, Heavy Stroke, Ink Needle, Barrier, Reflect, Dash, Ink, Splash Reveal, Brush Decoy, Burning Scroll, trade, round, desync) and arena names with notes, placeholder reference, character limits (the viewport is 1280x720; where no limit is recorded, aim within +30% of English length), delivery format. Source facts only from PROJECT_CONTEXT, the GDD and data; leave contact blank. Ask before writing `docs/reports/translator-brief-<locale>-YYYY-MM-DD.md`.

**cultural-review**. Audit the English source and art for each target locale. This game's theme (East Asian ink painting, brush, bamboo, scrolls) needs care: whether any calligraphy or kanji shown is correct and means what is intended, respectful use of religious or ceremonial imagery, accurate romanization, not flattening Japanese and Chinese ink traditions into one, plus the standard checks: symbols and gestures, colours (white for mourning, red for danger vs luck, vermilion seals), numbers (4 and 9), idioms, violence ratings (the kill split and ink bleed read as non-gore for DE, AU, CN?), names. Table: finding, locales, severity (BLOCKING / ADVISORY / NOTE), action. Ask before writing `docs/reports/cultural-review-YYYY-MM-DD.md`.

**freeze**. Source strings are locked so translators do not chase a moving target. Check `docs/reports/freeze-status.md`. If ACTIVE, report violations since. Otherwise show the pre-freeze checklist (all screens implemented, all text final, `/localize scan` zero hardcoded, source placeholders valid, store, achievement and Inventory strings final), and ask the owner whether to call it. On yes, write `docs/reports/freeze-status.md` (Status ACTIVE, date, string count). `freeze lift` asks first, sets LIFTED with reason and date, and warns that modified strings need retranslation.

**qa**. Run only for locales with delivered translations. Checks: every string displays without truncation or encoding corruption; UI overflow at 1280x720 in every screen (HUD, round and match messages, lobby, invite, settings, Practice); context accuracy on a sample of strings in-game; BLOCKING cultural items resolved; Steam store, achievement and Inventory text and age-rating text. A playthrough is the owner's job: list what to try and have the owner report back. Verdict per locale, first match wins: FAIL (any open BLOCKING), else NOT ASSESSED (any check could not run: a locale nobody played in-game cannot pass on the tables alone; name each), else PASS WITH CONDITIONS, else PASS. Findings table with IDs `LOC-001`, area, severity, status. Ask before writing `docs/reports/loc-qa-<locale>-YYYY-MM-DD.md`.

**rtl-check**. Only if the owner targets Arabic, Hebrew, Persian or Urdu. Check `Control.layout_direction` use, mirrored HUD (Ink pips, round score), font coverage and ligatures, concatenation order, directional icons. BLOCKING if unreadable, ADVISORY if cosmetic. Retrofitting RTL is expensive, so say that.

Dropped: a voice-over pipeline. PROJECT_CONTEXT lists no voiced dialogue, and story content is out of scope. If VO is added later, recreate that mode.

## Rules

- English is always the source.
- Never edit translation files directly; show diffs first. Every entry has a context note and a character limit (enforced in validate).
- Freeze before sending strings out. Cultural review before selling in a locale.
- Do not let text drive timing: no gameplay duration may depend on string length or text animation, and the sim never reads locale.
- Workflow: scan, extract, freeze, brief, [translators], validate, cultural-review, qa. After qa passes, attach the report paths to `/release-checklist`.
