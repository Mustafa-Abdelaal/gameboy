# From a 3D model to a playable character

## Who runs what

| Job | Who | Notes |
|---|---|---|
| Get a model game-ready (stock moves) | `model-onboarder` agent: Haiku, low effort, when the bones have standard or Mixamo names | Sonnet low when the model has its own bone names or a step fails |
| Make or import an animation | `animator` agent: Sonnet, medium effort | Opus only for tricky multi-part moves |
| Look at the result | `tools/viewer.sh <id>` | |

Tested once (Gintoki, own bone names): Haiku at low effort ran every scripted step, proposed the right bone map and stopped at the bone-map check as designed. It did not tell which pieces were junk, so the owner or Sonnet decides those. The animator level (Sonnet, medium) is tested on one animation only. Found animation files can be added with `tools/anim/import_clip.sh <id> <file>` (saved in the `imported` library, source noted in `pipeline/<id>/clips.json`).

## The story: a puppet

You build a beautiful puppet body. On its own it just lies there.

- The **model** is the puppet's body.
- The **skeleton** (bones inside the model) is the strings. Without strings nothing can move.
- **Skin weights** say which strings pull which part of the body. The elbow string moves the forearm, not the head.
- The **animations** are the puppeteer's moves: "stand and breathe", "swing the sword", "fall down".

Your job is the body. A free website called Mixamo adds the strings. Our scripts do everything else:
they hook the strings up to Godot, make the puppeteer's moves, check them, and put the puppet on stage as a character skin.

## Read this first

- To look at a model or its animations in a window, run `tools/viewer.sh <id or file>` (walkthrough: `docs/pipeline/viewer.md`).
- A hero from Naruto Storm files, with his own animations: `docs/pipeline/storm-import.md`.

- You do **one** manual thing per model: the Mixamo step. About 5 minutes of clicking.
- Everything else is one command: `tools/pipeline.sh all <id>`. It stops by itself at the Mixamo step and tells you what to do.
- Without that website: `tools/blender/rig_humanoid.py` builds the skeleton in Blender from a small recipe file (`pipeline/<id>/rig.json`), with bones for hair and cloth too. An agent does it; see "Without the website" in `.claude/skills/character-pipeline/SKILL.md`.
- Not sure what comes next? Run `tools/pipeline.sh status <id>`. It shows a checklist and the exact next command.
- Always use short paths relative to the repo folder (like `assets/characters/mira.glb`). Long Windows paths get mangled in the terminal.
- A model must be: **humanoid** (two arms, two legs, one head), in a **T-pose or A-pose** (arms out), **one body** (not a statue on a base), **textures embedded** in the file.
- Hair, cloaks and wings without bones of their own follow one bone each and do not swing. Hair can get its own bones afterwards: `docs/pipeline/hair-bones.md`.
- A new custom animation costs one short request to Claude (see below). Everything else is free.

## The steps

`<id>` is a short lowercase name you pick, like `mira`.

| Step | What happens, in plain words | Who | Time | Cost |
|---|---|---|---|---|
| `init <id> <file>` | Takes a model from anywhere (put it in `inbox/<id>/`; a file from outside the repo is copied there). Creates `pipeline/<id>/manifest.json`, the character's settings card (name, weapons, size). | Script | seconds | free |
| `inspect <id>` | Looks at the model and says if Mixamo will cope. Takes front and side pictures. | Script | 2 min | free |
| `prep <id>` | Joins the pieces into one body, sizes it to 1.8 m, saves an `.fbx` for Mixamo. Leaves out wings, cloak and long hair (they come back later). | Script | 1 min | free |
| `mixamo <id>` | Prints the exact clicks for the Mixamo website. | You | 5 min | free |
| `mixamo-done <id>` | Takes the file you downloaded from Mixamo and checks it has bones. | You run it, script does the work | seconds | free |
| `attach <id>` | Sticks the left-out pieces back on the skeleton. | Script | 1 min | free |
| `convert <id>` | Only for models that already have a skeleton: packs the model into one `.glb`. | Script | seconds | free |
| `bonemap <id>` | Only for already-rigged models with their own bone names: proposes the bone map for you to check. | Script, you check | 2 min | free |
| `import <id>` | Copies the rigged model into `assets/characters/<id>/` and makes Godot read it with the humanoid bone map (so every character's bones have the same names). | Script | 1 to 2 min | free |
| `model <id>` | Builds the model scene: the model plus an animation player. | Script | seconds | free |
| `anims <id>` | Makes the 9 standard animations (Idle, Hit, Defeat, Slash, Shoot, HeavySlash, HeavyHeadshot, Victory, Block) fitted to this skeleton. | Script | 1 min | free |
| `qa <id>` | Number checks: no knees bending backwards, no feet in the floor, no sudden jumps. | Script | seconds | free |
| `sheets <id>` | Draws contact sheets (a strip of pictures per animation) so you can look. Opens a Godot window briefly. | Script, you look | 1 min | free |
| `wire <id>` | Writes `content/skins/<id>_default.tres`, the file that tells the game which model and animations this character uses. | Script | seconds | free |
| `shared <id>` (or `shared all`) | Adds the shared clips (the dances in `assets/animations/shared/`) to the character's `imported` library. Skips clips that are already up to date, so it is cheap to run again. See "Dances from MikuMikuDance" below. | Script | 1 min per new clip | free |
| `all <id>` | Runs every scripted step in order, `shared` and `stock` last. Stops at Mixamo, carries on after `mixamo-done`. | Script | about 10 min | free |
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

## Route 2: the model already has a skeleton with its own bone names

Some models come already rigged, but their bones have other names (a game rip may call the upper arm `SHOULDER_L` and the knee `CLANK_L`). Mixamo is not needed. Godot just needs to be told which bone is which. `inspect` says so: verdict `already_rigged`, "has its OWN bone names, a bone map is needed". (If the bones are already called `mixamorig_...` or Godot's own names, no bone map is needed.)

1. `tools/pipeline.sh init <id> <file>` and `inspect <id>` as usual. Then `tools/pipeline.sh all <id>`.
2. `convert` packs the model into one `.glb`. A `.gltf` is a text file that points to a separate `.bin` and picture files, so it is packed byte for byte into one file (bones, weights and textures stay exactly as they were). `.fbx`/`.blend` go through Blender.
3. `bonemap` writes `pipeline/<id>/bonemap.json`, a guess from the bone names: "Godot's `LeftUpperArm` is this model's `SHOULDER_L`". **It stops here.** Open the file, check every line against the model (left and right, which bone is the knee, which is the foot), fix it, and set `"checked": true`. Then run `all` again. The helper is `tools/pipeline/propose_bonemap.py`; bones left out of the map (hair, cloth, face, helper bones) simply stay as extra bones.
4. `import` renames the bones to Godot's humanoid names while importing, so `anims`, `qa`, `sheets` and `wire` work unchanged (no `--bonemap` needed).

Settings in `pipeline/<id>/manifest.json` for this route:
- `turn_y_degrees`: set `180` if the model shows its back to the camera (Godot's front is +Z). For a `.gltf` source it turns the packed file. For a model without bones (Mixamo route) it turns the model before `prep` and `attach` (any file type): set it, run `prep --redo`, then redo the Mixamo upload. Check `inspect_renders/front.png` after `inspect`: a visible face is fine.
- `drop_nodes`: names of mesh pieces to leave out of the packed file (a scooter, a floating prop). The `.gltf` lists them as `nodes` with a `mesh`; materials in the file tell you what each piece is.

Check in the contact sheets: face to the camera, textures on, feet on the floor. Gintoki (a wooden sword and a katana, no gun) was done this way: his "Shoot" clip just raises the katana.

## Dances from MikuMikuDance

MikuMikuDance (MMD) is a free dance program; fans share dances as `.vmd` files. One dance plays on every character:

1. Convert and add it to one character: `tools/anim/import_vmd.sh <id> <file.vmd> --name Dance_<Name>`.
   It writes a neutral copy, `assets/animations/shared/<name>.json`, then fits it to that character's skeleton
   (saved in `<id>_imported.res`, noted in `pipeline/<id>/clips.json`).
2. Give it to every other character: `tools/pipeline.sh shared all`. A new character gets it on its own, because `all <id>` ends with `shared`.

A `.vmd` holds either bone keys (a dancer) or camera keys only. A camera file is refused with a message; we use our own camera.
`python3 -I tools/anim/vmd_to_shared.py <file.vmd> --info` shows what a file holds.

How the dance is converted, and why:
- **Axes.** MMD's model faces -Z and its +X is the model's left; Godot's front is +Z. Positions flip Z, turns flip X and Y.
- **Arms.** MMD models stand in an A-pose (arms about 37 degrees down); ours stand in a T-pose. Each arm turn is first swung from our arm onto the A-pose arm, then the dance turn is applied (`--arm-drop` changes the 37).
- **The "parent of all" bone is dropped.** In MMD dances it often stages the video: it snaps the dancer to a new facing at each camera cut and puts the second dancer two metres to the side. Without it the dancer faces the front. `--keep-stage-turns` keeps it.
- **Legs.** MMD drives legs from foot targets. We place each ankle where the dance puts it (scaled by our leg length) and bend the knee forward to reach it. If a foot cannot reach, the hips drop a few centimetres.
- **Floor.** An ankle never goes below its rest height, and if the toes would go into the floor the foot is lifted.
- **Size.** Hip and foot movement is stored in leg lengths, so a short and a tall character take the same steps.

Expect `qa` to warn "very fast move": MMD dances snap to a new pose in one frame on purpose. Fingers follow the dance; faces do not.
The SENTE MAIS dance (two dancers, `Dance_SenteMais_1` and `_2`) and its song (`assets/audio/music/sente_mais.wav`) are credited in `docs/assets/shared-animations.md`.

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

## Stock animation sets (random good clips until you customise)
A "set" is 9 ready-made clips (Idle, Hit, Defeat, Attack, Light, Heavy, Block, Victory, Cast) taken from the Quaternius libraries
(and later your Mixamo downloads). Sets are listed in `tools/anim/sets/stock_sets.json` (pipeline-only data: the game never reads it,
so it is JSON there, not a `.tres` in `content/`); each has a gender tag (male, female, neutral).
- `tools/anim/apply_set.sh <id> [--set <set_id>] [--gender male|female|neutral] [--seed N]` imports the set as clips `Set_Idle` ... `Set_Cast`
  into the character's `imported` library. The gender comes from `"gender"` in `pipeline/<id>/manifest.json` (default neutral).
  Without `--set` it picks one stable random set for that character (change it with `--seed`). Running again replaces the `Set_*` clips only.
  The choice is saved in `pipeline/<id>/stock_set.json`. `tools/anim/apply_set.sh --list` shows the sets.
- It does not bind clips to moves or touch skins. Look at them in `tools/viewer.sh <id>` (Animations tab).
- `tools/anim/import_stock_folder.sh` lists the Mixamo files in `assets/animations/stock/` and says which are in the catalog (see the next section). A set clip may also be `{"catalog": "Stock_Flip_Kick"}` (a catalog id) instead of a file.
- Honest note: Quaternius clips are mostly gender-neutral; the female sets are just the lighter, less heavy picks. Real feminine motion needs the Mixamo list.

## Stock animations: every character gets all
Stock animations are ready-made Mixamo clips (idle, kicks, sword slashes, deaths, a dance, an entrance ...) that every humanoid
character can play, whatever it looks like. They are different from a character's own tailor-made clips, which stay in that
character's own libraries (`custom`, `imported`). Later an in-game screen will let you assign stock clips to characters and see which fit.
- Where the files are: `assets/animations/stock/` (neutral/male clips in the folder itself, feminine ones in `female/`).
  CLAUDE.md names `inbox/` for raw downloads, but these stay here by your choice.
- The list: `content/animation_catalog/stock_clips.json`, one entry per file: id (`Stock_Flip_Kick`), file, gender, category,
  `loop`, `weapon`, `use_when` (plain words) and a `trigger` tag for situational clips (`projectile_death`, `huge_boss_hit`,
  `death_backward`, `death_right`, `hit_from_right`, `none`, or `unknown`; `needs_owner_review: true` means not judged yet), plus the
  clip length and whether the original travels (`travels`). It is plain JSON for now (not a Godot Resource) because only that later
  screen reads it; it sits under `content/` because it is gameplay-adjacent data. The game ignores it today.
  An entry can carry `"import": {"in_place": true, "trim": "a,b", "source_turn_y": 180}` for import fixes.
- `tools/pipeline.sh stock <id>` (or `stock all`) imports every catalog clip into the character's own library `stock`
  (`assets/characters/<id>/<id>_stock.res`), named as the catalog ids, so the viewer shows them as `stock/Stock_Flip_Kick`
  (`tools/viewer.sh <id>`). Clips travel in place (no walking away). Clips already up to date are skipped, so it is cheap to rerun.
  Each is recorded in `pipeline/<id>/clips.json`. `stock` is the last step of `all <id>`, so a new character gets them all by itself.
  `stock all` covers every character that has a pipeline manifest; older hand-made characters (kiana) are left out.
- Under the hood: `tools/anim/import_clip.sh <id> <file> --library stock --no-root-motion` (new `--library NAME` picks the library;
  new `--in-place` keeps the hips from moving sideways at all, for entrances and spins that walk out and back).
- Adding clips: `docs/pipeline/mixamo-shopping-list.md`.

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

## Making a model fit the Star Rail look (the `style` step)

A model from another game looks out of place next to our Star Rail heroes. The `style` step fixes that. It never touches the bones, the animations or the height.

A few words first:
- **Texture**: the picture wrapped around the model that gives it its colours.
- **Shader**: the small program that decides how each point of the model is lit on screen.
- **Toon preset**: our settings file for the cartoon-style shader, one per hero (`content/presentation/toon/<id>_toon.tres`).
- **Material**: one "surface type" of a model, with its own texture and settings.
- **Ramp**: a thin picture of colours from shadow to light that the shader reads.
- **Rim light**: a bright edge around the character. **Outline**: the dark ink line around it.

What the step does: softens how the light falls on hair and face, calms busy textures (drawn textures only a little), gives shadows a colour, adds the ink line, and writes the toon preset. If a model has one material for everything (skin, hair, cloth and armour together), it sorts the triangles (the small flat faces a model is made of) one by one.

It runs by itself, once, before `import`, for a new hero that is not from Star Rail and has no toon preset. A hero already in the game is left alone until you ask:

    tools/pipeline.sh style <id>

**Look at the result.** `tools/pipeline/style_compare.sh <id> compare` makes `F:\Projects\gameboy\reports\style\<id>_compare.png`: original, styled and Welt side by side, whole body above and head below. (For the "original" column, run `style_compare.sh <id> original` before the style step.)

**Change something.** Add the value to the `"style"` block of `pipeline/<id>/manifest.json` (that hero only), then run `tools/pipeline.sh style <id>` again. All values, with a reason for each, are in `tools/pipeline/style_defaults.json`.

| You see | Change |
|---|---|
| Bright or ragged edge light | `rim_strength` (lower) |
| Edge light wrong on one piece only | `"piece_rim": {"<piece name>": 0}` |
| Hair tips or lashes drawn as solid blocks (their picture has see-through parts) | `"piece_cut": {"<piece name>": 0.4}` (every spot of the picture less solid than this is not drawn) |
| One weapon or extra piece too bright | `"gain"` (below 1) on its `extra_pieces` entry |
| Ink line too thick or thin | `outline_width`, or `mixed_outline_width` for one-material models |
| Metal or swords too bright | `metal_gain` (lower) |
| Texture still busy | `blur_strength` (higher) |
| Drawn details washed out | `drawn_blur_scale` or `face_blur_strength` (lower) |
| Skin too pale or too strong | `skin_offset` |
| A piece treated as the wrong thing (skin as cloth) | `"pieces": {"<piece or material name>": "skin"}` |
| Skin tone leaks onto straps (one material) | `mixed_skin_colour_distance` (lower) |

**Turn it off.** Put `"style": {"enabled": false}` in the manifest and run `tools/pipeline.sh style <id>`. The original model is imported again. Running the step twice gives the same result.

See-through materials (a blush layer, for example) are left with their own look, and the step prints a note naming them.

## Adding another look (skin) to a character

One character can have several looks (for example normal, super, shadow): same stats and moves, different model. Each
look is a **skin**, a small file `content/skins/<id>_<skin_name>.tres`. Ball forms and loose face-part files are not skins.

1. Finish the base character first (all steps, `wire` done). Do it with the look you want as the default.
2. Drop the other models into `inbox/<id>/` (for example `inbox/sonic/SuperSonic.FBX`). They must already have a skeleton.
3. For each extra look run:
   `tools/pipeline.sh add-skin <id> <skin_name> inbox/<id>/<file> [--display "Super Sonic"]`
   (skin name: lowercase letters and underscores, e.g. `super`, `shadow`, `super_shadow`).
4. It converts the model, puts it in `assets/characters/<id>/skins/<skin_name>/`, and writes a short skin
   file that names `<id>_default` as its **base**: every animation, sound, face, weapon and effect comes from the base,
   also ones added later. Anything written in the skin file itself wins (`docs/decisions/004-skins-with-a-base.md`).
5. **What is checked:** the new model's bone names against the base character's. If they all match, the base animations
   are reused. If some are missing, it prints a plain warning: that look needs its own animation build. It is still registered.
6. Look at it: `tools/viewer.sh <id> --skin=<skin_name>`, or pick it in the viewer's **Look (skin)** list.

Running `wire` again never touches the extra skins (it writes only `<id>_default.tres`). Running `add-skin` again for the
same look refreshes its model and scene (do this after adding stock or shared animations to the base) but keeps its skin
file as you left it. To make the game use a look, point a character's `default_skin` at it.

## A weapon that comes with its own socket (Fate/Grand Order Arcade)

Those rigs carry a weapon bone in the hand (`wrist_r_wp`), and the weapon file is drawn around it. So nothing is measured:
`python3 -I tools/pipeline/weapon_setup.py socket <id> inbox/<id>/converted/<id>_weapon_t01.glb wrist_r_wp`
writes `assets/weapons/<id>_weapon/`, the skin and the manifest's `weapons.right` (Mash's shield). `weapons.right.muzzle`
in the manifest says where shots start, in the weapon's own space.

## Battle moments (`moments` in the skin)

Besides one clip per move, a skin can name a clip for a battle moment: `moments = { &"heavy_hit": &"imported/Ani_Hit_H", ... }` in
`content/skins/<id>_default.tres`. Names: `entrance`, `ready`, `light_hit`, `heavy_hit`, `stagger_start`, `stagger_loop`, `stagger_recover`,
`revive`, `victory`. An empty slot plays what the battle always played. `tools/validate_content.gd` reports unknown names and clips the model lacks.
Played today: `light_hit` / `heavy_hit` (a landed hit; every feedback tier above light counts as heavy) and the three `stagger_*` (a boss break
or broken enemy layers: start, loop until the stun ends or layers refill, recover). `entrance`, `ready`, `revive` and `victory` have no battle event yet:
`CombatantView.moment_clip()` / `play_moment()` are there for when they do.

## Keeping it clean

The rule: only the game's own files live in `assets/`. Everything else is moved, never deleted.

- `inbox/` (git-ignored, hidden from Godot): originals and raw downloads. Drop new models, Mixamo files and dance packs here.
- `trash/<date>/` (git-ignored): junk, with its original path kept. Only the owner empties it: `tools/cleanup.sh empty`.
- `finish <id>` (or `finish all`) runs at the end of `all`. It moves the source model and its extras from `assets/` to `inbox/<id>/`, fixes the paths stored in the manifest, and moves big leftovers in `work/` to `trash/`. It prints one "Tidy: ..." line and is safe to run again.
- `tools/cleanup.sh scan` lists what the game does not use; `tidy` moves the clear junk; `restore <path>` puts a file back; `status` shows sizes. When it is unsure, it leaves the file alone and says so. Files to keep on purpose are listed in `tools/cleanup_keep.txt`.

## Where things end up

| What | Where |
|---|---|
| Settings card and progress | `pipeline/<id>/manifest.json`, `status.json` (small, can be committed) |
| Big in-between files, logs, sheets | `pipeline/<id>/work/` (ignored by git) |
| Rigged model, model scene, animations | `assets/characters/<id>/` |
| The character skin | `content/skins/<id>_default.tres` (extra looks: `<id>_<skin_name>.tres`, models in `assets/characters/<id>/skins/<skin_name>/`) |

More: the Blender half is in `tools/blender/`; the animation kit is described in [authoring-animations.md](authoring-animations.md); the Claude skill that runs all this is `.claude/skills/character-pipeline/SKILL.md`.

`tools/pipeline.sh board` (no id) prints one row per skin: for each battle moment, whether its clip is own, borrowed, the same clip as another move, or missing.
It also marks toon look, cloth, weapon, face, sounds and effects, and lists library clips no move plays. Full detail is written to `pipeline/board.json`.
It reads the skin, animation map, clip marks and `clips.json` files as text; the old `status.json` files are ignored. Code: `tools/pipeline/board.py`.
