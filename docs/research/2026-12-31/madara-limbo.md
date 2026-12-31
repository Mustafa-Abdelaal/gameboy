# Madara: is there a ready animation for "Limbo: Border Jail"?

> **Read this first.** No. Neither pack has a Limbo animation we can use.
> Closest: his real Storm 4 fan swings, played by a see-through copy of him (we would build that copy).
> Queue items MC10 and MC14 are the same move in the game: do MC14 and close MC10.

Written 31 December 2026. Reading only: nothing was run in Godot or Blender, and no `.dll` or other program from the packs was run or opened.

## Words used here

- **Clip:** one saved animation, for example "swing the fan".
- **Porting:** copying a clip from one model's skeleton (the stick figure inside a 3D model) onto ours.
- **Cue file (timeline):** the list saying at which moment each effect, sound, camera change and hit happens in a move.
- **Prop:** a thing a cue file puts on the stage for a while, apart from the hero.
- **Limbo:** in Naruto, Madara sends invisible shadow copies of himself to strike the enemy.

## What the move does in the game now

- It is `content/moves/madara_signature.tres`: the extra move he gets in a run while holding his own war fan. It costs 2 skill
  points and hits one enemy three times.
- On screen he plays his **old hand-made fire breath** (`Madara_Light_GreatFireAnnihilation`, set in
  `content/skins/madara_default.tres`). It has no cue file of its own.
- The new name is **not in the main folder yet**. The main folder still says "Great Fire Annihilation"; the rename (commit
  `c2e1661b`) sits on the branch `work/helper-10`.

## What the two packs hold

Both are fan add-ons for the game Risk of Rain 2 that reuse Naruto Storm 4 material.

**Zerneas** (`inbox/zerneas_madara/`, already unpacked into `inbox/madara_packs_open/`)

| Kind | How many | What they are |
|---|---|---|
| Animation clips | 112 | Fan swings, fire, meteor, Susanoo (his blue spirit giant), wood, running, entrance, idle |
| Animated models | 9 | Madara, a menu copy, three Susanoo models, four wood pieces |
| Pictures and icons | 78 + 24 | Skins, fire, smoke, meteor, menu icons |
| Effects | 158 particle effects, 45 ready-made effect objects, 76 materials (surface settings) | Unity-only; they do not carry over as they are |
| Sounds | 0 | none |
| Program file | 1 `.dll` | not touched |

**Shedurr** (`inbox/shedurr_madara/`)

| Kind | How many | What they are |
|---|---|---|
| `MadaraModels.bin`, `MadaraSkins.bin` | 2 | Models and (probably) clips in a home-made, scrambled format. Cannot be read |
| Sound packages (`.bnk`) with their name lists | 2 + 2 | Effect sounds and voice lines |
| Pictures | 44 `.png` | Skins, 7 effect pictures, icons |
| Blade path (`SusanooBlade.txt`) | 1 | Where the Susanoo sword travels |
| Program file | 1 `.dll` | not touched |

## Is there a Limbo clip?

- **Zerneas: no.** I read all 112 clip names. None is Limbo, a clone or a shadow copy. The mod's readme lists no such move.
  It has a "Rinnegan" mode (the eye Limbo comes from), but that mode's moves are wood, fire and a Susanoo arm.
  It also has a material called `matMadaraGhost` (a see-through look) and an effect called `MadaraMagatamaGhost`, a faint
  copy of a thrown Susanoo jewel. Neither is a body animation.
- **Shedurr: no, as far as can be told.** Its readme lists no Limbo move, and its clips are locked. Its clip names are
  inside the `.dll`, which I did not open.
- **How sure:** this rests on names and readmes. Only 5 Zerneas clips have ever been looked at as pictures.

**About Storm's clip names.** In the original game's files, `cmb` means a combo, `skl` a jutsu (special technique), `spl`
the ultimate and `awa` the awakening (powered-up form). The mod's author renamed almost everything to plain words. Only the
Susanoo models keep the codes (`Half_cmb06`, `Half_awaskl1_s`), and those move the giant, not Madara. No team attack clip
is named.

## The candidates, best first

All are in `F:\Projects\gameboy\inbox\madara_packs_open\zerneas_export\AnimationClip\`. **None is a Limbo animation.**
They are strikes a shadow copy could perform.

| # | Clip file | Seconds | Why it fits | Why it might not |
|---|---|---|---|---|
| 1 | `Swing1.anim`, `Swing3.anim`, then `Finisher.anim` | 0.47 + 0.60 + 0.60 | His own fan combo. Three clips for the move's three hits | Never looked at. The copy needs the war fan in its hand |
| 2 | `Swing2.anim` in place of one of the above | 0.40 | Same set | Its numbers (and `Swing3`'s) suggest he turns right round; check in pictures |
| 3 | `ArmSwing1.anim` to `ArmSwing4.anim` | 0.73 to 0.87 | Arm blows that need no fan | Probably made to drive the Susanoo's arm, so may look like waving at nothing |
| - | `FireDragon.anim` (the MC10 idea) | 1.33 | Seen in pictures, looks good | It is a fire breath, not Limbo |

The swings cannot be judged without pictures. Those need Blender on
`F:\Projects\gameboy\inbox\madara_packs_open\zerneas_export\Animator\mdlMadara.fbx` (all clips are inside it). Queue item MC1
already asks for these pictures, so do it first.

Note: MC7 (new basic attack) also wants one of these swings. Use different ones, or the two moves will look alike.

## What would have to be added

1. **The see-through copy** (or two, one from each side). The real Madara stands still and makes a hand seal (`FireSeal`,
   already in his file) while the copy strikes.
2. **The see-through look.** The pack's ghost settings are a good start: about 38% solid with an orange edge glow. A dark
   violet edge would suit Limbo better (my suggestion, not checked against the anime).
3. **A cue file** for the move: when the copy appears, its three blows, the hit sparks on the enemy, sounds and the camera.
4. **The fan** in the copy's hand. It is a separate weapon model, so a plain copy of his body comes empty-handed.

The repo already has most of the copy: a prop type for "a creature with a skeleton that plays its own clips and dissolves
in and out" (`game/battle/prop_fx/creature_prop.gd`, with `companion_body.gd`). Madara's model scene carries all his clip
libraries, so a copy can play any of them. Not checked: I found it used only by a test stand-in
(`game/dev/props/stand_in_creature.tscn`), and whether the existing "fade" step makes his cartoon-style surfaces
see-through is unknown. A small code addition may be needed.

## MC10 or MC14?

**Same move, different picture.** Both change what plays for `madara_signature`, the only signature move he has. MC10
("use `FireDragon` instead of the old fire breath") was written before you renamed the move to Limbo. A fire breath does
not show Limbo. **My pick:** MC14 replaces MC10; close MC10. Its aim (drop the old hand-made breath) is met by MC14.

## Steps for a builder

1. **Pictures** (MC1): render `Swing1`, `Swing2`, `Swing3`, `Finisher` and `ArmSwing1-4` with
   `inbox/madara_packs_open/_scripts/sheet_stills.py` (never run yet). Pick three.
2. **Export the picked clips to a `.glb`** (a 3D file Godot reads) in a new work folder. The existing
   `mdlMadara_fire.glb` holds only `Idle`, `FireSeal`, `FireHold`, `FireDragon`, `TengaiSeal`, and the script that made it
   is not in `_scripts/`, so a small Blender export script is needed.
3. **Fix the size** (the pack's Madara is stored 2 cm tall):
   `python3 -I pipeline/madara/light/upscale_pack_glb.py <in.glb> <out.glb>`
4. **Port:** `tools/anim/port_pack.sh madara <out.glb> --only Swing1,Swing3,Finisher --fingers --bonemap pipeline/madara/light/storm_pack_bonemap.json`
   Then check the robe and cape; his fire clips were imported with the cape bones left out (see `pipeline/madara/clips.json`).
5. **Build the copy:** a look file (`CompanionLook`) using `assets/characters/madara/madara_model.tscn`, a prop scene in
   `content/presentation/props/`, and a cue file `content/presentation/timelines/madara_signature.tres`. Point the skin at it.
6. **Make the move filmable.** Practice mode (`--rehearse`) knows only basic, light, heavy and ultimate. Add `signature`
   to `REHEARSE_KINDS` in `game/battle/battle.gd` and give the practice hero the move.
7. **Check:** `tools/godot.sh headless --script res://tools/validate_content.gd`, then the battle still
   `tools/heavy.sh tools/move_strip.sh <out.png> madara signature 120` (12 frames of the move in one picture).
8. Add the new files' row to `docs/assets/madara.md`.

**Size:** medium. It is not a simple clip swap, because a ready Limbo does not exist: porting is small, while the copy, its
look and the cue file are most of the work. One helper, likely two runs. By its difficulty I would give it to Opus, not the
Sonnet the queue names.
