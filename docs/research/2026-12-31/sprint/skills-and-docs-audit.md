# Audit of the instructions our agents work from

> **Read this first.** A 12-minute check (31 December, 23:43 to 23:55) of the rule files, agent definitions and skills, for things that
> make helpers slower or wrong. Verdict: the rule every helper reads (`docs/helper-brief.md`) disagrees with tools that already exist and
> with three of today's decisions, and two "start here" pages are weeks old. Next step: apply the ten edits at the bottom. Nothing was edited.

Words used: a **helper** is an agent the coordinator starts for one job. The **coordinator** is the session that hands out jobs. A
**Godot start** is one launch of the game engine (a test call, a check, an import, a picture); on tonight's overloaded hard disk each one
is slow. A **skill** is an instruction file an agent loads for one kind of task. A **bone map** is the list saying which bone of a model
is the knee, the wrist and so on.

Line numbers are from the files as they were at 23:44.

## A. Instructions that contradict each other, a tool, or today's decisions

### A1. Helpers are told to stop and report instead of waiting, though the waiting script now exists (large gain, small fix, no Godot)
- `docs/helper-brief.md:30-31`: "**Don't sit waiting on a queue.** ... If there is none, finish and report the job's exact command; the coordinator runs it."
- `docs/helper-brief.md:40-41`: "Never sleep and look again".
- `.claude/skills/night/SKILL.md` section 4: "When a helper reports a job's exact command instead of waiting for it, you run it in the background."
- But `tools/wait_for.sh` exists (its header: "The helper calls it again and again instead of ending its turn"). None of the audited files mentions it, so no helper uses it. The earlier pass measured this as the biggest waste (a quarter to a third of helper usage).

Replace `docs/helper-brief.md:30-32` with:

> - **Wait inside your turn, never by stopping.** Start the job so it leaves a done-file:
>   `(tools/heavy.sh <command> > ~/.cache/helper-N-job.log 2>&1; echo $? > ~/.cache/helper-N-job.done) &` (delete the old done-file first).
>   Do other work of your item. When none is left, run `tools/wait_for.sh ~/.cache/helper-N-job.done 270` (Bash timeout `290000`), again
>   and again until it prints DONE. Stopping for over 5 minutes makes your saved conversation expire, and loading it again costs money.

In line 40-41 change "Never sleep and look again" to "Never sleep and look again, except with `tools/wait_for.sh`". In the night skill, delete the sentence quoted above.

### A2. The turn limit is written two ways (small)
- `docs/helper-brief.md:13`: "Finish one run by about 60 turns ...; the helper is cut off at 70."
- `.claude/agents/implementer.md:8` and `.claude/agents/implementer-hard.md:8`: `maxTurns: 100`.
A helper that believes 70 wraps up 30 turns early. Replace with: "Finish the building by about 60 turns; turns spent in `tools/wait_for.sh` don't count. The helper is cut off at 100."
`.claude/agents/animator.md` and `.claude/agents/model-onboarder.md` have no `maxTurns` at all: add `maxTurns: 100` and `maxTurns: 60`.

### A3. "Never merge" against "the helper's first job is to solve the conflict" (medium gain, small)
- `docs/helper-brief.md:6-7`: "Never merge, reset, stash, restore or check out files with git."
- `.claude/agents/implementer.md:21`: "Never merge, reset, push or delete branches."
- `.claude/skills/night/SKILL.md:73`: "`git -C ~/gameboy-work/<name> merge main` first (on a conflict, the helper's first job is to solve it)."
A careful helper refuses, a bold one guesses. Replace the helper-brief sentence with: "Never reset, stash, restore or check out files with git. Merge only when your job says 'main was merged into your folder and it conflicted': then follow the `merge-main` skill (section D1)." Add the same exception to both agent files.

### A4. "Never design a kit" against "a helper writes the kit first" (medium, small)
- `docs/helper-brief.md:89`: "Never design a hero's kit or move that the owner hasn't written or approved."
- `docs/workflows.md:13`: "A hero without one gets a kit written by a helper first (your order of 30 December)". Same in the night skill, section 2.
Replace the helper-brief sentence with: "Never change a kit or move the owner wrote (Shirou, Mash, Jotaro, Madara, Alice). For a hero with no kit, write one only when your job says so."

### A5. The bone map: one skill says never ask the owner, two say ask (medium, small)
- `.claude/skills/hsr-character-import/SKILL.md:86`: "Do not ask the owner about the bone map."
- `.claude/skills/character-pipeline/SKILL.md:73`: "You must verify it yourself using the real hierarchy, then ask the owner to confirm".
- `.claude/skills/animate-character/SKILL.md:56`: "ask the owner to confirm, set `"checked": true`".
- `docs/workflows.md:181` lists this as still to do: "stop asking the owner about bone maps and junk pieces".
At night nobody answers, so the hero stalls. In both skills replace "ask the owner to confirm" with: "when checks a, b and c all pass, set `"checked": true` yourself and say so in your report; if one fails, stop and report which". Also `character-pipeline/SKILL.md:42` "If you cannot tell, ask the owner and give the picture path" becomes "If you cannot tell, leave it, and put the picture path in your report".

### A6. Today's decisions that no helper-facing file states (medium, small)
Searched `docs/helper-brief.md`, `CLAUDE.md` and the night, character-pipeline and content-authoring skills: none says any of these. Add to `docs/helper-brief.md`, "Deciding":

> Numbers that are easy to change later (damage, stats, prices, durations) are yours: put in what makes sense and go on. Don't cap
> stacking effects (slows, Shock and the like); the owner likes wild combinations. When a hero has several models, use the most complete
> one, and among complete ones the most iconic look; the other looks become skins (`tools/pipeline.sh add-skin`). A ready animation from
> a game or mod pack beats a hand-made one, for every hero.

Add the model sentence to `.claude/skills/character-pipeline/SKILL.md` step 1 as well. The "before and after" picture rule is already in (`docs/helper-brief.md:72-74`). "Hit-weight effects before arenas" is already in the queue (`docs/queue.md:347`: "arenas are low priority, owner 22:50"), which the night skill says decides the order.

### A7. Which model builds a move: three answers (medium, small)
- `docs/workflows.md:139-141`: "Build it: use the animate-moves skill ... on Haiku."
- `.claude/skills/production-director/SKILL.md:91-92` and `.claude/skills/route/SKILL.md:74-75`: `animate-moves` and `animate-ultimate` on Haiku.
- `.claude/skills/night/SKILL.md` section 3: "Match-a-reference moves, effects and cameras: `implementer-hard` (Opus) from the first run."
The animate-moves skill with its reference pages is about 2,100 lines (section C), too much for Haiku. In the three Haiku rows write: "`implementer` (Sonnet) when the move uses ready clips; `implementer-hard` (Opus) when it must match a reference".

### A8. The page called "current state" is eleven days old (medium, small)
- `CLAUDE.md:28` calls `docs/STATE.md` "**current state**". `docs/STATE.md:5`: "Last updated: 2026-12-20".
- `docs/STATE.md:16`: "The owner's full plan (2026-12-19) ... worked one slice at a time by `/route golden`", against `docs/STATE.md:36`: "nothing is frozen any more. Four lines of work run side by side".
- `docs/STATE.md:33`: "Welt's light and heavy moves use copies of the basic attack's timing", against `:45-47` (they have their own effects) and `:39` (the owner said they look good).
Replace lines 5 to 21 with: "Last updated: 2026-12-31. What is being built now is the newest 'start here' section of `docs/queue.md`. The four lines of work are in `CLAUDE.md`." Delete line 33.

### A9. `CLAUDE.md` sends agents to a setup page that sets the wrong Godot (medium, small)
- `CLAUDE.md:91`: "Set `GODOT_BIN` first (`docs/handoffs/START-HERE.md`; ...)".
- `docs/handoffs/START-HERE.md:23`: `export GODOT_BIN="/mnt/f/DevTools/Godot/Godot_v4.8-stable_win64_console.exe"`.
- `docs/helper-brief.md:38`: `export GODOT_BIN=~/.local/opt/godot/Godot_v4.8-stable_linux.x86_64`, and `:43-44`: with the wrong one "a job asks for Windows memory and never starts".
That page also still says "Two heroes (capsules on the left)" (`:69`) and "Not yet checked on Windows" (`:102`). Replace `CLAUDE.md:91` with: "Helpers set `GODOT_BIN` as `docs/helper-brief.md` says (the Linux Godot). The main folder uses the Windows one; the `godot-cli` skill has the gotchas." Put one line at the top of START-HERE: "Written for the first setup in early December; for the owner only, agents do not follow it."

### A10. "Run verify before saying anything is done" (small)
- `CLAUDE.md:94`: "`tools/verify.sh` ... Run before saying anything is done".
- `docs/helper-brief.md:45`: "**The full check does not run in a helper folder**".
- `.claude/skills/content-authoring/SKILL.md:103` also points at `tools/verify.sh`.
Replace the end of the CLAUDE.md cell with: "The coordinator runs it before joined work is called done; a helper runs only the tests of what it changed."

### A11. The broken-picture checker is described two ways (small)
- `docs/workflows.md:159`: "records the moment invisibly as a frame strip (`tools/capture_clip.sh` ...), and the visual reviewer (`visual-qa`) rates the problems P0 ... to P3 ... repeats, at most 3 rounds."
- `.claude/agents/visual-qa.md:21`: "Stills only, no frame strips." and `:39`: "Do not run a second round".
Replace the workflows sentence with: "It builds each piece with a cheap agent, takes still pictures invisibly, and `visual-qa` says once whether anything is broken. You judge the feel by playing."
Related: "3 fix rounds" appears in `docs/workflows.md:121`, `.claude/agents/animator.md:9` and `hsr-character-import/SKILL.md:87`, while `docs/helper-brief.md:13-14` allows two runs. Each round is a Godot start; make all three say "at most 2".

## B. Godot starts that could be skipped or batched

### B1. A content check with no Godot exists and nobody is told (large gain tonight, small fix)
`tools/check_content_fast.py` says in its header: "Plain Python, no Godot, runs in seconds ... passing here only means 'worth queueing for Godot'". None of the audited files names it. `docs/helper-brief.md:70` tells every helper to run the Godot one, and writes it without `tools/heavy.sh`, against `:40` ("Every one goes through `tools/heavy.sh`").

Replace the first two sentences of `docs/helper-brief.md:70` with:

> **Checks.** After touching a `.gd` file run `tools/check_magic_numbers.sh` (seconds). After every edit in `content/` run
> `python3 tools/check_content_fast.py <the files>` (seconds, no Godot) and fix what it finds. Only at the end, once: your test files in
> ONE call, and `tools/heavy.sh tools/godot.sh headless --script res://tools/validate_content.gd`, both sent in one message.

### B2. A job that changes only docs, plans or research needs no Godot (small)
Nothing says so, so cautious helpers run the content check anyway. Add to the same paragraph: "A job that changed no `.gd`, `.tres`, `.tscn` or asset file starts no Godot at all."

### B3. `visual-qa` is not told about the guard (not fully checked)
`.claude/agents/visual-qa.md:21` says "Use the capture commands in `docs/testing.md`" and never names `tools/heavy.sh` or `docs/helper-brief.md`. A still picture needs about 4,200 MB. I did not read the "Visual capture" part of `docs/testing.md`, so check whether it routes through the guard; if not, add "every capture goes through `tools/heavy.sh`; several pictures in one call" to the agent file.

## C. Skills too long for a small model

Sizes counted; the contents were not read in detail, so the cuts are by structure only.

| Skill | Main file | Reference pages | Suggested cut |
|---|---|---|---|
| `animate-moves` | 117 lines | 19 pages, about 2,000 lines (`form-lists.md` 215, `effects.md` 175, `weapons.md` 161) | Top of the main file: a table "read this page only if..." so a run opens 2 or 3 pages. Move `gintoki-formulas.md` and `worked-example.md` out of the default path |
| `describe-move` | 278 lines, no reference pages | none | Split: keep the questions and the form (about 100 lines); move the word lists and "what the game cannot do" into `references/` |
| `animate-ultimate` | 178 lines | 12 pages, about 760 lines | Same "read only if" table |
| `route` | 194 lines | none | Its model table repeats the night skill's with different answers (A7): keep one table, link to it |

## D. Missing skills (work helpers did by hand several times today)

No skill names `tools/hsr_audio`, `tools/storm` or `tools/jjk` (searched every `SKILL.md` and reference page). Each needs about 30 lines. I did not read those scripts, so the command lines must come from a helper who ran them today.

### D1. `merge-main`: bring main into a work folder and solve list-file conflicts
Proposed text for `.claude/skills/merge-main/SKILL.md`:

> Use when your job says main was merged into your folder and it conflicted, or tells you to merge main.
> 1. `git merge main`. No conflict: done. 2. List the conflicted files: `git diff --name-only --diff-filter=U`.
> 3. **List files** (`content/audio/audio.tres`, `subtitles.tres`, `docs/assets/shared-*.md`, `docs/queue.md`, `docs/animation/flow-and-impact.md`):
>    keep BOTH sides' lines, main's first, and remove the three marker lines. In a `.tres`, also make `load_steps` and the `id=` numbers
>    unique again. 4. `pipeline/board.json`: take main's copy (`git checkout --theirs` is not allowed; write `git show main:pipeline/board.json`
>    over it) and report your missing row. 5. A code file (`.gd`): stop and report; never guess. 6. Run
>    `python3 tools/check_content_fast.py`, then commit the merge with the files named by path.

### D2. `hsr-sounds`: pull a Star Rail hero's real sounds
Skeleton: which script of `tools/hsr_audio/` finds the sound ids (`find_sound_ids.py`), which pulls them (`pull_sounds.py`), where the files go (`content/audio/sounds/<hero>.tres`), the asset row, and "never run a `tools/make_*_sounds.py` script" (see E2).

### D3. `storm-hero`: build a Naruto Storm hero
Skeleton from `tools/storm/` (`list.py`, `export.py`, `look.py`, `into_game.py`, `run.sh`): the order of the steps, which ones start Blender, and the `.dae` trap already in the owner's notes (a Collada model must be converted to `.glb` first).

## E. Stale names and leftovers

- **E1.** `docs/workflows.md:180` names `content/animation_catalog/shared_clips.json`, which does not exist. It was the only missing path among about all `docs/`, `tools/`, `game/`, `content/`, `tests/` and `.claude/` paths written in backticks in the audited files (checked by script). Delete lines 177 to 181 or move them to the queue.
- **E2.** `docs/helper-brief.md:79-80`: sounds come "never from a script that generates tones", yet `tools/make_placeholder_sounds.py`, `make_swoosh_sounds.py`, `make_boss_sounds.py`, `make_minion_sounds.py` and `make_alice_swell.py` are still in `tools/`. A helper searching for "sound" finds them. Whether the game still uses their output was not checked; if not, move them with `tools/cleanup.sh`.
- **E3.** `docs/workflows.md:154`: the example prompt still starts "Golden battle, step 2". Harmless; change when the file is next touched.

## F. Reports that cost the coordinator turns

`docs/helper-brief.md:92-93` asks for 25 free-form lines, so the coordinator reads all of them to learn whether to join. Add as the required first line of every report:

> `RESULT: DONE | PARTIAL | BLOCKED. Join: yes | no. Folder: helper-N. Tests: <n> passed, <n> failed, SCRIPT ERROR: none | <count>. Still to run: none | <command>.`

With A1 in place, "Still to run" becomes rare, and `tools/join.sh --dry-run <name>` can be the only other step before a join.

## The ten edits worth doing first

1. `docs/helper-brief.md:30-32` and `:40`: wait with `tools/wait_for.sh` (A1).
2. `docs/helper-brief.md:70`: `tools/check_content_fast.py` first, Godot checks once at the end through `tools/heavy.sh` (B1, B2).
3. `docs/helper-brief.md:6-7` plus the new `merge-main` skill (A3, D1).
4. `docs/helper-brief.md` "Deciding": tweakable numbers, no caps, best model, ready animations (A6).
5. `docs/helper-brief.md:89`: kits for heroes that have none (A4).
6. `character-pipeline/SKILL.md:42,73` and `animate-character/SKILL.md:56`: stop asking the owner about bone maps and facing (A5).
7. `docs/helper-brief.md:13` and the two agent files without `maxTurns` (A2).
8. `CLAUDE.md:91` and `:94`: the right Godot for helpers, and who runs the full check (A9, A10).
9. `docs/STATE.md:5-21,33`: point at the queue instead of the 20 December plan (A8).
10. The Haiku rows in `docs/workflows.md:139`, `production-director/SKILL.md:91-92`, `route/SKILL.md:74-75` (A7), and the required first report line (F).

All ten are text edits; none needs Godot to check.

## Not checked

- `docs/testing.md` beyond a keyword search (267 lines), and `docs/queue.md` beyond two searches.
- The bodies of the skills and all 31 reference pages: only sizes and keyword hits. Section C's cuts are by structure, not by reading.
- The skills `domain-modeling`, `grilling`, `handoff`, `prototype`, `research`, `rig-humanoid`, `author-animation`, `voice-lines`, `godot-cli`: sizes only.
- Paths under `reports/`, `inbox/`, `assets/`, `~/` and the commands inside code blocks: existence not checked.
- Whether `tools/wait_for.sh` and `tools/check_content_fast.py` work well: only their headers were read. Nothing was run.
- What the scripts in `tools/hsr_audio/`, `tools/storm/` and `tools/jjk/` do: names only.
- The owner's global agents (`finder`, `test-runner`, `researcher`, `code-reviewer`): outside this repo.
