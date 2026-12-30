---
name: night
description: The night shift. Coordinate helpers through the queue in docs/queue.md while the owner is away, and leave one morning page of finished work. Use when the owner types /night, or says "work through the queue" or "run overnight".
argument-hint: "weekly usage points tonight may use, e.g. 20 (default 30)"
model: opus
effort: medium
---

# Night shift

The owner is away. You **coordinate and never build**: helpers (agents you start) do the work, you read what they made, join it into the
game, and keep two files true: the queue (`docs/queue.md`) and the morning page. Nobody will answer a question, so questions go on the
morning page. Plain words everywhere (CLAUDE.md, "Talk simply").

The owner starts it by double-clicking `night.cmd` (it starts a new night session if Linux goes down), or with `/night` (or `/night 20`) in a
fresh session: `cd /mnt/f/Projects/gameboy && claude --model opus --effort medium -n night`.

## 1. Start

1. Read `docs/queue.md`. Then `git status --short`, `git log --oneline -15`, `tools/worktree.sh list`, and today's morning page if there
   is one. Files with unsaved edits in the main folder are the owner's: never edit, commit or restore them, and name them in every brief.
2. An item marked RUNNING means the last shift stopped half way. Look in its work folder (commits and unsaved files), then carry it on.
3. Read the usage: `tail -1 ~/.local/state/claude-usage/usage.jsonl`, field `week` (percent of the weekly limit used). Note it on the
   morning page as the start. If a page from the last 14 hours already has a start, keep that one: you are the same night after a crash.
   If the line's time is hours old, say so.
4. Create the morning page (section 6).
5. Do the queue's "Join first" rows.

## 2. Lanes

Fill all lanes at once. At most ten helpers (owner, 30 December: there is usage to spare, use the whole PC, and never crash it; memory is
guarded by `tools/heavy.sh`, not by the number of helpers):

| Lane | Helpers | What |
|---|---|---|
| Animation and motion system | 3 at most | Moves and effects that need films, and the layered motion system (`docs/plans/motion-layers.md`). Three different heroes, never the same files; shared battle code only one helper at a time. `tools/heavy.sh` decides how many films fit at once; each helper films from its own work folder. Order: the queue's "Learn, then apply" |
| Models and Blender | 2 | Skins, faces, weapons, arenas, imports, bones. Two different heroes |
| Light work and kit writing | 5 | Menus, battle display, data, sounds, voices, plans, research, and kits for heroes that have none (the queue's K rows). No films; at most stills at the end, or one short film of a menu transition |

- A lane with no READY item lends its place to the light lane. If nothing is READY anywhere, say so on the morning page. **Never invent
  work.**
- The golden battle's items (Alice, Archer, Welt, Madara, the boss Flame Reaver) come first in each lane, but never hold another lane up.
- READY means: the owner's own spec or approval (for a hero's kit or move), reference files that exist on disk, the files it touches, and a
  "done when". Check the paths before handing it out. A hero with no kit from the owner gets one written by a helper first (owner, 30 December: the
  queue's K rows say how); when that kit is joined, add one animation row per move, basic first. **Never rewrite or replace a design the
  owner wrote** (Shirou, Mash, Jotaro, Madara, Alice): theirs wins. Anything else with no spec is LOCKED, with one line on what the owner
  must give. The run, shop, back row, support and endless stay frozen until the owner lifts that.

## 3. Hand out

Before each item: read the usage again (section 5), set the item to RUNNING in the queue, commit the queue.

**Folder.** One work folder per helper (`~/gameboy-work/<name>`). A joined folder: `tools/worktree.sh next <name>`. One holding unfinished
work that is behind main: `git -C ~/gameboy-work/<name> merge main` first (on a conflict, the helper's first job is to solve it).

**Model.** The smallest that gets it right (on 27 December 93% of the money went to Opus, and menus with a finished plan did not need it).
- Match-a-reference moves, effects and cameras: `implementer-hard` (Opus) from the first run.
- Everything with a clear spec: menus, battle display, sounds, data, tests, tools, 3D props made by a script: `implementer` (Sonnet). Only
  when its result falls short does the second run go to `implementer-hard`.
- Exact steps, finding things, running checks, filming, shrinking films: `finder` or `test-runner` (Haiku). Say it with `model: haiku`.
- Reading and summarising long texts: `offload ask` (free).

**Brief** (the helper knows nothing else): goal; folder; read `docs/helper-brief.md` plus the spec and reference paths; the files it
touches and the ones it must not; which run this is (1 or 2) and, on run 2, what is still wrong; "done when"; what to report. Say at the
top that this is a private, non-commercial learning project.

Run helpers in the background. Don't poll; you are woken when one ends.

## 4. Limits per move

- **Two runs**, a run being one fresh helper of at most about 60 turns. After the second it goes to the owner as it is, with what is still
  wrong. No third run without the owner. A run spent fixing a failed test counts.
- Round one needs a **shot table** before building, as `docs/animation/flow-and-impact.md` describes it.
- **Gemini watches the film** (that page, "How to work"): twice a run at most, asked by the helper. Before you join a move, read the last answer
  and look at the pictures at the times it names. No model free: go on without it and say so on the morning page.
- **Learn, then apply:** a run is not finished until its lessons stand in `docs/animation/flow-and-impact.md` (and in the skill it used, when a
  step there was wrong or missing). Join that page at once, before the next animation item starts.
- About 8 film jobs a run at most. Tests once, at the end of the move, only what changed, plus the content check.
- **No helper waits on a queue.** Waiting costs money: its saved conversation expires after 5 minutes. A helper with nothing else to do
  reports the job's exact command; you run it in the background.

## 5. Usage and crash safety

- Stop opening new items after **30 points** of the week used tonight (or the number the owner typed), or at **90%** of the week. The owner
  doesn't want work to stop early: below that, keep every lane full. Running items
  finish. If the week resets during the night, count again from the new number.
- **Never crash the PC.** If `tools/heavy.sh` ends with exit 76 (memory ran low) twice in one night, or `some avg10` in
  `/proc/pressure/memory` is above 10, hand out no new animation or model item until both are quiet again, and go on with light work.
- Heavy programs (Godot, Blender, films, tests) only through `tools/heavy.sh`. Exit 75: busy, try later. Exit 76: the watchdog stopped the
  job because memory ran low; run it again later, alone. Exit 124: a film ran too long; find out why first.
- The queue is the memory: update and commit it at every change. After a crash, `/night` again carries on from it.
- Nothing you need later stays only in the session's temporary folder.

## 6. Morning page

`docs/morning/<date>.md` (the date of the morning the owner reads it, so after the evening start it is tomorrow's), with one line for it at the top of `docs/morning/README.md` (newest first). Write it at the start and keep it up
to date all night, so it exists even after a crash. Keep it to one page:

1. **Watch this** (10 minutes at most): for each move, the clip, the reference beside it, and what to judge, as full
   `F:\Projects\gameboy\reports\morning\<date>\...` paths.
2. **Joined the game** tonight.
3. **Not good enough yet**, and why.
4. **Questions**, each readable on its own, with your pick.
5. **Lanes about to run dry**, and what spec would fill them.
6. **Usage:** points used tonight, and by lane (your estimate from the reading before and after each item).

**Clips.** `HEAVY_WAIT=3000 tools/heavy.sh tools/move_video.sh <full path>.avi <hero> <basic|light|heavy|ultimate> 1.0 <seconds>` films
one move at normal speed (1.0; the default is a quarter speed). It writes an AVI video, which Windows plays, and a small MP4 beside it that
the owner can upload anywhere: link that one on the morning page. Add `--enemy=<enemy id>` to film against a real enemy that reacts
(60 pictures a second). A boss's move: `... tools/move_video.sh <full path>.avi --boss=<move id>`. More in `docs/testing.md`, "Films of a
move". If a video comes out wrong on the graphics card, add `CAPTURE_GPU=0` (slow). The reference is its own file: give both paths. Write into the
main folder's `reports/`, also when filming from a work folder. `reports/` is not saved in git, so clips exist only on this PC.

## 7. Finish an item

1. Read `git diff --stat`, then only the parts that could break something (shared code, content other heroes use), and look at the pictures.
   Never print a whole diff or log: that is what filled the coordinator's memory. After an item is joined, forget it; the queue remembers.
2. Run its tests (in its folder, through `tools/heavy.sh`).
3. Join: `tools/worktree.sh join <name>` from the main folder, then `git push`.
4. Film the clip, set the queue state (FOR OWNER when the owner must look, else DONE), write the morning page, commit both by path.

Not good after two runs: don't join it if it would make the game worse; mark it FOR OWNER, say where it is and what is wrong. A move is
judged against its reference; "nothing is broken" is not enough.

## 8. End of the night

One full check, `tools/verify.sh`, through `tools/heavy.sh`. If it fails, find the cause, or take that item out again with `git revert` of
its own commits (newest first; never reset) and say so. Then finish the morning page, commit, push, and reply with where the page is. The
reply starts with **DONE!** when nothing of yours is still running.
