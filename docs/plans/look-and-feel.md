# Look and feel: what we have, what is weak, what to build

> **Read this first**
> 1. Most of the twelve techniques are already here. Weak: the run's arenas, feet on the floor, and moves that newer heroes share.
> 2. Do the "First five" in part 2 before anything else, because they lift nearly every hero.
> 3. Three questions for you are at the end. Work can start without the answers.

## New order, 31 December about 22:50 (the owner's answers; this wins over the order below)

- **First priority now: hit weight.** Owner: "particles and effects that give weight to hits. I noticed when comparing Archer's light attack to HSR and HSR animation have a lot of effects and particles which really gives it the feeling of energy being loaded and fired". HSR is Honkai: Star Rail, our quality bar. A particle is one of many tiny moving pictures that together make sparks or smoke. Queue row LF23; its plan is being written into `docs/plans/hit-weight-effects.md`. Archer's light attack gets it first.
- **The run's six arenas are low priority** ("I'd say they're low priority for now"). That parks items 2.3, 2.5 and 2.8 (queue rows LF3, LF5, LF8). Item 2.6 (shadows) no longer waits for them.
- **Obsidian floor:** "do what you think looks best". The plan's pick stands: pure black with a faint pool of light under the fighters.
- **Low and High graphics setting:** not yet.
- **Arena models:** a search was done, `docs/research/2026-12-31/arena-models.md`. It found free downloads for all six arenas; you would have to click each download. Parked with the arenas.
- The three questions in part 3 are answered by this.

This is stage 1 (look and plan, change nothing), written 31 December 2026. It comes from reading the code and data and from looking at about ten pictures we already had. Nothing was run. Where a verdict needs a fresh picture or a film, it says so.

**The goal in one line:** a hero stands on the ground, a hit has weight, the camera knows where to look, an effect grows and fades, and the sound lands with the hit. More things on screen is not the goal.

## Words used here

- **Arena / stage:** the place where a fight happens. Eight exist, in `content/stages/`.
- **Shader:** a small program on the graphics card that decides the colour of a surface.
- **Preset:** a saved set of light settings for one arena or one ultimate, in `content/lighting/`.
- **Clip:** one recorded body movement, such as a punch.
- **Timeline and cue:** a timeline is the script of a move. Each cue is one line in it: "at this moment, play this sound".
- **Rim light:** a thin bright edge on a hero, which separates him from the background.
- **Frame time:** how long the PC needs to draw one picture. At 60 pictures a second there are 16.7 ms (thousandths of a second) for everything.
- **Golden four:** Welt, Madara, Archer and Alice, the heroes we polish first.
- **Run arenas:** marsh, ruins, cave, forest, ember wastes and boss arena. The roguelike run uses these.
- **Golden arenas:** the obsidian arena (black floor, cyan lines) and the dirt arena.

## The answer at a glance

| Technique | Verdict | Gain if we work on it |
|---|---|---|
| 1. Procedural noise | Fine in the golden arenas, missing in the run arenas | High |
| 2. Roughness maps | Part of it | Medium |
| 3. Ambient occlusion | Missing on screen, painted onto heroes | Low |
| 4. Directional shadows | Have it, but weak | High |
| 5. High-detail meshes | Fine | Low |
| 6. Cloth and hair | Fine, not finished for every hero | Medium |
| 7. Rim light | Have it, but switched off in five run arenas | High |
| 8. Reflections | Missing | Medium |
| 9. Volumetric fog | Missing; the cheap version exists | Low |
| 10. Hit stop | Fine | Low |
| 11. Motion blur | Doesn't fit; our local tricks do | Medium (trails) |
| 12. Layered sound | Good system, uneven content | High |

# Part 1: the audit

## The stage

### 1. Procedural noise

*Rust, dirt and grain made by a formula, with no picture file.*

- **Verdict:** fine in the two golden arenas, missing in the six run arenas.
- **Today:** the obsidian floor mixes four sizes of noise (`game/battle/arena_floor.gdshader`). The dirt arena has painted ground pictures (`assets/stages/dirt_duel/`). The run arenas have one flat colour or a two-colour checkerboard (`game/battle/stage_builder.gd:69`).
- **What looks wrong:** in `reports/morning/2026-12-31-day/back_row/fight_10_back_1920x1080.png`, a run fight in the marsh, the floor is a dark checkerboard, the sky is plain green and the reeds are poles. It is the weakest picture I saw, and the run is the main game mode.
- **Do:** one shared ground shader with noise, used by all six. `StageData` (the file describing an arena) already has a `floor_material` slot for it (`game/content_types/stage_data.gd:37`).
- **Cost:** small on the graphics card, none on the processor. **Needs:** nothing first.
- **Check:** the same still of all six arenas, before and after.

### 2. Roughness maps

*Roughness says how shiny a spot is. A puddle shines, dry dirt doesn't.*

- **Verdict:** part of it.
- **Today:** the obsidian floor varies its shine (`roughness_base` 0.16, `roughness_var` 0.14). The dirt floor has no shine at all. The run floors have one even value. Heroes have this through "light maps", painted pictures that say where metal shines.
- **What looks wrong:** marsh ground should have wet patches and has none.
- **Do:** give the shared ground shader (technique 1) a "wet patches" setting. Leave the dirt arena alone; dry suits it.
- **Cost:** almost nothing on top of the noise. **Needs:** technique 1. **Check:** marsh and cave stills.

### 3. Ambient occlusion

*Soft darkening in corners and under boots, where light has trouble getting in.*

- **Verdict:** missing as a screen effect. Worth trying later, low priority.
- **Today:** no file turns it on. Heroes have this darkening painted in their light maps. A soft dark spot is drawn under each fighter (`game/battle/effects_player.gd:1252`, strength 0.4 in `content/presentation/vfx.tres:219`).
- **Why it is low:** our heroes ignore the general light that this effect darkens, so it would change the floor and props only. Our own research measured 2.4 to 8.2 ms on two weaker graphics chips in a heavy test scene (`docs/research/results/09-render-post-processing-and-lighting.md`) and advised skipping it.
- **Do:** try "contact shadows" first: short, sharp shadows right where a foot meets the floor. Research says Godot 4.8 has them.
- **Needs:** the frame time on your PC. **Check:** close still of feet in the dirt arena.

### 4. Directional shadows

*One sun that throws every shadow the same way.*

- **Verdict:** have it, but weak.
- **Today:** one sun with shadows (`game/battle/battle.tscn:38-42`). They end 20 metres from the camera, and nothing sets their softness.
- **What looks wrong, twice:**
  - Enemies stand about 15 to 17 metres from the resting camera, and the overview camera is about 21.6 metres back. In `reports/morning/2026-12-31-day/placeholders_out/test_battle_real_heroes.png` the heroes have clear shadows, while the enemies' shadows are faint or missing. The 20 metre limit is my likely cause; a test still must confirm it.
  - In the obsidian arena the floor is pure black. A dark shadow on black can't be seen, so heroes look pasted on (`docs/art/captures/g68-obsidian-idle-after.png`). A stronger shadow can't fix that. A little light under the feet can.
- **Do:** raise the distance, set the softness, and add a soft pool of light under fighters on the black floor.
- **Cost:** shadows are our biggest drawing cost, because each prop is drawn again for them (the marsh has 76 prop entries). Small props should stop throwing shadows to pay for the longer distance. **Check:** stills in the marsh, dirt and obsidian arenas.

## The fighters

### 5. High-detail meshes

*A mesh is the 3D shape of a model. The question was whether our imports keep shape and materials.*

- **Verdict:** fine.
- **Today:** all 53 character models are imported with the same settings. The `style` step of `tools/pipeline.sh` smooths the shading, calms the colours, and makes the light map and ink line for models from outside Star Rail. No hero uses a normal map (a picture that fakes small bumps). Star Rail doesn't either, so that is right for this style.
- **Two small doubts:** Godot swaps in simpler shapes at a distance, which might thin out faraway heroes. And three Madara textures (`T_CHR_Madara_BC_light` and its two "mixed" versions) lack the smaller copies that stop shimmering far away. That may be on purpose. Both need one distant still.
- **Do:** only that check.

### 6. Cloth and hair

*Coats, capes and hair that lag behind the body and settle after it.*

- **Verdict:** fine, not finished for every hero.
- **Today:** yes, we use the Star Rail cloth bones, and their clips carry their own coat movement. Godot's spring bones (bones that swing like a spring) add to that (`game/battle/combatant_view.gd:300-350`). Settings per hero are in `content/presentation/<hero>_cloth.tres`. A `gust` cue lets a blast push coats; 36 timelines use it.
- **What is weak:** the shared moves have no `gust`. Wind is 0 for everyone. Shirou's clothes and Jotaro's hair are stiff.
- **Do:** finish the existing plan (`docs/plans/motion-layers.md`) and the queued hair-bone rows. Add only the coat push in shared moves. A full cloth simulation doesn't fit: high cost, and it breaks easily on fast anime moves.
- **Cost:** about 0.33 ms of processor time per hero today. **Check:** a film; stills can't show it.

### 7. Rim light

- **Verdict:** have it, but switched off where the run needs it.
- **Today:** each preset has `rim_energy`. The heroes' bright edge reads that number (`game/battle/toon_look.gd:270`). It is 2.0 in the obsidian arena, 1.6 in dirt, 0.9 in the marsh, and **0 in forest, ruins, cave, ember wastes and boss arena**.
- **What looks wrong:** in `reports/morning/2026-12-31-day/run_check/16_fight_won_1920x1080.png` (ember wastes), Sonic is a dark shape on dark red. In the marsh, dark-clothed Madara melts into the background even at 0.9.
- **Do:** give those five presets a rim value and a colour that suits the place. Then raise the marsh.
- **Cost:** none; the shader already runs. **Needs:** nothing. **Check:** a dark hero (Madara) in all six arenas.

### 8. Reflections

*The floor mirrors the fight.*

- **Verdict:** missing. Our art target asks for "subtle floor reflections" (`docs/art/target.md:19`).
- **Three ways to do it:**
  - *Planar reflection:* draws the whole scene a second time, upside down. The cleanest and the most expensive. **Check the Godot docs first**: I did not confirm that 4.8 has this built in.
  - *Screen-space reflection:* reuses what is already on screen. Our research measured 4.5 to 10.4 ms on weaker chips in a heavy scene, and it misses see-through effects such as glows.
  - *Faked:* a soft tinted glow on the floor under each fighter. Nearly free.
- **Do:** the fake one first, as part of grounding. Try screen-space later, obsidian arena only, as a "High graphics" choice.
- **Needs:** the frame time on your PC. An earlier decision keeps reflections off until then.

### 9. Volumetric fog

*Fog that makes light beams visible in the air.*

- **Verdict:** the real one is missing, and we mostly don't need it.
- **Today:** plain distance fog (`game/battle/stage_builder.gd:60`), fake light beams (`stage_shafts.gdshader`) and drifting specks (`stage_motes.gdshader`). The beams and specks are only in the two golden arenas, where they look good.
- **Do:** give the run arenas the same beams and specks. Real fog later, if one ultimate asks for it: it measured 0.5 to 2.0 ms and easily turns the whole picture hazy.
- **Cost:** very small. **Check:** stills.

## The feel of a fight

### 10. Hit stop

*Both fighters freeze for a blink when a hit lands, so it feels heavy.*

- **Verdict:** fine.
- **Today:** `game/battle/battle.gd:2566-2585`. The attacker and target freeze, and their cloth with them. The camera, effects, sound and other fighters keep moving. The target shakes and squashes meanwhile. That is the right split. Lengths are in `content/presentation/feedback.tres`: light 3 frames, heavy 6, critical 8, killing blow 10, ultimate 8.
- **Two notes:** Welt's basic attack has no hit-stop cue. And the art target says 2 to 3 frames for heavies while we use 6. Only playing can tell which is better, so don't change it on paper.

### 11. Motion blur

*Smearing fast things, as a camera does.*

- **Verdict:** blurring the whole screen doesn't fit. Anime fights draw the smear on the weapon, and blur hides good poses. I found no built-in version in our research: **check the Godot docs first** if anyone wants it.
- **Today:** weapon trails (`weapon_trail.gd`), blade ribbons, and stretched smear shapes for Jotaro and gravity effects.
- **What is weak:** a weapon trail needs two things: a cue in the move and trail settings on the hero. Of the three shared close-range moves, only `basic_melee` has the cue. And **only one hero, Ashbrand, has the settings**. So Acheron's sword, for example, leaves no trail from this system.
- **Do:** add the cue to the other two moves, and settings to every hero who holds a blade. **Cost:** tiny. **Check:** a strip (one picture with 12 moments of a move).

### 12. Layered sound

*A good hit is several sounds: whoosh, contact, body thud, debris.*

- **Verdict:** the system is good, the content is uneven.
- **Today:** `game/audio/audio_hub.gd` has layers, random variants, small pitch changes and automatic lowering of music. Of 140 shared sounds, 22 have layers. Heavy and critical hits do; **the light hit has none**.
- **What is weak:**
  - Madara has 41 own sounds and Archer 39. Kiana has 7, Kurama 11 and Raiden Mei 12, with no layers.
  - Some files start quiet and get loud late, so the hit is heard after it is seen. The shared heavy swing take `danheng_01` is loudest at 0.37 seconds (`docs/research/results/34-battle-sound-check.md`). Nothing catches this automatically.
  - In shared moves the swing sound plays when the move starts (`game/battle/battle.gd:1894`), not when the arm swings.
- **Do:** a body layer for light hits, a check for late sounds, and the swing sound placed by a cue. A `swing` cue already exists, for ultimates.
- **Rule:** only real game sounds, never sounds made by a script. **Check:** numbers for lateness, your ears for the rest.

## The other things I checked

**Movement**
- **Wind-up and follow-through** (pulling back before a hit, settling after it). Good for the golden four. The shared moves put every cue on the moment of contact, so nothing happens after the hit.
- **Blending between clips** (sliding smoothly from one movement to the next). Fine: `pose_inertializer.gd`, with settings in `content/animation_map/motion_smoothing.tres`. Leave it alone.
- **Sliding feet.** Handled while a clip is made: `tools/anim/fit_body.gd` pins the feet. One known trap is scaling a hero's movement: 0.87 on Madara once made feet slide up to 8 cm. A film must judge the rest.
- **Live IK** (bending a leg in real time so the foot meets the ground). Missing, and not needed: our floors are flat.

**Camera**
- **Camera per move.** Fine: about 90 prepared camera moves, Star Rail's own camera paths, and one shared shake. The shared moves only have a small push in and back.
- **Depth of field** (background out of focus). Missing. Worth it later, for face close-ups in ultimates only.

**Effects**
- **Heat and shockwave distortion** (air that bends). Have it, used by Archer and Welt. Save it for the biggest hits.
- **Particles that grow and fade.** The tools are fine. What is missing is the end: in `docs/art/captures/g64-after-hits.png` nothing stays in the scene after the hit, no dust and no mark. Picture 4 of that strip also shows a hard, black-edged star.

**Light and colour**
- **Bloom and exposure** (glow around bright things, and overall brightness). Fine, set per arena.
- **Colour grading** (one colour mood for the picture). Part of it: contrast and saturation per preset. Enough for now.
- **Light during ultimates.** Strong where a hero has his own preset: Welt, Madara, Archer, Alice, Gintoki, Jotaro, Mash, Mydei, Shirou. Others share a generic one.
- **A missing connection.** The obsidian floor's bright lines have a dimmer called `emission_scale` (`game/battle/arena_floor.gdshader:23`). Its note says the light preset turns it down in ultimates. Nothing in the game ever does. So the lines keep glowing and compete with the hero.
- **Very bright moments.** Welt's ultimate has one fully pink and one nearly white picture (`docs/art/captures/g68-obsidian-ultimate.png`). A flash limit exists; confirm it covers both.

**One game or many?**
- Heroes from Star Rail, Naruto Storm and Fate sit well together in the pictures I saw. The enemies stand out more: they look more realistic and painted than the heroes.

# Part 2: the plan

## Ranked list

Ranked by how much you see it, how often, what it costs to build and run, the risk, and how many heroes it lifts.

| Rank | Change | Seen | Build | PC cost | Risk | Lifts |
|---|---|---|---|---|---|---|
| 1 | Rim light on in the run arenas | Every run fight | Tiny | None | Low | All |
| 2 | Real ground in the run arenas | Every run fight | Medium | Small | Low | All |
| 3 | Fighters stand on the floor | Every fight | Medium | Small | Medium | All |
| 4 | Shared moves get trail, push and dust | Every attack with a shared move | Medium | Small | Medium | Many |
| 5 | Hit sounds land on time, with body | Every hit | Small | None | Low | All |
| 6 | Obsidian floor dims in ultimates | Ultimates there | Tiny | None | Low | All |
| 7 | Beams, specks and sky in run arenas | Every run fight | Medium | Small | Low | All |
| 8 | Enemies match the heroes' style | Every fight | Medium | None | Medium | All |
| 9 | Contact shadows | Close shots | Small | Unknown | Medium | All |
| 10 | Floor reflections | Obsidian only | Medium | High | Medium | All |
| 11 | Blurred background in close-ups | Some ultimates | Medium | Medium | Medium | Few |

**First five:** ranks 1 to 5. Rank 6 is so small that it can go along with rank 1.

**Leave alone:** clip blending, hit-stop lengths, the camera system, hero materials. They work, and changing them risks a lot.

## The benchmark shots

A benchmark is a fixed set of shots that we take before and after every shared change. Without it, a change can lift one ultimate and quietly spoil normal fights.

| Name | What it shows | Hero and move | Arena | Kind |
|---|---|---|---|---|
| `idle_alice_dark` | Loose clothing, feet, black floor | Alice standing | Obsidian (dark) | Still |
| `idle_team_bright` | Shadows, colours | Golden four standing | Dirt (bright) | Still |
| `idle_team_run` | The core mode, dark hero on dark | Golden four standing | Marsh | Still |
| `basic_welt` | A basic hit | Welt's basic | Dirt | Strip |
| `heavy_archer` | A heavy hit | Archer's heavy | Obsidian | Strip |
| `ultimate_madara` | Light, camera, big effects | Madara's ultimate | Obsidian | Strip, film when needed |
| `heavy_acheron` | A move from the shared set | Acheron's heavy (she has no own script for it) | Marsh | Strip |

**Rules for the pictures**
- One folder per work item: `reports/look/<item>/`.
- Pairs sit next to each other: `idle_alice_dark_before.png`, then `idle_alice_dark_after.png`.
- Same camera, frame number and size (1920 x 1080 for stills). Only the change may differ.
- An item takes only the shots listed in its row, plus `idle_team_bright` as a guard against spoiling what is good.

## What each kind of check costs

| Check | Memory | Note |
|---|---|---|
| Still or strip on the graphics card | About 2,100 MB on the Windows side | Through `tools/heavy.sh` |
| Still on the slow route | About 4,200 MB on the Linux side | When the card is busy |
| Film | About 2,100 MB on the Windows side | **One at a time on the whole PC**, so scarce |
| One test file, or the content check | About 2,400 MB on the Linux side | |

## Rules every item keeps

- Every look and timing number goes in a `.tres` file under `content/`, never in a `.gd` script. Most belong in `content/presentation/battle_presentation.tres`.
- Extend what exists. `LightingDirector` is the only owner of light, `CameraDirector` the only mover of the camera.
- At most three flashes a second. `FlashLimiter` guards this; never go around it.
- Turn heavy screen effects on or off when a battle starts, never in the middle: switching can cause a stutter.
- One technique per item. If a picture gets worse, we must know why.
- PC cost: items 2.5 to 2.8 and stage 4 add drawing work, so measure them as in item 2.2. The others add next to nothing. No item should add much memory.

## Stage 2: shared basics

### Item 2.1: the benchmark set
- **Change:** one script that takes every still and strip in the table and names it `_before` or `_after`. It must be able to choose the arena and team. It reuses `tools/screenshot.sh` and `tools/move_strip.sh`.
- **Files:** new `tools/look_set.sh`, a short section in `docs/testing.md`.
- **Done when:** two runs without changes give the same stills, and the first `_before` set exists.
- **Builder:** Sonnet. **Judge from:** stills and strips.

### Item 2.2: measure the frame time
- **Change:** nothing in the look. Measure frame time on the owner's graphics card (RTX 2060), standing still and during Madara's ultimate, in the obsidian arena and the marsh.
- **Files:** result in `docs/research/results/`.
- **Done when:** four numbers are written down, with the space left under 16.7 ms.
- **Builder:** Sonnet. **Judge from:** numbers. Items 4.1, 4.2 and the contact-shadow half of 2.7 wait for this.

### Item 2.3: rim light in the run arenas
- **Change:** `rim_energy` and rim colour in the forest, ruins, cave, ember wastes, boss arena and marsh presets. Start near 1.2 to 1.6 and judge by eye. If a hero is still as dark as the background, make the background a bit lighter or duller, not the hero brighter.
- **Files:** those six files in `content/lighting/`.
- **Done when:** Madara's outline reads at a glance in all six, and no hero looks outlined in neon.
- **Shots:** `idle_team_run`, plus the same still in the other five. **Builder:** Sonnet. **Judge from:** stills.

### Item 2.4: dim the obsidian floor in ultimates
- **Change:** connect the preset's `floor_glow` to the floor shader's `emission_scale`. `LightingDirector` already does this for simple floors (lines 41-45 and 202-204), but not for shader floors.
- **Files:** `game/battle/lighting_director.gd`, one test.
- **Done when:** a test shows the value falling during an ultimate and returning after it. The lines are clearly weaker in the strip.
- **Shots:** `ultimate_madara`, `idle_alice_dark` (must not change). **Builder:** Opus, shared battle code. **Judge from:** strip.

### Item 2.5: one ground shader for the run arenas
- **Change:** a shader with two noise sizes, two colours, wet patches and a soft fade at the far edge. Put it in each arena's `floor_material`, with its own numbers. Start with the marsh only, then the other five.
- **Files:** one new shader in `game/battle/`, one material per arena, six files in `content/stages/`.
- **Done when:** no checkerboard is left, each arena has its own ground, and shadows still show clearly.
- **Shots:** `idle_team_run` and the other five arenas. **Needs:** 2.3 first, so light and ground aren't judged together.
- **Builder:** Opus for the marsh, Sonnet for the rest. **Judge from:** stills.

### Item 2.6: shadows that reach the enemies
- **Change:** first one test still at 20 and at 35 metres, to prove the cause. Then set distance and softness, and stop small props throwing shadows.
- **Files:** `game/battle/battle.tscn`, `game/content_types/stage_data.gd`, `game/battle/stage_builder.gd`, and the numbers in `content/presentation/battle_presentation.tres`.
- **Done when:** every enemy has a visible shadow in the marsh and dirt arenas, and hero shadows aren't blurrier or jagged.
- **Shots:** `idle_team_bright`, `idle_team_run`. **Builder:** Opus. **Judge from:** stills.

### Item 2.7: feet on the floor
- **Change:** extend the existing soft spot under each fighter. On a dark floor it becomes a faint, cool pool of light with a small dark centre. Which one an arena uses is a setting. Then try Godot's contact shadows as a second, separate test.
- **Files:** `game/battle/effects_player.gd` (around line 1252), `content/presentation/vfx.tres`, stage data.
- **Done when:** in the obsidian still you can tell where the feet touch, and a jumping hero's spot shrinks or fades. It must not look like a spotlight or a selection ring.
- **Shots:** `idle_alice_dark`, `heavy_archer`, `idle_team_bright`. **Builder:** Opus. **Judge from:** stills and a strip.

### Item 2.8: air and sky in the run arenas
- **Change:** use the light beams, drifting specks and a graded sky in the six run arenas, each with its own mood: mist in the marsh, embers in the wastes, one beam in the cave.
- **Files:** `content/stages/`, using the existing `stage_shafts` and `stage_motes` shaders.
- **Done when:** each arena is recognisable from its still, and nothing drifts in front of a face.
- **Shots:** all six arenas. **Needs:** 2.5. **Builder:** Sonnet. **Judge from:** stills.

### Item 2.9: enemies in the same style
- **Change:** first a side-by-side still of three common enemies next to Welt. Then run the existing `style` step on the worst one.
- **Files:** that enemy's model folder and its toon preset in `content/presentation/toon/`.
- **Done when:** the enemy's shading, ink line and colour strength sit near Welt's in `style_report.json`, and by eye.
- **Shots:** `idle_team_run`. **Builder:** Opus, it must match a reference. **Judge from:** stills.

## Stage 3: moves and battle feel

### Item 3.1: weapon trails in the shared light and heavy moves
- **Change:** add the trail start and stop cues to `light_melee` and `heavy_melee`. Give Acheron trail settings first, then the other heroes who hold a blade and have no trail of their own.
- **Files:** two files in `content/presentation/timelines/`, new files in `content/presentation/weapon_trails/`, those heroes' files in `content/skins/`.
- **Done when:** the trail starts with the swing and is gone shortly after contact. Heroes without a weapon show no trail and no error.
- **Shots:** `heavy_acheron`. **Builder:** Sonnet. **Judge from:** strip.

### Item 3.2: what happens after the hit
- **Change:** in the shared moves, add a coat push at contact, then dust at the target's feet that spreads and fades within about half a second. Heavy moves also get a short light on the floor. Tie dust colour to the arena.
- **Files:** the shared timelines (`light_melee`, `heavy_melee`, both `*_projectile`), and existing dust and debris effects.
- **Done when:** the strip shows something fading after contact, and a basic attack stays clearly quieter than a heavy one.
- **Shots:** `heavy_acheron`, `basic_welt` (must not change). **Needs:** 3.1. **Builder:** Opus. **Judge from:** strip, then **one film**.

### Item 3.3: a check for late sounds
- **Change:** a script that reads each contact sound and lists those whose loud part starts later than about 0.05 seconds. Put the limit in `content/`. It reports first; it only blocks once the list is clean.
- **Files:** a new tool in `tools/`, called from `tools/verify.sh`.
- **Done when:** it finds the known late swing `danheng_01`, and does not flag Archer's basic, which was fixed.
- **Builder:** Sonnet. **Judge from:** numbers.

### Item 3.4: a body under the light hit
- **Change:** give `hit_light` a quiet body layer, as the heavy hit has. Fix or replace the late files found by 3.3.
- **Files:** `content/audio/audio.tres`, a real game sound, and its row in `docs/assets/`.
- **Done when:** the check in 3.3 passes, and light is still quieter than heavy. The owner listens.
- **Needs:** 3.3. **Builder:** Sonnet. **Judge from:** playing.

### Item 3.5: the swing sound on the swing
- **Change:** put a `swing` cue in the shared close-range moves, just before contact. Today that cue is meant for the openings of ultimates (`game/content_types/timeline_cue.gd:26`), so first check that it works in a normal move. Stop the automatic one at the start of the move for those timelines, so it doesn't play twice.
- **Files:** `game/battle/battle.gd` (line 1894), `game/battle/cue_player.gd` (line 1391), the shared timelines, one test.
- **Done when:** a test shows exactly one swing sound per move, before contact, for shared and own timelines.
- **Builder:** Opus, shared battle code. **Judge from:** the test, then **one film with sound**.

### Item 3.6: small gaps in the golden four
- **Change:** add the missing hit stop to Welt's basic. Replace the hard black-edged star in the hit effect with a soft-edged one.
- **Files:** Welt's basic timeline, the hit effect it uses.
- **Done when:** the strip shows a soft star, and the freeze matches the "light" length.
- **Shots:** `basic_welt`. **Builder:** Opus. **Judge from:** strip.

**Already in the queue, so not repeated here:** enemy sounds, more sounds per hero, camera directions for new Star Rail heroes, Madara's lighting and stillness, cloth and breathing for the other heroes, and hair bones for the stiff ones.

## Stage 4: cinematic extras, only where they help

### Item 4.1: floor reflections, obsidian arena only
- **Change:** read the Godot docs on planar reflections first. Then test screen-space reflections at half size, switched on at battle start under a "High graphics" setting.
- **Done when:** the reflection is faint, the frame stays under 16.7 ms in Madara's ultimate, and "Low" looks as it does today.
- **Needs:** 2.2 and 2.7. If 2.7 already looks right, skip this item.
- **Shots:** `idle_alice_dark`, `ultimate_madara`. **Builder:** Opus. **Judge from:** stills and frame time.

### Item 4.2: blurred background in close-ups
- **Change:** a camera setting used by face close-ups in one ultimate (Alice's) as a trial.
- **Done when:** the face is sharp, the background soft, and the change is not visible as a jump.
- **Needs:** 2.2. **Builder:** Opus. **Judge from:** strip, then **one film**.

### Item 4.3: one shockwave for the biggest hits
- **Change:** reuse the existing distortion shader for a ring at the last hit of ultimates that have none.
- **Done when:** it lasts under half a second and never covers a face or a damage number.
- **Shots:** an ultimate that uses the shared template. **Builder:** Opus. **Judge from:** strip.

**Not planned:** real volumetric fog, whole-screen motion blur, full cloth simulation, live leg bending. Each costs more than it shows in this game. Reopen one only when a certain move needs it.

## Order of work

1. Item 2.1 (benchmark) goes first. Nothing shared changes before its `_before` pictures exist.
2. Side by side: 2.2 (frame time), 2.3 (rim light), 2.4 (floor dimming), 3.3 (late sounds).
3. Then 2.5 (ground), 2.6 (shadows) and 2.7 (feet), one after another: all three change how the floor looks.
4. Side by side again: 2.8 (air and sky), 2.9 (enemies), 3.1 and then 3.2 (trails, aftermath), 3.4, 3.5, 3.6.
5. Stage 4 last, and only what the pictures still ask for.

Films needed for the whole plan: three, plus any the owner asks for. Everything else is judged from stills, strips or numbers.

## What goes into a skill or a check

So a new hero or arena starts from the lesson instead of learning it again:

| Lesson | Where it goes |
|---|---|
| An arena needs a rim light above 0 | Content check (`game/content/content_validator.gd`), after 2.3 |
| An arena needs a ground material, not a flat colour | Content check, after 2.5 |
| A shared close-range move needs a trail and a swing cue | Content check, after 3.1 and 3.5 |
| A contact sound must be loud within the limit | The new sound check, item 3.3 |
| Something must fade out after a hit | `animate-moves` skill, step 3 (Look) |
| A new hero is looked at in the marsh, the obsidian and the dirt arena | `character-pipeline` skill, "Done means" |
| Outside models and enemies go through the `style` step | `character-pipeline` skill |
| A hero who holds a blade needs trail settings or an own trail | Content check, after 3.1 |
| Before and after pictures use the benchmark names | `docs/testing.md` |

# Part 3: questions for you

**1. Should the run's arenas be improved with our own ground, light and air now, or wait for real arena models?** The run is the main mode, but its six arenas are still stand-ins built from simple shapes. A queue row waits for you to put downloaded arenas in `inbox/arenas/`.
- *Now:* ground, sky and light get better soon. The props stay simple.
- *Wait:* no work on something we may replace, but the run keeps its weakest look.
- **My pick: now.** Light, air and the ground shader can be reused with real models later. **Without an answer:** we start with the marsh.

**2. Should the black floor of the obsidian arena stay pure black?** Heroes seem to float there, because no shadow can show on black.
- *Keep it black and add a faint pool of light under each fighter:* the look you chose stays.
- *Make the floor a very dark grey-blue:* shadows show naturally, but it loses some of its sharp contrast.
- **My pick: keep it black, with the light.** It changes the arena's character least. **Without an answer:** we do that and show you the pair.

**3. Do you want a Low and High graphics setting?** Some extras, such as floor reflections, may be too heavy for a weaker PC.
- *Yes:* extras go into High, and Low stays smooth. We must check both.
- *No:* one look to maintain, but we skip anything that slows a normal PC.
- **My pick: yes, but only once the first real extra is worth having.** **Without an answer:** no setting is built, and reflections stay off.

# What I could not judge without running the game

- The real frame time on your graphics card. It has never been measured.
- Whether the 20 metre limit is truly why enemies lack shadows.
- How hit stop, sound timing and foot contact feel in motion.
- Whether faraway heroes lose detail or shimmer.
- How contact shadows look on our heroes.

**Bottom line:** the techniques are mostly here. Give the run's arenas the care the golden arenas got, put the fighters on the floor, and give the shared moves a swing and an aftermath.
