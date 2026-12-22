# Our clips, measured

## Read this first

Attacks in our Star Rail clips are mostly waiting and settling, with one very short fast swing: half of the basic attacks swing for 8 frames or less, out of clips about 2.7 seconds long.
Hit reactions start at full speed on the first frame; standing still, stun loops and victory poses barely move the hands at all.
The popular idea that hips move first, then chest, then arm, then hand did not show up as a steady pattern in these numbers.

## How it was measured

`tools/anim/measure_clips.gd` (run it again on any character or clip; usage is at the top of the file) reads each **clip** (one stored animation, such as one attack), poses the character 60 times a second and records where the **bones** are (the bones are the movable skeleton inside the model). It measured 185 clips from 9 Star Rail models: welt, saber, archer, mydei, phainon, gilgamesh, flame_reaver and two small enemies (aml_minion02, aml_minion03). The stock Mixamo moves (free generic animations) and the Alice and Gintoki copies were left out.

A **frame** here is 1/60 of a second. The stored clips hold 60 poses per second (161 clips read exactly 60; 22 read 61 and one each 55 and 57, from rounding or uneven endings), so they were not thinned to 30.

| Word in the tables | What it means |
|---|---|
| Limb | The hand that moves fastest in the clip. A foot is picked only if it is at least 1.25 times faster (a kick, or a jump) |
| Peak m/s | That limb's top speed in metres per second, measured in the world, so running or jumping counts too |
| Burst | The fast swing: the frames around the top speed where the limb stays above a quarter of it. Only counted if the top speed is at least 1 m/s |
| Burst starts | Frames from the start of the clip to the burst |
| Wind-up | Frames the limb was already moving just before the burst (the preparation, such as pulling the arm back) |
| Still | The limb moves slower than 0.25 m/s (about 4 mm a frame) |
| Settle | Frames after the burst until the limb first becomes still |
| Hold | How long that first stillness lasts |
| Hand m | The farthest the faster hand travels in one frame |
| Hand m from hips | The same, measured from the hips (the pelvis), so a whole-body dash or teleport does not count |
| Turn columns (upper arm, forearm, ...) | The most that body part turns in one frame, in degrees, at its own joint (the hips: in the world) |
| Hips far / end / up-down | Farthest the hips get from their start along the floor, how far from the start they finish, and the height range |
| Order | For the burst limb: the frame where each part turns fastest, minus the hips' frame. `+3` means 3 frames after the hips, `?` means that part turned less than 1 degree a frame |

A **moment** is what the game uses a clip for (idle, basic attack, hit and so on). It comes from `content/shared_moves/catalog.tres`; a clip with the same name on another character gets the same label, and the rest are "other". The labels are our game's: for example the catalog's "heavy" for Welt is a Star Rail exploring-the-map skill.

## Limits

- These are our imported copies, not the original files. The importer (`tools/anim/import_clip.gd`) copies only **rotation** (turning) for the main body bones, plus the hips' position. So stretched or resized arms and legs, a common trick for a smear (a deliberately deformed pose that suggests speed), would be lost on import. The tables cannot say whether Star Rail uses it.
- The clips hold body movement only. Effects, camera moves, hit pauses (the game freezing for a few frames on impact) and playback speed changes are not in them, so what you see in a game can be timed differently.
- One limb per clip. A two-handed swing, a weapon tip or a thrown object is not tracked.
- The thresholds (still, burst, 1.25 for feet) were chosen by us. Changing them changes the numbers; the burst length is the most sensitive.
- The order column picks the biggest turn near the burst, from 20 frames before to 6 after. It can pick up an unrelated movement, so one row alone proves little.
- Some moment groups are small (4 to 6 clips for ultimate, revive, victory, entrance).

## Rules the numbers support

Each is a starting point taken from the medians and ranges above, not a law.

1. **Keep the swing short.** In basic, light and heavy attacks the burst is 5 frames or less in 19 of 30 clips. The medians are 8 frames (basic), 4 (light) and 3 (heavy), while the whole clip runs 2 to 5 seconds.
2. **Make the swing fast.** Median top hand or foot speed is about 27 m/s for basic, 29 for light and 15 for heavy attacks. Standing, stun loops and victory poses stay under 0.5 m/s.
3. **A hand may cross a lot of space in one frame.** Median for attacks is 0.25 to 0.5 m. Measured from the hips, no clip of the 185 goes over 0.93 m in one frame. Jumps above 1 m happen in 5 clips, all of them where the whole body is moved.
4. **Start hit reactions at once.** In light hits, heavy hits and stun starts the fast movement begins at frame 0 (stun start: frame 4 at the latest), lasts about 2 to 4 frames, then takes 10 to 40 frames (median) to settle.
5. **Get up slowly.** Recovering from a stun and reviving peak around 2 to 3 m/s and turn the arm only a few degrees a frame.
6. **Leave stillness in the clip.** The fast limb is still for a median 29% of a basic attack, 42% of a light one and 57% of a heavy one.
7. **End attacks where they started.** All 30 basic, light and heavy attacks finish with the hips within 0.1 m of the start, even when they travel up to 0.72 m or rise 1.25 m in between.
8. **Stand still means still.** In all 9 idle clips the hands are under the still limit the whole time.

## Surprising things

- **No steady "whip" order.** A common animation tip is that the hips move first and each part further out peaks later. In 26 attacks where it could be checked, the median delay of every part was 0 frames, and only 4 attacks had the full order hips, chest, upper arm, forearm, hand (ties allowed). The chest and arm peaked before the hips about as often as after; the hand peaked before them more often (12 attacks) than after (5).
- **Wind-up and hold vary a lot.** Basic attacks prepare for 8 to 64 frames and hold 1 to 41. There is no single "correct" number.
- **Heavy attacks are not slower in the swing.** Their burst is as short as the others. (Our "heavy" clips are partly map-exploring skills, so treat this with care.)
- **Teleports are real.** Mydei's ultimate moves the body 11 m and his `Ani_Skill21` spans 27.7 m in height, which gives hand "speeds" of hundreds of metres per second. Do not read those as swing speeds.
- **Resizing is almost absent in what we have.** No main body bone is resized or moved off its place (which the importer would drop anyway). Only the flame_reaver enemy moves or resizes other bones: its weapon shrinks to as little as 0.11 of its size in one clip. None of the other eight models has a clip that does this.

## Median and range per moment

Each cell: median (smallest to largest). The median is the middle value when sorted. Times are frames at 60 per second.

| Moment | Length | Burst starts | Burst lasts | Peak m/s | Wind-up | Settle | Hold |
|---|---|---|---|---|---|---|---|
| idle, 9 clips | 120 (100 to 240) | - | - | 0.0 (0.0 to 0.2) | - | - | - |
| basic, 9 clips | 162 (117 to 221) | 29 (8 to 127) | 8 (3 to 16) | 26.9 (4.8 to 42.3) | 29 (8 to 64) | 12 (0 to 75) | 19 (1 to 41) |
| light, 12 clips | 208 (129 to 254) | 13 (0 to 218) | 4 (1 to 37) | 28.8 (8.8 to 56.6) | 9 (0 to 107) | 10 (0 to 116) | 3 (0 to 45) |
| heavy, 9 clips | 230 (132 to 289) | 30 (0 to 77) | 3 (2 to 13) | 14.7 (3.6 to 41.2) | 6 (0 to 31) | 9 (2 to 25) | 4 (2 to 64) |
| ultimate, 4 clips | 481 (428 to 488) | 288 (62 to 360) | 1 (1 to 3) | 30.0 (18.3 to 572.7) | 19 (9 to 21) | 1 (0 to 32) | 57 (2 to 119) |
| light_hit, 9 clips | 95 (61 to 130) | 0 (0 to 0) | 4 (1 to 10) | 8.6 (0.8 to 29.1) | 0 (0 to 0) | 26 (10 to 63) | 6 (1 to 32) |
| heavy_hit, 9 clips | 130 (77 to 247) | 0 (0 to 0) | 3 (1 to 15) | 16.4 (5.1 to 19.0) | 0 (0 to 0) | 10 (0 to 87) | 32 (2 to 65) |
| stagger_start, 9 clips | 107 (70 to 145) | 0 (0 to 4) | 2 (1 to 9) | 24.5 (6.6 to 34.3) | 0 (0 to 4) | 40 (7 to 72) | 6 (1 to 68) |
| stagger_loop, 9 clips | 150 (120 to 150) | - | - | 0.1 (0.1 to 0.4) | - | - | - |
| stagger_recover, 9 clips | 100 (64 to 130) | 3 (0 to 35) | 25 (6 to 57) | 2.0 (0.9 to 6.6) | 2 (0 to 4) | 4 (0 to 50) | 9 (1 to 92) |
| defeat, 9 clips | 117 (86 to 126) | 0 (0 to 111) | 3 (1 to 17) | 13.7 (5.9 to 68.3) | 0 (0 to 96) | 27 (3 to 67) | 30 (0 to 51) |
| revive, 6 clips | 90 (90 to 90) | 3 (0 to 21) | 26 (16 to 35) | 2.7 (2.3 to 3.9) | 3 (0 to 17) | 20 (4 to 47) | 29 (1 to 43) |
| victory, 6 clips | 120 (100 to 140) | - | - | 0.0 (0.0 to 0.0) | - | - | - |
| entrance, 5 clips | 90 (80 to 200) | 3 (0 to 9) | 17 (12 to 35) | 3.4 (1.9 to 4.3) | 1 (0 to 2) | 11 (1 to 37) | 32 (3 to 164) |
| other, 71 clips | 129 (60 to 322) | 40 (0 to 190) | 6 (1 to 70) | 9.2 (0.0 to 726.0) | 4 (0 to 110) | 12 (0 to 68) | 19 (1 to 139) |

| Moment | Still % | Hand m in one frame | Same, from the hips | Upper arm ° in one frame | Forearm ° | Hand ° | Hips far m | Hips up-down m |
|---|---|---|---|---|---|---|---|---|
| idle, 9 clips | 100 (100 to 100) | 0.00 (0.00 to 0.00) | 0.00 (0.00 to 0.00) | 0 (0 to 0) | 0 (0 to 0) | 0 (0 to 1) | 0.00 (0.00 to 0.03) | 0.00 (0.00 to 0.07) |
| basic, 9 clips | 29 (11 to 42) | 0.45 (0.08 to 0.70) | 0.44 (0.08 to 0.71) | 32 (10 to 80) | 35 (10 to 78) | 36 (9 to 175) | 0.00 (0.00 to 0.47) | 0.53 (0.01 to 0.84) |
| light, 12 clips | 42 (1 to 74) | 0.48 (0.15 to 0.67) | 0.46 (0.10 to 0.67) | 35 (15 to 56) | 39 (20 to 108) | 45 (16 to 88) | 0.00 (0.00 to 0.52) | 0.44 (0.01 to 1.25) |
| heavy, 9 clips | 57 (28 to 85) | 0.25 (0.06 to 0.69) | 0.25 (0.05 to 0.66) | 30 (11 to 61) | 24 (17 to 86) | 37 (7 to 91) | 0.23 (0.00 to 0.72) | 0.08 (0.03 to 0.77) |
| ultimate, 4 clips | 77 (58 to 85) | 0.50 (0.31 to 9.54) | 0.35 (0.23 to 0.75) | 49 (28 to 75) | 73 (44 to 138) | 70 (52 to 106) | 0.34 (0.12 to 11.18) | 0.08 (0.01 to 11.92) |
| light_hit, 9 clips | 44 (3 to 79) | 0.14 (0.01 to 0.49) | 0.12 (0.01 to 0.55) | 14 (5 to 89) | 14 (2 to 24) | 24 (5 to 42) | 0.08 (0.00 to 0.30) | 0.10 (0.01 to 0.31) |
| heavy_hit, 9 clips | 53 (11 to 79) | 0.14 (0.09 to 0.18) | 0.13 (0.03 to 0.18) | 26 (5 to 31) | 15 (8 to 27) | 17 (6 to 56) | 0.22 (0.00 to 0.60) | 0.17 (0.14 to 0.28) |
| stagger_start, 9 clips | 54 (19 to 74) | 0.41 (0.11 to 0.57) | 0.32 (0.08 to 0.50) | 38 (15 to 85) | 38 (9 to 79) | 55 (22 to 156) | 0.00 (0.00 to 0.33) | 0.19 (0.13 to 0.54) |
| stagger_loop, 9 clips | 100 (28 to 100) | 0.00 (0.00 to 0.00) | 0.00 (0.00 to 0.00) | 0 (0 to 1) | 0 (0 to 0) | 0 (0 to 1) | 0.01 (0.00 to 0.02) | 0.01 (0.00 to 0.16) |
| stagger_recover, 9 clips | 32 (4 to 93) | 0.03 (0.01 to 0.11) | 0.03 (0.01 to 0.05) | 3 (2 to 8) | 4 (2 to 6) | 5 (2 to 16) | 0.08 (0.00 to 0.25) | 0.09 (0.03 to 0.54) |
| defeat, 9 clips | 40 (2 to 71) | 0.16 (0.10 to 0.51) | 0.13 (0.06 to 0.37) | 26 (11 to 50) | 16 (10 to 60) | 21 (6 to 73) | 0.43 (0.13 to 1.44) | 0.63 (0.47 to 0.77) |
| revive, 6 clips | 34 (14 to 48) | 0.05 (0.04 to 0.06) | 0.03 (0.02 to 0.04) | 4 (3 to 6) | 7 (3 to 10) | 7 (6 to 10) | 0.13 (0.09 to 0.30) | 0.50 (0.43 to 0.59) |
| victory, 6 clips | 100 (100 to 100) | 0.00 (0.00 to 0.00) | 0.00 (0.00 to 0.00) | 0 (0 to 0) | 0 (0 to 0) | 0 (0 to 0) | 0.00 (0.00 to 0.00) | 0.00 (0.00 to 0.00) |
| entrance, 5 clips | 73 (46 to 82) | 0.06 (0.03 to 0.07) | 0.04 (0.03 to 0.07) | 4 (2 to 7) | 5 (2 to 12) | 8 (4 to 12) | 0.10 (0.02 to 0.28) | 0.02 (0.01 to 0.07) |
| other, 71 clips | 55 (1 to 100) | 0.14 (0.00 to 12.10) | 0.12 (0.00 to 0.93) | 13 (0 to 129) | 12 (0 to 88) | 17 (0 to 116) | 0.05 (0.00 to 3.86) | 0.09 (0.00 to 27.70) |

## Totals printed by the script

- Clips measured: 185. Keys per second stored: 57 in 1 clips, 61 in 22 clips, 60 in 161 clips, 55 in 1 clips.
- Clips with a fast burst: 141.
- Clips that resize (not just hide) a main body bone: 0. That resize any bone: 5. That hide a bone: 2.
- Clips that move a main body bone (not the hips) off its place: 0. That move other bones: 20.
- Attacks (basic, light, heavy), peak turn frame minus the hips' peak turn frame:
  - chest: +0 (-28 to +20); after the hips in 10 of 26, same frame in 8, before in 8
  - upper arm or thigh: +0 (-14 to +24); after the hips in 9 of 26, same frame in 9, before in 8
  - forearm or shin: +0 (-28 to +21); after the hips in 9 of 26, same frame in 6, before in 11
  - hand or foot: +0 (-29 to +21); after the hips in 5 of 26, same frame in 9, before in 12
  - full order hips, chest, upper, lower, end (ties allowed): 4 of 26 attacks

## Per clip

### welt

Timing (frames at 60 per second, seconds in brackets):

| Clip (moment) | Length | Limb | Burst starts | Burst lasts | Peak m/s | Wind-up | Settle | Hold | Still (% of clip) |
|---|---|---|---|---|---|---|---|---|---|
| Ani_Ultimate (other) | 204 (3.40 s) | R hand | 46 (0.77 s) | 4 (0.07 s) | 9.2 | 11 (0.18 s) | 0 (0.00 s) | 20 (0.33 s) | 96 (1.60 s), 47% |
| Ani_TeamStandBy (victory) | 100 (1.67 s) | R hand | - | - | 0.0 | - | - | - | 100 (1.67 s), 100% |
| Ani_State_Stun_Recover (stagger_recover) | 100 (1.67 s) | L hand | - | - | 0.9 | - | - | - | 45 (0.75 s), 45% |
| Ani_State_Stun_Loop (stagger_loop) | 150 (2.50 s) | L hand | - | - | 0.1 | - | - | - | 150 (2.50 s), 100% |
| Ani_State_Stun (stagger_start) | 107 (1.78 s) | R hand | 0 (0.00 s) | 4 (0.07 s) | 8.1 | 0 (0.00 s) | 7 (0.12 s) | 2 (0.03 s) | 58 (0.97 s), 54% |
| Ani_StandBy (idle) | 100 (1.67 s) | R hand | - | - | 0.0 | - | - | - | 100 (1.67 s), 100% |
| Ani_Skill03_Start (other) | 195 (3.25 s) | L foot | 57 (0.95 s) | 3 (0.05 s) | 5.9 | 0 (0.00 s) | 0 (0.00 s) | 135 (2.25 s) | 192 (3.20 s), 98% |
| Ani_Skill03_Ready (other) | 100 (1.67 s) | L hand | - | - | 0.0 | - | - | - | 100 (1.67 s), 100% |
| Ani_Skill03_Full (ultimate) | 480 (8.00 s) | R hand | 289 (4.82 s) | 1 (0.02 s) | 38.9 | 21 (0.35 s) | 0 (0.00 s) | 41 (0.68 s) | 337 (5.62 s), 70% |
| Ani_Skill03_End (other) | 189 (3.16 s) | R hand | 137 (2.28 s) | 4 (0.07 s) | 9.8 | 96 (1.60 s) | 4 (0.07 s) | 44 (0.73 s) | 85 (1.42 s), 45% |
| Ani_Skill03 (other) | 90 (1.50 s) | R hand | 46 (0.77 s) | 4 (0.07 s) | 9.2 | 11 (0.18 s) | 0 (0.00 s) | 20 (0.33 s) | 55 (0.92 s), 61% |
| Ani_Skill02toSkill01 (other) | 154 (2.57 s) | R hand | 0 (0.00 s) | 19 (0.32 s) | 1.9 | 0 (0.00 s) | 1 (0.02 s) | 2 (0.03 s) | 120 (2.00 s), 78% |
| Ani_Skill02_Ready_Loop (other) | 100 (1.67 s) | L foot | - | - | 0.0 | - | - | - | 100 (1.67 s), 100% |
| Ani_Skill02 (light) | 206 (3.43 s) | R hand | 54 (0.90 s) | 11 (0.18 s) | 17.6 | 53 (0.88 s) | 4 (0.07 s) | 1 (0.02 s) | 77 (1.28 s), 37% |
| Ani_Skill01toSkill02 (other) | 140 (2.33 s) | R hand | 33 (0.55 s) | 20 (0.33 s) | 6.0 | 33 (0.55 s) | 4 (0.07 s) | 2 (0.03 s) | 77 (1.28 s), 55% |
| Ani_Skill01_Ready_Loop (other) | 100 (1.67 s) | R hand | - | - | 0.1 | - | - | - | 100 (1.67 s), 100% |
| Ani_Skill01_Ready (entrance) | 90 (1.50 s) | R hand | 9 (0.15 s) | 12 (0.20 s) | 4.2 | 0 (0.00 s) | 37 (0.62 s) | 32 (0.53 s) | 41 (0.68 s), 46% |
| Ani_Skill01 (basic) | 150 (2.50 s) | R hand | 60 (1.00 s) | 4 (0.07 s) | 9.6 | 58 (0.97 s) | 0 (0.00 s) | 37 (0.62 s) | 44 (0.73 s), 29% |
| Ani_Revive (revive) | 90 (1.50 s) | L hand | 17 (0.28 s) | 26 (0.43 s) | 2.5 | 15 (0.25 s) | 18 (0.30 s) | 29 (0.48 s) | 31 (0.52 s), 34% |
| Ani_MazeSkill01 (heavy) | 289 (4.82 s) | R hand | 16 (0.27 s) | 3 (0.05 s) | 41.2 | 16 (0.27 s) | 9 (0.15 s) | 3 (0.05 s) | 164 (2.73 s), 57% |
| Ani_MazeAttack01 (light) | 217 (3.62 s) | R hand | 13 (0.22 s) | 3 (0.05 s) | 12.8 | 13 (0.22 s) | 1 (0.02 s) | 27 (0.45 s) | 161 (2.68 s), 74% |
| Ani_Hit_Stun (other) | 87 (1.45 s) | R hand | 0 (0.00 s) | 1 (0.02 s) | 13.8 | 0 (0.00 s) | 6 (0.10 s) | 8 (0.13 s) | 28 (0.47 s), 32% |
| Ani_Hit_L (light_hit) | 61 (1.03 s) | L foot | - | - | 0.8 | - | - | - | 48 (0.80 s), 79% |
| Ani_Hit_H (heavy_hit) | 122 (2.03 s) | L foot | 0 (0.00 s) | 4 (0.07 s) | 16.4 | 0 (0.00 s) | 7 (0.12 s) | 41 (0.68 s) | 76 (1.27 s), 62% |
| Ani_Die_Loop (other) | 135 (2.25 s) | R hand | - | - | 0.1 | - | - | - | 135 (2.25 s), 100% |
| Ani_Die (defeat) | 86 (1.43 s) | L foot | 0 (0.00 s) | 1 (0.02 s) | 11.9 | 0 (0.00 s) | 17 (0.28 s) | 30 (0.50 s) | 61 (1.02 s), 71% |

Biggest jump in one frame, and body travel:

| Clip | Hand m | Hand m from hips | Upper arm | Forearm | Hand turn | Spine/chest | Neck/head | Hips turn | Thigh | Shin | Foot | Hips far / end / up-down m | Order: hips, chest, upper, lower, end |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Ani_Ultimate | 0.15 | 0.15 | 24° | 33° | 29° | 12° | 26° | 26° | 29° | 34° | 35° | 0.14 / 0.06 / 0.07 | +0, +0, +5, +0, +0 |
| Ani_TeamStandBy | 0.00 | 0.00 | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0.00 / 0.00 / 0.00 | - |
| Ani_State_Stun_Recover | 0.01 | 0.01 | 2° | 4° | 5° | 1° | 1° | 1° | 1° | 2° | 1° | 0.05 / 0.04 / 0.05 | - |
| Ani_State_Stun_Loop | 0.00 | 0.00 | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0.02 / 0.00 / 0.02 | - |
| Ani_State_Stun | 0.14 | 0.14 | 30° | 31° | 55° | 17° | 16° | 19° | 19° | 16° | 4° | 0.20 / 0.16 / 0.13 | +0, +1, +0, +0, +0 |
| Ani_StandBy | 0.00 | 0.00 | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0.00 / 0.00 / 0.00 | - |
| Ani_Skill03_Start | 0.03 | 0.02 | 8° | 6° | 13° | 4° | 4° | 5° | 8° | 10° | 9° | 0.01 / 0.00 / 0.02 | +0, +2, +0, -1, +0 |
| Ani_Skill03_Ready | 0.00 | 0.00 | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0.00 / 0.00 / 0.00 | - |
| Ani_Skill03_Full | 0.65 | 0.75 | 42° | 138° | 65° | 32° | 88° | 123° | 44° | 34° | 35° | 0.38 / 0.38 / 0.07 | +0, +0, +0, +0, +0 |
| Ani_Skill03_End | 0.16 | 0.16 | 18° | 9° | 25° | 4° | 6° | 5° | 7° | 7° | 6° | 0.20 / 0.00 / 0.06 | +0, +24, +21, +22, +23 |
| Ani_Skill03 | 0.15 | 0.15 | 24° | 33° | 29° | 12° | 26° | 26° | 29° | 34° | 35° | 0.08 / 0.00 / 0.02 | +0, +0, +5, +0, +0 |
| Ani_Skill02toSkill01 | 0.03 | 0.03 | 5° | 4° | 12° | 5° | 6° | 4° | 4° | 6° | 2° | 0.07 / 0.02 / 0.01 | +0, +9, +13, +6, +9 |
| Ani_Skill02_Ready_Loop | 0.00 | 0.00 | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0.00 / 0.00 / 0.00 | - |
| Ani_Skill02 | 0.29 | 0.29 | 15° | 45° | 50° | 8° | 27° | 21° | 12° | 12° | 8° | 0.35 / 0.02 / 0.02 | +0, -4, +3, +4, -6 |
| Ani_Skill01toSkill02 | 0.10 | 0.11 | 6° | 11° | 10° | 4° | 8° | 5° | 5° | 7° | 2° | 0.05 / 0.02 / 0.01 | +0, +5, -21, +9, -1 |
| Ani_Skill01_Ready_Loop | 0.00 | 0.00 | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0.00 / 0.00 / 0.00 | - |
| Ani_Skill01_Ready | 0.07 | 0.07 | 7° | 12° | 12° | 2° | 3° | 2° | 3° | 3° | 3° | 0.09 / 0.01 / 0.01 | +0, +11, +9, +6, +7 |
| Ani_Skill01 | 0.16 | 0.16 | 20° | 28° | 33° | 8° | 13° | 5° | 5° | 6° | 4° | 0.47 / 0.01 / 0.03 | +0, -21, +0, +1, +0 |
| Ani_Revive | 0.04 | 0.03 | 5° | 7° | 10° | 3° | 3° | 2° | 4° | 6° | 5° | 0.23 / 0.22 / 0.59 | +0, +11, +18, +8, +13 |
| Ani_MazeSkill01 | 0.69 | 0.66 | 24° | 35° | 37° | 22° | 50° | 20° | 14° | 22° | 13° | 0.66 / 0.00 / 0.07 | +0, +1, +0, +2, -16 |
| Ani_MazeAttack01 | 0.21 | 0.21 | 37° | 20° | 55° | 4° | 4° | 1° | 7° | 10° | 3° | 0.11 / 0.09 / 0.05 | ?, ?, ?, ?, ? |
| Ani_Hit_Stun | 0.23 | 0.18 | 49° | 12° | 26° | 15° | 28° | 7° | 9° | 5° | 6° | 0.11 / 0.00 / 0.03 | +0, +1, +0, +1, +0 |
| Ani_Hit_L | 0.01 | 0.01 | 5° | 2° | 7° | 3° | 6° | 2° | 3° | 4° | 2° | 0.06 / 0.00 / 0.01 | - |
| Ani_Hit_H | 0.09 | 0.08 | 17° | 14° | 17° | 12° | 15° | 7° | 26° | 21° | 34° | 0.37 / 0.26 / 0.14 | +0, +0, +2, +1, +2 |
| Ani_Die_Loop | 0.00 | 0.00 | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0.00 / 0.00 / 0.00 | - |
| Ani_Die | 0.11 | 0.06 | 28° | 14° | 33° | 17° | 19° | 19° | 23° | 26° | 15° | 0.33 / 0.33 / 0.76 | +0, -2, -2, -1, -2 |

Clips with more than one fast burst (start frame / length in frames / peak m/s), biggest five in time order:

- `Ani_Ultimate` (3 in all): 36 / 7 / 6.9; 46 / 4 / 9.2; 179 / 11 / 7.4
- `Ani_Skill03_End` (2 in all): 77 / 11 / 7.4; 137 / 4 / 9.8
- `Ani_Skill03` (2 in all): 36 / 7 / 6.9; 46 / 4 / 9.2
- `Ani_Skill01toSkill02` (2 in all): 8 / 15 / 5.3; 33 / 20 / 6.0
- `Ani_Skill01_Ready` (2 in all): 9 / 12 / 4.2; 25 / 27 / 2.4
- `Ani_Skill01` (2 in all): 22 / 22 / 8.7; 60 / 4 / 9.6

Stretch and prop tricks (clips with none are left out):

| Clip | Keys per second | Body bones moved off place | Other bones moved | Bones hidden (size 0) | Bones resized (smallest-largest) |
|---|---|---|---|---|---|

### saber

Timing (frames at 60 per second, seconds in brackets):

| Clip (moment) | Length | Limb | Burst starts | Burst lasts | Peak m/s | Wind-up | Settle | Hold | Still (% of clip) |
|---|---|---|---|---|---|---|---|---|---|
| Ani_Skill02_End (other) | 150 (2.50 s) | L foot | 70 (1.17 s) | 30 (0.50 s) | 3.3 | 2 (0.03 s) | 24 (0.40 s) | 1 (0.02 s) | 40 (0.67 s), 27% |
| Ani_Skill01_V2 (other) | 210 (3.50 s) | R foot | 90 (1.50 s) | 1 (0.02 s) | 35.9 | 17 (0.28 s) | 5 (0.08 s) | 2 (0.03 s) | 110 (1.83 s), 52% |
| Ani_PassiveSkill_Combo (other) | 309 (5.15 s) | R hand | 27 (0.45 s) | 1 (0.02 s) | 44.6 | 27 (0.45 s) | 58 (0.97 s) | 20 (0.33 s) | 126 (2.10 s), 41% |
| Ani_TeamStandBy (victory) | 120 (2.00 s) | L hand | - | - | 0.0 | - | - | - | 120 (2.00 s), 100% |
| Ani_State_Stun_Recover (stagger_recover) | 100 (1.67 s) | R hand | 2 (0.03 s) | 57 (0.95 s) | 1.2 | 0 (0.00 s) | 4 (0.07 s) | 1 (0.02 s) | 28 (0.47 s), 28% |
| Ani_State_Stun_Loop (stagger_loop) | 130 (2.17 s) | R hand | - | - | 0.1 | - | - | - | 130 (2.17 s), 100% |
| Ani_State_Stun (stagger_start) | 99 (1.65 s) | L hand | 0 (0.00 s) | 2 (0.03 s) | 31.2 | 0 (0.00 s) | 22 (0.37 s) | 4 (0.07 s) | 59 (0.98 s), 60% |
| Ani_StandBy (idle) | 120 (2.00 s) | L hand | - | - | 0.0 | - | - | - | 120 (2.00 s), 100% |
| Ani_Skill03_Ready (other) | 120 (2.00 s) | R hand | - | - | 0.0 | - | - | - | 120 (2.00 s), 100% |
| Ani_Skill03_Full (ultimate) | 428 (7.13 s) | L hand | 62 (1.03 s) | 1 (0.02 s) | 18.3 | 21 (0.35 s) | 1 (0.02 s) | 72 (1.20 s) | 361 (6.02 s), 84% |
| Ani_Skill03 (other) | 183 (3.05 s) | L hand | 77 (1.28 s) | 1 (0.02 s) | 27.3 | 5 (0.08 s) | 2 (0.03 s) | 8 (0.13 s) | 144 (2.40 s), 79% |
| Ani_Skill02 (heavy) | 225 (3.75 s) | R foot | 77 (1.28 s) | 4 (0.07 s) | 33.9 | 4 (0.07 s) | 4 (0.07 s) | 2 (0.03 s) | 166 (2.77 s), 74% |
| Ani_Skill01_Ready_Loop (other) | 120 (2.00 s) | L hand | - | - | 0.1 | - | - | - | 120 (2.00 s), 100% |
| Ani_Skill01_Ready (entrance) | 80 (1.33 s) | L hand | 1 (0.02 s) | 15 (0.25 s) | 3.4 | 1 (0.02 s) | 11 (0.18 s) | 3 (0.05 s) | 52 (0.87 s), 65% |
| Ani_Skill01 (basic) | 162 (2.71 s) | R hand | 29 (0.48 s) | 8 (0.13 s) | 26.9 | 29 (0.48 s) | 15 (0.25 s) | 33 (0.55 s) | 55 (0.92 s), 34% |
| Ani_Revive (revive) | 90 (1.50 s) | L hand | 21 (0.35 s) | 26 (0.43 s) | 2.3 | 17 (0.28 s) | 4 (0.07 s) | 39 (0.65 s) | 43 (0.72 s), 48% |
| Ani_MazeSkill01 (heavy) | 132 (2.20 s) | R hand | 31 (0.52 s) | 2 (0.03 s) | 14.7 | 31 (0.52 s) | 2 (0.03 s) | 64 (1.07 s) | 70 (1.17 s), 53% |
| Ani_MazeAttack01 (light) | 129 (2.15 s) | R hand | 12 (0.20 s) | 4 (0.07 s) | 34.6 | 12 (0.20 s) | 9 (0.15 s) | 45 (0.75 s) | 46 (0.77 s), 36% |
| Ani_Hit_Stun (other) | 80 (1.33 s) | R hand | 0 (0.00 s) | 7 (0.12 s) | 5.5 | 0 (0.00 s) | 4 (0.07 s) | 8 (0.13 s) | 44 (0.73 s), 55% |
| Ani_Hit_L (light_hit) | 91 (1.53 s) | L hand | 0 (0.00 s) | 3 (0.05 s) | 6.6 | 0 (0.00 s) | 14 (0.23 s) | 1 (0.02 s) | 44 (0.73 s), 48% |
| Ani_Hit_H (heavy_hit) | 126 (2.10 s) | L hand | 0 (0.00 s) | 15 (0.25 s) | 10.1 | 0 (0.00 s) | 61 (1.02 s) | 50 (0.83 s) | 50 (0.83 s), 40% |
| Ani_Die (defeat) | 117 (1.95 s) | R hand | 0 (0.00 s) | 17 (0.28 s) | 6.7 | 0 (0.00 s) | 67 (1.12 s) | 33 (0.55 s) | 33 (0.55 s), 28% |

Biggest jump in one frame, and body travel:

| Clip | Hand m | Hand m from hips | Upper arm | Forearm | Hand turn | Spine/chest | Neck/head | Hips turn | Thigh | Shin | Foot | Hips far / end / up-down m | Order: hips, chest, upper, lower, end |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Ani_Skill02_End | 0.03 | 0.03 | 10° | 16° | 22° | 6° | 3° | 3° | 6° | 6° | 3° | 0.24 / 0.00 / 0.30 | +0, -7, +0, +3, -10 |
| Ani_Skill01_V2 | 0.38 | 0.37 | 65° | 62° | 116° | 52° | 67° | 56° | 80° | 97° | 47° | 0.00 / 0.00 / 0.42 | +0, +4, +4, +0, +0 |
| Ani_PassiveSkill_Combo | 0.74 | 0.72 | 87° | 67° | 112° | 59° | 58° | 69° | 71° | 60° | 51° | 0.00 / 0.00 / 0.41 | +0, +0, -2, +0, -3 |
| Ani_TeamStandBy | 0.00 | 0.00 | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0.00 / 0.00 / 0.00 | - |
| Ani_State_Stun_Recover | 0.02 | 0.02 | 4° | 4° | 3° | 2° | 2° | 1° | 3° | 3° | 5° | 0.08 / 0.00 / 0.09 | ?, ?, ?, ?, ? |
| Ani_State_Stun_Loop | 0.00 | 0.00 | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0.01 / 0.00 / 0.01 | - |
| Ani_State_Stun | 0.52 | 0.42 | 85° | 63° | 30° | 42° | 30° | 21° | 55° | 75° | 39° | 0.28 / 0.00 / 0.19 | +0, +0, +0, +0, +0 |
| Ani_StandBy | 0.00 | 0.00 | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0.00 / 0.00 / 0.00 | - |
| Ani_Skill03_Ready | 0.00 | 0.00 | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0.00 / 0.00 / 0.00 | - |
| Ani_Skill03_Full | 0.31 | 0.35 | 55° | 44° | 75° | 3° | 13° | 11° | 18° | 10° | 27° | 0.12 / 0.12 / 0.09 | +0, ?, +0, -10, +0 |
| Ani_Skill03 | 0.46 | 0.47 | 111° | 88° | 48° | 6° | 26° | 19° | 37° | 18° | 37° | 0.09 / 0.00 / 0.09 | +0, -2, +0, +0, +0 |
| Ani_Skill02 | 0.34 | 0.27 | 61° | 86° | 71° | 27° | 41° | 30° | 61° | 47° | 41° | 0.72 / 0.00 / 0.33 | +0, +2, +1, +0, +2 |
| Ani_Skill01_Ready_Loop | 0.00 | 0.00 | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0.00 / 0.00 / 0.00 | - |
| Ani_Skill01_Ready | 0.06 | 0.04 | 5° | 8° | 11° | 2° | 5° | 5° | 7° | 7° | 5° | 0.17 / 0.00 / 0.02 | +0, -7, -5, -5, -12 |
| Ani_Skill01 | 0.45 | 0.44 | 80° | 78° | 108° | 40° | 53° | 38° | 53° | 67° | 57° | 0.00 / 0.00 / 0.69 | +0, +20, +24, +19, +0 |
| Ani_Revive | 0.04 | 0.03 | 6° | 9° | 6° | 3° | 4° | 2° | 5° | 7° | 8° | 0.09 / 0.00 / 0.47 | +0, -2, -3, -11, -25 |
| Ani_MazeSkill01 | 0.25 | 0.25 | 35° | 35° | 91° | 6° | 9° | 7° | 7° | 8° | 8° | 0.22 / 0.00 / 0.08 | ?, ?, ?, ?, ? |
| Ani_MazeAttack01 | 0.58 | 0.57 | 53° | 47° | 63° | 40° | 45° | 27° | 23° | 31° | 36° | 0.00 / 0.00 / 0.44 | +0, +2, -12, +2, +2 |
| Ani_Hit_Stun | 0.09 | 0.08 | 33° | 9° | 34° | 29° | 21° | 17° | 15° | 10° | 11° | 0.01 / 0.00 / 0.05 | +0, +0, +0, +0, +0 |
| Ani_Hit_L | 0.11 | 0.12 | 24° | 15° | 26° | 11° | 11° | 11° | 10° | 9° | 7° | 0.07 / 0.00 / 0.10 | +0, +1, +0, +0, +0 |
| Ani_Hit_H | 0.17 | 0.15 | 26° | 17° | 25° | 15° | 20° | 9° | 12° | 9° | 9° | 0.22 / 0.00 / 0.15 | +0, -3, -1, +0, +1 |
| Ani_Die | 0.11 | 0.12 | 21° | 16° | 12° | 13° | 20° | 10° | 15° | 11° | 9° | 0.13 / 0.09 / 0.56 | +0, +5, +6, +1, +8 |

Clips with more than one fast burst (start frame / length in frames / peak m/s), biggest five in time order:

- `Ani_PassiveSkill_Combo` (2 in all): 27 / 1 / 44.6; 31 / 5 / 23.5
- `Ani_Skill03_Full` (2 in all): 62 / 1 / 18.3; 193 / 3 / 16.1
- `Ani_MazeSkill01` (2 in all): 1 / 11 / 7.7; 31 / 2 / 14.7
- `Ani_Die` (2 in all): 0 / 17 / 6.7; 40 / 25 / 4.2

Stretch and prop tricks (clips with none are left out):

| Clip | Keys per second | Body bones moved off place | Other bones moved | Bones hidden (size 0) | Bones resized (smallest-largest) |
|---|---|---|---|---|---|

### archer

Timing (frames at 60 per second, seconds in brackets):

| Clip (moment) | Length | Limb | Burst starts | Burst lasts | Peak m/s | Wind-up | Settle | Hold | Still (% of clip) |
|---|---|---|---|---|---|---|---|---|---|
| Ani_Skill02toStandby (other) | 84 (1.40 s) | L hand | 0 (0.00 s) | 37 (0.62 s) | 2.8 | 0 (0.00 s) | 16 (0.27 s) | 31 (0.52 s) | 31 (0.52 s), 37% |
| Ani_TeamStandBy (victory) | 140 (2.33 s) | L hand | - | - | 0.0 | - | - | - | 140 (2.33 s), 100% |
| Ani_State_Stun_Recover (stagger_recover) | 100 (1.67 s) | L hand | 5 (0.08 s) | 50 (0.83 s) | 1.5 | 2 (0.03 s) | 4 (0.07 s) | 41 (0.68 s) | 44 (0.73 s), 44% |
| Ani_State_Stun_Loop (stagger_loop) | 150 (2.50 s) | L hand | - | - | 0.1 | - | - | - | 150 (2.50 s), 100% |
| Ani_State_Stun (stagger_start) | 110 (1.83 s) | L hand | 0 (0.00 s) | 3 (0.05 s) | 27.3 | 0 (0.00 s) | 72 (1.20 s) | 1 (0.02 s) | 34 (0.57 s), 31% |
| Ani_StandBy (idle) | 140 (2.33 s) | L hand | - | - | 0.0 | - | - | - | 140 (2.33 s), 100% |
| Ani_Skill03_Ready (other) | 120 (2.00 s) | L hand | - | - | 0.0 | - | - | - | 120 (2.00 s), 100% |
| Ani_Skill03_Full (ultimate) | 488 (8.13 s) | R hand | 287 (4.78 s) | 1 (0.02 s) | 21.1 | 17 (0.28 s) | 32 (0.53 s) | 2 (0.03 s) | 416 (6.93 s), 85% |
| Ani_Skill03 (other) | 192 (3.20 s) | R hand | 83 (1.38 s) | 1 (0.02 s) | 21.0 | 17 (0.28 s) | 32 (0.53 s) | 2 (0.03 s) | 135 (2.25 s), 70% |
| Ani_Skill02 (heavy) | 268 (4.47 s) | L hand | 74 (1.23 s) | 3 (0.05 s) | 10.9 | 0 (0.00 s) | 25 (0.42 s) | 2 (0.03 s) | 228 (3.80 s), 85% |
| Ani_Skill01_Ready_Loop (other) | 120 (2.00 s) | L hand | - | - | 0.0 | - | - | - | 120 (2.00 s), 100% |
| Ani_Skill01_Ready (entrance) | 80 (1.33 s) | L hand | 7 (0.12 s) | 17 (0.28 s) | 2.0 | 2 (0.03 s) | 1 (0.02 s) | 6 (0.10 s) | 58 (0.97 s), 73% |
| Ani_Skill01 (basic) | 172 (2.87 s) | R hand | 42 (0.70 s) | 5 (0.08 s) | 32.7 | 42 (0.70 s) | 6 (0.10 s) | 19 (0.32 s) | 26 (0.43 s), 15% |
| Ani_Revive (revive) | 90 (1.50 s) | L hand | 2 (0.03 s) | 16 (0.27 s) | 2.4 | 1 (0.02 s) | 47 (0.78 s) | 1 (0.02 s) | 25 (0.42 s), 28% |
| Ani_MazeSkill01 (heavy) | 217 (3.62 s) | R hand | 30 (0.50 s) | 4 (0.07 s) | 6.4 | 30 (0.50 s) | 5 (0.08 s) | 4 (0.07 s) | 61 (1.02 s), 28% |
| Ani_MazeAttack01 (light) | 151 (2.53 s) | R hand | 7 (0.12 s) | 3 (0.05 s) | 36.5 | 7 (0.12 s) | 21 (0.35 s) | 21 (0.35 s) | 61 (1.02 s), 40% |
| Ani_Hit_Stun (other) | 80 (1.33 s) | R hand | 0 (0.00 s) | 4 (0.07 s) | 14.6 | 0 (0.00 s) | 33 (0.55 s) | 43 (0.72 s) | 43 (0.72 s), 54% |
| Ani_Hit_L (light_hit) | 97 (1.62 s) | R hand | 0 (0.00 s) | 10 (0.17 s) | 4.2 | 0 (0.00 s) | 55 (0.92 s) | 32 (0.53 s) | 32 (0.53 s), 33% |
| Ani_Hit_H (heavy_hit) | 136 (2.28 s) | R foot | 0 (0.00 s) | 2 (0.03 s) | 19.0 | 0 (0.00 s) | 0 (0.00 s) | 65 (1.08 s) | 107 (1.78 s), 79% |
| Ani_Die (defeat) | 110 (1.83 s) | R hand | 0 (0.00 s) | 11 (0.18 s) | 13.7 | 0 (0.00 s) | 58 (0.97 s) | 2 (0.03 s) | 38 (0.63 s), 35% |

Biggest jump in one frame, and body travel:

| Clip | Hand m | Hand m from hips | Upper arm | Forearm | Hand turn | Spine/chest | Neck/head | Hips turn | Thigh | Shin | Foot | Hips far / end / up-down m | Order: hips, chest, upper, lower, end |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Ani_Skill02toStandby | 0.05 | 0.03 | 3° | 3° | 6° | 4° | 3° | 5° | 4° | 4° | 2° | 0.15 / 0.00 / 0.03 | +0, +16, -4, +37, +21 |
| Ani_TeamStandBy | 0.00 | 0.00 | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0.00 / 0.00 / 0.00 | - |
| Ani_State_Stun_Recover | 0.02 | 0.03 | 3° | 2° | 2° | 2° | 3° | 4° | 4° | 8° | 6° | 0.08 / 0.00 / 0.07 | +0, +1, +0, +0, -11 |
| Ani_State_Stun_Loop | 0.00 | 0.00 | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0.00 / 0.00 / 0.00 | - |
| Ani_State_Stun | 0.46 | 0.47 | 62° | 38° | 24° | 51° | 55° | 51° | 32° | 64° | 22° | 0.24 / 0.00 / 0.20 | +0, +0, +0, +0, +0 |
| Ani_StandBy | 0.00 | 0.00 | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0.00 / 0.00 / 0.00 | - |
| Ani_Skill03_Ready | 0.00 | 0.00 | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0.00 / 0.00 / 0.00 | - |
| Ani_Skill03_Full | 0.35 | 0.23 | 28° | 49° | 52° | 0° | 10° | 6° | 14° | 9° | 14° | 0.30 / 0.15 / 0.01 | +0, ?, +6, +6, +12 |
| Ani_Skill03 | 0.35 | 0.23 | 28° | 49° | 19° | 0° | 10° | 6° | 8° | 3° | 8° | 0.20 / 0.00 / 0.01 | +0, ?, +6, +6, +11 |
| Ani_Skill02 | 0.18 | 0.18 | 30° | 24° | 38° | 6° | 9° | 3° | 4° | 7° | 7° | 0.02 / 0.00 / 0.05 | +0, -28, -7, -7, -7 |
| Ani_Skill01_Ready_Loop | 0.00 | 0.00 | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0.00 / 0.00 / 0.00 | - |
| Ani_Skill01_Ready | 0.03 | 0.03 | 3° | 2° | 4° | 1° | 1° | 2° | 1° | 1° | 1° | 0.02 / 0.00 / 0.01 | +0, ?, +12, +15, +27 |
| Ani_Skill01 | 0.54 | 0.54 | 66° | 49° | 36° | 27° | 35° | 25° | 38° | 31° | 35° | 0.00 / 0.00 / 0.84 | +0, +3, +3, +5, -14 |
| Ani_Revive | 0.04 | 0.02 | 3° | 3° | 7° | 2° | 3° | 2° | 5° | 8° | 3° | 0.17 / 0.00 / 0.49 | +0, +0, +0, +8, +1 |
| Ani_MazeSkill01 | 0.11 | 0.10 | 18° | 19° | 26° | 17° | 12° | 6° | 5° | 6° | 5° | 0.23 / 0.00 / 0.08 | +0, +0, -14, -14, +0 |
| Ani_MazeAttack01 | 0.61 | 0.59 | 56° | 58° | 41° | 15° | 28° | 16° | 22° | 18° | 28° | 0.00 / 0.00 / 0.45 | +0, +1, +0, +0, +0 |
| Ani_Hit_Stun | 0.24 | 0.19 | 39° | 22° | 22° | 25° | 28° | 23° | 18° | 20° | 9° | 0.08 / 0.00 / 0.07 | +0, +0, +0, +0, +0 |
| Ani_Hit_L | 0.07 | 0.07 | 13° | 10° | 7° | 11° | 10° | 6° | 4° | 5° | 3° | 0.08 / 0.00 / 0.07 | +0, -2, +1, +0, -2 |
| Ani_Hit_H | 0.14 | 0.11 | 26° | 20° | 17° | 19° | 14° | 5° | 32° | 16° | 14° | 0.33 / 0.00 / 0.15 | +0, +5, +0, +1, +0 |
| Ani_Die | 0.23 | 0.26 | 50° | 45° | 21° | 46° | 23° | 36° | 24° | 33° | 21° | 0.51 / 0.27 / 0.73 | +0, +0, +0, +0, +0 |

Clips with more than one fast burst (start frame / length in frames / peak m/s), biggest five in time order:

- `Ani_Skill03_Full` (2 in all): 121 / 1 / 10.8; 287 / 1 / 21.1
- `Ani_Skill01` (2 in all): 13 / 11 / 26.2; 42 / 5 / 32.7
- `Ani_MazeSkill01` (2 in all): 12 / 8 / 6.1; 30 / 4 / 6.4

Stretch and prop tricks (clips with none are left out):

| Clip | Keys per second | Body bones moved off place | Other bones moved | Bones hidden (size 0) | Bones resized (smallest-largest) |
|---|---|---|---|---|---|

### mydei

Timing (frames at 60 per second, seconds in brackets):

| Clip (moment) | Length | Limb | Burst starts | Burst lasts | Peak m/s | Wind-up | Settle | Hold | Still (% of clip) |
|---|---|---|---|---|---|---|---|---|---|
| Ani_Passive (other) | 164 (2.73 s) | L hand | 94 (1.57 s) | 3 (0.05 s) | 36.8 | 33 (0.55 s) | 7 (0.12 s) | 60 (1.00 s) | 73 (1.22 s), 45% |
| Ani_Skill21 (other) | 250 (4.17 s) | R hand | 174 (2.90 s) | 3 (0.05 s) | 726.0 | 110 (1.83 s) | 0 (0.00 s) | 73 (1.22 s) | 91 (1.52 s), 36% |
| Ani_Skill22 (other) | 207 (3.45 s) | L hand | 120 (2.00 s) | 5 (0.08 s) | 46.0 | 0 (0.00 s) | 4 (0.07 s) | 1 (0.02 s) | 104 (1.73 s), 50% |
| Ani_Strike (other) | 180 (3.00 s) | L hand | 22 (0.37 s) | 5 (0.08 s) | 48.5 | 21 (0.35 s) | 36 (0.60 s) | 30 (0.50 s) | 69 (1.15 s), 38% |
| Ani_TeamStandBy (victory) | 140 (2.33 s) | R hand | - | - | 0.0 | - | - | - | 140 (2.33 s), 100% |
| Ani_State_Stun_Recover (stagger_recover) | 100 (1.67 s) | L foot | 1 (0.02 s) | 7 (0.12 s) | 1.8 | 0 (0.00 s) | 0 (0.00 s) | 92 (1.53 s) | 93 (1.55 s), 93% |
| Ani_State_Stun_Loop (stagger_loop) | 150 (2.50 s) | R foot | - | - | 0.1 | - | - | - | 150 (2.50 s), 100% |
| Ani_State_Stun (stagger_start) | 110 (1.83 s) | L hand | 0 (0.00 s) | 2 (0.03 s) | 24.5 | 0 (0.00 s) | 40 (0.67 s) | 68 (1.13 s) | 68 (1.13 s), 62% |
| Ani_StandBy (idle) | 140 (2.33 s) | R hand | - | - | 0.0 | - | - | - | 140 (2.33 s), 100% |
| Ani_Skill03_Ready (other) | 100 (1.67 s) | R hand | - | - | 0.0 | - | - | - | 100 (1.67 s), 100% |
| Ani_Skill03_Full (ultimate) | 482 (8.03 s) | L hand | 360 (6.00 s) | 3 (0.05 s) | 572.7 | 9 (0.15 s) | 0 (0.00 s) | 119 (1.98 s) | 278 (4.63 s), 58% |
| Ani_Skill02 (heavy) | 200 (3.33 s) | L foot | 31 (0.52 s) | 3 (0.05 s) | 38.2 | 31 (0.52 s) | 16 (0.27 s) | 24 (0.40 s) | 87 (1.45 s), 44% |
| Ani_Skill01_Ready_Loop (other) | 120 (2.00 s) | L hand | - | - | 0.1 | - | - | - | 120 (2.00 s), 100% |
| Ani_Skill01_Ready (entrance) | 200 (3.33 s) | R hand | 3 (0.05 s) | 35 (0.58 s) | 1.9 | 1 (0.02 s) | 1 (0.02 s) | 161 (2.68 s) | 163 (2.72 s), 82% |
| Ani_Skill01 (basic) | 117 (1.95 s) | R hand | 19 (0.32 s) | 9 (0.15 s) | 23.4 | 19 (0.32 s) | 75 (1.25 s) | 14 (0.23 s) | 14 (0.23 s), 12% |
| Ani_Revive (revive) | 90 (1.50 s) | R hand | 4 (0.07 s) | 29 (0.48 s) | 3.0 | 3 (0.05 s) | 28 (0.47 s) | 29 (0.48 s) | 30 (0.50 s), 33% |
| Ani_MazeSkill01 (heavy) | 230 (3.83 s) | R hand | 28 (0.47 s) | 3 (0.05 s) | 21.1 | 6 (0.10 s) | 8 (0.13 s) | 48 (0.80 s) | 142 (2.37 s), 62% |
| Ani_MazeAttack01 (light) | 171 (2.85 s) | L hand | 4 (0.07 s) | 3 (0.05 s) | 39.9 | 4 (0.07 s) | 16 (0.27 s) | 20 (0.33 s) | 76 (1.27 s), 44% |
| Ani_Hit_Stun (other) | 80 (1.33 s) | L hand | 0 (0.00 s) | 1 (0.02 s) | 10.4 | 0 (0.00 s) | 14 (0.23 s) | 1 (0.02 s) | 41 (0.68 s), 51% |
| Ani_Hit_L (light_hit) | 91 (1.52 s) | R hand | 0 (0.00 s) | 7 (0.12 s) | 6.4 | 0 (0.00 s) | 11 (0.18 s) | 8 (0.13 s) | 48 (0.80 s), 53% |
| Ani_Hit_H (heavy_hit) | 130 (2.17 s) | R foot | 0 (0.00 s) | 2 (0.03 s) | 16.8 | 0 (0.00 s) | 4 (0.07 s) | 63 (1.05 s) | 97 (1.62 s), 75% |
| Ani_Die (defeat) | 117 (1.95 s) | R hand | 0 (0.00 s) | 16 (0.27 s) | 8.0 | 0 (0.00 s) | 53 (0.88 s) | 48 (0.80 s) | 48 (0.80 s), 41% |

Biggest jump in one frame, and body travel:

| Clip | Hand m | Hand m from hips | Upper arm | Forearm | Hand turn | Spine/chest | Neck/head | Hips turn | Thigh | Shin | Foot | Hips far / end / up-down m | Order: hips, chest, upper, lower, end |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Ani_Passive | 0.61 | 0.64 | 61° | 67° | 78° | 31° | 28° | 52° | 38° | 80° | 66° | 0.00 / 0.00 / 0.23 | +0, +0, -2, -2, +0 |
| Ani_Skill21 | 12.10 | 0.93 | 129° | 82° | 91° | 31° | 38° | 43° | 73° | 75° | 75° | 0.00 / 0.00 / 27.70 | +0, +1, +0, +1, +1 |
| Ani_Skill22 | 0.77 | 0.69 | 81° | 63° | 60° | 23° | 58° | 42° | 61° | 55° | 57° | 0.00 / 0.00 / 1.99 | +0, -1, +1, +3, +0 |
| Ani_Strike | 0.81 | 0.69 | 81° | 63° | 91° | 31° | 58° | 42° | 73° | 75° | 75° | 0.00 / 0.00 / 1.99 | +0, +0, +0, +0, +0 |
| Ani_TeamStandBy | 0.00 | 0.00 | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0.00 / 0.00 / 0.00 | - |
| Ani_State_Stun_Recover | 0.02 | 0.02 | 2° | 3° | 7° | 3° | 2° | 1° | 3° | 7° | 4° | 0.16 / 0.00 / 0.03 | ?, ?, ?, ?, ? |
| Ani_State_Stun_Loop | 0.00 | 0.00 | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0.00 / 0.00 / 0.01 | - |
| Ani_State_Stun | 0.41 | 0.32 | 44° | 53° | 96° | 56° | 47° | 38° | 38° | 52° | 23° | 0.33 / 0.00 / 0.19 | +0, +1, +0, +0, +0 |
| Ani_StandBy | 0.00 | 0.00 | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0.00 / 0.00 / 0.00 | - |
| Ani_Skill03_Ready | 0.00 | 0.00 | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0.00 / 0.00 / 0.00 | - |
| Ani_Skill03_Full | 9.54 | 0.35 | 75° | 98° | 106° | 8° | 14° | 21° | 13° | 21° | 13° | 11.18 / 11.18 / 11.92 | ?, ?, ?, ?, ? |
| Ani_Skill02 | 0.42 | 0.37 | 31° | 31° | 25° | 16° | 45° | 29° | 48° | 25° | 25° | 0.00 / 0.00 / 0.77 | +0, +1, -5, -5, -2 |
| Ani_Skill01_Ready_Loop | 0.00 | 0.00 | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0.00 / 0.00 / 0.00 | - |
| Ani_Skill01_Ready | 0.03 | 0.03 | 2° | 3° | 5° | 2° | 2° | 3° | 3° | 3° | 1° | 0.10 / 0.00 / 0.07 | +0, -8, +5, +2, -11 |
| Ani_Skill01 | 0.39 | 0.40 | 32° | 35° | 77° | 17° | 24° | 23° | 35° | 35° | 45° | 0.00 / 0.00 / 0.53 | +0, +0, +0, -1, +0 |
| Ani_Revive | 0.05 | 0.03 | 4° | 7° | 10° | 2° | 3° | 2° | 5° | 6° | 4° | 0.09 / 0.00 / 0.55 | +0, +13, +9, +1, -1 |
| Ani_MazeSkill01 | 0.35 | 0.35 | 30° | 23° | 20° | 14° | 9° | 3° | 7° | 13° | 5° | 0.23 / 0.00 / 0.05 | +0, +0, -3, -3, -2 |
| Ani_MazeAttack01 | 0.67 | 0.67 | 53° | 27° | 73° | 34° | 61° | 59° | 72° | 34° | 40° | 0.00 / 0.00 / 0.39 | +0, -2, +0, +0, -2 |
| Ani_Hit_Stun | 0.17 | 0.11 | 21° | 46° | 32° | 16° | 24° | 23° | 14° | 21° | 11° | 0.05 / 0.00 / 0.08 | +0, +0, +2, +0, +0 |
| Ani_Hit_L | 0.11 | 0.11 | 9° | 6° | 5° | 9° | 5° | 6° | 4° | 4° | 1° | 0.09 / 0.00 / 0.10 | +0, -4, -4, -4, -3 |
| Ani_Hit_H | 0.17 | 0.13 | 22° | 14° | 56° | 16° | 12° | 8° | 36° | 26° | 22° | 0.60 / 0.00 / 0.18 | +0, -1, -1, +0, -1 |
| Ani_Die | 0.13 | 0.13 | 15° | 10° | 18° | 6° | 11° | 8° | 12° | 10° | 13° | 0.14 / 0.08 / 0.63 | +0, +3, +8, +3, +8 |

Clips with more than one fast burst (start frame / length in frames / peak m/s), biggest five in time order:

- `Ani_Skill22` (2 in all): 36 / 10 / 29.7; 120 / 5 / 46.0
- `Ani_Strike` (3 in all): 22 / 5 / 48.5; 45 / 10 / 29.7; 93 / 5 / 46.0
- `Ani_Die` (2 in all): 0 / 16 / 8.0; 53 / 14 / 5.2

Stretch and prop tricks (clips with none are left out):

| Clip | Keys per second | Body bones moved off place | Other bones moved | Bones hidden (size 0) | Bones resized (smallest-largest) |
|---|---|---|---|---|---|

### phainon

Timing (frames at 60 per second, seconds in brackets):

| Clip (moment) | Length | Limb | Burst starts | Burst lasts | Peak m/s | Wind-up | Settle | Hold | Still (% of clip) |
|---|---|---|---|---|---|---|---|---|---|
| Ani_TeamStandBy (victory) | 120 (2.00 s) | L hand | - | - | 0.0 | - | - | - | 120 (2.00 s), 100% |
| Ani_State_Stun_Recover (stagger_recover) | 130 (2.17 s) | R foot | 35 (0.58 s) | 21 (0.35 s) | 3.6 | 4 (0.07 s) | 4 (0.07 s) | 8 (0.13 s) | 54 (0.90 s), 42% |
| Ani_State_Stun_Loop (stagger_loop) | 150 (2.50 s) | R foot | - | - | 0.1 | - | - | - | 150 (2.50 s), 100% |
| Ani_State_Stun (stagger_start) | 106 (1.78 s) | R hand | 0 (0.00 s) | 2 (0.03 s) | 14.5 | 0 (0.00 s) | 17 (0.28 s) | 20 (0.33 s) | 78 (1.30 s), 74% |
| Ani_StandBy (idle) | 120 (2.00 s) | L hand | - | - | 0.0 | - | - | - | 120 (2.00 s), 100% |
| Ani_Skill02 (light) | 230 (3.83 s) | L foot | 218 (3.63 s) | 3 (0.05 s) | 56.6 | 1 (0.02 s) | 9 (0.15 s) | 0 (0.00 s) | 142 (2.37 s), 62% |
| Ani_Skill01_Ready_Loop (other) | 120 (2.00 s) | L foot | - | - | 0.1 | - | - | - | 120 (2.00 s), 100% |
| Ani_Skill01_Ready (entrance) | 200 (3.33 s) | R hand | 0 (0.00 s) | 20 (0.33 s) | 4.3 | 0 (0.00 s) | 16 (0.27 s) | 164 (2.73 s) | 164 (2.73 s), 82% |
| Ani_Skill01 (basic) | 135 (2.25 s) | R hand | 21 (0.35 s) | 5 (0.08 s) | 42.3 | 21 (0.35 s) | 5 (0.08 s) | 1 (0.02 s) | 39 (0.65 s), 29% |
| Ani_Revive (revive) | 90 (1.50 s) | R hand | 2 (0.03 s) | 25 (0.42 s) | 3.5 | 2 (0.03 s) | 22 (0.37 s) | 1 (0.02 s) | 13 (0.22 s), 14% |
| Ani_MazeSkill01 (heavy) | 230 (3.83 s) | R hand | 0 (0.00 s) | 13 (0.22 s) | 8.3 | 0 (0.00 s) | 25 (0.42 s) | 12 (0.20 s) | 103 (1.72 s), 45% |
| Ani_MazeAttack01 (light) | 196 (3.28 s) | R hand | 11 (0.18 s) | 4 (0.07 s) | 29.0 | 11 (0.18 s) | 10 (0.17 s) | 32 (0.53 s) | 114 (1.90 s), 58% |
| Ani_Hit_Stun (other) | 80 (1.33 s) | L hand | 0 (0.00 s) | 3 (0.05 s) | 11.1 | 0 (0.00 s) | 13 (0.22 s) | 64 (1.07 s) | 64 (1.07 s), 80% |
| Ani_Hit_L (light_hit) | 95 (1.58 s) | L hand | 0 (0.00 s) | 1 (0.02 s) | 29.1 | 0 (0.00 s) | 63 (1.05 s) | 31 (0.52 s) | 31 (0.52 s), 33% |
| Ani_Hit_H (heavy_hit) | 130 (2.17 s) | L foot | 0 (0.00 s) | 3 (0.05 s) | 18.9 | 0 (0.00 s) | 7 (0.12 s) | 14 (0.23 s) | 65 (1.08 s), 50% |
| Ani_Die (defeat) | 117 (1.95 s) | R hand | 51 (0.85 s) | 13 (0.22 s) | 5.9 | 26 (0.43 s) | 3 (0.05 s) | 50 (0.83 s) | 52 (0.87 s), 44% |
| Ani_Skill03_End (other) | 200 (3.33 s) | R foot | 50 (0.83 s) | 51 (0.85 s) | 1.5 | 15 (0.25 s) | 2 (0.03 s) | 97 (1.62 s) | 132 (2.20 s), 66% |
| Ani_Skill03 (other) | 142 (2.37 s) | L hand | 40 (0.67 s) | 18 (0.30 s) | 9.8 | 4 (0.07 s) | 5 (0.08 s) | 4 (0.07 s) | 112 (1.87 s), 79% |
| Ani_Skill02toSkill01 (other) | 177 (2.95 s) | R hand | 0 (0.00 s) | 21 (0.35 s) | 8.3 | 0 (0.00 s) | 17 (0.28 s) | 139 (2.32 s) | 139 (2.32 s), 79% |
| Ani_Skill02_Ready_Loop (other) | 120 (2.00 s) | L hand | - | - | 0.1 | - | - | - | 120 (2.00 s), 100% |
| Ani_Skill01toSkill02 (other) | 200 (3.33 s) | L hand | 19 (0.32 s) | 15 (0.25 s) | 7.9 | 18 (0.30 s) | 31 (0.52 s) | 135 (2.25 s) | 136 (2.27 s), 68% |
| Ani_Die_Loop (other) | 130 (2.17 s) | L foot | - | - | 0.1 | - | - | - | 130 (2.17 s), 100% |

Biggest jump in one frame, and body travel:

| Clip | Hand m | Hand m from hips | Upper arm | Forearm | Hand turn | Spine/chest | Neck/head | Hips turn | Thigh | Shin | Foot | Hips far / end / up-down m | Order: hips, chest, upper, lower, end |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Ani_TeamStandBy | 0.00 | 0.00 | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0.00 / 0.00 / 0.00 | - |
| Ani_State_Stun_Recover | 0.03 | 0.03 | 5° | 4° | 16° | 3° | 4° | 2° | 4° | 6° | 7° | 0.24 / 0.00 / 0.08 | +0, -17, -3, +8, +0 |
| Ani_State_Stun_Loop | 0.00 | 0.00 | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0.02 / 0.00 / 0.01 | - |
| Ani_State_Stun | 0.24 | 0.24 | 31° | 20° | 156° | 11° | 11° | 8° | 12° | 10° | 28° | 0.00 / 0.00 / 0.14 | +0, -1, -2, -2, -1 |
| Ani_StandBy | 0.00 | 0.00 | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0.00 / 0.00 / 0.00 | - |
| Ani_Skill02 | 0.63 | 0.46 | 52° | 108° | 28° | 23° | 42° | 54° | 93° | 94° | 70° | 0.00 / 0.00 / 1.14 | +0, +0, +0, +0, +0 |
| Ani_Skill01_Ready_Loop | 0.00 | 0.00 | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0.00 / 0.00 / 0.00 | - |
| Ani_Skill01_Ready | 0.07 | 0.06 | 4° | 5° | 8° | 3° | 6° | 4° | 6° | 9° | 7° | 0.28 / 0.00 / 0.03 | +0, -9, -12, -16, -17 |
| Ani_Skill01 | 0.70 | 0.71 | 68° | 62° | 175° | 19° | 26° | 16° | 41° | 46° | 59° | 0.00 / 0.00 / 0.59 | +0, +19, +21, +21, +21 |
| Ani_Revive | 0.06 | 0.04 | 6° | 5° | 6° | 3° | 7° | 2° | 4° | 7° | 5° | 0.30 / 0.00 / 0.43 | +0, +0, -4, +4, -5 |
| Ani_MazeSkill01 | 0.14 | 0.10 | 12° | 20° | 40° | 3° | 5° | 3° | 8° | 13° | 6° | 0.31 / 0.00 / 0.47 | +0, +1, -12, -11, -11 |
| Ani_MazeAttack01 | 0.48 | 0.49 | 33° | 58° | 82° | 19° | 23° | 18° | 26° | 40° | 28° | 0.00 / 0.00 / 0.32 | +0, -1, +1, -1, -2 |
| Ani_Hit_Stun | 0.19 | 0.12 | 23° | 51° | 32° | 15° | 26° | 22° | 13° | 22° | 12° | 0.05 / 0.00 / 0.08 | +0, +0, +0, +1, +0 |
| Ani_Hit_L | 0.49 | 0.55 | 89° | 23° | 24° | 21° | 35° | 40° | 25° | 34° | 18° | 0.06 / 0.00 / 0.04 | +0, +0, +0, +0, +0 |
| Ani_Hit_H | 0.18 | 0.18 | 31° | 27° | 44° | 14° | 37° | 16° | 33° | 20° | 25° | 0.00 / 0.00 / 0.14 | +0, +1, -1, -1, +0 |
| Ani_Die | 0.10 | 0.06 | 15° | 11° | 21° | 13° | 13° | 19° | 21° | 14° | 18° | 0.17 / 0.12 / 0.63 | +0, +0, +6, +2, +4 |
| Ani_Skill03_End | 0.02 | 0.01 | 2° | 1° | 2° | 1° | 1° | 0° | 1° | 2° | 3° | 0.04 / 0.00 / 0.55 | ?, ?, ?, ?, ? |
| Ani_Skill03 | 0.16 | 0.16 | 15° | 16° | 18° | 7° | 8° | 4° | 5° | 8° | 5° | 0.00 / 0.00 / 0.11 | +0, +0, -10, -7, -2 |
| Ani_Skill02toSkill01 | 0.14 | 0.14 | 9° | 17° | 21° | 11° | 12° | 18° | 15° | 19° | 14° | 0.14 / 0.00 / 0.03 | +0, +0, -3, +13, +9 |
| Ani_Skill02_Ready_Loop | 0.00 | 0.00 | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0.00 / 0.00 / 0.00 | - |
| Ani_Skill01toSkill02 | 0.13 | 0.13 | 16° | 17° | 16° | 4° | 7° | 11° | 18° | 20° | 11° | 0.00 / 0.00 / 0.04 | +0, +4, +3, +11, +14 |
| Ani_Die_Loop | 0.00 | 0.00 | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0.00 / 0.00 / 0.00 | - |

Clips with more than one fast burst (start frame / length in frames / peak m/s), biggest five in time order:

- `Ani_Skill02` (2 in all): 115 / 3 / 30.6; 218 / 3 / 56.6

Stretch and prop tricks (clips with none are left out):

| Clip | Keys per second | Body bones moved off place | Other bones moved | Bones hidden (size 0) | Bones resized (smallest-largest) |
|---|---|---|---|---|---|

### gilgamesh

Timing (frames at 60 per second, seconds in brackets):

| Clip (moment) | Length | Limb | Burst starts | Burst lasts | Peak m/s | Wind-up | Settle | Hold | Still (% of clip) |
|---|---|---|---|---|---|---|---|---|---|
| Ani_TeamStandBy (victory) | 120 (2.00 s) | L foot | - | - | 0.0 | - | - | - | 120 (2.00 s), 100% |
| Ani_State_Stun_Recover (stagger_recover) | 100 (1.67 s) | R hand | 4 (0.07 s) | 29 (0.48 s) | 2.4 | 2 (0.03 s) | 3 (0.05 s) | 9 (0.15 s) | 14 (0.23 s), 14% |
| Ani_State_Stun_Loop (stagger_loop) | 150 (2.50 s) | L hand | - | - | 0.1 | - | - | - | 150 (2.50 s), 100% |
| Ani_State_Stun (stagger_start) | 110 (1.83 s) | L hand | 0 (0.00 s) | 1 (0.02 s) | 34.3 | 0 (0.00 s) | 28 (0.47 s) | 6 (0.10 s) | 66 (1.10 s), 60% |
| Ani_StandBy (idle) | 120 (2.00 s) | L foot | - | - | 0.0 | - | - | - | 120 (2.00 s), 100% |
| Ani_Skill02 (light) | 198 (3.30 s) | L hand | 79 (1.32 s) | 1 (0.02 s) | 25.7 | 0 (0.00 s) | 0 (0.00 s) | 5 (0.08 s) | 144 (2.40 s), 73% |
| Ani_Skill01 (basic) | 130 (2.17 s) | R hand | 18 (0.30 s) | 8 (0.13 s) | 4.8 | 15 (0.25 s) | 2 (0.03 s) | 41 (0.68 s) | 54 (0.90 s), 42% |
| Ani_Revive (revive) | 90 (1.50 s) | R hand | 0 (0.00 s) | 35 (0.58 s) | 3.9 | 0 (0.00 s) | 12 (0.20 s) | 43 (0.72 s) | 43 (0.72 s), 48% |
| Ani_MazeSkill01 (heavy) | 234 (3.90 s) | L hand | 0 (0.00 s) | 8 (0.13 s) | 3.6 | 0 (0.00 s) | 9 (0.15 s) | 3 (0.05 s) | 133 (2.22 s), 57% |
| Ani_MazeAttack01 (light) | 210 (3.50 s) | R hand | 0 (0.00 s) | 1 (0.02 s) | 29.0 | 0 (0.00 s) | 0 (0.00 s) | 1 (0.02 s) | 128 (2.13 s), 61% |
| Ani_Hit_Stun (other) | 80 (1.33 s) | L hand | 0 (0.00 s) | 1 (0.02 s) | 12.9 | 0 (0.00 s) | 34 (0.57 s) | 45 (0.75 s) | 45 (0.75 s), 56% |
| Ani_Hit_L (light_hit) | 95 (1.58 s) | L hand | 0 (0.00 s) | 3 (0.05 s) | 8.6 | 0 (0.00 s) | 31 (0.52 s) | 2 (0.03 s) | 60 (1.00 s), 63% |
| Ani_Hit_H (heavy_hit) | 130 (2.17 s) | R foot | 0 (0.00 s) | 2 (0.03 s) | 16.6 | 0 (0.00 s) | 17 (0.28 s) | 32 (0.53 s) | 69 (1.15 s), 53% |
| Ani_Die (defeat) | 120 (2.00 s) | L hand | 0 (0.00 s) | 2 (0.03 s) | 30.5 | 0 (0.00 s) | 30 (0.50 s) | 5 (0.08 s) | 54 (0.90 s), 45% |
| Ani_PassiveSkill_Combo (other) | 309 (5.15 s) | R hand | 190 (3.17 s) | 3 (0.05 s) | 143.4 | 0 (0.00 s) | 0 (0.00 s) | 116 (1.93 s) | 306 (5.10 s), 99% |
| Ani_Skill02_Ready (other) | 95 (1.58 s) | R hand | - | - | 0.4 | - | - | - | 79 (1.32 s), 83% |
| Ani_Skill03_Ready (other) | 120 (2.00 s) | L foot | - | - | 0.1 | - | - | - | 120 (2.00 s), 100% |
| Ani_Skill03 (other) | 180 (3.00 s) | R hand | 59 (0.98 s) | 1 (0.02 s) | 16.6 | 11 (0.18 s) | 10 (0.17 s) | 19 (0.32 s) | 154 (2.57 s), 86% |
| Ani_Skill02_Ready_Loop (other) | 120 (2.00 s) | R foot | - | - | 0.1 | - | - | - | 120 (2.00 s), 100% |
| Ani_Die_Loop (other) | 120 (2.00 s) | R hand | - | - | 0.1 | - | - | - | 120 (2.00 s), 100% |

Biggest jump in one frame, and body travel:

| Clip | Hand m | Hand m from hips | Upper arm | Forearm | Hand turn | Spine/chest | Neck/head | Hips turn | Thigh | Shin | Foot | Hips far / end / up-down m | Order: hips, chest, upper, lower, end |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Ani_TeamStandBy | 0.00 | 0.00 | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0.00 / 0.00 / 0.00 | - |
| Ani_State_Stun_Recover | 0.04 | 0.03 | 3° | 4° | 5° | 2° | 2° | 2° | 3° | 4° | 5° | 0.25 / 0.00 / 0.09 | +0, -7, +7, -6, +6 |
| Ani_State_Stun_Loop | 0.00 | 0.00 | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0.00 / 0.00 / 0.01 | - |
| Ani_State_Stun | 0.57 | 0.50 | 55° | 56° | 77° | 45° | 28° | 44° | 40° | 42° | 26° | 0.00 / 0.00 / 0.17 | +0, +0, +0, +0, +0 |
| Ani_StandBy | 0.00 | 0.00 | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0.00 / 0.00 / 0.00 | - |
| Ani_Skill02 | 0.43 | 0.10 | 19° | 20° | 24° | 21° | 16° | 18° | 13° | 10° | 15° | 0.13 / 0.00 / 0.54 | +0, +0, +0, +0, +0 |
| Ani_Skill01 | 0.08 | 0.08 | 10° | 10° | 9° | 1° | 2° | 1° | 2° | 2° | 1° | 0.07 / 0.00 / 0.01 | ?, ?, ?, ?, ? |
| Ani_Revive | 0.06 | 0.04 | 4° | 10° | 7° | 1° | 2° | 1° | 3° | 5° | 4° | 0.10 / 0.00 / 0.51 | +0, +13, -4, -3, +4 |
| Ani_MazeSkill01 | 0.06 | 0.05 | 11° | 17° | 7° | 5° | 6° | 2° | 3° | 2° | 2° | 0.12 / 0.00 / 0.03 | ?, ?, ?, ?, ? |
| Ani_MazeAttack01 | 0.48 | 0.42 | 46° | 66° | 31° | 17° | 7° | 18° | 14° | 13° | 10° | 0.13 / 0.00 / 0.01 | +0, +0, +0, +0, +0 |
| Ani_Hit_Stun | 0.22 | 0.14 | 20° | 48° | 24° | 16° | 16° | 22° | 21° | 24° | 14° | 0.06 / 0.00 / 0.09 | +0, +0, +1, +0, +0 |
| Ani_Hit_L | 0.14 | 0.09 | 40° | 19° | 38° | 18° | 17° | 15° | 12° | 31° | 16° | 0.09 / 0.00 / 0.06 | +0, +0, +0, +1, +0 |
| Ani_Hit_H | 0.17 | 0.18 | 26° | 10° | 22° | 9° | 11° | 7° | 45° | 36° | 33° | 0.00 / 0.00 / 0.17 | +0, +5, -1, +0, -1 |
| Ani_Die | 0.51 | 0.37 | 47° | 60° | 73° | 31° | 29° | 52° | 46° | 41° | 68° | 0.43 / 0.41 / 0.71 | +0, +0, +0, +0, +0 |
| Ani_PassiveSkill_Combo | 2.39 | 0.04 | 0° | 0° | 0° | 5° | 6° | 7° | 8° | 2° | 1° | 0.00 / 0.00 / 4.51 | +0, +0, ?, ?, ? |
| Ani_Skill02_Ready | 0.01 | 0.00 | 1° | 1° | 1° | 1° | 1° | 1° | 1° | 2° | 1° | 0.05 / 0.00 / 0.06 | - |
| Ani_Skill03_Ready | 0.00 | 0.00 | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0.00 / 0.00 / 0.01 | - |
| Ani_Skill03 | 0.28 | 0.31 | 51° | 25° | 72° | 18° | 17° | 13° | 3° | 0° | 0° | 0.09 / 0.00 / 0.19 | +0, +1, +0, -1, +0 |
| Ani_Skill02_Ready_Loop | 0.00 | 0.00 | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0.00 / 0.00 / 0.00 | - |
| Ani_Die_Loop | 0.00 | 0.00 | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0.00 / 0.00 / 0.00 | - |

Clips with more than one fast burst (start frame / length in frames / peak m/s), biggest five in time order:

- `Ani_Skill02` (2 in all): 79 / 1 / 25.7; 179 / 1 / 15.0
- `Ani_Skill03` (2 in all): 59 / 1 / 16.6; 92 / 1 / 11.6

Stretch and prop tricks (clips with none are left out):

| Clip | Keys per second | Body bones moved off place | Other bones moved | Bones hidden (size 0) | Bones resized (smallest-largest) |
|---|---|---|---|---|---|

### flame_reaver

Timing (frames at 60 per second, seconds in brackets):

| Clip (moment) | Length | Limb | Burst starts | Burst lasts | Peak m/s | Wind-up | Settle | Hold | Still (% of clip) |
|---|---|---|---|---|---|---|---|---|---|
| Ani_Appear (other) | 153 (2.55 s) | R hand | 0 (0.00 s) | 24 (0.40 s) | 3.4 | 0 (0.00 s) | 10 (0.17 s) | 1 (0.02 s) | 70 (1.17 s), 46% |
| Ani_Break_Occur (stagger_start) | 145 (2.42 s) | L hand | 0 (0.00 s) | 1 (0.02 s) | 24.5 | 0 (0.00 s) | 52 (0.87 s) | 1 (0.02 s) | 69 (1.15 s), 48% |
| Ani_ChangePhase (other) | 266 (4.43 s) | L hand | 58 (0.97 s) | 9 (0.15 s) | 19.9 | 58 (0.97 s) | 15 (0.25 s) | 3 (0.05 s) | 101 (1.68 s), 38% |
| Ani_Hit_HB (other) | 87 (1.45 s) | L foot | 0 (0.00 s) | 12 (0.20 s) | 5.9 | 0 (0.00 s) | 55 (0.92 s) | 1 (0.02 s) | 7 (0.12 s), 8% |
| Ani_Hit_HL (light_hit) | 130 (2.17 s) | R hand | 0 (0.00 s) | 3 (0.05 s) | 18.9 | 0 (0.00 s) | 47 (0.78 s) | 6 (0.10 s) | 57 (0.95 s), 44% |
| Ani_Skill04 (other) | 235 (3.92 s) | L foot | 78 (1.30 s) | 3 (0.05 s) | 4.7 | 0 (0.00 s) | 7 (0.12 s) | 115 (1.92 s) | 221 (3.68 s), 94% |
| Ani_Skill05_Attack (other) | 202 (3.37 s) | L hand | 40 (0.67 s) | 13 (0.22 s) | 62.2 | 40 (0.67 s) | 3 (0.05 s) | 51 (0.85 s) | 80 (1.33 s), 40% |
| Ani_Skill08 (other) | 322 (5.37 s) | L hand | 77 (1.28 s) | 15 (0.25 s) | 12.0 | 5 (0.08 s) | 20 (0.33 s) | 73 (1.22 s) | 224 (3.73 s), 70% |
| Ani_Break_Loop (stagger_loop) | 120 (2.00 s) | R foot | - | - | 0.4 | - | - | - | 34 (0.57 s), 28% |
| Ani_Break_Recover (stagger_recover) | 90 (1.50 s) | L hand | 3 (0.05 s) | 45 (0.75 s) | 2.0 | 2 (0.03 s) | 8 (0.13 s) | 1 (0.02 s) | 29 (0.48 s), 32% |
| Ani_Hit_Break (other) | 90 (1.50 s) | R hand | 0 (0.00 s) | 3 (0.05 s) | 16.3 | 0 (0.00 s) | 55 (0.92 s) | 1 (0.02 s) | 19 (0.32 s), 21% |
| Ani_Hit_HF (heavy_hit) | 247 (4.12 s) | L hand | 0 (0.00 s) | 8 (0.13 s) | 5.1 | 0 (0.00 s) | 70 (1.17 s) | 2 (0.03 s) | 164 (2.73 s), 66% |
| Ani_Hit_HR (other) | 130 (2.17 s) | L hand | 0 (0.00 s) | 3 (0.05 s) | 15.9 | 0 (0.00 s) | 35 (0.58 s) | 2 (0.03 s) | 51 (0.85 s), 39% |
| Ani_Skill04_Loop (other) | 160 (2.67 s) | R foot | - | - | 0.1 | - | - | - | 160 (2.67 s), 100% |
| Ani_Skill05_Pre (other) | 70 (1.17 s) | R hand | 32 (0.53 s) | 3 (0.05 s) | 148.2 | 29 (0.48 s) | 0 (0.00 s) | 35 (0.58 s) | 37 (0.62 s), 53% |
| Ani_StandBy (idle) | 120 (2.00 s) | R hand | - | - | 0.2 | - | - | - | 120 (2.00 s), 100% |
| Ani_Skill02 (light) | 254 (4.23 s) | R hand | 108 (1.80 s) | 19 (0.32 s) | 28.6 | 107 (1.78 s) | 80 (1.33 s) | 1 (0.02 s) | 46 (0.77 s), 18% |
| Ani_Skill01 (basic) | 221 (3.68 s) | L hand | 107 (1.78 s) | 14 (0.23 s) | 41.6 | 42 (0.70 s) | 70 (1.17 s) | 1 (0.02 s) | 32 (0.53 s), 14% |
| Ani_Die (defeat) | 96 (1.60 s) | L foot | 0 (0.00 s) | 2 (0.03 s) | 24.4 | 0 (0.00 s) | 27 (0.45 s) | 1 (0.02 s) | 30 (0.50 s), 31% |
| Ani_Skill03 (other) | 220 (3.67 s) | R hand | 5 (0.08 s) | 22 (0.37 s) | 8.0 | 4 (0.07 s) | 35 (0.58 s) | 1 (0.02 s) | 98 (1.63 s), 45% |

Biggest jump in one frame, and body travel:

| Clip | Hand m | Hand m from hips | Upper arm | Forearm | Hand turn | Spine/chest | Neck/head | Hips turn | Thigh | Shin | Foot | Hips far / end / up-down m | Order: hips, chest, upper, lower, end |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Ani_Appear | 0.06 | 0.06 | 3° | 2° | 3° | 2° | 4° | 6° | 4° | 6° | 4° | 0.15 / 0.15 / 0.09 | +0, +13, -4, +17, +13 |
| Ani_Break_Occur | 0.41 | 0.39 | 38° | 79° | 60° | 20° | 37° | 35° | 30° | 59° | 18° | 0.00 / 0.00 / 0.39 | +0, +0, +0, +0, +0 |
| Ani_ChangePhase | 0.33 | 0.33 | 25° | 22° | 18° | 9° | 13° | 14° | 11° | 17° | 10° | 0.17 / 0.17 / 0.53 | +0, +5, +7, +6, +8 |
| Ani_Hit_HB | 0.06 | 0.06 | 11° | 8° | 6° | 10° | 15° | 5° | 5° | 6° | 5° | 0.28 / 0.03 / 0.33 | +0, +0, +0, +1, +1 |
| Ani_Hit_HL | 0.31 | 0.32 | 36° | 24° | 42° | 20° | 84° | 17° | 16° | 9° | 8° | 0.00 / 0.00 / 0.12 | +0, -3, -3, -3, -2 |
| Ani_Skill04 | 0.06 | 0.06 | 6° | 5° | 3° | 2° | 3° | 4° | 3° | 9° | 10° | 0.04 / 0.03 / 0.04 | ?, ?, ?, ?, ? |
| Ani_Skill05_Attack | 1.04 | 0.34 | 35° | 25° | 33° | 13° | 17° | 10° | 20° | 33° | 29° | 3.86 / 3.86 / 7.74 | +0, -3, -3, -3, -4 |
| Ani_Skill08 | 0.20 | 0.19 | 11° | 11° | 32° | 6° | 5° | 10° | 6° | 7° | 7° | 0.13 / 0.05 / 0.67 | +0, +0, +11, +4, +14 |
| Ani_Break_Loop | 0.00 | 0.00 | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 1° | 0.01 / 0.00 / 0.16 | - |
| Ani_Break_Recover | 0.03 | 0.03 | 3° | 2° | 2° | 2° | 6° | 2° | 2° | 3° | 2° | 0.00 / 0.00 / 0.21 | +0, -2, +24, +14, +0 |
| Ani_Hit_Break | 0.27 | 0.25 | 34° | 17° | 17° | 29° | 22° | 23° | 30° | 31° | 33° | 0.00 / 0.00 / 0.25 | +0, -1, +0, +0, -1 |
| Ani_Hit_HF | 0.09 | 0.03 | 5° | 8° | 13° | 6° | 8° | 3° | 5° | 9° | 6° | 0.30 / 0.12 / 0.28 | +0, +0, +0, +0, +1 |
| Ani_Hit_HR | 0.27 | 0.28 | 35° | 29° | 36° | 17° | 27° | 15° | 23° | 32° | 16° | 0.00 / 0.00 / 0.13 | +0, +2, +0, -1, +0 |
| Ani_Skill04_Loop | 0.00 | 0.00 | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0.00 / 0.00 / 0.07 | - |
| Ani_Skill05_Pre | 2.47 | 0.14 | 9° | 5° | 11° | 5° | 13° | 15° | 12° | 22° | 6° | 1.54 / 1.54 / 5.00 | +0, -5, -1, +0, -5 |
| Ani_StandBy | 0.00 | 0.00 | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0.01 / 0.00 / 0.07 | - |
| Ani_Skill02 | 0.48 | 0.49 | 32° | 25° | 88° | 15° | 36° | 16° | 44° | 39° | 7° | 0.00 / 0.00 / 0.97 | +0, +9, +2, -5, +2 |
| Ani_Skill01 | 0.69 | 0.64 | 27° | 16° | 36° | 15° | 19° | 46° | 35° | 48° | 11° | 0.00 / 0.00 / 0.71 | +0, +0, -6, -1, -2 |
| Ani_Die | 0.21 | 0.13 | 11° | 13° | 14° | 11° | 13° | 11° | 16° | 22° | 16° | 0.63 / 0.38 / 0.49 | +0, -1, -1, +3, +5 |
| Ani_Skill03 | 0.13 | 0.12 | 13° | 14° | 15° | 4° | 8° | 5° | 4° | 5° | 2° | 0.09 / 0.00 / 0.17 | +0, +0, +5, +8, +8 |

Clips with more than one fast burst (start frame / length in frames / peak m/s), biggest five in time order:

- `Ani_Skill03` (2 in all): 5 / 22 / 8.0; 52 / 7 / 4.9

Stretch and prop tricks (clips with none are left out):

| Clip | Keys per second | Body bones moved off place | Other bones moved | Bones hidden (size 0) | Bones resized (smallest-largest) |
|---|---|---|---|---|---|
| Ani_Appear | 60 | - | Knee_L_Back_JNT, Knee_L_BackIn_JNT, Knee_L_BackOut_JNT (+83) | - | PartA_01_JNT 0.98-1.00 |
| Ani_Break_Occur | 60 | - | Knee_L_Back_JNT, Knee_L_BackIn_JNT, Knee_L_BackOut_JNT (+65) | - | - |
| Ani_ChangePhase | 60 | - | Knee_L_Back_JNT, Knee_L_BackIn_JNT, Knee_L_BackOut_JNT (+70) | - | - |
| Ani_Hit_HB | 60 | - | Knee_L_Back_JNT, Knee_L_BackIn_JNT, Knee_L_BackOut_JNT (+64) | - | - |
| Ani_Hit_HL | 60 | - | Knee_L_Back_JNT, Knee_L_BackIn_JNT, Knee_L_BackOut_JNT (+103) | - | - |
| Ani_Skill04 | 60 | - | Knee_L_Back_JNT, Knee_L_BackIn_JNT, Knee_L_BackOut_JNT (+63) | - | WeaponB_01_JNT 0.90-1.00 |
| Ani_Skill05_Attack | 60 | - | Knee_L_Back_JNT, Knee_L_BackIn_JNT, Knee_L_BackOut_JNT (+64) | - | - |
| Ani_Skill08 | 60 | - | Knee_L_Back_JNT, Knee_L_BackIn_JNT, Knee_L_BackOut_JNT (+70) | WeaponB_01_JNT | ShoulderPart_L_00_JNT 0.94-1.00, WeaponB_01_JNT 0.11-1.00 |
| Ani_Break_Loop | 60 | - | Knee_L_Back_JNT, Knee_L_BackIn_JNT, Knee_L_BackOut_JNT (+64) | - | - |
| Ani_Break_Recover | 60 | - | Knee_L_Back_JNT, Knee_L_BackIn_JNT, Knee_L_BackOut_JNT (+65) | - | - |
| Ani_Hit_Break | 60 | - | Knee_L_Back_JNT, Knee_L_BackIn_JNT, Knee_L_BackOut_JNT (+64) | - | - |
| Ani_Hit_HF | 60 | - | Knee_L_Back_JNT, Knee_L_BackIn_JNT, Knee_L_BackOut_JNT (+64) | - | - |
| Ani_Hit_HR | 60 | - | Knee_L_Back_JNT, Knee_L_BackIn_JNT, Knee_L_BackOut_JNT (+65) | - | - |
| Ani_Skill04_Loop | 60 | - | Knee_L_Back_JNT, Knee_L_BackIn_JNT, Knee_L_BackOut_JNT (+61) | - | WeaponB_01_JNT 0.90-1.00 |
| Ani_Skill05_Pre | 61 | - | Knee_L_Back_JNT, Knee_L_BackIn_JNT, Knee_L_BackOut_JNT (+66) | - | - |
| Ani_StandBy | 60 | - | Knee_L_Back_JNT, Knee_L_BackIn_JNT, Knee_L_BackOut_JNT (+64) | - | - |
| Ani_Skill02 | 60 | - | Knee_L_Back_JNT, Knee_L_BackIn_JNT, Knee_L_BackOut_JNT (+65) | - | - |
| Ani_Skill01 | 60 | - | Knee_L_Back_JNT, Knee_L_BackIn_JNT, Knee_L_BackOut_JNT (+63) | - | - |
| Ani_Die | 60 | - | Knee_L_Back_JNT, Knee_L_BackIn_JNT, Knee_L_BackOut_JNT (+64) | - | - |
| Ani_Skill03 | 60 | - | Knee_L_Back_JNT, Knee_L_BackIn_JNT, Knee_L_BackOut_JNT (+64) | WeaponB_01_JNT | WeaponB_01_JNT 0.25-1.00 |

### aml_minion02

Timing (frames at 60 per second, seconds in brackets):

| Clip (moment) | Length | Limb | Burst starts | Burst lasts | Peak m/s | Wind-up | Settle | Hold | Still (% of clip) |
|---|---|---|---|---|---|---|---|---|---|
| Ani_Appear (other) | 92 (1.53 s) | L foot | 0 (0.00 s) | 10 (0.17 s) | 16.0 | 0 (0.00 s) | 3 (0.05 s) | 4 (0.07 s) | 54 (0.90 s), 59% |
| Ani_Break_Occur (stagger_start) | 71 (1.18 s) | R hand | 4 (0.07 s) | 9 (0.15 s) | 10.6 | 4 (0.07 s) | 41 (0.68 s) | 17 (0.28 s) | 17 (0.28 s), 24% |
| Ani_Hit_HB (other) | 112 (1.87 s) | R hand | 0 (0.00 s) | 7 (0.12 s) | 11.4 | 0 (0.00 s) | 17 (0.28 s) | 10 (0.17 s) | 28 (0.47 s), 25% |
| Ani_Hit_HL (light_hit) | 110 (1.83 s) | R hand | 0 (0.00 s) | 8 (0.13 s) | 13.1 | 0 (0.00 s) | 10 (0.17 s) | 2 (0.03 s) | 3 (0.05 s), 3% |
| Ani_Break_Loop (stagger_loop) | 120 (2.00 s) | L hand | - | - | 0.2 | - | - | - | 120 (2.00 s), 100% |
| Ani_Break_Recover (stagger_recover) | 64 (1.07 s) | R hand | 0 (0.00 s) | 6 (0.10 s) | 6.6 | 0 (0.00 s) | 48 (0.80 s) | 10 (0.17 s) | 10 (0.17 s), 16% |
| Ani_Hit_Break (other) | 64 (1.07 s) | L hand | 0 (0.00 s) | 11 (0.18 s) | 7.5 | 0 (0.00 s) | 32 (0.53 s) | 21 (0.35 s) | 21 (0.35 s), 33% |
| Ani_Hit_HF (heavy_hit) | 118 (1.97 s) | R hand | 0 (0.00 s) | 8 (0.13 s) | 8.4 | 0 (0.00 s) | 87 (1.45 s) | 13 (0.22 s) | 13 (0.22 s), 11% |
| Ani_Hit_HR (other) | 115 (1.92 s) | R hand | 0 (0.00 s) | 10 (0.17 s) | 14.4 | 0 (0.00 s) | 12 (0.20 s) | 7 (0.12 s) | 25 (0.42 s), 22% |
| Ani_StandBy (idle) | 120 (2.00 s) | L hand | - | - | 0.2 | - | - | - | 120 (2.00 s), 100% |
| Ani_Skill02 (light) | 237 (3.95 s) | R hand | 83 (1.38 s) | 37 (0.62 s) | 28.1 | 34 (0.57 s) | 116 (1.93 s) | 1 (0.02 s) | 2 (0.03 s), 1% |
| Ani_Skill01 (basic) | 193 (3.22 s) | R hand | 127 (2.12 s) | 3 (0.05 s) | 36.9 | 64 (1.07 s) | 43 (0.72 s) | 20 (0.33 s) | 21 (0.35 s), 11% |
| Ani_Die (defeat) | 122 (2.03 s) | L foot | 111 (1.85 s) | 3 (0.05 s) | 31.3 | 96 (1.60 s) | 8 (0.13 s) | 0 (0.00 s) | 3 (0.05 s), 2% |
| Ani_Skill03_Fly (other) | 177 (2.95 s) | L foot | 108 (1.80 s) | 6 (0.10 s) | 36.2 | 14 (0.23 s) | 2 (0.03 s) | 61 (1.02 s) | 65 (1.08 s), 37% |
| Ani_Die_Fly (other) | 84 (1.40 s) | L foot | 74 (1.23 s) | 4 (0.07 s) | 40.4 | 74 (1.23 s) | 5 (0.08 s) | 1 (0.02 s) | 1 (0.02 s), 1% |
| Ani_Skill03 (other) | 243 (4.05 s) | L hand | 154 (2.57 s) | 11 (0.18 s) | 18.9 | 37 (0.62 s) | 21 (0.35 s) | 1 (0.02 s) | 44 (0.73 s), 18% |

Biggest jump in one frame, and body travel:

| Clip | Hand m | Hand m from hips | Upper arm | Forearm | Hand turn | Spine/chest | Neck/head | Hips turn | Thigh | Shin | Foot | Hips far / end / up-down m | Order: hips, chest, upper, lower, end |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Ani_Appear | 0.11 | 0.05 | 7° | 6° | 14° | 3° | 6° | 4° | 25° | 22° | 29° | 3.43 / 3.26 / 0.39 | +0, +12, +0, +4, +2 |
| Ani_Break_Occur | 0.18 | 0.19 | 34° | 21° | 32° | 13° | 27° | 15° | 28° | 13° | 13° | 0.00 / 0.00 / 0.54 | +0, +6, +6, +0, +3 |
| Ani_Hit_HB | 0.19 | 0.23 | 13° | 14° | 18° | 8° | 13° | 10° | 19° | 13° | 6° | 0.29 / 0.29 / 0.18 | +0, +4, +1, +0, +0 |
| Ani_Hit_HL | 0.22 | 0.20 | 14° | 14° | 10° | 19° | 30° | 11° | 19° | 28° | 16° | 0.17 / 0.00 / 0.17 | +0, -4, +1, -4, -3 |
| Ani_Break_Loop | 0.00 | 0.00 | 1° | 0° | 1° | 0° | 1° | 0° | 0° | 0° | 0° | 0.02 / 0.00 / 0.03 | - |
| Ani_Break_Recover | 0.11 | 0.05 | 8° | 5° | 7° | 3° | 6° | 4° | 14° | 15° | 11° | 0.00 / 0.00 / 0.44 | +0, +7, +0, +8, +2 |
| Ani_Hit_Break | 0.13 | 0.12 | 21° | 16° | 19° | 15° | 26° | 8° | 12° | 6° | 17° | 0.00 / 0.00 / 0.06 | +0, -7, -2, -2, -9 |
| Ani_Hit_HF | 0.14 | 0.13 | 19° | 22° | 6° | 8° | 27° | 3° | 5° | 12° | 16° | 0.08 / 0.08 / 0.22 | +0, +0, +3, +3, +0 |
| Ani_Hit_HR | 0.24 | 0.26 | 16° | 29° | 33° | 25° | 27° | 24° | 39° | 24° | 29° | 0.29 / 0.00 / 0.18 | +0, +0, +0, +0, +2 |
| Ani_StandBy | 0.00 | 0.00 | 0° | 0° | 1° | 0° | 0° | 0° | 0° | 0° | 0° | 0.03 / 0.00 / 0.07 | - |
| Ani_Skill02 | 0.47 | 0.45 | 23° | 34° | 16° | 11° | 22° | 37° | 34° | 45° | 38° | 0.00 / 0.00 / 1.25 | +0, -27, +5, -28, -29 |
| Ani_Skill01 | 0.61 | 0.61 | 51° | 65° | 51° | 26° | 34° | 38° | 33° | 35° | 34° | 0.00 / 0.00 / 0.35 | +0, +0, +0, +2, +0 |
| Ani_Die | 0.34 | 0.34 | 31° | 53° | 21° | 16° | 37° | 17° | 66° | 41° | 48° | 1.44 / 1.44 / 0.77 | ?, ?, ?, ?, ? |
| Ani_Skill03_Fly | 0.39 | 0.23 | 22° | 28° | 27° | 10° | 14° | 16° | 34° | 56° | 24° | 0.42 / 0.10 / 2.12 | +0, -2, -4, -4, -2 |
| Ani_Die_Fly | 0.25 | 0.24 | 18° | 74° | 11° | 8° | 17° | 20° | 71° | 34° | 52° | 1.49 / 1.49 / 0.93 | +0, -12, -2, -2, -2 |
| Ani_Skill03 | 0.31 | 0.18 | 24° | 13° | 17° | 10° | 19° | 14° | 24° | 45° | 37° | 0.83 / 0.78 / 1.79 | +0, -5, +3, -1, +3 |

Clips with more than one fast burst (start frame / length in frames / peak m/s), biggest five in time order:

- `Ani_Appear` (2 in all): 0 / 10 / 16.0; 24 / 17 / 11.2
- `Ani_Break_Occur` (3 in all): 0 / 1 / 9.8; 4 / 9 / 10.6; 29 / 22 / 10.3
- `Ani_Skill02` (2 in all): 83 / 37 / 28.1; 123 / 4 / 22.4
- `Ani_Skill01` (2 in all): 38 / 4 / 23.1; 127 / 3 / 36.9
- `Ani_Skill03` (2 in all): 77 / 11 / 10.1; 154 / 11 / 18.9

Stretch and prop tricks (clips with none are left out):

| Clip | Keys per second | Body bones moved off place | Other bones moved | Bones hidden (size 0) | Bones resized (smallest-largest) |
|---|---|---|---|---|---|

### aml_minion03

Timing (frames at 60 per second, seconds in brackets):

| Clip (moment) | Length | Limb | Burst starts | Burst lasts | Peak m/s | Wind-up | Settle | Hold | Still (% of clip) |
|---|---|---|---|---|---|---|---|---|---|
| Ani_Skill04 (other) | 195 (3.25 s) | R hand | 87 (1.45 s) | 4 (0.07 s) | 18.6 | 13 (0.22 s) | 14 (0.23 s) | 24 (0.40 s) | 46 (0.77 s), 24% |
| Ani_Skill05 (other) | 127 (2.12 s) | L hand | 46 (0.77 s) | 7 (0.12 s) | 9.8 | 46 (0.77 s) | 13 (0.22 s) | 1 (0.02 s) | 16 (0.27 s), 13% |
| Ani_Appear (other) | 210 (3.50 s) | L hand | 106 (1.77 s) | 70 (1.17 s) | 2.2 | 11 (0.18 s) | 12 (0.20 s) | 22 (0.37 s) | 89 (1.48 s), 42% |
| Ani_Break_Occur (stagger_start) | 70 (1.17 s) | L hand | 0 (0.00 s) | 5 (0.08 s) | 6.6 | 0 (0.00 s) | 52 (0.87 s) | 13 (0.22 s) | 13 (0.22 s), 19% |
| Ani_Hit_HB (other) | 77 (1.28 s) | R hand | 0 (0.00 s) | 12 (0.20 s) | 10.7 | 0 (0.00 s) | 44 (0.73 s) | 4 (0.07 s) | 18 (0.30 s), 23% |
| Ani_Hit_HL (light_hit) | 80 (1.33 s) | L hand | 0 (0.00 s) | 5 (0.08 s) | 15.7 | 0 (0.00 s) | 21 (0.35 s) | 5 (0.08 s) | 8 (0.13 s), 10% |
| Ani_Break_Loop (stagger_loop) | 120 (2.00 s) | R hand | - | - | 0.1 | - | - | - | 120 (2.00 s), 100% |
| Ani_Break_Recover (stagger_recover) | 70 (1.17 s) | R foot | 2 (0.03 s) | 15 (0.25 s) | 5.0 | 2 (0.03 s) | 50 (0.83 s) | 3 (0.05 s) | 3 (0.05 s), 4% |
| Ani_Hit_Break (other) | 60 (1.00 s) | R hand | 0 (0.00 s) | 9 (0.15 s) | 4.2 | 0 (0.00 s) | 31 (0.52 s) | 2 (0.03 s) | 14 (0.23 s), 23% |
| Ani_Hit_HF (heavy_hit) | 77 (1.28 s) | L hand | 0 (0.00 s) | 1 (0.02 s) | 8.3 | 0 (0.00 s) | 10 (0.17 s) | 5 (0.08 s) | 9 (0.15 s), 12% |
| Ani_Hit_HR (other) | 80 (1.33 s) | R hand | 0 (0.00 s) | 11 (0.18 s) | 12.2 | 0 (0.00 s) | 68 (1.13 s) | 1 (0.02 s) | 1 (0.02 s), 1% |
| Ani_StandBy (idle) | 240 (4.00 s) | R hand | - | - | 0.2 | - | - | - | 240 (4.00 s), 100% |
| Ani_Skill02 (light) | 220 (3.67 s) | R hand | 1 (0.02 s) | 13 (0.22 s) | 8.8 | 1 (0.02 s) | 70 (1.17 s) | 1 (0.02 s) | 40 (0.67 s), 18% |
| Ani_Skill01 (basic) | 172 (2.87 s) | R hand | 8 (0.13 s) | 16 (0.27 s) | 12.3 | 8 (0.13 s) | 12 (0.20 s) | 5 (0.08 s) | 60 (1.00 s), 35% |
| Ani_Die (defeat) | 126 (2.10 s) | R foot | 61 (1.02 s) | 3 (0.05 s) | 68.3 | 61 (1.02 s) | 11 (0.18 s) | 51 (0.85 s) | 51 (0.85 s), 40% |
| Ani_Die_Fly (other) | 129 (2.15 s) | R foot | 64 (1.07 s) | 3 (0.05 s) | 68.1 | 64 (1.07 s) | 11 (0.18 s) | 51 (0.85 s) | 51 (0.85 s), 40% |
| Ani_Skill03 (other) | 230 (3.83 s) | R hand | 101 (1.68 s) | 9 (0.15 s) | 6.4 | 25 (0.42 s) | 10 (0.17 s) | 43 (0.72 s) | 88 (1.47 s), 38% |

Biggest jump in one frame, and body travel:

| Clip | Hand m | Hand m from hips | Upper arm | Forearm | Hand turn | Spine/chest | Neck/head | Hips turn | Thigh | Shin | Foot | Hips far / end / up-down m | Order: hips, chest, upper, lower, end |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Ani_Skill04 | 0.31 | 0.31 | 25° | 58° | 38° | 11° | 9° | 11° | 12° | 10° | 19° | 0.14 / 0.00 / 0.33 | +0, +6, +0, +11, +7 |
| Ani_Skill05 | 0.16 | 0.14 | 34° | 16° | 27° | 12° | 13° | 17° | 14° | 19° | 12° | 0.15 / 0.08 / 0.31 | +0, +0, +0, +0, +10 |
| Ani_Appear | 0.04 | 0.03 | 3° | 4° | 5° | 3° | 3° | 4° | 4° | 8° | 4° | 0.07 / 0.05 / 0.57 | +0, +3, +15, +45, -22 |
| Ani_Break_Occur | 0.11 | 0.08 | 15° | 9° | 22° | 8° | 8° | 8° | 13° | 28° | 19° | 0.00 / 0.00 / 0.46 | +0, +3, +0, +3, +0 |
| Ani_Hit_HB | 0.18 | 0.16 | 9° | 11° | 20° | 14° | 17° | 9° | 11° | 9° | 20° | 0.21 / 0.14 / 0.32 | +0, +1, -2, -3, +1 |
| Ani_Hit_HL | 0.26 | 0.20 | 13° | 12° | 26° | 14° | 10° | 20° | 30° | 32° | 13° | 0.30 / 0.00 / 0.31 | +0, +4, +1, +1, +0 |
| Ani_Break_Loop | 0.00 | 0.00 | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 1° | 0° | 0.02 / 0.00 / 0.02 | - |
| Ani_Break_Recover | 0.06 | 0.03 | 3° | 6° | 5° | 6° | 3° | 5° | 7° | 8° | 6° | 0.00 / 0.00 / 0.54 | +0, +1, +0, -1, -4 |
| Ani_Hit_Break | 0.07 | 0.05 | 10° | 8° | 17° | 5° | 6° | 2° | 4° | 9° | 7° | 0.00 / 0.00 / 0.21 | +0, +7, +2, +1, +4 |
| Ani_Hit_HF | 0.14 | 0.16 | 28° | 15° | 16° | 5° | 18° | 9° | 23° | 22° | 10° | 0.22 / 0.22 / 0.22 | +0, +0, +0, +2, +0 |
| Ani_Hit_HR | 0.20 | 0.20 | 22° | 16° | 19° | 9° | 10° | 12° | 22° | 32° | 15° | 0.35 / 0.00 / 0.25 | +0, +1, +3, -4, +6 |
| Ani_StandBy | 0.00 | 0.00 | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0° | 0.02 / 0.00 / 0.05 | - |
| Ani_Skill02 | 0.15 | 0.15 | 20° | 27° | 19° | 8° | 11° | 8° | 7° | 8° | 5° | 0.52 / 0.00 / 0.49 | +0, -1, -7, -7, -7 |
| Ani_Skill01 | 0.21 | 0.21 | 27° | 29° | 31° | 8° | 17° | 15° | 11° | 12° | 11° | 0.16 / 0.00 / 0.33 | +0, -3, +8, +13, +3 |
| Ani_Die | 0.16 | 0.13 | 26° | 16° | 6° | 15° | 18° | 9° | 71° | 24° | 40° | 1.02 / 1.02 / 0.47 | +0, -13, -4, -7, -4 |
| Ani_Die_Fly | 0.19 | 0.12 | 26° | 16° | 6° | 9° | 17° | 8° | 71° | 24° | 39° | 0.64 / 0.32 / 0.51 | +0, -13, -4, -9, -4 |
| Ani_Skill03 | 0.11 | 0.10 | 27° | 20° | 37° | 11° | 13° | 7° | 8° | 12° | 6° | 0.10 / 0.00 / 0.17 | +0, +4, -13, +0, +0 |

Clips with more than one fast burst (start frame / length in frames / peak m/s), biggest five in time order:

- `Ani_Skill05` (2 in all): 0 / 3 / 7.2; 46 / 7 / 9.8
- `Ani_Break_Occur` (2 in all): 0 / 5 / 6.6; 22 / 26 / 3.9
- `Ani_Skill03` (3 in all): 2 / 28 / 3.5; 86 / 12 / 3.7; 101 / 9 / 6.4

Stretch and prop tricks (clips with none are left out):

| Clip | Keys per second | Body bones moved off place | Other bones moved | Bones hidden (size 0) | Bones resized (smallest-largest) |
|---|---|---|---|---|---|

