# Mega session: start here

> **Read this first.** You are the only session running, for 8 to 10 hours, and the owner is asleep. You plan, hand out jobs,
> check and join the work; helpers do the building. First step: section 1. If you were restarted: "After a crash".

## 1. The first ten minutes
1. Read this file, then the four handoffs beside it: `madara.md`, `mash.md`, `faces-and-style.md`, `heroes-polish.md`.
   Later, read only the part a job needs.
2. Start `night-log.md` in this folder (format in section 6). If it exists, you were restarted: "After a crash".
3. Set a recurring wake-up with `CronCreate` (load it with ToolSearch), about every 50 minutes, with this prompt: "If helpers
   are working, answer in one line. If nothing runs, read night-log.md and start the next job." It gets you going again after
   a usage limit or a lost notification.
4. Check the folders: `tools/worktree.sh list`. `helper-1`, `helper-2` and `helper-3` are in `~/gameboy-work/`.
5. Run the full check (queue item 0) before any other heavy job. Meanwhile start helpers on work that needs no film.
6. Put the queue on the task list and start three helpers.

## 2. How the work runs
- **Three helpers at a time, each in its own folder** (`~/gameboy-work/helper-N`). Before a job: `tools/worktree.sh next helper-N`.
  After it: read the diff, then `tools/worktree.sh join helper-N` and push. One join at a time, and only you join.
  `join` stops with a reason when it isn't safe; a conflict stays in the helper's folder, and that helper solves it.
- **Never run `git merge`, `reset`, `stash`, `restore` or `checkout <file>` in the main folder yourself.** On 2026-12-25 a merge there threw
  three sessions' unsaved work out of the folder. The rescue copy is `refs/rescue/2026-12-25-unsaved`.
- **A fourth helper is fine when it needs no heavy programs** (writing move forms, reading, research).
- **`/mnt/f/Projects/gameboy` is only for joining and for Blender jobs you can't do elsewhere.** Nobody builds there.
- **Never two helpers on the same hero.** All heroes share `audio.tres`, `subtitles.tres`, `face_expressions.tres` and
  `docs/assets.md`: a helper adds only its own lines and commits them in one go. If a join conflicts there, keep both sides.
- **A job is one move, one tool or one slice**, 40 to 60 turns. A new job gets a new helper; don't resume a long one.
- **You stay small.** Don't read long files, films or logs yourself. Ask helpers for reports of at most 25 lines.
- **Never sleep and look again.** Heavy commands run in the background and wake whoever started them. Between events, end your turn.

| Job | Helper | Model |
|---|---|---|
| Plan a move or ultimate from the owner's words (`describe-move`) | `implementer-hard` | Opus |
| Build a move from its form (`animate-moves`) | `implementer` | Haiku; Sonnet after one failure |
| Build an ultimate from its card (`animate-ultimate`) | `implementer` | Sonnet |
| A new system or tool, bones, or what Sonnet got wrong | `implementer-hard` | Opus |
| Anything with a clear plan | `implementer` | Sonnet |
| Find, run checks | `finder`, `test-runner` | Haiku |
| Is a picture broken | `visual-qa` | Sonnet |

**Put this in every helper's brief:** its folder; `export GODOT_BIN=~/.local/opt/godot/Godot_v4.8-stable_linux.x86_64`; every Godot
or Blender command through `tools/heavy.sh` in the background with `HEAVY_WAIT=3000`; films with
`CAPTURE_MIRROR_DIR=~/.cache/gameboy-mirror-helper-N`; run only the tests of what it changed; commit its own files by explicit
path in its own folder and don't push; `inbox/` is shared, so read only; never read `docs/archive/`; what "done" means; report
in 25 lines with picture paths.

## 3. Memory: keep it full, never crash it
- The PC has 16 GB and Linux may use 10 of it. `tools/heavy.sh` is the only gate. It holds a job back until it fits, and if Linux
  runs out anyway, the job is stopped and you are not. Never go around it, never set `HEAVY_MB` for a film.
- What fits together: one film plus two or three small tests, or one full check alone. The big wait is films, so always have one
  helper on work that needs no film.
- Everything runs on the Linux Godot. Only Blender uses Windows memory.
- If `some avg10` in `/proc/pressure/memory` stays above 10 for ten minutes, let one helper finish and don't replace it until it drops.
- Each `~/.cache/gameboy-mirror-*` folder is about 3 GB of disk, which is fine. Keep `/tmp` small: it is memory.

## 4. Checks and saving
- **Each job:** its own tests, `validate_content.gd`, and for a move one film looked at by `visual-qa` for broken things only.
- **About every three hours, and at the end:** one full check in a helper folder at the newest main:
  `HEAVY_WAIT=3000 tools/heavy.sh tools/verify.sh`. Start nothing else heavy meanwhile. Fix failures before new work.
- **Push after every join.** After a crash, only what was committed is safe, so helpers commit at every working step.

## 5. Deciding without the owner
- Never wait for an answer. Take the option that looks most like Star Rail, write it in the log under "Decided for you", go on.
- A job that fails twice, or needs something missing (a model, a sound, money), goes to "Stuck" with one line why. Take the next.
- Not without the owner: changing core combat rules, spending money, deleting their assets, publishing anything outside this repo.
- Every new move follows their standing rules: readable at normal speed, light attacks have several hits and end fast, one
  heavy blow, the quality bar is Star Rail.
- They have now asked for skins, stands and creatures, so the freeze on new systems is lifted for section 8's queue only.

## 6. The log: `night-log.md`
Update it at every start, join and failure, and commit it with the joins. Keep it under 80 lines:
**Running now** (helper, job, folder, agent id) · **Done** (one line, commit) · **Decided for you** · **Stuck** · **To play or listen to**.

### After a crash
1. Read `night-log.md`, `tools/worktree.sh list` and `git -C <folder> status` for each folder.
2. Set the wake-up again (section 1, step 3); it is lost with the session. The waiting line cleans itself.
3. For each folder with unsaved work: start a helper to judge it, finish and commit it. Never throw it away unread.
4. Note the crash and what was running in the log. If a crash happens twice with the same kind of job, run that job alone.

### At the end
Stop when the queue is empty or it is past 10 hours. Then: full check, push, one line per finished item in `docs/STATE.md` (only if its unsaved edit is settled, section 7), stop
your helpers, and one last reply that stands alone: what is done, what to play, decided for you, stuck, questions.

## 7. For the owner to fill in
- **Shirou's moves:** `pipeline/shirou/briefs/Shirou_moves.md`. His model goes in `inbox/shirou/`.
- **Muramasa:** `inbox/muramasa/` holds a flat 2D figure. A 3D one needs the Fate/Grand Order **Arcade** files, as with Mash.
- **Kaiba's dragon:** a dragon model with bones, best with its own animations, in `inbox/blue_eyes/`.
- **Extra wishes (add here):**
  -

**Four unsaved edits in the main folder that no session made** (`docs/STATE.md`, `docs/plans/golden-stage.md`,
`.claude/skills/hsr-character-import/SKILL.md`, `pipeline/board.json`), probably the owner's. The owner's answer: *(save them / leave them)*
Until there is one: don't commit, change or undo them, and give no helper a job that edits these files, or its join is refused.
Write finished items in `night-log.md` instead of `docs/STATE.md`.

**Already decided unless the owner says otherwise here:**

| Question | What the night does |
|---|---|
| Should Mash's big slam sometimes stun? | It stays without a stun |
| Mash's "Lord Camelot" shout | Keep |
| Madara's fire attack | Three bursts |
| Madara's smirk after the basic | Leave out |
| Madara's own four-armed warrior in the heavy | Keep |
| Welt's ultimate: dark dive, grey flash, no dragged enemy | Leave as it is |
| Welt's nose patch | Leave as it is |

## 8. The queue, in order
Sizes are rough helper-hours, waiting included.

### 0. The full check nobody has run yet
All four sessions' work is in main, but only the content check (927 files, 0 problems) and the face, voice and subtitle tests ran on
it. In `helper-1`: `HEAVY_WAIT=3000 tools/heavy.sh tools/verify.sh` in the background. It needs 8000 MB free, so nothing else heavy
beside it. Done when it ends with `RESULT: PASSED`; fix what fails first. Two earlier failures (`test_prop_path.gd:130` and
`test_animation_resolver.gd:134`) came from a face file missing at that moment; the second passes now, the first was only run alone.

### A. Finish what is started (about 15 to 20)
0. **Gintoki's voice.** All takes are spoken, none is picked. Lines: `pipeline/gintoki/voice/lines.md`; takes:
   `~/.cache/gameboy-study-scratch/voice/takes/gintoki/` (10 to 24 per line; ignore `gintoki_hup` and `gintoki_haah`, those lines were
   dropped). Next: `tools/voice/voice.sh gintoki check`, pick, save, `mouth`, `wire` (skill `voice-lines`), then the voice tests. The four
   move forms already have their voice rows. Done when the content check is clean and a filmed move plays its line.
1. **Madara**: check the basic on film, wire his voice, then light, heavy, ultimate (`madara.md`).
2. **Mash**: her own four attacks, shield grip, then the smaller points (`mash.md`). Move forms are written.
3. **Splash screens** for Madara and Mash (`heroes-polish.md`).
4. **Faces**: Madara; Mash's hair mark; Kenshiro's lost face bones (`faces-and-style.md`).
5. **Voice moments** (`G51` in `docs/plans/golden-stage.md`): a place in the game that plays battle-start, turn-start and victory
   lines. The Star Rail lines are extracted in `~/.cache/gameboy-study-scratch/hsr_voice/`. Fate heroes: Japanese only.
6. **Second-phase music** for the boss (`G67`).

Make sure all voices are in japanese and for all of those you can find a lot of their voices online without issues.

### B. Skins (about 5 to 7)
What works: a hero can have extra looks from other model files. What is missing: a battle always uses the default look
(`game/combat/combatant.gd:87`), a recolour needs a whole model file, and move tools write only `<id>_default.tres`.
1. A skin can name a **base skin** and takes all moves, clips, sounds and timelines from it. Done when a test shows a move added
   to the base also plays on the skin.
2. **Recolour**: other textures or colours on the same model, no new model file. Done when a film shows it on Mydei or Alice.
3. **Pick a look** before a battle, remembered. Done when a chosen skin is the one that fights.
Files: `skin_data.gd`, `combatant.gd`, `combatant_view.gd`, `content_validator.gd`. Then turn Mash's outfits into such skins.

### C. Fighters who attack with a second model (about 8 to 12)
Props (things that appear during a move) exist and can play a clip, but vanish with the move. Models are on hand in
`C:\Users\Mustafa\Downloads`: Jotaro (Part 4) and his stand Star Platinum, `.fbx` and `.dae`. Copy them into `inbox/`.
1. **Appears, attacks, leaves.** A prop with a skeleton plays its own clip. Done when a film shows three different poses.
2. **Stays beside the hero all fight.** A `companion` on the skin: idles behind the hero, survives between moves, leaves on defeat.
   Done when it is still there after two moves.
3. **The companion attacks** while the hero stands. Done when it goes to the enemy, hits and comes back.
4. **Jotaro** as the first such hero, with borrowed moves until the owner writes his.
Madara's four-armed warrior uses step 1's idea without bones; leave his as it is.

### D. Shirou (about 6 to 10; needs his model and move sheet)
Without them, do the shared half: get the twin blades out of Archer's export (probably in
`inbox/archer/hsr_export/avatar_00/model/Avatar_Archer_00_Model_Others.fbx`, not checked), make them one weapon both skins can use, and
make Archer's sword field a set piece that two ultimates can open. Archer's ultimate must look the same afterwards (film before and after).

I actually added his model here F:\Projects\gameboy\inbox\shirou which we'll make sure to fit our theme and asthetics, and also added a lot of elements to his character like how he should look like like his clothes, expressions, weapons he uses...etc. It's mostly 2D but it's all reference materials to use when modeling him, make sure for such characters that has established lore you never just make generic weapons or effects and use what's established from them which you can find here https://typemoon.fandom.com/wiki/Shirou_Emiya . We'll use this Shirou as the one from UBW while keeping the HF version with the arm as a separate skin for later with a couple of changed moves. this character has a lot of content online you can use instead of making stuff up. Also here's his full kit https://chatgpt.com/s/t_6b2ee9c4019081919a201e6f3d675f4b

### E. Bodies that aren't human (about 6 to 10)
1. **Sonic** first: he has a model, skins and bone map, but no `content/characters/sonic.tres`. A person-like body with odd sizes: big head,
   short body, long arms. Find which move tools break on him and fix them there. Done when one move, built from a form, looks right.
2. **A creature with its own bones and clips**, as an enemy, without moving human clips onto it. Use a free rigged dragon and note its
   source in `docs/assets.md`. Done when idle, attack, hit and defeat show on film.
3. Then the dragon as a summon (C1) and as a playable hero. Kurama has no bones at all, so he comes last.
