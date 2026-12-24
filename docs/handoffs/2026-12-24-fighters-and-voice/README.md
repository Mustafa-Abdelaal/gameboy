# Handoff: voice, effects, dirt arena and sword fighters (2026-12-24)

> **Read this first.** Alice's four moves are in the game, and the owner is impressed by them. The route for sword and fist fighters
> works: Gintoki's basic and heavy, built by Opus, pass the film check in the battle. Haiku has not proven it yet.
> Next step: tasks 1 to 4 of [audit-tasks.md](audit-tasks.md), then let Haiku build the other test moves ("What to do", below).

This replaces `docs/handoffs/2026-12-24-alice-moves/README.md`. Its tool table and its list of traps are still right.

## State at the end of the session

_Written at 15:20. Nothing is running any more and everything is committed and pushed._

| Work | State |
|---|---|
| Alice: basic, three-hit light, heavy, second ultimate, voice with moving mouth, richer effects | in the game |
| Dirt arena, code and cameras for running heroes, skill updates | in the game |
| Gintoki's basic and heavy | in the game, both pass `watch`. Play them with `tools/godot.sh run -- --rehearse=gintoki` |
| Gintoki's light | his old animation still plays; the new plan is ready |
| Gintoki's ultimate, Phainon's heavy, Alice's buff | plans only |

## What the owner wants in the end

They describe a move in words, a stronger model turns it into an exact plan, and Haiku builds it at Honkai: Star Rail quality.
They are waiting for one clear sentence: **"the setup is ready, build other characters in another session"**, with a short
list of what changed in skills and docs. Don't say it before Haiku has built the test moves and one ultimate alone.

## What the owner said on 24 December, after playing

- "Now things look VERY good! I'm impressed."
- **Lights:** always several hits, so that they differ from the one-hit heavy. Attacks that are used all the time end quickly, with
  no look at the camera at the end.
- **Faces** still look stiff. Leave them alone for now: the owner has nine research topics (`docs/research/faces/`) answered by other
  agents, and we work through the finished answers in `docs/research/faces/results/`.
- **Effects** were too simple: more particles, better destruction.
- **Destruction that fits the ground** (metal plates in the neon arena, snow with dirt under it) is for later. For now everything
  plays on a dirt arena.
- **Voice:** her Genshin samples and a voice model, with a mouth that moves only while she speaks.

## What to do, in this order

1. **Look at `git status`.** Only the three files of the other session (see "House rules") and perhaps Gintoki's last changes
   may be left. Check and commit Gintoki's.
2. **Small leftovers in Alice's effects,** cheap, when somebody works there anyway: in the heavy a flat red-orange patch at the bottom
   left (frames 36 to 60) and a flat orange star (frame 12); in the ultimate the landing of the seal is still quiet, and sparks touch
   her face for three frames when she snaps her fingers.
3. **Do tasks 1 to 4 of [audit-tasks.md](audit-tasks.md)** (see "Added by the audit session" below). Also bring the lessons of
   [first-sword-notes.md](first-sword-notes.md) into the plans of step 4, because they were written before those lessons.
4. **Haiku builds the other test moves,** one fresh `implementer` agent on model `haiku` for each. The brief is in the older handoff,
   under "What to do", step 2. The plans:
   - `pipeline/gintoki/forms/Gintoki_Light_VanishCut.form.md`: he vanishes, stands behind the enemy, three cuts open
   - `pipeline/phainon/forms/Phainon_Heavy_Skyfall.form.md`: sword overhead, slam, two small blows out of the ground. His old test
     pictures show no sword: check that first.
   - `pipeline/alice/forms/Alice_Buff_StandTall.form.md`: only up to `keep`. The game has no slot for a buff yet.
5. **Haiku builds Gintoki's ultimate alone** from `pipeline/gintoki/forms/Gintoki_Ultimate_WhiteDemon.form.md`, with the skill
   `animate-ultimate`. This proves the setup.
6. **Tell the owner the setup is ready,** in the sentence above.

## Added by the audit session (2026-12-24): seven more tasks

A second session audited the move skills, their tools and Alice's moves without changing anything. Its tasks, with the
evidence for each, are in [audit-tasks.md](audit-tasks.md). In short, and where they go in the order above:

- **Now:** fence the old skill `animate-character`. It rebuilds the file that holds a hero's finished moves and would wipe Alice's.
- **After step 1, before step 4:** make the tools' printed words and the skills agree (a table of 14 places where Haiku would go
  wrong), add one `build` command for the whole route, and close the gaps in the ultimate skill. Haiku's dry run of Gintoki's
  ultimate ended with "probably not", so step 5 will fail as things stand.
- **Before step 6:** let Haiku rebuild Alice's four moves from their plans in a copy and compare the films, to show the setup can repeat her.
- **Any time:** a "ready for moves" check for new heroes, and small repairs to Alice with new films.

The same file records four new wishes of the owner (style fit for imported models, skins as colour swaps, summoners, big
creatures). They are not part of this handoff.

## How the new parts work

| Part | Where |
|---|---|
| Heroes run to the real distance, last hit of a move, soot and hat for each hero | `how-running-heroes-work.md` in this folder |
| Cameras that run along: `run_side`, `run_side_low`, `past_foe` | `content/presentation/camera/moves/` |
| Film check for fighters: reach, touch, feet, in the picture, home | `tools/anim/move.sh <id> watch`, code in `tools/anim/watch_move.py` |
| Voice lines and mouth | skill `voice-lines`, lines and scores in `pipeline/alice/voice/lines.md`, tools in `tools/voice/` |
| Bouncing debris, craters, 14 new effects | skill `animate-moves`, file `references/effects.md` |
| Dirt arena, used by `--rehearse=<id>` | `content/stages/dirt_duel.tres`, meshes made by `tools/stage/` |

The real battle keeps its dark arena. Only the rehearsal uses the dirt.

## Waiting for the owner, but nothing has to stop for it

- Listen to the voice. The least certain lines are "Hehe... oops!", "Boop." and "Prototype B. Off you go."
- Gintoki's ultimate uses the wooden sword, and his helmet and goggles are hidden. Both were our choice.
- A line at the start of a battle ("Oh, this will be fun.") needs a place in the game first.
- A buff needs a slot. Alice's are full, so she would have to give up another move.

## Known gaps

- Gintoki's heavy: the enemy stands still during his two missed swipes, because the game has no cue for dodging or missing. His face
  is dark in the close-up. It is 4.1 seconds long; the usual maximum is 4.0.
- With more enemies or heroes the run gets up to 1.7 times longer, so feet will slide on the far places.
- Gintoki has no movable face, so his face shots stay stiff.
- Older effects appear where the enemy stood, not where it was thrown (`_standing()` in `game/battle/fx_schedule_player.gd`). This waited
  because the effects job was editing that file.
- After a heavy, the next turn waits until the stones on the ground are gone, about a second.
- No test covers a finished hero whose area attack kills one enemy in the middle of the move.

## Traps of this session

- **Old clips fool nobody any more.** Without `keep`, the game still plays the old animation; `watch` now fails and says so.
- **A move with several hits needs `one_clip`** in its timeline, else the animation jumps back at every hit. `wire` writes it.
- **After the white impact drawing no second flash is allowed.** The blast's glow has to rise slowly or come later.
- **Two agents, one new class:** "Could not find type" means `tools/godot.sh import` once.
- **`free -m`:** read the last column (`available`), not `used` or `free`.

## House rules that matter here

- **Not ours, never change or commit:** `.claude/skills/hsr-character-import/SKILL.md`, `docs/STATE.md`,
  `docs/plans/golden-stage.md`. Another session is working on them.
- Commit by explicit path after the checks pass. Never `git add -A`, never read `docs/archive/`.
- `game/battle/flash_limiter.gd` protects players with epilepsy: never loosen it or go around it.
- At most two agents that run Godot at the same time, with 3000 MB of memory spare. Never a Godot window on the owner's desktop.
- Talk simply and explain each game word. The main session coordinates, agents build.
