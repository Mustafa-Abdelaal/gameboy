# Instructions helpers follow: what is wrong in them

> **Read this first.** Apply part 1 when `work/check` joins main. In part 2 the three worst are: the data recipe names a folder and a
> data type that no longer exist, one skill still says new game systems are frozen, and the handoff's film time limit cuts off good films.

Words used here. A **skill** is a written manual a helper follows (`.claude/skills/<name>/SKILL.md`). The **memory guard**
(`tools/heavy.sh`) makes heavy programs wait until the PC has memory for them. The **full check** (`tools/verify.sh`, or
`tools/test.sh` with no file named) runs every automated test. An **exit code** is the number a command ends with to say how it went.
A **work folder** is a helper's own copy of the project under `/home/mustafa/gameboy-work/`.

## Part 1: wrong after the memory guard change

The change makes the guard refuse a full check started from a work folder, with exit code 77. `work/check` already updates
`docs/helper-brief.md` (the rules every helper follows) and most of `docs/testing.md`, so only what it misses is listed.
Line numbers are from main; match on the quoted words. "Refused" only happens when the command goes through the guard; without it
the full check would still run and block every other helper.

**Shared replacement, called CHECK below:** "Run the tests of what you changed, in one call:
`tools/heavy.sh tools/test.sh res://tests/...`, plus the content check
`tools/heavy.sh tools/godot.sh headless --script res://tools/validate_content.gd`. Never the full check from a work folder (the guard
refuses it, exit code 77); the coordinator runs it in the main folder."

| File and line | Now | Replace with |
|---|---|---|
| `.claude/skills/animate-character/SKILL.md:67` (skill for one new animation) | "Then run `tools/verify.sh`." | CHECK |
| `.claude/skills/character-pipeline/SKILL.md:94` (skill that makes a new model game-ready) | "9. Run `tools/verify.sh`. It must print `RESULT: PASSED`. If it fails once with a Godot flake, run it once more." | "9." then CHECK. "If it fails once with a Godot flake (a failure that goes away on a second run), run it once more." |
| `.claude/skills/character-pipeline/SKILL.md:123` | "sheets looked at, `verify.sh` says PASSED, report written." | "sheets looked at, your tests and the content check pass, report written." |
| `.claude/skills/hsr-character-import/SKILL.md:222` (skill that imports a Star Rail character) | "1. `tools/verify.sh` (the content validator checks the preset against the model's meshes and head bone)." | "1. The content check (`tools/heavy.sh tools/godot.sh headless --script res://tools/validate_content.gd`; it checks the preset against the model's meshes and head bone)." |
| `.claude/skills/hsr-character-import/SKILL.md:232` | "5. `tools/verify.sh`. Failures can come from other people's uncommitted content edits (a squad or multiplier change)." | "5." then CHECK, keeping the sentence about other people's edits. |
| `.claude/skills/production-director/SKILL.md:35` (skill for taking a piece from idea to finished) | "**Done means:** `tools/verify.sh` passes," | "**Done means:** your tests and the content check pass (the coordinator runs the full check after the join)," |
| `.claude/skills/production-director/SKILL.md:65` | "5. Run `tools/verify.sh`. It must say `RESULT: PASSED`." | "5." then CHECK |
| `.claude/skills/route/SKILL.md:165` (skill that hands one slice of work to agents; runs in the main folder) | "`test-runner` runs `tools/verify.sh`." | "`test-runner` runs `tools/heavy.sh tools/verify.sh` in the main folder (refused in a work folder)." |
| `.claude/skills/night/SKILL.md:110` (the coordinator's manual) | "Exit 124: a film ran too long; find out why first." | "Exit 124: a film ran too long; find out why first. Exit 77: refused, a full check was started in a work folder; run chosen test files there." |
| `.claude/skills/night/SKILL.md:138` | "Run its tests (in its folder, through `tools/heavy.sh`)." | "Run the test files its changes touch (in its folder, through `tools/heavy.sh`; never a full check there)." |
| `.claude/skills/night/SKILL.md:147` | "One full check, `tools/verify.sh`, through `tools/heavy.sh`." | "One full check, `tools/heavy.sh tools/verify.sh`, from the main folder." |
| `.claude/skills/godot-cli/SKILL.md`, new bullet before line 35 (skill about running Godot from the command line) | (nothing about the guard) | "Start all of these through `tools/heavy.sh`. In a work folder run only chosen test files: a full check there is refused (exit 77). Exit 75: busy, try again. Exit 76: stopped for memory, run again alone." |
| `docs/testing.md:3` | "One command runs every automated check: `tools/verify.sh`." | "One command runs every automated check: `tools/verify.sh`, run in the main folder only (a work folder runs chosen test files)." |
| `docs/testing.md:42` | "`tools/test.sh` with no argument runs the test files in up to 4 Godot processes" | "`tools/test.sh` with no argument (main folder only) runs the test files in up to 4 Godot processes" |

Nothing else quotes an old memory number in MB (megabytes) that needs changing: the `HEAVY_MB=` values in the Star Rail import skill
are deliberate overrides, and the agent files and `README.md` files only mention the full check as a fact.

**For the owner to decide:** `CLAUDE.md:94` says of `tools/verify.sh` "Every check ... Run before saying anything is done". A helper
following it now gets exit code 77. Adding "(main folder only)" would settle it.

## Part 2: stale or contradicting for other reasons

Worst first. These add to `docs/research/2026-12-31/workflow-audit.md` and do not repeat it.

### 1. The data recipe is for a game that no longer exists
`.claude/skills/content-authoring/SKILL.md` (how to add heroes, moves and enemies) tells a helper to create `SkillData` files in
`content/skills/`, give a hero `basic`, `skill`, `ultimate`, and give an enemy "skills".
Proof: `ls content` shows no `skills` folder (there is `content/moves/`); `grep class_name game/content_types` shows `MoveData`, no
`SkillData`; `character_data.gd` has `basic`, `light`, `heavy`, `ultimate` and no `skill`; `enemy_data.gd` has `moves`.
Fix: rewrite the table row (line 18) and the sections from "Add a skill" (lines 28 to 54) against the current data types.

### 2. One skill still obeys a freeze the owner removed
`.claude/skills/production-director/SKILL.md` tells a helper not to add systems or modes while the "golden battle" (one battle
polished first) is unfinished, to work in the order of the old stage plan, to build one slice and stop.
`CLAUDE.md` says nothing is frozen and `docs/queue.md` decides what is built. `docs/roadmap.md` lines 3 to 7 still say "The freeze
holds". Proof: `grep -n -i "golden\|frozen" docs/roadmap.md CLAUDE.md`.
Fix: in the skill, replace the scope guard and the "Picture first" order with "Build what `docs/queue.md` lists". Change the
roadmap's top box too. `/route golden` in `route` and `docs/workflows.md:56` still works from the old plan; say it is optional.

### 3. The handoff's film time limit cuts off good films
`docs/handoffs/2026-12-31-day-shift.md` says put `HEAVY_MAX=360` (stop after 6 minutes) before a small film.
`docs/testing.md:199` says that limit "cut off films that were only slow". Proof: `grep -rn HEAVY_MAX docs`.
Fix: in the handoff, drop the short limit (the guard's own is 20 minutes) or raise it to 600.

### 4. The handoff's "stills first" rule is in no skill
The handoff says review rounds use sheets of stills (pictures taken from a clip, `tools/anim/sheet.sh`), one small film at the end,
and one full-size film for the page. `animate-moves` (builds a basic, light or heavy move; lines 74 to 77), `animate-ultimate`
(line 129) and `night` still describe films for review rounds. Films were the slowest step today.
Fix: in both animate skills add "Look at stills for review rounds; film once, at the end of the run."

### 5. Two instructions warn about a fault that is fixed
`.claude/skills/animate-moves/templates/README.md:18` says never run `build_library.gd` (the script that makes a hero's animation
file) by hand because "it can delete" clips. The script now keeps every clip it did not rebuild unless `--drop-other-clips` is given.
Proof: `tools/anim/build_library.gd`, the block that prints "carried over %d clip(s)"; `animate-character` and `author-animation`
tell helpers to run it. Fix: "Run `build_library.gd` only as `animate-character` shows; never with `--drop-other-clips`."

### 6. "Never touch Kiana" blocks today's Kiana work
`animate-moves:29` says "Never touch anything named `kiana`"; `animate-character:16` and `character-pipeline:15` forbid
`assets/characters/kiana_*`. The handoff orders 16 Kiana animations and her pistol, and `pipeline/kianahi` was built on 30 December.
Fix: "Never touch another hero's files (only the hero your brief names)."

### 7. Agent files disagree with the helper rules about saving work
The helper brief says commit at every step. The `animator` and `model-onboarder` agent files say "Do not commit", and
`animate-moves`, `animate-ultimate`, `animate-character`, `character-pipeline` and `hsr-character-import` say never commit. A helper
that follows the skill can lose its work in a crash. Proof: `grep -n -i "never commit\|do not commit" .claude/skills/*/SKILL.md .claude/agents/*.md`.
Fix, the same line everywhere: "In a work folder, commit as `docs/helper-brief.md` says; in the main folder, do not commit unless told."

### 8. `model-onboarder` cannot do what its skill now asks
It runs on Haiku (the smallest model) on low effort and has no Write tool, but `character-pipeline` step 4a has it write a skeleton
settings file (`pipeline/<id>/rig.json`) and it is never told to read the helper brief. Today's handoff uses stronger models.
Fix: add `Write`, add "read `docs/helper-brief.md` first", and send the no-website skeleton route to `implementer-hard`.

### 9. Commands in skills skip the memory guard
The brief says every heavy program goes through `tools/heavy.sh`. `character-pipeline`, `animate-character`, `author-animation`,
`content-authoring` and `godot-cli` write Godot and pipeline commands without it, and `tools/godot.sh` and `tools/pipeline.sh` do not
call it themselves. `voice-lines` says only "`free -m`: 5000 MB available or wait" and runs `tools/godot.sh import` bare.
Proof: `grep -n heavy` over those skill files finds only one line (`character-pipeline:56`); `grep heavy.sh tools/godot.sh tools/pipeline.sh` finds none.
Fix: put `tools/heavy.sh` in front of each command. The queue row "scripts guard each Godot start" (F16) would cover some of it.

### 10. The Star Rail import skill is too long and argues with itself
`.claude/skills/hsr-character-import/SKILL.md` is 263 lines, about 4,100 words. A small model will lose the thread.
- The one-command route and the older by-hand Parts 1 to 4 (about lines 84 to 240) sit together. Move the by-hand parts to
  `references/manual-route.md`.
- Line 29 says never export to C:, line 88 copies from `/mnt/c/.../Downloads`.
- Lines 65 and 115 say every clip of the export is kept; lines 194 and 239 say strip or delete the story clips (`Adv_Ani_*`).
  Keep "keep them in the export folder, leave them out of the game's library".
- Line 141 runs a bare `godot` command (also 197); use `tools/heavy.sh tools/godot.sh headless ...`.
- Line 231 says undo test edits with `git checkout`; the helper brief forbids restoring files with git. Say "undo your own edit with
  the Edit tool".
- Line 260 lists voice lines as not covered; the `voice-lines` skill exists.

### 11. Three skills give three different models for building a move
`route` and `production-director` give `animate-moves` and `animate-ultimate` to Haiku; `night` and today's handoff give work that
must match a reference to Opus; `docs/workflows.md:137` says Haiku. Fix: in `route` and `production-director` add "the running
handoff or `/night` overrules this table".

### 12. Smaller stale lines

| Where | Stale line | Proof | Fix |
|---|---|---|---|
| `godot-cli:8-9` | the Windows Godot path is "not yet tested on the PC" | it has been in daily use | delete the sentence |
| `godot-cli:75` | "4 CPU cores" | `nproc` says 12 | delete the core count |
| `route:100` | "`/tmp` is held in RAM" (memory) | `findmnt -T /tmp` says `ext4`, a disk | "`/tmp` is on the disk; old files there cost disk, not memory" |
| `docs/workflows.md:175-182` | "Not wired yet", waiting for a session that was fixing Welt | that session is long over; `grep -c match_bonemap tools/pipeline/pipeline.py` says 0 | make it a queue row or delete the waiting condition |
| `to-spec:9`, `to-tickets:11`, `wayfinder:25` (planning skills) | "run `/setup-matt-pocock-skills`" | no such skill in either skills folder | "Use local markdown files under `docs/`" |

Checked and found no fault worth a row: `grilling`, `handoff`, `prototype`, `research`, `domain-modeling`, `describe-move`,
`rig-humanoid`, and the `code-reviewer`, `finder`, `researcher`, `test-runner`, `implementer`, `implementer-hard`, `visual-qa` agents.
These were read for claims, not test-run.

## Ready rows for the work list

| Row | State | Model | Notes |
|---|---|---|---|
| SK1 Skills and docs stop telling helpers to run the full check | READY, with the `work/check` join | Sonnet | Part 1 of this page, table rows as written |
| SK2 Rewrite the content-authoring skill for moves | READY | Sonnet | Finding 1. Check every folder and field against `game/content_types/` |
| SK3 Remove the old freeze from production-director and the roadmap | READY | Sonnet | Finding 2 |
| SK4 One film rule: stills first, no short time limit | READY | Sonnet | Findings 3 and 4 |
| SK5 Fix the warnings, Kiana ban and commit lines | READY | Sonnet | Findings 5, 6 and 7 |
| SK6 Put the memory guard in skill commands | READY | Sonnet | Finding 9; also voice-lines |
| SK7 Shorten and fix the Star Rail import skill | READY | Sonnet | Finding 10. No rule may be lost in the move to `references/` |
| SK8 Small stale lines, model table, model-onboarder | READY | Sonnet | Findings 8, 11 and 12 |
