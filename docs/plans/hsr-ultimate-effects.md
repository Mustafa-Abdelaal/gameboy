# The heroes' real Star Rail ultimate effects (golden-stage slice G47)

**Owner rule (2026-12-19, repeated 2026-12-20): use Honkai: Star Rail (HSR) assets whenever possible.** This is a private project. The HSR characters are finished assets to build and prove the game with, and the owner will replace them with original characters and animations later. Don't raise license concerns.

**Where this stands (2026-12-20):** Claude has declined to rebuild HSR's effects from the game files and to copy more of its voice, music and sound recordings. That is Claude's limit, not the owner's choice. The effects in the battle are our own designs: never describe them as HSR's, and tell the owner plainly when something they want falls under this.

> **Read this first**
> 1. Welt's black hole is about two thirds of the way there already: every particle number decodes exactly, and most of its textures and meshes are already in the repo. Saber, Archer and Mydei have not been exported yet, but the game files are listed and one script can export them.
> 2. We can copy the numbers, textures and meshes exactly. We can't copy the game's shaders, so we write about six small Godot shaders that do the same jobs. The look will be close but not identical. Most of the tuning goes into glow strength and the screen-bending layers.
> 3. The work is 13 slices of 40 to 60 agent turns each, starting with Welt (slices 1 to 7). You're needed about four times, 2 to 4 hours in total, mostly playing and judging.

Written 2026-12-19 for the owner's decision of the same day: the ultimates use the real Honkai: Star Rail (HSR) effects, namely Welt's black hole, Saber's sword light and particles, Archer's bow, arrows and Unlimited Blade Works, and Mydei's throne. This plan is golden-stage slice `G47` in `docs/plans/golden-stage.md`. Marks used: **checked** means I looked at the files or ran a listing on 2026-12-19, and **guess** means it's my judgement, with the reason given.

## Words used here

- **Effect prefab:** HSR stores each effect as a "prefab", a saved bundle of objects. Welt's ultimate is 17 of them, named `skill03_ready` and `skill03_start01` to `start16`. Each is one timed piece of the black hole.
- **Layer:** one object inside a prefab. That might be a glow sprite, a spinning ring mesh or a burst of sparks. One prefab has 5 to 20 layers.
- **Particle system:** a layer that spawns many small sprites or meshes. Its numbers include how long it runs, how long each particle lives, how fast particles fly, their size, their colour over time and how many appear in a burst.
- **Decode:** turning the game's raw bytes back into readable numbers. The tool `tools/hsr/decode_particles.py` already does this.
- **Shader:** the small graphics-card program that decides how a surface looks (glow, dissolve, scrolling smoke). **Material:** a shader plus its settings (textures, colours, strengths).
- **Effect animation clip:** HSR also animates some effect meshes over time (the black hole ball grows, then collapses). Those are separate `.anim` files.
- **Timeline (`.playable`):** HSR's script for an ultimate. It says at which second each effect prefab starts, alongside the hero's body clip and camera clip. Each hero has one (`character_<hero>_00_skill03_timeline.playable`, **checked** in the asset map).
- **AnimeStudio:** the Windows program that pulls files out of the installed game. The `hsr-export` skill drives it from WSL.
- **Block:** HSR's encrypted package files (`.block`). One block holds many assets.
- **LOD copies:** `_lod0` / `_lod1` prefabs are cheaper copies of the same effect. We skip them and use the full-quality base prefab.

## What we already have, hero by hero

| Hero | Ultimate effect prefabs in the game | Raw particle data on disk | Textures and meshes in the repo | Effect animation clips | Timeline |
|---|---|---|---|---|---|
| **Welt** (black hole) | 17 base prefabs (`skill03_ready`, `start01` to `start16`) | **Yes, all 76 Welt prefabs**, in `C:\Users\Mustafa\Downloads\hsr\welt\effects_dump\prefabs\` (raw particle bytes plus names, positions and scales). Materials as JSON in `effects_dump\materials\` (187 folders) | 97 textures and 28 meshes in `assets/effects/welt/`, including the black hole ball mesh `eff_avatar_welt_skill03_bkackball.fbx`. **Missing 11 textures** the ultimate uses (`Eff_Aura_83`, `Eff_Distortion_10`, `Eff_Glow_04`, `Eff_Glow_36`, `Eff_Glow_44`, `Eff_Mask_07`, `Eff_Noise_01`, `05`, `08`, `11`, `23`) plus the ripple-circle, plane, quad and sphere meshes. All of them sit in the one block AnimeStudio couldn't read | Listed in the map (6 clips under `effects/eff_animation/avatar/welt_00/`), **not exported** | Listed, not exported |
| **Saber** (sword light) | 18 base prefabs (`skill03_ready`, `start01` to `start06`, `boom`, `hit`, the weapon and camera pieces) | No | No | 42 effect-clip entries in the map, not exported | Listed, not exported |
| **Archer** (bow, arrows, Unlimited Blade Works) | 37 base ultimate prefabs: `scene_01` to `05` (the sword-field world), `swordarray*`, `swords_*`, `swords_hit_01` to `07`, `jianyu` (sword rain), `boom_01` to `04`. **The bow and arrow are mostly his skill, not his ultimate:** `skill02_weapon`, `skill02_boom`, `skill02_tailing` (the arrow's trail) and so on | No | No | Listed, not exported | Listed (skill03, and two skill02 ones) |
| **Mydei** (throne) | 10 base prefabs: `skill03_throne`, `crystal`, `crystal02`, `boom`, `scene`, `scene02`, `start01`, `start02`, plus the ready and camera pieces | No | No | Listed, not exported | Listed |

Already done for Welt in earlier work: the decoder (`tools/hsr/decode_particles.py`, which reads all 1,484 particle objects in Welt's dump exactly, see `docs/research/results/02-vfx-decode/README.md`), the "shopping list" of every layer (`docs/art/welt-effects-ingredients.md`, the ultimate starts at the heading "Ultimate black hole"), and the export scripts in `tools/hsr/`.

The asset map caches for all four heroes are already in `~/.cache/hsr-export/<hero>.json` (Mydei's file is `mydeimos.json`), so the "which block holds what" lookup costs nothing.

What the game plays today: our own designs, built with the `SceneFx` player (`game/battle/scene_fx.gd`, which plays a list of glow, mesh and spark layers from a `SceneFxLook` file). They are Welt's "Event Horizon Lattice" (`content/presentation/effects/welt_lattice_*.tscn`) and the `archer_ult_*`, `mydei_ult_*` and `saber_ult_*` scenes. They stay in place until each replacement passes. Then they go to `trash/` through `tools/cleanup.sh`.

## What must still be exported, and how

Everything runs from WSL. AnimeStudio is a Windows program, so its memory comes from Windows, not from the 10 GB WSL limit. It still counts as a heavy job: run one at a time.

1. **Welt's missing textures and meshes.** The block `69ed5fc9b2b6961bd0e25397d9f86353.block` used to loop and eat over 8 GB because AnimeStudio fully reads every shader in it, even when only textures are asked for. The fix, found in AnimeStudio's source but not tried yet, is to tell it to skip shaders: in `tools/hsr/export_welt_effects.py`, the `--types` value becomes `Texture2D Shader:None` (and `Mesh Shader:None`). Then:
   `python3 -I tools/hsr/export_welt_effects.py /mnt/c/Users/Mustafa/Downloads/hsr/welt/effects_export`
   It skips blocks already done. Then pack the meshes with `tools/hsr/objs_to_fbx.py` (Blender, command in its header). If `Shader:None` isn't enough, the fallback is to set Shader to off in `AnimeStudio.CLI.dll.config` (details in `docs/research/results/02-extract-vfx-and-particles.md`, finding 3).
2. **Welt's effect animation clips and timeline.** Same AnimeStudio command pattern as `tools/hsr/dump_effect_prefabs.py`. Use `--types AnimationClip` on the containers under `effects/eff_animation/avatar/welt_00/`. The timeline is `camera/timeline/avatar/character_welt_00_skill03_timeline.playable`, with `--types MonoBehaviour --export_type Raw` plus `--export_type JSON`. The block names come from `~/.cache/hsr-export/welt.json`.
3. **Decode Welt's ultimate particles.** UnityPy isn't installed yet. Make a venv in the scratchpad (`pip install UnityPy==1.25.4`), then:
   `python -I tools/hsr/decode_particles.py /mnt/c/Users/Mustafa/Downloads/hsr/welt/effects_dump <out> '*skill03*'`
4. **Saber, Archer and Mydei: everything.** The Welt scripts have Welt's name hard-coded (`dump_effect_prefabs.py`, `build_welt_effects_manifest.py`, `export_welt_effects.py`), and the material dump uses a lookup table that is wrong when two blocks reuse an id (`tools/hsr/README.md` says so). Slice 8 turns them into one command, `tools/hsr/export_effects.py <hero> [--moves skill03,skill02]`, which does the whole chain: prefabs (raw and JSON), materials, texture and mesh list, textures and meshes, effect clips, timeline. Each hero takes about 30 to 90 minutes of mostly waiting (**guess**, from Welt's run, where one block could take several minutes).

## How close to the original we can get

| Part | How close | Why |
|---|---|---|
| Timing, counts, sizes, speeds, colours over time, size over time | **Exact** | The decoder reads every particle number byte for byte (**checked** for Welt: 1,484 of 1,484 objects) |
| Textures and meshes | **Exact** | They export as PNG and OBJ/FBX unchanged |
| Positions and nesting of the layers | **Exact** | Saved in the prefab's Transform JSON |
| When each prefab starts during the ultimate | **Exact if the timeline decodes, otherwise about 1 to 2 frames off** | HSR's timeline file holds it. The hero's body clip doesn't: Welt's `Ani_Skill03.anim` (8 s at 60 frames a second) has no animation events (**checked**). The timeline is stored as Unity Timeline data plus HSR's own track types without field names, so decoding it is a gamble (**guess**). The fallback is to read the times off a 60 fps recording |
| Shaders (how a layer looks: glow, dissolve, smoke scroll, screen bending) | **Close, not identical** | HSR's compiled shaders can't be turned back into readable code in any practical way (some are over 100 MB, and the decompiler output has no names). We hand-write about six Godot shaders, one per family the materials use (glow, dissolve, dissolve with swirl, scrolling texture, screen distortion, ground decal), using the property names in the material JSON. That covers all 166 of Welt's ultimate and attack materials (per the research doc). The other heroes may use a few more families |
| Unity particle features Godot lacks | **Workarounds** | Godot has one sub-emitter per system (Unity allows a list), no burst list (we use one emitter per burst), no lights module (we animate a light instead), and mesh-shaped emitters need their points baked first |
| Brightness and bloom | **Needs tuning by eye** | Our renderer's colour handling (AgX tone mapping, our glow settings) differs from HSR's. Emission strengths will need one scale factor per hero |
| Screen-wide parts (colour grading, radial blur, the world swap in Unlimited Blade Works) | **Partly** | Some of these live in the timeline's own tracks, not in effect prefabs. We rebuild them with what the ultimate takeover already has (`takeover_stage.gd`, the wipe and light shaders) |

My overall estimate (**guess**, from the table): from the battle camera, mesh-heavy effects (Welt's ball, Mydei's throne, Archer's swords) should read as the same effect. Shader-heavy ones (Saber's light, every screen-bending layer) will look like a close cousin until tuned against video frames.

## How the build works

The key is a generator, not hand-building. Welt's ultimate alone has about 200 layers across 17 prefabs (**checked** roughly from the ingredients tables). Archer's has 37 prefabs. Hand-placing that would take weeks. Instead, one script reads the decoded data and writes one Godot scene per prefab:

- Each particle layer becomes a `GPUParticles3D` (Godot's particle node). Layers with one still particle become a plain mesh, which is simpler and exact.
- Each material becomes one of our shaders, with the textures and settings copied over.
- Each effect animation clip becomes a Godot `AnimationPlayer` track.
- Output goes to `assets/effects/<hero>/hsr/<prefab>.tscn`. Shared HSR textures (many are shared between heroes) go in `assets/effects/hsr_common/`, keyed by their HSR name, so nothing is stored twice.

Then a small "HSR ultimate" player starts each prefab at its time from the timeline, attached to the right place (the hero, the target or the stage centre). Those times are presentation numbers, so they live in `content/presentation/`, following the repo rule that numbers stay in `content/`.

**Order with the other open slices:** this builds on G45 (the heroes' real Star Rail ultimate body and camera clips, in progress). Effects need the real clip to line up against. G44 (deaths and phase changes wait until the ultimate ends) is separate. Slices 1 to 5 below can start now. Slice 6 waits for G45.

## Build slices, in order

Each slice is one fresh agent for 40 to 60 turns. "Heavy" means it runs Godot, Blender or AnimeStudio, so check memory first (the global memory rule).

### Welt's black hole

**1. Finish Welt's ingredients** (sonnet, heavy)
- Read: this plan's export section, `tools/hsr/README.md`, `tools/hsr/export_welt_effects.py`, the `hsr-export` skill, `docs/research/results/02-extract-vfx-and-particles.md` finding 3.
- Do: add `Shader:None`, export the missing block, pack meshes to FBX into `assets/effects/welt/`, and export the 6 effect clips and the timeline (raw and JSON) to `Downloads/hsr/welt/`. Set up the UnityPy venv and decode `*skill03*`, then save `summary.json` as `docs/research/results/02-vfx-decode/skill03_summary.json`. Add rows to `docs/assets.md` and update `tools/hsr/README.md`.
- Done when: every texture and mesh named in the ultimate section of `welt-effects-ingredients.md` is in the repo, the decode reports all objects exact, and `tools/verify.sh` passes.

**2. When does each piece start? (timeline probe)** (opus, light, time-boxed)
- Read: slice 1's report, the raw timeline files, Unity Timeline's public source for `TimelineAsset`, `TrackAsset` and `TimelineClip` (version 1.2.x, the one Unity 2019.4 uses), and how `decode_particles.py` patches HSR's extra fields.
- Do: try to decode the timeline into a list of prefab name, start second, length and attach point. Stop at about 40 turns if it isn't working.
- Done when: `docs/research/results/hsr-ult-timing/welt.json` exists, either decoded, or marked "not decodable" with what was learned. If it decodes, give G45's builder the camera-track times too.
- If it fails: the times come from the owner's recording (owner step B) in slice 6.

**3. The HSR shader set** (sonnet/high, heavy)
- Read: `02-extract-vfx-and-particles.md` finding 2 (the shader-family table), 5 to 10 material JSONs per family from `effects_dump/materials/`, and `game/battle/scene_fx_ring.gdshader` and `dissolve.gdshaderinc` for repo style.
- Do: write `game/battle/hsr_fx/` shaders for glow (one-channel and three-channel), dissolve (plain, swirl, mesh), scrolling texture with mask and noise, screen distortion, and decal. Use the material property names as uniform names, so the generator can copy values across one to one. Make a test scene with one quad per shader, and capture it with `tools/screenshot.sh`.
- Done when: every shader compiles, the capture shows each one visibly working, and `tools/verify.sh` passes.

**4. The generator, part one: still layers and basic particles** (sonnet/high, then an opus review; heavy)
- Read: slices 1 and 3 reports, a decoded `skill03_start08` object JSON (the ball), its Transform and GameObject JSON, and `02-extract…` finding 4 (the table of Unity features and their Godot equivalents).
- Do: `tools/hsr/prefab_to_godot.py <dump_dir> <decoded_dir> <prefab> <out.tscn>`. It handles the layer tree, positions, still single-particle meshes, sprites, the main particle numbers (lifetime, speed, size, rate, bursts, shape) and material assignment. Anything unsupported gets logged in a sidecar `.txt`, never silently dropped. Test on `skill03_start08` and `skill03_ready`.
- Done when: both scenes open, the capture shows the ball and the ready glow in place, and the unsupported list is short and written down.

**5. The generator, part two: curves and effect clips** (sonnet/high, heavy)
- Read: slice 4 report and its unsupported lists, plus one effect `.anim` from slice 1.
- Do: add size, colour and rotation over lifetime, velocity and force, flipbooks and trails. Convert effect `.anim` clips (position, scale and material-value curves) into an `AnimationPlayer` in the generated scene. Generate all 17 Welt ultimate prefabs.
- Done when: all 17 scenes exist under `assets/effects/welt/hsr/`, and a capture strip of each one alone shows nothing broken (no pink "missing material", no giant white squares).

**6. Welt's ultimate plays the real effects** (sonnet/high, heavy; needs G45 done)
- Read: slices 2 and 5 reports, G45's notes in `docs/plans/golden-stage.md`, `game/battle/cue_player.gd`, `game/battle/effects_player.gd` (how a scene effect is spawned today), and Welt's ultimate timeline in `content/`.
- Do: a small player that starts each prefab at its time and attach point, with the times in a `content/presentation/` resource. Swap Welt's ultimate cues from the "Event Horizon Lattice" to it. Slow motion and skip must still work. Move the lattice scenes to `trash/` with `tools/cleanup.sh`.
- Done when: a capture strip `docs/art/captures/g47-welt-hsr.png` shows the black hole across the ultimate, the existing ultimate tests pass or are updated, and `tools/verify.sh` passes. One line goes in `docs/STATE.md`.

**7. Tune against the reference** (sonnet/medium, heavy) after the owner has played it (owner step C)
- Do: frame-matched side-by-side contact sheets (our capture next to the recording, see finding 5 of the research doc for the ffmpeg commands). Fix the owner's notes and the biggest gaps: glow strength, distortion strength, sizes.

### The other three heroes

**8. One export command for any hero** (sonnet, heavy)
- Do: `tools/hsr/export_effects.py <hero> --moves skill03[,skill02]`, built from the four Welt scripts, with the id-lookup bug fixed. Run it for Saber's ultimate.
- Done when: Saber's ultimate prefabs, materials, textures, meshes, effect clips and timeline are on disk. Textures go into `assets/effects/hsr_common/`, the decode is all exact, and any new shader families are listed.

**9. Export Archer and Mydei** (haiku or sonnet, heavy, mostly waiting)
- Do: run slice 8's command for Archer (`skill03` and `skill02`, so the bow and arrow are included) and for Mydei (`skill03`). Run each timeline through slice 2's decoder if it worked.
- Done when: the same checks as slice 8 pass for both.

**10. Saber's Excalibur** (sonnet/high, heavy)
- Do: add any new shader families, generate her 18 prefabs, and play them in her ultimate (the same pattern as slice 6). Retire the `saber_ult_*` scenes.
- Done when: the capture strip is saved, tests and verify pass, and a STATE line is written.

**11. Archer, part one: Unlimited Blade Works world and sword field** (sonnet/high, heavy)
- Do: `scene_01` to `05` (the world swap) and `swordarray*` / `jianyu` (the swords in the sky and the sword rain), wired into his ultimate. The world swap probably needs `takeover_stage.gd` to hide our arena while it plays (**guess**).

**12. Archer, part two: sword hits, the bow and arrows** (sonnet/high, heavy)
- Do: `swords_*`, `swords_hit_*` and `boom_*` on the targets. The bow and arrow effects come from his skill (`skill02_weapon`, `skill02_tailing`, `skill02_boom`), wired into his skill move. Retire the `archer_ult_*` scenes.

**13. Mydei's throne** (sonnet/high, heavy)
- Do: generate his 10 prefabs (`throne`, `crystal`, `crystal02`, `boom`, `scene`, `scene02`, `start01`, `start02`, plus the ready and camera pieces) and play them in his ultimate. Retire the `mydei_ult_*` scenes.

After slices 10, 12 and 13, run one tuning slice per hero like slice 7.

## What needs you, and how long

| Step | When | What you do | Time |
|---|---|---|---|
| A. Game files ready | Before slice 1 | Keep Star Rail installed on `E:`. Don't let it update while exports run. If it has updated since 2026-12-12, the asset map is out of date; an agent rebuilds it, but tell it | 1 minute |
| B. Reference recordings | Before slice 6 (Welt), then before each hero's build slice | Record each hero's ultimate in Star Rail at 60 frames a second, with effects quality at max (Xbox Game Bar, Win+Alt+R), and save the files to `C:\Users\Mustafa\Downloads\hsr\<hero>\reference\`. Two takes each: one as the first ultimate of the fight, one against a single enemy | About 10 minutes per hero, 40 in total |
| C. Play and judge | After slices 6, 10, 12 and 13 | Play the golden battle and write down what looks off | About 15 minutes each, 1 hour in total |
| D. Scope call on Unlimited Blade Works | Before slice 11 | Full world swap (the arena disappears into the sword field), or only the swords in our arena. I'd go full swap | 1 minute |

If you'd rather not record (step B), an agent can try to fetch a public gameplay video instead. Those are usually compressed and cut, so the timings are rougher.

## Risks

- **The `Shader:None` fix is untested.** If the block still stalls, the fallback in the research doc is a config switch. If that also fails, 11 of Welt's textures need stand-ins from similar ones we already have, such as another `Eff_Noise` or `Eff_Glow` (**guess**: that's fine for noise, but visible for `Eff_Glow_36`, the ring glow).
- **The timeline may not decode.** The plan works without it, using times from the recordings. It costs one extra tuning pass per hero.
- **Other heroes may use shader families Welt doesn't**, Saber especially. Each new family adds about 10 turns to that hero's slice.
- **Performance.** HSR's ultimates are made for a game tuned to run them. 200 or more layers in one moment may be slow on your graphics card. G43 (speed on your graphics card) should check an ultimate too.

**Bottom line:** start with slice 1 (export Welt's last 11 textures and decode his black hole). After that the work is mostly a generator, after which each hero is an export plus one or two wiring slices.
