---
name: animate-moves
description: Build a character's move from a filled-in move form (pipeline/<id>/forms/<Name>.form.md) with one safe command, look at its pictures, report. Use for "animate this form", "build Alice's basic", "animate these moves". No form yet: describe-move first.
---

# animate-moves

**First read `docs/animation/flow-and-impact.md`** (the weight chain, cuts, what earlier moves taught us, how to let Gemini watch the film). Where it
and this skill disagree, that page wins. Add your lessons to it before you finish.

One command does the building: `build`. **Never invent a number.**

## Words

- **Clip**: one saved animation. **Beat**: one `A` row of the form (gather, wait, strike...).
- **Join file**: `pipeline/<id>/recipes/<Name>.move.json`, pieces of clips in a row. **Part**: one piece in it,
  counted from 1 at the top. **Blend**: the smooth change into the next part.
- **Recipe**: a file of poses, `pipeline/<id>/recipes/<Name>_hand.json`. `build` writes it, never you.
- **Skin**: `content/skins/<id>_default.tres`, which clip, effects and sounds each move uses.
- `<id>` is the character's folder name. `<Name>` is the form's `MOVE:` line.

Idle or victory pose, no form: [idle](references/idle.md).

## Never

- Never build or save except with `tools/anim/move.sh`. `join_clips.gd` deletes clips.
  A command that a `Next:` line tells you to run is allowed, also when this list names it.
- Never run two `move.sh` or Godot commands at once. One moves to the background: wait for its notice.
- Never touch another hero's files (only the hero your brief names). Never touch a template or `tools/anim/recipes/`.
  In a work folder, commit as `docs/helper-brief.md` says; in the main folder, do not commit unless told. Never push. Never edit a recipe, the skin or what `build` wrote for effects.
- Change the form or the join file only where a `STOP` line, a `FIX` line or [symptoms](references/symptoms.md) says so.
- Never type an effect size, colour or strength. Never decide left or right from a picture.

## Step 1. Is the hero ready?

```
tools/anim/ready_check.sh <id> --moves
```

The last line ends in `READY`: go on. The only `MISSING  required` line names `move.sh <id> reindex` (it only measures the
hero): run that, then check again. Else stop and report its lines.

Then list the hero's own animation files, so a real one is not passed over: `pipeline/<id>/clips_all.md` (Star Rail heroes), the packs
in `inbox/`, the index of every clip of every hero and pack (`tools/anim/find_clip.sh "hook punch"`, or with pictures in
`reports/clip_index/index.html` of the main folder; rebuild with `tools/anim/clip_index.sh` when a hero or pack arrives), and the mod-site scout's list once it exists
(`reports/morning/<date>/mod_scout/index.html`). One has the action and the form does not name it: report it.

## Step 2. Build

```
tools/anim/move.sh <id> build pipeline/<id>/forms/<Name>.form.md
```

Bash timeout 600000. It checks the form, picks and fetches clips, builds, checks, saves, writes the skin, effects and
sounds, and films the real battle (no window opens). An `AUTO` line is a sum it corrected by itself (time, distance,
foot, camera): the form stays as it is, it costs no fix round, you do nothing. Read its **last line**:

- `PASS  build ...`: go to step 3.
- `STOP <step>: ... Next: ...`: do the one thing after `Next:`, nothing more. Then run **the same command** again. It
  skips what is done (`SKIP`).
  - `Next: stop and report` means just that.
  - It names a change in a recipe (keys, `Hips`, `LowerArm`...), or gives no clear change: [symptoms](references/symptoms.md).
  - `STOP watch`: [watch-fixes](references/watch-fixes.md). It only says look at a picture: report it, stop.
- `WAIT ...`: run the same command again. `WAIT memory` three times in a row: stop and report.

**Fix rounds: at most 3 per form.** One round is one change and its new run. `build` counts them and refuses a fourth.

Another clip for a beat (only when symptoms.md or a `Next:` says so): `tools/anim/move.sh <id> find <form>` lists them with
numbers; then `build` with `--pick 2=3` (beat 2, its clip 3). It remembers this.

A `recipe` beat is poses typed by hand. It is right only where no clip has the action, and only for Welt, Madara, Archer and Alice
(hand-made moves cost the most). Any other hero with one: stop and report.

**Fluid in-betweens ("motion").** A hand-made move looks like a robot when every joint goes from pose to pose at the same time. It
asks for the code-made in-betweens with `"motion": true` in its recipe (or in its `.move.json`), and a key may then end in one word for
how the change into it feels: `snap`, `drift` or `heavy`. A move that does not ask stays exactly as it was. The table of words and
what you get: `docs/pipeline/authoring-animations.md`, "Motion". Its numbers: `tools/anim/motion.json`, never a script.
**The one exception to "never edit a recipe" and "`build` writes it":** for a hand-made move of Welt, Madara, Archer or Alice you may add
`"motion"` to its recipe or `.move.json`, and one feel word at the end of a key. Change nothing else in the recipe.

**Film sizes.** Look at stills (pictures taken from a clip, `tools/anim/sheet.sh`) for review rounds; film once, at the end of the run.
The test film inside `build` is already small; run the command as written. Any other film you make for a review round
(for the video judge, or to check nothing is broken) is small too: put `FILM_SIZE=small` in front (960x540, 30 pictures a second), for
example `FILM_SIZE=small HEAVY_WAIT=3000 tools/heavy.sh tools/move_video.sh <abs>.avi <id> basic 1.0 8`. Only the final film for the owner
in `reports/morning/<date>/` is full size: the same command without `FILM_SIZE=small`, made once, at the end.

## Step 3. Look

Open **every** `PICTURE` it lists with Read. Rows of the try pictures: front, side, what the player sees. The film strip
shows the real battle. A form `WEAPON` that no picture shows: stop and report. Look for:

1. A body part missing, bent backwards or stuck in another one. A foot is wrong only when it clearly hangs in the air
   while he stands.
2. Hair, cloth or a prop flying off.
3. A T-pose (arms straight out).
4. Each `MUST_READ_AS` and `MUST_NOT` point, one by one: "I see it in picture N" or "can't tell".
5. Hit effects come off the enemy where it was hit, not out of open air (that looks random). If not, report it.

A sheet that puts ours beside a reference: the reference shows this hero's own body from a matching angle, and a body row compares
head, elbows and feet at matching moments (without it a wrong head passed on Madara).

**The tool decides.** After a `PASS` only something plainly broken in the picture (points 1 to 3) uses a fix round: see
[symptoms](references/symptoms.md), then `build` again. An `ANSWER` "no", a `NOTE` or a `LOOK` line goes in the report and
never uses a round; the result stays `kept`. A buff has no film and no hit time.
Rounds used up: list what is left. Never judge how it *feels*: the owner does that by playing.

## Step 4. Report, then stop

Start from the `REPORT` line `build` printed (after a `STOP` there is none: report that line and the steps that passed). One table row: move; kind; length; clip or recipe per beat; fix rounds;
result; hit time; rows needing game code; `ANSWER` "no", FIX, NOTE, AUTO, CANNOT SAY, WARN, LOOK and can't tell left; what you changed.

**Result** is one of: `kept`, `kept, buff: no slot yet`, `kept, not playable yet`, `kept, watch NOT PASSED`, `no PASS`,
`no clip fits`, `form has a FAIL`; any other stop: its `STOP` line.
End with: "Watch it with `tools/viewer.sh <id>`, Animations tab." No `tools/verify.sh`.

A whole move: [worked-example](references/worked-example.md). `build` itself is broken (an error, no last line as above):
[step-by-step](references/step-by-step.md), the same work with single commands.
