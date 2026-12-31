# Madara: which of the pack's animations to use where

Written 31 December 2026. Reading only: no game file was changed and nothing was run.

**In short:** the pack can improve his basic, his assist, probably his entrance, and above all his Susanoo (the blue
spirit giant). It has **nothing** for being hit, being defeated or winning. Only 5 of its 112 clips have ever been looked at.

## Words used here

- **Clip:** one saved animation, for example "raise the fan".
- **Porting:** copying a clip from one model's skeleton (the stick figure inside a 3D model) onto another's.
- **Hand-made:** our own code or typed-in poses move him. **From a game:** recorded by a game studio.
- **Loop:** a clip made to repeat without a jump.
- **Effect:** the drawn extras, such as fire, dust and flashes.
- **Cue / timing:** the list saying at which moment each effect, sound, camera change and hit happens.
- **Hit-stop:** the short freeze when a blow lands, which makes it feel heavy.
- **Idle:** how he stands while waiting. **Gunbai:** his big war fan.

## How sure each pick is

- **Seen:** I looked at still pictures of the clip on the pack's own model (`sheet_fire.png`, `sheet_other.png` and
  `stills/` in `F:\Projects\gameboy\reports\morning\2026-12-31-day\madara_packs\`). Only `Idle`, `FireSeal`,
  `FireHold`, `FireDragon` and `TengaiSeal` have them.
- **Name only:** picked from the name, the length and the mod's readme. **Make pictures before building on it.**

Pack clips are in `inbox/madara_packs_open/zerneas_export/AnimationClip/<name>.anim` (seconds below). Our clips are
`custom/...` in `assets/characters/madara/madara_anims.res`.

## Move by move

### Waiting (idle)

1. **Today:** `Madara_Idle_Stand` (6.9 s), Mydei's Star Rail idle (from a game) plus our own breathing and weight shift.
   Two now-and-then extras: `Madara_Idle_ArmsCrossed` (a free animation library's folded arms, plus our changes) and
   `Madara_Idle_GunbaiShift` (hand-made).
2. **Pack:** `Idle` 2.20 loop (seen), `MenuIdle` 3.03 loop, `MenuIdleIn` 3.13, `IntroArms` 2.20 loop (name only).
3. **Change:** the pack's `Idle` is Madara's real Storm stance, but it carries the fan **on his back**. The owner's design
   says the fan rests in one hand, slanting beside him. So: use `Idle`'s legs, body and head and keep our right arm with
   the fan, or leave as is. Look at `IntroArms` and `MenuIdle` first: one may be a real crossed-arms pose. The owner's two
   extra idles stay.
4. **Size:** medium. Every one of his moves starts and ends in the idle, so all of them must be rebuilt afterwards. Do this
   **before** the other rebuilds or not at all.

### Basic: Gunbai Strike (one flat swipe of the fan, one enemy)

1. **Today:** `Madara_Basic_GunbaiStrike` (2.6 s), hand-made: a free library's sword swing for the upper body, typed-in
   tables for feet, hips and head, and the arm steered by code.
2. **Pack:** `Swing1` 0.47, `Swing2` 0.40, `Swing3` 0.60, `Finisher` 0.60 (his fan and chain combo), `GaeshiSwing` 0.53.
   All name only. These are Storm's own fan movements. The design wants **one** flat swing with a step, so pick the single
   best one, not the combo.
3. **Change:** keep the order of the move (look, gone, appears beside the enemy, wind-up, slap, sideways glance). Put the
   chosen clip in place of the swing and re-time it so the fan lands at 1.53 s, where the hit is now. Remove the code that
   steers the right arm if the clip already holds the fan well. Redo the pale air streak along the fan's new path. The
   numbers in `zerneas_lean.tsv` suggest `Swing2` and `Swing3` turn his body right round, so check for a spin.
4. **Size:** medium.

### Light: Great Fire Annihilation (wall of fire, all enemies)

1. **Today:** `Madara_Light_GreatFire` (5.2 s), **already** the pack's `FireSeal` then `FireHold` (from a game, commit
   `0237a1e4`).
2. **Pack:** the same two (seen). Extra: `FireDragon` 1.33 (seen): from about 0.2 to 0.5 s he drops into a very wide, deep
   squat, then lunges.
3. **Change:** still open from the join: whether the fire leaves his mouth and the camera still frames him (there are new
   stills `battle_v1.png` and `battle_v2.png` in `reports\morning\2026-12-31-day\madara_light\`, which I did not judge);
   he is very still during the held breath; the robe hem may dip into the floor. The owner's shot table asks for a
   **wide crouch** while he blows, and `FireDragon`'s squat is a ready one to try in place of a hand-deepened pose.
4. **Size:** small.

### Heavy: Susanoo, four blades (1, then 1, then 2 together)

1. **Today:** Madara himself plays `Madara_Heavy_SusanooSweep`, hand-made (he leads the giant with his free hand). The
   giant is also our own model (`assets/props/madara_susanoo/`), built on a free plain human body, with our own movements.
2. **Pack, for Madara:** `SusanooRise` 1.00, `HalfSlash` 1.50, `HalfReach` 0.93, `HalfMagatama` 1.20, `ArmSwing1` to `3`
   0.73, `ArmSwing4` 0.87 (all name only).
   **Pack, for the giant:** the model `MadaraHalfSusanoo` with `Half_awaskl1_s` 1.40, `Half_cmb06` 2.43, `Half_cmr01`
   1.40; also `MadaraSusanooArms` (`Arms_cmb01/02/03/05` about 1.5 each, `Arms_hola0` 1.77) and `MadaraSusanooSword`
   (`Sword_cmb01` to `06` 1.47 to 2.43, `Sword_cmr01` 1.40). All name only.
3. **Change:**
   - **Giant:** this is the real Storm 4 half-body Susanoo, the owner's "first form". First compare it with ours in
     pictures and count its arms and blades. If it fits, swap the model and keep our cue list: blows about 1.6 s in, then
     40 and 92 frames later (60 frames a second), with their freezes, dust, cracks and sounds. Its clips will not line up
     with those moments, so each needs cutting and re-speeding, and the cuts on the enemy must be re-placed. Storm's look
     uses special drawing programs that do not carry over; only the model and its pictures do.
   - **Madara:** replace the hand movements with `HalfReach` or `ArmSwing` pieces, keeping him calm: hand rises before each
     blow and falls with it.
4. **Size:** giant large, Madara's part medium.

### Ultimate: Tengai Shinsei (two meteors)

1. **Today:** `Madara_Ultimate_TengaiShinsei`: hand-made sign at the mouth, then the free library's folded arms held. The
   meteors, clouds and dust are our own.
2. **Pack:** `MeteorSeal` 0.30, `TengaiSeal` 0.50 (seen: a lunge with the hands forward), `TengaiOpen` 0.57, `TengaiHold`
   0.67 loop (name only).
3. **Change:** careful. The owner's newest direction (28 December) is arms crossed, calm, no lean, no raised hand. So the
   pack's crouching seal should **not** replace the body. At most borrow its finger shape for the opening sign (the first
   0.3 to 0.8 s), if pictures show it stays upright. The bigger win is the pack's meteor pictures and effect sounds below.
4. **Size:** small (pose), medium (meteor look).

### Signature attack of his weapon (three heavy hits on one enemy)

1. **Today:** still plays the **old** hand-made fire breath, `Madara_Light_GreatFireAnnihilation`.
2. **Pack:** `FireDragon` 1.33 (seen), a different fire technique aimed forward; `FireDragonAir` 1.13 is its jumping version.
3. **Change:** point the skin's signature row at a clip built from `FireDragon`, or at the new light clip as a cheap first
   step. It needs hit moments, sounds and a fire that matches. The kit's numbers stay.
4. **Size:** small (new light clip) to medium (`FireDragon` with its own effects).

### Assist: Uchiha Return (quick swipe when another hero calls him in)

1. **Today:** it has no clip of its own, so it plays the basic.
2. **Pack:** `GaeshiRaise` 0.37, `GaeshiHold` 1.33 loop, `GaeshiSwing` 0.53 (name only). "Uchiha Return" is *Uchiha Gaeshi*,
   the pack's own fan block and throw-back, so this is an exact match of the move's name.
3. **Change:** `GaeshiRaise` then `GaeshiSwing` (about 0.9 s), hit where the fan comes down, plus a gust effect. The support
   skill (permanent attack bonus) needs no animation.
4. **Size:** small.

### Being hit (light and heavy), stagger, defeat

1. **Today:** `Madara_Hit_Light` (0.5 s), `Madara_Hit_Heavy` (1.3 s), `Madara_Defeat` (2.2 s): all typed-in poses.
   Stagger (stunned after his guard breaks) is Mydei's three Star Rail clips.
2. **Pack:** **nothing.** No hit, fall or death clip is among the 112. But `madara_imported.res` already holds ready Star
   Rail clips that are not used: `Shared_mydei_light_hit`, `Shared_mydei_heavy_hit`, `Shared_mydei_defeat` (and Saber's).
3. **Change:** under the owner's rule (a game's animation beats a hand-made one), film Mydei's three beside ours and keep
   the better one. Check the fan in his right hand does not go through him or the floor. (The other Storm set in `inbox/`,
   Naruto's, only has one-or-two-picture damage poses, so it does not help.)
4. **Size:** small.

### Winning

1. **Today:** `Madara_Victory` (2.6 s), hand-made (he turns away).
2. **Pack:** no win clip. `MenuIdleIn` 3.13 or `IntroPose` 1.07 could serve (name only). `Shared_mydei_victory` also exists.
3. **Change:** his design wants no show: he simply goes back to standing there. Replace only if a pictured clip is as quiet.
4. **Size:** small. Low value.

### Entering the fight

1. **Today:** `Madara_Entrance` (2.2 s), hand-made (drops from above and lands).
2. **Pack:** `IntroFall` 1.33, `IntroLand` 0.43, `IntroPose` 1.07, `IntroArms` 2.20, `IntroJump` 0.40, `DiveLand` 0.53
   (name only). The readme says this is his own entrance from the ninja war.
3. **Change:** `IntroFall` (cut to about 0.4 s), `IntroLand`, `IntroPose`, then blend into the idle; total near 2.2 s. Move
   the landing dust and sound to the new touchdown moment.
4. **Size:** small. Best value for the work.

### Other things the game could play for him, which he has no clip for

- "Ready" pose after picking an attack, guarding, being pushed from a side, getting up: he has none today.
  `GaeshiHold` would make a ready or guard pose; `TengaiHold` a ready pose for the ultimate. Optional.
- Run, jump, wall-run and Susanoo flying clips have no use in this game.

## Pack contents nobody has used yet

| What | Where | Why it matters |
|---|---|---|
| Half-body Susanoo model, arms and sword models, with clips | `zerneas_glb/`, `zerneas_export/Animator/` | The real shape for the heavy |
| Susanoo pictures (`texMadaraHalfSusanoo`, `...Blade`, `...Slash`, `...Flame`, `...Fire`) | `zerneas_export/Texture2D/` | Real colours and sword-swing streaks |
| Meteor pictures (`texMadaraMeteorRock`, `...Burning`, `...Plates`, `...Heat`, `...Debris`, `...Cracks`) | same | Compare with our rock meteors |
| Fire, smoke, fan-trail and wind pictures | same, and `shedurr/.../Assets/VFX/` (7 pictures) | For the fire wall, basic streak and assist gust |
| Sound bank `Madara.bnk` (4.8 MB) with a name list: fire inhale and roar, fan swings, guard, gusts, Susanoo forming, rib, swings, end | `shedurr/plugins/Madara/Assets/Audio/` | Named effect sounds for exactly his moves. Not unpacked yet. `vgmstream` (a free converter) should read this format; not tried. Listen before trusting where each came from |
| Voice bank `MadaraLines12.bnk` (Japanese `V_`, English `VE_`): death, dodge, low health, fire, Susanoo, kill and boss lines | same | A **real death line** could replace the computer-made `madara_die`. Japanese only, per the owner's rule; subtitles must translate what is really said |
| Madara's other outfits (bare-chested, old, story) | inside `mdlMadara` | Possible skins |
| Wood props and clips (`Root_atk`, `Branch_atk`, `Spike_atk02`, `WoodCast`, `WoodLash`) | pack | Wood techniques are **not** in the owner's kit. Do not add without the owner |
| Perfect Susanoo, Rinnegan | pack | Not in the kit (he asked for the first form). Leave |
| 24 skill icons | `zerneas_export/Sprite/` | Menu and button pictures for his moves |
| Shedurr's models and clips | `MadaraModels.bin` | Locked; leave it |

No other playable characters are in either pack. Neither pack's `.dll` program files are to be run or opened.

## Queue rows to add

Most valuable first. Each is one sitting. "Model" is which Claude model should do it.

| Item | State | Model | Needs |
|---|---|---|---|
| MC1 Pictures of the unseen clips (fan swings, Gaeshi, intro, menu idle, the hand movements, Tengai) and of the three Susanoo models beside ours, with arm and blade count | READY | Sonnet | Blender; `_scripts/sheet_stills.py`. MC3, MC4, MC6 and MC7 wait for it |
| MC2 Unpack the two sound banks, list each sound with its length, put the files where the owner can listen | READY | Sonnet | a free converter (`vgmstream`); no game change |
| MC3 Real half-body Susanoo: swap our giant's model in the heavy, keep the 1, 1, 2 timing | WAITS for MC1 | Opus | owner sees the side-by-side picture first; this replaces a lot of finished work |
| MC4 Entrance from `IntroFall`, `IntroLand`, `IntroPose` | WAITS for MC1 | Sonnet | |
| MC5 Hit, heavy hit and defeat: try the ready Star Rail clips already in his file, keep the better | READY | Sonnet | a film of both |
| MC6 Assist plays `GaeshiRaise` and `GaeshiSwing` | WAITS for MC1 | Sonnet | a small gust effect |
| MC7 Basic: Storm's fan swing in place of the borrowed sword swing | WAITS for MC1 | Opus | |
| MC8 Light: wide crouch from `FireDragon`, less stillness, hem off the floor | READY (after the fire check is read) | Sonnet | stills in the real battle |
| MC9 Real effect sounds and a real death line from the banks | WAITS for MC2 | Sonnet | owner listens; rows in `docs/assets/madara.md` |
| MC10 Signature attack leaves the old hand-made breath (`FireDragon`) | READY | Sonnet | |
| MC11 Madara's own hand movements in the heavy (`HalfReach`, `ArmSwing`) | WAITS for MC1 and MC3 | Opus | |
| MC12 Idle: Storm's stance with our fan arm, only if the pictures beat today's | WAITS for MC1; do before other rebuilds if chosen | Opus | rebuilds his other clips afterwards |
| MC13 Meteor and fire pictures from the pack compared with ours | READY | Sonnet | stills only, change nothing without a clear win |
