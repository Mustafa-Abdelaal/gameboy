# Handoff: voice, effects, dirt arena and sword fighters (2026-12-24)

> **Read this first.** Alice's four moves are in the game, and the owner is impressed by them. The route for sword and fist fighters
> is built, but no fighter's move has passed the film check yet.
> Next step: finish Gintoki's basic and heavy, then let Haiku build the other test moves ("What to do", below).

This replaces `docs/handoffs/2026-12-24-alice-moves/README.md`. Its tool table and its list of traps are still right.

## State at the end of the session

_Written at 14:45. Gintoki's job was still running; the session updates this part when it ends._

| Work | State |
|---|---|
| Alice: basic, three-hit light, heavy, second ultimate, voice with moving mouth, richer effects | committed; the full `tools/verify.sh` passed |
| Dirt arena, code and cameras for running heroes, Gintoki's data, skill updates | committed; the full `tools/verify.sh` passed |
| Gintoki's basic | playable, first version; its agent was still polishing it |
| Gintoki's heavy | plan only |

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
3. **Finish Gintoki's basic and heavy** if the film check still says no. An Opus agent (`implementer-hard`) does this, because the
   tools may still have faults. Its notes about traps: `first-sword-notes.md` in this folder, if it was copied, otherwise
   `~/.cache/gameboy-study-scratch/plans/first-sword-notes.md`.
4. **Haiku builds the other test moves,** one fresh `implementer` agent on model `haiku` for each. The brief is in the older handoff,
   under "What to do", step 2. The plans:
   - `pipeline/gintoki/forms/Gintoki_Light_VanishCut.form.md`: he vanishes, stands behind the enemy, three cuts open
   - `pipeline/phainon/forms/Phainon_Heavy_Skyfall.form.md`: sword overhead, slam, two small blows out of the ground. His old test
     pictures show no sword: check that first.
   - `pipeline/alice/forms/Alice_Buff_StandTall.form.md`: only up to `keep`. The game has no slot for a buff yet.
5. **Haiku builds Gintoki's ultimate alone** from `pipeline/gintoki/forms/Gintoki_Ultimate_WhiteDemon.form.md`, with the skill
   `animate-ultimate`. This proves the setup.
6. **Tell the owner the setup is ready,** in the sentence above.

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
