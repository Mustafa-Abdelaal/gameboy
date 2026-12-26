# Session 1: Madara

> **Read this first.** Session 1 stopped on the afternoon of 26 December because the owner is moving to one coordinating session. The parts for his new moves (Susanoo, fire, meteors) exist as first versions, and the footage and the shot plan are ready. **No move is rebuilt yet.** In the game his basic, light and heavy still play as the owner rejected them. His ultimate is the old one too, but it now shows the new grey meteors, and nobody has played it like that yet. Next step: finish the three parts, starting with a rebuild of the Susanoo model, then build the moves from `docs/plans/madara-moves.md`.

## Where it stands

| Part | State |
|---|---|
| Footage and real voice line | Done. 16 picture sheets with times and camera order, and the real recording of the line about the second meteor |
| Shot-by-shot plan for the light, heavy and ultimate | Done: `docs/plans/madara-moves.md` |
| Shake before the main hit, music that goes out and comes back, a muffled sound | Done and tested. Nobody has listened to it |
| Half-body Susanoo | First version. Recognisable, not good enough. **No blades show**, and the saved model is older than its build script |
| Meteors | First version, close to the anime. The ultimate has not been played with them |
| Giant wall of fire | Second version, right size, not good enough. The shapes are rounder now, but the colours are washed out and there are straight cut edges. The light attack doesn't use it yet |
| One-sided smirk | Half done. Only one corner rises now, but it floats loose from the mouth line |
| Two idles (arms crossed, shifting the fan) | Draft clips that nobody has looked at. The game can play occasional idles now, but his are not switched on |
| Basic attack | Not started |
| Light, heavy, ultimate as moves | Not started |

**Tests so far,** on this work joined with session 3's: 158 tests that touch the changed code and 114 tests of the move tools passed. All scripts load, and the check of all game data found 0 problems. **The full test set has not finished:** it was stopped after a few minutes because the PC ran low on memory. Run `tools/verify.sh` when nothing else is running.

## Where everything is

- **Comparison pictures:** `F:\Projects\gameboy\inbox\madara\review\` (on this PC only, not in git): `compare_susanoo.png`, `compare_meteor.png`, `compare_fire.png`, `basic_idles_1_smirk.png`.
- **Footage:** `inbox/madara/footage/`. Start with `NOTES.md`. Best sheets: `a4_susanoo_four_blades_burst.jpg` for the heavy, `b1_fire_signs_and_blow.jpg` for the light, `c2` to `c5` for the ultimate. Best single picture of the Susanoo: `stills/susanoo_casting_pose_two_faces_four_arms.jpg`.
- **Voice:** `inbox/madara/footage/voice/1_second_meteor_voice_only.wav`, from the anime with the music removed: "Now then, what will you do about the second one, Onoki?" The part from 2.15 to 3.95 seconds is only "what will you do about the second one?".
- **Susanoo:** `assets/props/madara_susanoo/` and `content/presentation/props/madara_susanoo.tscn`. **Meteors:** `assets/props/madara/`, `pipeline/madara/make_meteor.py`, `make_tengai_set.py`, `content/presentation/stage_sets/madara_tengai.tscn`. **Fire:** `assets/effects/madara/fire_*`, `game/battle/madara_fire_*`, `tools/fx/make_madara_fire.py`, `content/presentation/madara_fire_tsunami.tres`.
- **Idles:** `pipeline/madara/make_idles.gd` makes the clips. `inbox/madara/review/idle_variations_skin.patch` switches them on for his skin.
- **Needed on this PC to rebuild the Susanoo:** a Linux Blender in `~/.local/opt/blender-linux/` and the free base body in `inbox/madara/human_base_meshes/`. Both were added today.

## What is left, in order

### 1. The Susanoo

Rebuild it first. The build script already holds fixes that the saved model lacks: straighter and taller head, plain mouth without teeth, bigger eyes, thinner lines, ribs inside the skin, smoother armpits, a round burst of flame at each fist. From the work folder:

```
export GODOT_BIN=~/.local/opt/godot/Godot_v4.8-stable_linux.x86_64
export BLENDER_BIN=~/.local/opt/blender-linux/blender
export HEAVY_SINCE=$(date +%s) HEAVY_WAIT=1200
P=assets/props/madara_susanoo
HEAVY_POOL=wsl HEAVY_MB=2500 tools/heavy.sh tools/blender/run_blender.sh $P/make_susanoo.py --render
tools/heavy.sh tools/godot.sh headless --script res://$P/make_susanoo_props.gd
O=$PWD/trash/madara_review/susanoo
tools/heavy.sh tools/screenshot.sh $O/none.png res://$P/susanoo_stills.tscn 100000 --stills=$O
```

Then fix, biggest first:

1. **The blades don't show.** Cause unknown. All four are in the scene on the right bones, with no error in the log. The blade shader (the code that draws its surface) was rewritten after this model was built, so test again after the rebuild. If they're still missing, try the older one: `git show e56146c8~1:assets/props/madara_susanoo/susanoo_blade.gdshader`.
2. **Colour, glow and lines.** Ours is green-blue with hard dark patches; the anime is an even violet-royal blue with soft clouds. The glow is a hard shell and should be a soft haze. The lines are too thick and white.
3. **Pose and shape.** The arms spread too wide, the waist is too narrow and ends in a hard cut where dust should hide it. The hands hang open like claws. The ribs are flat bands and should be round pipes. The torn edges on the forearms look like cards and should be flames.
4. **Camera.** The normal battle views look straight through the giant, so the heavy needs its own cameras. The plan lists them.
5. **Not looked at yet:** how it grows in and dissolves (`appear` and `fade`), and how it reads against a bright sky.

It has 85 bones. The arms are `FrontL`, `FrontR`, `BackL` and `BackR`, each with `_Shoulder`, `_UpperArm`, `_ForeArm`, `_Hand`, `_Blade` and fingers. The scene's root has two sliders from 0 to 1: `build` makes it grow in and `dissolve` makes it vanish from the bottom upward.

### 2. The wall of fire

1. **Straight cut edges** in the wall and the smoke. Fade the bottom and sides of the sheets they are drawn on (`game/battle/madara_fire_wall.gdshader`, `madara_fire_bank.gdshader`) and end them at the edge of the arena.
2. **Colour and drawing.** Ours is pale cream; the anime is strong yellow on deep orange, with pointed petal tips. The first version (`git show df7e3be4`) had the stronger colours but thin, stringy shapes. `tools/fx/make_madara_fire.py` draws the textures.
3. **The jet** from his mouth should be thin and white-hot, with a glow on the floor under it. The rock scraps and light streaks should be bigger.
4. **Not checked yet:** a bright arena (`--stage=dirt_duel` on `game/dev/fire_bench.tscn`), and the cost on the real graphics card.

Its timing in seconds: jet from 0, wall opens 0.25 to 0.80, stands until 1.7, breaks up until 2.35, ground flames until 3.2.

### 3. The meteors

1. Make them about twice as large in the picture. In the anime the rock never fits in the frame.
2. The white rim of air underneath has jagged steps close up.
3. The neon city's towers and rings stand in front of the rock. Check whether that also happens in the real ultimate, and clear the view.
4. The explosions and the camera paths of the ultimate are still the old ones.

### 4. The moves, from `docs/plans/madara-moves.md`

1. **Heavy:** one blade, one blade, then two together, 4.0 seconds. Rename it from "Ashen Warden: Four Blades" to "Susanoo: Four-Armed Blade Sweep", change its text and hits in `content/moves/madara_heavy.tres`, and take the Ashen Warden out of the move. Its files can go once nothing uses them.
2. **Light:** two-hand signs, head thrown back, one wall of fire, 3.8 seconds. Four damage ticks while the wall burns, same total damage as now.
3. **Ultimate:** 7.8 seconds, with the three new sound and shake options and the real voice line in place of the computer-made `madara_second_one`. Add a row for the recording to `docs/assets.md`.
4. **Basic:** eyes move first, small head tilt, one swing, short smirk. Fix the foot that slides 16 to 21 cm and the feet and robe that sink up to 18 cm. Plan: `pipeline/madara/forms/Madara_Basic_GunbaiStrike.form.md`.
5. **Smirk and idles:** join the raised corner to the mouth line (`pipeline/madara/make_face.py`). Then apply the idle patch, film a battle, and check that his arms and the fan don't pass through his body. Where the fan sits on his back is a guess.

### 5. Checks

A reviewer who sees the reference looks at each finished move. Then run `tools/verify.sh`.

## What was learned

- **Some Sonnet helpers refuse this work.** The first fire helper and the meteor helper stopped when it came to matching the anime, because they didn't want to recreate a copyrighted scene. Nothing was blocked by a permission. A second fire helper took the job when the brief said at the top that this is a private, non-commercial fan project and that all artwork is drawn by us.
- **Memory.** Linux ran out of memory at 15:00 and restarted. A sound-separating model may have been running beside a battle film; that isn't proven. Send sound models through the waiting line too: `HEAVY_POOL=wsl HEAVY_MB=4000 tools/heavy.sh <command>`, on short clips.
- **Films of the real battle are slow with these effects.** The first fire film took over 20 minutes of processor time, so measure what the effect costs before calling it done.
- **Old project copies for filming take disk space.** `~/.cache/gameboy-*mirror*` holds 14 copies, about 40 GB in total. They can be deleted when no session is filming; the next film makes a new one.
- **Join the whole branch, not single commits.** Two old meteor files were deleted one commit too early (`1d5db36e`, repaired in `f640e63e`).
- **No real recording was found** for "Hmph.", "How disappointing." or his defeat line. The "Hmm" cut earlier is an English actor. The basic keeps its current real lines, idle 2 stays silent, and the defeat line is still made by the voice model.

## Owner's decisions of 26 December, afternoon (these win over everything below and over the spec)

1. **The Susanoo is his first form: half a body.** Waist up, no legs, no armour, no skirt, no wild hair. The owner's two pictures are the reference: `inbox/madara/spec_pictures/latest-edited.png` and `which-madaras-susanoo-stage-you-prefer-v0-ylmspsm1ahuc1-edited.png`. The other Susanoo pictures show the later, finished form; use them only for the blades and the glow.
2. **The heavy hits three times, not four:** one blade, one blade, then two blades at the same moment. The rhythm climbs. About 4 seconds in total.
3. **The meteors are normal rock meteors, just like the anime.** Dark grey rock, white torn air, no lava cracks and no flames around them.
4. **The arena may look destroyed during the ultimate** and goes back to normal afterwards.

### What the first form looks like

- A bare, muscular giant from the waist up, rising out of the ground. Deep blue see-through energy with cloudy darker patches that drift inside it.
- Thin, bright cyan-white lines run along its outline and along every muscle, like a glowing line drawing.
- One head with two faces, one looking forward and one looking back. Smooth and mask-like, small glowing white-cyan eyes, a pointed chin, and hair swept up into one tall point with lines running to its tip.
- Four arms: one pair belongs to the front, one pair to the back.
- A paler ribcage and spine show through the chest and back.
- The forearms, shoulders and waist have torn, flame-like edges, each with the same bright line around it.
- The blades look like tall curved flames of bright cyan, almost white in the middle.

## Rules for every helper on this job

- Work in `~/gameboy-work/helper-1` with `export GODOT_BIN=~/.local/opt/godot/Godot_v4.8-stable_linux.x86_64`. Several helpers share this folder: touch only the files your brief gives you, and commit only those, by explicit path (`git add <file>`; never `git add -A`, `.` or `commit -a`). If git says the index is locked, wait and try again. Don't push, don't join.
- Every Godot, Blender, film or import command goes through `tools/heavy.sh` (exit 75 means busy: try again, with `export HEAVY_SINCE=$(date +%s)` set once). Never open a window on the desktop.
- `inbox/` is shared and not in git. Add files, never change or delete any.
- Gameplay numbers live in `content/`, never in a script.
- Scratch pictures go to `trash/madara_review/<your job>/`. Before you report, put your picture beside the reference in one image and list honestly what still differs. "Nothing is broken" is not a pass; "it looks like the reference" is.

---

# The original job sheet

The decisions above win wherever this older text says something else.

## Read and look at

- `pipeline/madara/briefs/Madara_design.md`, the whole spec. It's the owner's file, don't edit it.
- `inbox/madara/spec_pictures/`: 37 pictures from the spec, in the spec's order. `overview_susanoo.jpg` and `overview_fire_and_meteors.jpg` show them together. `compare_heavy.jpg`, `compare_light.jpg` and `compare_ultimate.jpg` put the reference beside what was built.
- Footage: find his scenes from the anime and the Ultimate Ninja Storm games for the hand signs, the fire, the four-armed Susanoo and the two meteors. Save stills to `inbox/madara/footage/`. Pictures alone don't show weight and timing.
- `docs/handoffs/2026-12-26-mega/madara.md` for tool traps. Ignore its open questions; the owner has answered them by rejecting the results.

## What the references show

**Susanoo.** A giant made of see-through blue energy with bright cyan edge lines and darker blue inside. Wild upswept hair, a long-nosed demon mask with small red eyes and a pale gem on the forehead. Armour plates on the shoulders, wide skirt armour, baggy trousers, curled-up shoes. Long curved swords that glow almost white. Madara is a small dark figure at its feet.

**Fire.** A thin bright jet leaves his mouth and opens into a wall that fills the whole picture, yellow-white inside and orange outside, taller than any building. The enemies are specks in front of it. His hair and coat stream back.

**Meteor.** One huge round body of dark grey rock with fine surface detail. White streaks of torn air wrap around its underside and the clouds open in a ring around it. It covers half the sky while the landscape below is tiny. Ours is small, blocky, brown and covered in lava cracks.

## Jobs, in order

### 1. The three big things, as still pictures first
Make or find the Susanoo, the wall of fire and the meteor before touching any animation.

- **Susanoo:** two quick searches on 26 December found no free four-armed Madara Susanoo that is ready for a game. The hits were paid models, 3D-print statues and Sasuke's version. Search deeper first (Storm 4 model sites, Sketchfab, game mods). If nothing good turns up, model it in Blender from the pictures. This is the job with the most risk: nobody has shown yet how close our own model can get.
- **Meteor:** fine rock detail, dark grey, with the torn-air streaks. No visible flat faces, even when it fills the screen.
- **Done when:** a still of each, taken in the real battle scene, sits beside its reference with a list of what still differs, and the owner has the picture's full `F:\` path.

### 2. Light: Great Fire Annihilation
1. Fast hand signs with both hands in front of his chest. His model has finger bones, so this can be animated. An orange glow grows on his face and armour.
2. He breathes in and his chest expands. Then he **throws his head back and blows the fire forward**. The spec only says the head tilts forward; the owner's newer words win. His feet stay planted.
3. One gigantic advancing wall of fire over all enemies, in place of the three bursts.
4. The camera pulls back to show the size, then pans along with the wall.
5. It ends wide on a burning battlefield with Madara in front, and a tiny smirk.

Change the move from three hits to one or to a steady burn, and keep the total damage the same.

### 3. Heavy: the four-armed Susanoo
1. He raises one hand a little. One blue skeleton arm appears behind his shoulder, then the body, the four arms one after another, the armour in layers, and the four swords.
2. A held picture: Madara small in front, the Susanoo towering behind, four swords aimed at the enemy.
3. Four different blows, one per sword, each heavier than the last: onto the head, diagonal with a blue shockwave, overhead with cracking ground, then the final one with a short slow-down, the strongest shake and a blue burst.
4. Madara conducts: shoulders on the first, head on the second, chin on the third, a small hand gesture on the fourth.
5. It holds, then dissolves into blue particles from the feet up.

**Weight** comes from a slow lift before each blow, a fast drop, a short freeze on contact, the ground breaking, and the enemy being driven down. The owner's main complaint was that these blows have none. Remove the Ashen Warden from the move, its name and its voice cues.

### 4. Ultimate: Tengai Shinsei
1. He raises one hand calmly. The light darkens, a deep rumble starts and the music drops out.
2. The camera climbs past his hand and past the ruins to the sky. The meteor pushes the clouds apart. The enemies are tiny below.
3. Close-up: his eyes go from the meteor to the enemies, a very small smile, and the line about the second one.
4. A very wide shot of the first impact. Hold it; don't cut away. The sound is slightly muffled.
5. The camera tilts up again: the second meteor's shadow. Madara hasn't moved.
6. The second impact is bigger, with full sound, while the camera pulls far back over the destruction.
7. Dust settles on a battlefield you can hardly recognise. He lowers his hand, smirks faintly and stands as before. No voice after the second impact.

**The line needs a real recording.** Search the anime scene and the Storm games for him asking about the second meteor. Use the voice model only if no clean recording exists, and tell the owner if so.

### 5. Basic and idles
- Basic: the eyes move first, one swing, a tiny one-sided smirk, "Hmph." Fix the foot that slides 16 cm.
- Idle 1: arms crossed, one eye opens. Idle 2: he shifts the fan, a small chuckle, "How disappointing."

## Can everything in the spec be done?

| Point in the spec | Answer |
|---|---|
| Light, basic, idles, camera moves, faces | Yes. His face has shapes for this; a one-sided smirk has to be added |
| Music dropping out, a muffled impact, shake before the hit | Yes, but the game can't do these yet. Small additions to the battle's sound and camera code are needed |
| His eyes reflecting the explosion | Yes, as a painted glow in the eyes. A true mirror image isn't worth its cost |
| A battlefield you can hardly recognise | Yes, during the ultimate. When play continues the arena goes back to normal so you can see the fight |
| A heavy in 2 to 4 seconds | Tight. The summon, four weighty blows and the dissolve need about 4 to 4.5 seconds |
| A Susanoo that looks like the pictures | Expected to work, not proven. That is why its still picture comes first |
