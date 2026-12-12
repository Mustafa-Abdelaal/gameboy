# From a 3D model to a playable character

## The story: a puppet

You build a beautiful puppet body. On its own it just lies there.

- The **model** is the puppet's body.
- The **skeleton** (bones inside the model) is the strings. Without strings nothing can move.
- **Skin weights** say which strings pull which part of the body. The elbow string moves the forearm, not the head.
- The **animations** are the puppeteer's moves: "stand and breathe", "swing the sword", "fall down".

Your job is the body. A free website called Mixamo adds the strings. Our scripts do everything else:
they hook the strings up to Godot, make the puppeteer's moves, check them, and put the puppet on stage as a character skin.

## Read this first

- You do **one** manual thing per model: the Mixamo step. About 5 minutes of clicking.
- Everything else is one command: `tools/pipeline.sh all <id>`. It stops by itself at the Mixamo step and tells you what to do.
- Not sure what comes next? Run `tools/pipeline.sh status <id>`. It shows a checklist and the exact next command.
- Always use short paths relative to the repo folder (like `assets/characters/mira.glb`). Long Windows paths get mangled in the terminal.
- A model must be: **humanoid** (two arms, two legs, one head), in a **T-pose or A-pose** (arms out), **one body** (not a statue on a base), **textures embedded** in the file.
- Hair, cloaks and wings follow one bone each. They do not swing or flow.
- A new custom animation costs one short request to Claude (see below). Everything else is free.

## The steps

`<id>` is a short lowercase name you pick, like `mira`.

| Step | What happens, in plain words | Who | Time | Cost |
|---|---|---|---|---|
| `init <id> <file>` | Creates `pipeline/<id>/manifest.json`, the character's settings card (name, weapons, size). | Script | seconds | free |
| `inspect <id>` | Looks at the model and says if Mixamo will cope. Takes front and side pictures. | Script | 2 min | free |
| `prep <id>` | Joins the pieces into one body, sizes it to 1.8 m, saves an `.fbx` for Mixamo. Leaves out wings, cloak and long hair (they come back later). | Script | 1 min | free |
| `mixamo <id>` | Prints the exact clicks for the Mixamo website. | You | 5 min | free |
| `mixamo-done <id>` | Takes the file you downloaded from Mixamo and checks it has bones. | You run it, script does the work | seconds | free |
| `attach <id>` | Sticks the left-out pieces back on the skeleton. | Script | 1 min | free |
| `import <id>` | Copies the rigged model into `assets/characters/<id>/` and makes Godot read it with the humanoid bone map (so every character's bones have the same names). | Script | 1 to 2 min | free |
| `model <id>` | Builds the model scene: the model plus an animation player. | Script | seconds | free |
| `anims <id>` | Makes the 9 standard animations (Idle, Hit, Defeat, Slash, Shoot, HeavySlash, HeavyHeadshot, Victory, Block) fitted to this skeleton. | Script | 1 min | free |
| `qa <id>` | Number checks: no knees bending backwards, no feet in the floor, no sudden jumps. | Script | seconds | free |
| `sheets <id>` | Draws contact sheets (a strip of pictures per animation) so you can look. Opens a Godot window briefly. | Script, you look | 1 min | free |
| `wire <id>` | Writes `content/skins/<id>_default.tres`, the file that tells the game which model and animations this character uses. | Script | seconds | free |
| `all <id>` | Runs every scripted step in order. Stops at Mixamo, carries on after `mixamo-done`. | Script | about 10 min | free |
| `status <id>` | Checklist of what is done and the next command. | Script | instant | free |

Each step can be run again. Running it again overwrites its output.

After `wire` the skin exists, but a character also needs stats and moves (hit points, attack, what a basic attack does).
That is your design; the pipeline never invents it. Once `content/characters/<id>.tres` exists, run `wire` again and the skin gets the per-move animations.

## Worked example: Kiana

Kiana came from another game as 36 separate mesh pieces: body, hair, a big cloak, wings, a floating tail.

1. First try: I uploaded the whole thing to Mixamo. It bounced back to the marker screen three times. Mixamo's auto-rigger looks for two arms and two legs, and it took the wings for arms.
2. `inspect` now catches this. It said: "7 pieces stick out far behind the body (hair, cloak, wings)".
3. The fix is `--body-only`, which `prep` uses on its own when the verdict says so. It leaves out the pieces far behind the body and uploads only the body. Mixamo rigged that on the first go.
4. `attach` then took the original model, found the left-out pieces, and tied each to one bone: hair to the head, cloak and wings to the hips. They follow the body but do not swing.

## The Mixamo step in detail

Run `tools/pipeline.sh mixamo <id>`; it prints this with your real file name.

1. Go to https://www.mixamo.com and sign in (free Adobe account).
2. Click **Upload Character** and pick `pipeline/<id>/work/<id>_prep.fbx`.
3. Click the markers: **chin, wrists, elbows, knees, groin**. Each is a click on the model's picture. Click **Next**.
4. Skeleton LOD: **Standard Skeleton**. Click **Next**.
5. Wait about a minute. In the preview the character should move with arms and legs bending cleanly. Click **Next**.
6. Click **Download**. Format **FBX Binary (.fbx)**, Pose **T-pose**, tick **With Skin**. Click **Download**.
7. Run `tools/pipeline.sh mixamo-done <id>`. It finds the newest `.fbx` in your Windows Downloads folder. If it picks the wrong one, give the path: `tools/pipeline.sh mixamo-done <id> path/to/file.fbx`.
8. Run `tools/pipeline.sh all <id>` again. It carries on from there.

## Asking Claude for a new animation, cheaply

The nine standard animations come for free. A special move (a spin, a taunt, a spell) needs a new "recipe", which is a short text file of poses. That is one short request. Copy this, fill the blanks:

```
Use the author-animation skill (.claude/skills/author-animation/SKILL.md).
Character: <id>. Add a clip called <Name>: <what it looks like, 1 or 2 sentences, e.g. "she crouches, then spins once with the sword out">.
Length about <1.0> seconds. Rebuild assets/characters/<id>/<id>_anims.res, run qa, and show me the contact sheet.
Do not touch other clips.
```

Tip: describe the pose at the start, the middle and the end. Short and concrete is cheaper than long and vague. How the skill works: [authoring-animations.md](authoring-animations.md).

## When something fails

| What you see | Why | What to do |
|---|---|---|
| Mixamo bounces back to the marker screen | Parts like wings, a cloak or a tail confuse it | Set `body_only` to `yes` in `pipeline/<id>/manifest.json`, run `prep` again, upload the new file |
| Mixamo preview looks crumpled | The proportions are far from a human (big head, tiny legs) | Place the markers more carefully. If still bad, the model needs more human proportions |
| Pasted lines break in the terminal | Long Windows paths get cut | Use short relative paths from the repo folder |
| `import` or `anims` fails once, with exit code 5 | Godot's first run after new files has not settled | Run the same command again. The pipeline already retries once itself |
| `verify.sh` fails the first time | Same flake | Run it again |
| `qa` says FAIL | An animation is broken on this skeleton | Ask Claude (template above), paste the FAIL lines |
| `mixamo-done` says no skeleton | You downloaded without "With Skin" | Download again with it ticked |

Logs of every step are in `pipeline/<id>/work/logs/`.

## Limits

- **Humanoid only.** Two arms, two legs. No animals, no snakes.
- **Chibi or cartoon proportions** (huge head, short legs) may fail at Mixamo or look squashed.
- **One bone per loose piece.** Hair, cloak and wings are stuck to one bone each. They follow but do not swing, and cloth does not flow.
- **Hit effects are not in sync with the clip frames.** The flash and damage number come from the battle timing, not from the exact frame the sword lands.
- The 9 standard animations are generic. Special moves need a new recipe.

## What to tell yourself each model needs

- [ ] A **T-pose or A-pose**: arms held out, not down at the sides, not crossed.
- [ ] **One humanoid body**, standing, facing front. No base, no props joined to the body.
- [ ] **Textures embedded** in the file (a `.glb` does this naturally; for `.fbx` or `.blend` pack them).
- [ ] Separate far-out pieces (wings, cloak, hair) are fine: `prep` takes care of them.
- [ ] Normal-ish proportions if you can.

## Where things end up

| What | Where |
|---|---|
| Settings card and progress | `pipeline/<id>/manifest.json`, `status.json` (small, can be committed) |
| Big in-between files, logs, sheets | `pipeline/<id>/work/` (ignored by git) |
| Rigged model, model scene, animations | `assets/characters/<id>/` |
| The character skin | `content/skins/<id>_default.tres` |

More: the Blender half is in `tools/blender/`; the animation kit is described in [authoring-animations.md](authoring-animations.md); the Claude skill that runs all this is `.claude/skills/character-pipeline/SKILL.md`.
