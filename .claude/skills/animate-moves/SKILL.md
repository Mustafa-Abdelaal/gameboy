---
name: animate-moves
description: Build a character's move from a filled-in move form (pipeline/<id>/forms/<Name>.form.md) with one safe command, look at its pictures, report. Use for "animate this form", "build Alice's basic", "animate these moves". No form yet: describe-move first.
---

# animate-moves

One command does all the building: `build`. You check the hero, run it, do what its last line says, look at the
pictures, report. **Never invent a number.**

## Words

- **Clip**: one saved animation. **Beat**: one `A` row of the form (gather, wait, strike...).
- **Join file**: `pipeline/<id>/recipes/<Name>.move.json`, pieces of clips in a row. **Part**: one piece in it.
  **Blend**: the smooth change into the next part.
- **Recipe**: a file of poses, `pipeline/<id>/recipes/<Name>_hand.json`. `build` writes it, never you.
- **Skin**: `content/skins/<id>_default.tres`, which clip, effects and sounds each move uses.
- `<id>` is the character's folder name. `<Name>` is the form's `MOVE:` line.

Idle or victory pose, no form: [idle](references/idle.md).

## Never

- Never build or save except with `tools/anim/move.sh`. `join_clips.gd` and `tools/pipeline.sh` delete clips.
- Never run two `move.sh` or Godot commands at once. One moves to the background: wait for its notice.
- Never touch anything named `kiana`, a template, `tools/anim/recipes/` or another character's files.
  Never commit or push. Never edit a recipe, the skin or what `build` wrote for effects.
- Change the form or the join file only where a `STOP` line, a `FIX` line or [symptoms](references/symptoms.md) says so.
- Never type an effect size, colour or strength. Never decide left or right from a picture.

## Step 1. Is the hero ready?

```
tools/anim/ready_check.sh <id> --moves
```

The last line ends in `READY`: go on. Else stop and report its lines.

## Step 2. Build

```
tools/anim/move.sh <id> build pipeline/<id>/forms/<Name>.form.md
```

Bash timeout 600000. It checks the form, picks and fetches clips, builds, checks, saves, writes the skin, effects and
sounds, and films the real battle (no window opens). Read its **last line**:

- `PASS  build ...`: go to step 3.
- `STOP <step>: ... Next: ...`: do the one thing after `Next:`, nothing more. Then run **the same command** again. It
  skips what is done (`SKIP`).
  - `Next: stop and report` means just that.
  - It names a change in a recipe (keys, `Hips`, `LowerArm`...), or gives no clear change: [symptoms](references/symptoms.md).
  - `STOP watch` with more than one way: [watch-fixes](references/watch-fixes.md). It only says look at a picture: report it, stop.
- `WAIT ...`: run the same command again. `WAIT memory` three times in a row: stop and report.

**Fix rounds: at most 3 per form.** One round is one change and its new run. `build` counts them and refuses a fourth.

Another clip for a beat (only when symptoms.md or a `Next:` says so): `tools/anim/move.sh <id> find <form>` lists them with
numbers; then `build` with `--pick 2=3` (beat 2, its clip 3). It remembers this.

## Step 3. Look

Open **every** `PICTURE` it lists with Read. Rows of the try pictures: front, side, what the player sees. The film strip
shows the real battle. `WEAPON` in the form names a weapon and no picture shows it: stop and report. Look only for:

1. A body part missing, bent backwards or stuck in another one.
2. Hair, cloth or a prop flying off.
3. A T-pose (arms straight out).
4. Each `MUST_READ_AS` and `MUST_NOT` point, one by one: "I see it in picture N" or "can't tell".

**"can't tell" never stops the work**: note it, go on. Only a clear "no" (an `ANSWER` "no", or something you plainly see)
uses a fix round: do what its `FIX` or `LOOK` line says; none: [symptoms](references/symptoms.md). Then `build` again.
Rounds used up: list what is left. Never judge how it *feels*: the owner does that by playing.

## Step 4. Report, then stop

Start from the `REPORT` line `build` printed. One table row: move; kind; length; clip or recipe per beat; fix rounds;
result; hit time; rows needing game code; `ANSWER` "no", FIX, NOTE, CANNOT SAY, WARN, LOOK and can't tell left; what you changed.

**Result** is one of: `kept`, `kept, buff: no slot yet`, `kept, not playable yet`, `kept, watch NOT PASSED`, `no PASS`,
`no clip fits`, `form has a FAIL`; any other stop: its `STOP` line.
End with: "Watch it with `tools/viewer.sh <id>`, Animations tab." No `tools/verify.sh`.

A whole move: [worked-example](references/worked-example.md). `build` itself is broken (an error, no last line as above):
[step-by-step](references/step-by-step.md), the same work with single commands.
