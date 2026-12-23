# A09: Joining clips so nothing pops

Researched and tested on 2026-12-23 against commit `daf6986` (the files this note reads did not change up to `f4a1c14`). Every outside source was opened on that date. **Every frame number here is at 60 frames per second.** Seconds = frames ÷ 60. All tests ran on the official Godot 4.8-stable Linux build (`4.8.stable.official.6b1d9928d`), headless, in a throwaway copy of the project.

## 1. Read this first

1. **The answer:** the game already joins clips the right way for a turn-based fighter. The new clip starts at once and the leftover difference fades out quickly (`game/battle/pose_inertializer.gd`). Keep it and do not swap it for a cross-fade or a "carry the speed" version. What still pops are **pairs of clips whose poses are far apart**: fix those in the clips (end every clip on the idle pose, start each move from its own ready pose, use Star Rail's in-between clips) and keep join blends between two moving parts at **5 to 9 frames**.
2. **How sure:** sure about the method. I tested 11 ways of switching on 102 real switches from 6 heroes, and the game's own test passes on 4.8 (worst jump 0.137 m against a 0.15 m limit). Sure about the clip-structure facts, which I measured on 9 Star Rail characters. Less sure about the exact thresholds (0.2 m "good gap", 0.5 m "fix it"): they come from our numbers and nobody has judged them by eye yet.
3. **Try first:** give Phainon the `ready_loop` moment (`imported/Ani_Skill01_Ready_Loop`) in `content/skins/phainon_default.tres`. His basic attack starts 0.005 m from that loop's pose, against 0.91 m from his idle, so that switch shrinks from a 25-frame fade to the 6-frame minimum with a one-line data change. (Without a loop the game skips his ready clip too.)

## 2. Findings

### Words used here

| Word | Meaning |
|---|---|
| **Clip** | One saved animation, such as one attack |
| **Switch** (transition) | The moment the game stops one clip and starts another |
| **Pop** | A visible jump in one frame. Here: the most a hand, forearm, head or foot moves in one frame **beyond what the new clip itself does** |
| **Gap** | How far apart the last pose shown and the first pose of the new clip are: the farthest of those body points, in metres |
| **Cross-fade** | Both clips play at once for a while and their poses are mixed, sliding from all-old to all-new |
| **Inertialization** | The new clip starts at once; the difference between the old pose and the new one is added on top and fades to nothing. One clip runs, not two |
| **Clip switch fade** | This game's own inertialization (`PoseInertializer`) |
| **Speed carry-over** | A fade that also keeps the old clip's speed for a moment (Bollo's quintic curve, a cubic curve, "dead blending") [S7][S8][S11] |
| **Dead blending** | Keep moving the old pose with its last speed (slowing down), and cross-fade from that to the new clip |
| **In-between clip** | A short clip made only to get from one pose to another, such as Star Rail's `Ani_Skill01toSkill02` |
| **Ready loop** | The looping stance a hero holds while the player picks a move |
| **Join file** | `<Name>.move.json`: several clips played one after another and baked into one clip by `tools/anim/move_clip.gd` |
| **Join blend** | The `blend` seconds between two parts of a join file |
| **Mushy** | The old pose lingers so long that the new move's start is lost |
| **Kept at frame 3** | How much of the new clip's own movement is on screen 3 frames after the switch, as a share of a hard cut. 1.0 = as quick as a cut |

### F1. What the game does today

- Every clip switch in battle is instant in the `AnimationPlayer`. The clip switch fade then takes the difference between the pose shown last frame and the new clip's pose, adds it back, and fades it with weight `(1 − t/T)²`. **verified** (`pose_inertializer.gd`, `combatant_view.gd` `_play_clip()`, `_set_blend()` [P1][P2])
- The fade time `T` grows with the gap: `T = 0.1 + 0.35 × gap`, kept between 0.1 and 0.5 s. Settling back into idle takes at least 0.4 s. All numbers are in `content/animation_map/motion_smoothing.tres`. **verified** [P3]
- In frames: a 0.1 m gap fades in 8 frames, 0.3 m in 12, 0.65 m in 20, and anything over 1.14 m in 30. **verified** (worked out from the formula)
- The fade carries **no speed** from the old clip. Result A01 says it does ("carries over speed"); that line is wrong. **verified** by reading the code [P1]
- The old cross-fade times (`blend_to_attack` 0.1 s and so on) are still in the file but are not used while the fade is on. **verified** [P2][P3]
- The game's own test `tests/unit/animation/test_clip_switch_fade.gd` plays every move of Welt, Archer, Mydei and Saber from idle and back. On 4.8 it passes: worst one-frame jump **1.622 m with a hard cut, 0.801 m with the old cross-fade, 0.137 m with the fade**, limit 0.150 m. The worst case is Welt's heavy (`Ani_MazeSkill01`, a 0.93 m gap). **verified** (own run [M1])

### F2. The fade beats the other ways in our real switches

I rebuilt the poses frame by frame from the real clip data and switched them 11 ways: hard cut, Godot's straight cross-fade at the old times, an eased cross-fade, the game's fade, the same with a straight curve, the same with fixed short times, Bollo's quintic and a cubic (both carry speed), and dead blending. Six heroes (Welt, Archer, Mydei, Saber, Phainon, Gilgamesh), 102 switches. The eased, quintic, cubic and dead-blending runs used the game's own fade time, so only the curve differs. **verified** (own test [M2])

Typical (median) and worst pop in metres, and how much of the new clip shows at frame 3:

| Switch | Hard cut | Godot cross-fade (old times) | Eased cross-fade | **Game's fade** | Quintic (carries speed) | Cubic (carries speed) | Dead blending |
|---|---|---|---|---|---|---|---|
| Idle → attack (18) | 0.65 / 0.99 | 0.17 / 0.31, kept 0.76 | 0.03 / 0.10, kept **0.16** | **0.10 / 0.26, kept 0.60** | 0.08 / **0.63** | 0.08 / **0.91** | 0.03 / 0.10, kept **0.16** |
| Idle → hit (12) | 0.31 / 0.56 | 0.09 / 0.20, kept 1.0 | 0.03 / 0.10, kept **0.28** | **0.06 / 0.20, kept 0.88** | 0.06 / 0.24 | 0.13 / 0.46 | 0.03 / 0.10, kept **0.28** |
| Hit → same hit again at 0.1 s (12) | 0.43 / 0.87 | 0.10 / 0.22 | 0.06 / 0.16 | **0.06 / 0.20** | 0.10 / 0.31 | 0.17 / 0.50 | 0.06 / 0.13 |
| Mid-swing → heavy hit (18) | 0.73 / 1.09 | 0.27 / 0.57 | 0.20 / 0.51 | **0.15 / 0.26** | 0.18 / 0.38 | 0.30 / 0.86 | 0.42 / **0.94** |
| Attack end → idle (18) | 0.10 / 0.80 | 0.005 / 0.06 | 0.005 / 0.06 | **0.008 / 0.09** | 0.005 / 0.05 | 0.005 / 0.17 | 0.005 / 0.05 |

What this means:
- **The eased cross-fade and dead blending have the smallest pops but are mushy.** Three frames after a hit lands they show only 28% of the hit's movement, against 88% for the game's fade. The `(1 − t/T)²` curve removes about a fifth of the gap on the very first frame of a typical fade (16% at 0.2 s, 23% at 0.14 s), so a hit reads at once. **verified** [M2]
- **Carrying speed adds rare big jumps.** The quintic and cubic curves keep the old clip's speed. When the new clip starts fast (Mydei's `Ani_MazeAttack01`, any hit) that speed fights it: worst pops of 0.6 to 0.9 m, worse than the plain fade. Bollo's rule of dropping speed that points away from the target helps (the quintic is much safer than the cubic) but does not remove it. **verified** [M2]
- **Short fixed fades are snaps.** A fixed 0.06 s fade leaves a median pop of 0.41 m into attacks and 0.15 m into hits; 0.10 s leaves 0.29 m and 0.10 m. **verified** [M2]
- **The price of the game's fade:** the new clip's speed starts with a small jolt (median velocity change 4.7 m/s into attacks, against 2.2 for the quintic and 0.8 for the eased fade). For a move that starts or a hit that lands this reads as "it reacts at once". **guess** that it looks good; nobody has watched the two side by side.
- Daniel Holden reports that dead blending looks better than offset inertialization in his motion-matching demos [S9][S10]. Epic ships it as an experimental Unreal node with half-life settings and says it often does better with large pose differences but can look stiffer [S13][S15]. A 2026 paper reports over-smoothing from fixed cross-fades and overshoot from inertialization on fast motion [S20]. Our authored attacks and hits are a different case: they start fast on purpose. **reported** for theirs, **verified** for ours.

### F3. Star Rail joins its own clips by making the poses meet

I measured the first and last pose of every battle clip of 9 Star Rail characters against each one's idle (`Ani_StandBy`), and the links between clips. **verified** (own measurement [M4]; the clips are our imported copies)

| Clip | How many | Start, from idle | End, to idle |
|---|---|---|---|
| Basic attack `Ani_Skill01` | 9 | median 0.18 m (0.00 to 0.99) | median **0.014 m** |
| Skill `Ani_Skill02` | 9 | median 0.46 m (0.00 to 0.92) | median 0.09 m |
| Light hit `Ani_Hit_L` | 6 | median **0.22 m** | median **0.001 m** |
| Heavy hit `Ani_Hit_H` | 6 | median **0.42 m** | median 0.004 m |
| Revive | 6 | median 0.89 m | median 0.001 m |
| Stun recover | 6 | median 0.51 m | median 0.000 m |
| Map attacks `Ani_MazeAttack01`, `Ani_MazeSkill01` | 6 each | 0.85 m, 0.61 m | **0.46 m, 0.43 m** |

- **Clips that hand back to idle end on idle**, usually within a centimetre or two. **verified** [M4]
- **Hits start away from idle on purpose, and a heavy hit further away than a light one.** The jolt is the first frame. This matches the advice to start hit reactions "from a damaged pose" with no cross-fade [S19] and our own finding that hits move hardest on frames 0 to 4 (`first-pass/our-clips-measured.md`). **verified** [M4], **reported** [S19]
- **Moves start from their own ready loop, not from idle.** Welt's basic starts 0.107 m from `Ani_Skill01_Ready_Loop` (0.177 m from idle); Saber's 0.101 m (0.540); Phainon's **0.005 m (0.909)**; Gilgamesh's skill 0.001 m from `Ani_Skill02_Ready_Loop`. Welt's skill starts 0.076 m from **its own** `Ani_Skill02_Ready_Loop` but 0.36 m from the basic's loop. **verified** [M4]
- **Not every pair meets.** Archer's and Mydei's basics start about 1 m from both idle and their ready loop (1.074 m and 0.903 m), so Star Rail must cover those another way that our copies do not show. **verified** gap, **unknown** why
- **Star Rail ships in-between clips.** `Ani_Skill01toSkill02` and `Ani_Skill02toSkill01` (Welt, Phainon) start on one ready loop (0.022 and 0.023 m) and land on the other (0.034 and 0.000 m). Archer's `Ani_Skill02toStandby` ends 0.003 m from idle. The stun chain `State_Stun → Stun_Loop → Stun_Recover` meets within 0.041 m (Welt) and 0.000 m (Archer). **verified** [M4]
- Result B01, measured the same day in degrees by another session, found the same pattern: Phainon's basic starts 2° from its ready loop, Welt's 13°, Saber's 32°, Archer's and Mydei's 86 to 139°; and Saber's `Ani_Skill02` ends exactly on the first frame of `Ani_Skill02_End`. **reported** [B01]
- **The map clips are not made for battle.** They end 0.43 to 0.46 m from idle (median), so using them as battle moves costs a long fade at both ends. **verified** [M4]

### F4. What the game uses, and the gaps it pays

- One ready loop for every move: each hero with a `ready_loop` moment uses `Ani_Skill01_Ready_Loop`, also before the skill and the heavy. **verified** (`content/skins/*_default.tres`, `combatant_view.gd` `begin_ready()` [P2])
- Phainon has `ready` but no `ready_loop`, and Gilgamesh has neither. **verified** [P4]
- From the ready loop the game pays a 0.10 m gap on Welt's and Saber's basic but 0.36 to 1.14 m on every other move (median over all 12 moves: 0.60 m). **verified** [M2]
- Archer's skill already plays Star Rail's in-between clip on the way home (`recover_clips`: `Ani_Skill02 → Ani_Skill02toStandby`). **verified** [P4]
- Hand-made recipe clips start and end on a shared stance (`tools/anim/stances/stance_relaxed.json`), not on the character's real idle. Measured against each hero's `Ani_StandBy`, the recipe clips start and end **0.21 to 0.26 m off (Welt), 0.29 to 0.30 (Archer), 0.33 to 0.41 (Saber) and 0.58 to 0.59 (Mydei)**. A recipe used alone after the real idle always pays that gap. **verified** (own measurement of `<id>_anims.res` [M6])

### F5. Join blends inside one clip

`tools/anim/move_clip.gd` joins parts like this: part A stops on its last pose, the pose slides to part B's first pose over `blend` seconds with an S-shaped ease (smoothstep), then part B starts. **verified** (lines 128 to 171 [P5])

I compared that with a true cross-fade (both parts moving during the blend) and a baked fade (B starts at once, the difference fades with the quintic), at four blend times, on 7 joins per hero: idle into each attack, each attack into idle, and the basic cut just after its fastest frame into the skill (two moving parts). **verified** (own test [M5])

| Join | Blend | Extra pop from the join (median / worst) | Slowest speed in the join, as a share of the slower side (median) |
|---|---|---|---|
| Idle → attack | 0.08 s | 0.06 / 0.37 m | 1.0 |
| | **0.15 s** | **0.00 / 0.20 m** | 1.0 |
| | 0.25 s | none / 0.12 m | 1.0 |
| Attack → idle | 0.08 s | 0.03 / 0.32 m | 1.0 |
| | 0.15 s | 0.02 / 0.18 m | 1.0 |
| | **0.25 to 0.45 s** | **0.01 / 0.16 m** | 1.0 |
| Moving → moving (6 joins) | 0.08 s | 0.10 / 0.27 m | 0.97 |
| | **0.15 s** | **none / 0.01 m** | **0.97** |
| | 0.25 s | none | **0.47** (motion halves) |
| | 0.45 s | none | **0.15** (motion nearly stops) |

- The tool's way is as good as the other two at every useful length; neither alternative was clearly better, so **the tool needs no change**. **verified** [M5]
- **Between two moving parts, a long blend stalls the motion.** A 0.25 s blend halves the speed in the middle of a combo and 0.45 s nearly stops it. The same happens with a true cross-fade. Developers warn about the same thing: if the old motion runs out during a blend, the blend works from "a static pose with no defined velocity" [S18]. **verified** [M5], **reported** [S18]
- Only 6 moving-to-moving joins were measured, one per hero. **verified**

### F6. Cross-fade lengths, and why there is no single number

- Unity and Unreal leave the blend time to the designer per transition; Unity counts it in seconds or as a share of the clip, and Unreal offers a curve per transition. Neither page gives a recommended number. **verified** [S14][S16][S17]
- Daniel Holden calls about 0.2 seconds "a normal blend time" [S9]. **reported**
- A long cross-fade hides the new clip's wind-up: "the players do not see the anticipation" [S18]. **reported**
- Our numbers say the right fade length depends on the gap, which is what the game's formula already does. A straight cross-fade needs roughly the same slope to stay under 0.05 m a frame: about 0.33 s per metre of gap. **guess** (worked out from the per-frame step of a straight cross-fade, gap × frame time ÷ fade time)

### F7. What Godot 4.8 offers for each way

| Way | What Godot 4.8 has | Notes | Mark |
|---|---|---|---|
| Cross-fade | `AnimationPlayer.play(name, custom_blend)`, `set_blend_time(from, to, seconds)` with `*` as "any clip", `playback_default_blend_time` | Straight line only (no curve). The old clip keeps playing during the fade; if it reaches its end it holds its last pose. A queued clip starts when the old one has ended, through a normal `play()`, so it always fades from a pose that has stopped | verified [G1] |
| Cross-fade in a tree | `AnimationTree`: `AnimationNodeStateMachineTransition.xfade_time` and `xfade_curve`, `AnimationNodeTransition.xfade_time` / `xfade_curve`, `AnimationNodeOneShot.fadein_time` / `fadeout_time` with curves | The fading-out state keeps playing. `switch_mode` = Immediate, Sync (jump to the same time) or At End | verified [G2][G4] |
| Inertialization | **Nothing built in.** No class, member or doc text in 4.8 contains "inertial" | The game's `PoseInertializer` is a `SkeletonModifier3D` (a bone helper), so it works under an `AnimationPlayer` or an `AnimationTree` | verified [G5][P1] |
| "Capture" | `AnimationPlayer.play_with_capture()`, `playback_auto_capture`, `AnimationMixer.capture()` | Only for value tracks marked Capture. Bone rotations are not value tracks, so it does nothing for a body | verified [G3][G4] |
| In-between clip | `queue()`, `animation_set_next()`, state machine "At End" transitions; in this game `recover_clips` and `clip_ends` in the skin | A queued clip is entered with the same fade | verified [G1][P4] |
| Matching end poses | No engine tool | In this game: `tools/anim/move_clip.gd` joins, recipes, and the gap numbers in this note | verified |

Two traps worth knowing:
- `play()` on the clip that is already playing does nothing; the game uses `play()` then `seek(0)` to restart a hit. **verified** (result 13; the game's code [P2])
- `stop()` before `play()` removes what a cross-fade blends from. The game no longer calls it. **verified** (comment in `_play_clip()` [P2])

### F8. Blend length per kind of transition

Frames at 60 a second. "Fade" means the game's clip switch fade, whose length follows the gap by itself (F1). **verified** for the measured gaps and the formula [M2][M4][P3]; the "aim" column is a **guess** from section 3's thresholds.

| Transition | What joins it | Length today | Aim |
|---|---|---|---|
| Idle or ready loop → move | Fade | 6 to 30 frames (median gap 0.60 m → about 19 frames) | Gap under 0.2 m → 10 frames or less |
| One ready loop → another (the player changes the pick) | Star Rail's in-between clip (`Ani_Skill01toSkill02`) | Not used today | The clip, with a 6-frame fade at each end |
| Move → idle | Fade, settling | At least 24 frames | Same |
| Idle → hit | Fade | Median gap 0.31 m → about 12 frames, 88% of the jolt shown by frame 3 | Same; never an eased cross-fade |
| Hit → the same hit again | `play()` + `seek(0)`, fade | Median gap 0.43 m → about 15 frames | Same |
| Hit → idle | Fade, settling | At least 24 frames | Same |
| Stun start → stun loop → stun recover | Queued Star Rail clips whose poses meet | 6 frames (the minimum) | Same |
| Anything → defeat | Fade | Star Rail death clips start a median 0.48 m from idle → about 16 frames | Same |
| Join file: idle → first part | Join blend | 0.25 s in the skill's example | 9 to 15 frames |
| Join file: moving part → moving part | Join blend | 0.15 to 0.25 s in the skill | **5 to 9 frames** |
| Join file: last part → idle | Join blend | 0.45 s in the skill | 15 to 27 frames |
| Join file: a cut meant to be seen | Join blend | 0.05 s | 3 frames |

## 3. Rules

| Rule | Numbers | Which moves | How to check | Source | Mark |
|---|---|---|---|---|---|
| Keep the clip switch fade on for every battle clip switch. Do not turn on Godot's cross-fade | Worst jump 0.137 m with the fade, 0.801 m with the old cross-fade; limit 0.15 m a frame | All | Script: `tools/test.sh res://tests/unit/animation/test_clip_switch_fade.gd` | M1 | verified |
| Do not give the fade speed carry-over (quintic, cubic, dead blending) | Worst pops 0.63 to 0.94 m; the game's fade never went over 0.29 m | All | Script (this note's method) | M2 | verified |
| Never put an eased cross-fade in front of a hit | Shows 28% of the hit at frame 3; the fade shows 88% | Hits | Script: kept at frame 3 at least 0.8 | M2 | verified |
| End every clip that hands back to idle on the idle pose | Within 0.05 m; Star Rail medians 0.001 to 0.014 m | Attacks, hits, recover, revive | Script: gap from the clip's last frame to idle | M4 | verified (0.05 m is a guess) |
| Start a move within 0.2 m of the pose before it | 0.2 m fades in 10 frames; over 0.5 m the fade runs 17 to 30 frames. Under 0.2 m a median 72% of the move shows at frame 3; over 0.5 m a median 54% (as low as 34%) | Attacks, skills, ultimates | Script: gap at the switch | M2 | verified numbers, guess threshold |
| Start each move from its own ready loop | Welt's skill 0.36 m → 0.08 m; Phainon's basic 0.91 m → 0.005 m | Ready → move | Script: gap from ready loop to the move's first frame | M4 | verified |
| Let a hit start away from idle; do not "fix" that gap | Light hit 0.22 m, heavy hit 0.42 m from idle (median) | Hits | Eye: the first frame looks struck | M4, S19 | verified |
| Use Star Rail's in-between clips where they exist (`XtoY`, `Skill02toStandby`) | They land within 0.000 to 0.034 m | Switching moves, the way home | Script: gap at both ends | M4 | verified |
| Wait for the fade before the first key pose | The wind-up's held pose comes at least one fade time after the start: 8 frames for a 0.1 m gap, 20 for 0.65 m | Attacks | Script: first held pose later than the fade time | S18, M2 | reported idea, guess numbers |
| Join blend between two moving parts | 0.08 to 0.15 s (5 to 9 frames). 0.25 s halves the speed, 0.45 s nearly stops it | Combos, strings of hits | Script: slowest speed in the join at least 0.9 of the slower side | M5 | verified |
| Join blend from idle into a move | 0.15 to 0.25 s (9 to 15 frames); 0.08 s left pops up to 0.37 m | Join files | Script: extra pop under 0.05 m | M5 | verified |
| Join blend settling into idle | 0.25 to 0.45 s (15 to 27 frames) | Join files | Script | M5 | verified |
| Join blend 0.05 s only for a cut you want seen | 3 frames | Vanish, lightning cut | Eye | skill `animate-moves` | reported |
| A hand-made recipe used as its own clip starts and ends on the character's idle pose, not on `stance_relaxed` | Today 0.21 to 0.59 m off | Recipe clips | Script: gap at both ends | M6 | verified |
| Restart a repeated hit with `play()` then `seek(0)`, never `stop()` first | Repeated hit pop 0.06 m median | Multi-hit moves | Script | M2, P2 | verified |
| A jump you want seen goes inside a clip, never on a clip's first frame | The fade melts a first-frame jump into a slide | Pose cuts, teleports | Eye | A04, P1 | verified |
| If an `AnimationTree` is ever used, set its fades to 0 and keep the clip switch fade | | All | Script: the switch test | G2, P1 | guess |
| If the fade is ever off, a straight cross-fade needs about 0.33 s per metre of gap, and the old clip must have that much left | 1 m gap → 0.33 s | All | Script | M2, G1, S18 | guess |

## 4. Symptoms

| What looks wrong | Likely cause | Fix |
|---|---|---|
| The body jumps when a move starts | Gap over 0.5 m: the wrong ready loop, a map clip, or a clip that starts far from idle | Use the move's own ready loop; join an idle part in front (`"blend": 0.2`); trim the start with `from` |
| The attack starts lazily, the wind-up is soft | A big gap makes the fade run 20 to 30 frames over the wind-up | Shrink the gap (row above) |
| A hit feels soft or late | An eased cross-fade, or a long fade before the hit | Keep the game's fade; keep the hit clip's offset first frame |
| A combo stalls between two strikes | Join blend of 0.25 s or more between two moving parts | 0.08 to 0.15 s |
| The body stops dead, then slides, at a join | Part A was cut while still moving and the blend is long | Cut at a slower moment, or shorten the blend |
| A deliberate pose jump turns into a slide | The jump is on a clip's first frame, where the fade smooths it | Put the jump inside the clip (A04) |
| The body drifts into idle after a move | The clip does not end on idle | End on idle, or add an in-between clip via `recover_clips` |
| A recipe move pops against the Star Rail idle | The recipe starts and ends on `stance_relaxed` | Build its first and last pose from the idle, or wrap it in idle parts in a join file |
| The pose freezes for a moment during a fade (only with the fade off) | The old clip ran out of frames during a cross-fade and holds its last pose | Start the switch earlier (`clip_ends`) or shorten the fade |
| A limb swings round the long way | The two poses are more than half a turn apart | Add an in-between pose or clip |
| Feet sink or skate during a join blend | Bent and straight legs mixed | `move_clip.gd` already lifts the hips in blends; shorten the blend |

## 5. Worked examples

### Example A: Welt's basic attack in battle (Star Rail clips, measured)

| Frame | What plays | Join | Mark |
|---|---|---|---|
| Turn starts, 0 | `Ani_Skill01_Ready`, 90 frames | From idle, gap 0.021 m: fade 0.107 s, 6 frames | verified [M4] |
| 90 | `Ani_Skill01_Ready_Loop`, loops while the player picks | Gap 0.107 m: fade 0.137 s, 8 frames | verified [M4] |
| Pick, P | `Ani_Skill01`, 150 frames | Gap 0.107 m: fade 8 frames, finished long before the hit | verified [M2] |
| P + 64 | Hit mark | | verified (the game's test [M1]) |
| P + 150 | `Ani_StandBy` | Gap 0.021 m: settle fade 0.4 s, 24 frames | verified [M2] |

The game measures the gap over every bone, so its own fade times come out a little longer than these (0.19 s for idle → this attack in the game's test). **verified** [M1]

If the player picks the skill instead, today the game goes from the basic's loop straight into `Ani_Skill02`: gap 0.36 m, fade 14 frames. With the skill's own loop (`Ani_Skill02_Ready_Loop`, reached through `Ani_Skill01toSkill02`) the gap is 0.076 m and the fade 8 frames. **verified** [M2][M4]

### Example B: a join file for a hand-made slash

```json
{"parts": [
  {"clip": "imported/Ani_StandBy", "to": 0.1, "blend": 0.2},
  {"clip": "Slash", "blend": 0.45},
  {"clip": "imported/Ani_StandBy", "to": 0.2}
]}
```

| Frames | What is on screen |
|---|---|
| 0 to 6 | Idle (0.1 s) |
| 6 to 18 | Join blend 0.2 s into the recipe's first pose (0.21 to 0.59 m away for our heroes) |
| 18 to 72 | The recipe `Slash`, 0.9 s: wind-up, strike, held pose |
| 72 to 99 | Join blend 0.45 s, settling into idle |
| 99 to 111 | Idle (0.2 s) |

Total 111 frames (1.85 s), inside the basic range of 1.2 to 2.0 s. The battle's switch into this clip has a gap near zero, so its fade is the 6-frame minimum and never touches the wind-up. **verified** for the frame arithmetic and the recipe gaps [M6], **guess** that it looks right.

### Example C: chaining two cut clips

Basic swing cut 3 frames after its fastest frame, then the skill from 10 frames before its fastest frame: `"blend": 0.1` between them (6 frames). At 0.25 s the motion would halve in the middle; at 0.45 s it would nearly stop. **verified** [M5]

## 6. Unknown or disputed

- **Star Rail's own blend times** at run time could not be found. No developer talk or interview found gives them; only the clip structure (F3) shows how they join. **not found**
- **Why Archer's and Mydei's basics start about 1 m from their ready loops** is unknown. Star Rail may blend, use another clip, or hide it with the camera.
- **Whether the small speed jolt of the game's fade looks good** has not been judged by eye. The numbers favour it; the owner judges feel.
- **Bollo's exact curve.** I read the talk's page and the SIGGRAPH 2017 abstract, not the slides. The quintic I tested (start at the gap with the old speed, end at rest, first acceleration chosen to avoid overshoot) follows the abstract's description; its coefficients are my own working. **guess** for the exact form [S6][S7]
- **Result A01** says the fade carries over speed. It does not (F1).
- **Result 13's cross-fade time table** is replaced by the clip switch fade; those times are not used any more.
- My gap uses 7 body points; the game's fade uses every bone, so its gaps and fades are a little larger. The rankings did not depend on this. **verified** [M1][M2]
- Only 6 moving-to-moving joins were measured (F5).
- Dead blending and speed carry-over may still be the better choice for motion-capture locomotion, which this game does not use [S9][S13].

## 7. Sources

**Engine (Godot 4.8-stable, read in the source at tag `4.8-stable`):**
- [G1] `scene/animation/animation_player.cpp`, `_process_playback_data()`, `_blend_playback_data()`, `play_section()`: https://github.com/godotengine/godot/blob/4.8-stable/scene/animation/animation_player.cpp
- [G2] `scene/animation/animation_node_state_machine.cpp`, the fade between states: https://github.com/godotengine/godot/blob/4.8-stable/scene/animation/animation_node_state_machine.cpp
- [G3] `scene/animation/animation_mixer.cpp`, `capture()` (value tracks only): https://github.com/godotengine/godot/blob/4.8-stable/scene/animation/animation_mixer.cpp
- [G4] Class reference text: `AnimationPlayer.xml`, `AnimationMixer.xml`, `AnimationNodeStateMachineTransition.xml`, `AnimationNodeTransition.xml`, `AnimationNodeOneShot.xml`, `Animation.xml` at https://github.com/godotengine/godot/tree/4.8-stable/doc/classes
- [G5] `--doctool` dump of the 4.8-stable binary: no class, member or description contains "inertial". Also searched the proposals tracker; the nearest issue, https://github.com/godotengine/godot-proposals/issues/9215, is about Godot 4's blending maths and does not mention inertialization.

**Developers and engines:**
- [S6] David Bollo, "Inertialization: High-Performance Animation Transitions in 'Gears of War'", GDC 2018 (session page): https://gdcvault.com/play/1025165/Inertialization-High-Performance-Animation-Transitions
- [S7] David Bollo, "High Performance Animation in Gears of War 4", SIGGRAPH 2017 talk abstract (the quintic curve matching the pose difference and speed, overshoot-free): https://history.siggraph.org/wp-content/uploads/2022/09/2017-Talks-Bollo_High-Performance-Animation-in-Gears-of-War-4.pdf
- [S8] Daniel Holden, "Spring-It-On: The Game Developer's Spring-Roll-Call", 2021 (inertialization with springs): https://www.theorangeduck.com/page/spring-roll-call
- [S9] Daniel Holden, "Dead Blending", 2023 ("a normal blend time of something like 0.2 seconds"): https://theorangeduck.com/page/dead-blending
- [S10] Daniel Holden, "Dead Blending Node in Unreal Engine" (date not shown in the copy read): https://www.theorangeduck.com/page/dead-blending-node-unreal-engine
- [S11] Daniel Holden, "Propagating Velocities through Animation Systems", 2023: https://theorangeduck.com/page/propagating-velocities-through-animation-systems
- [S13] Epic Games, "Animation Blueprint Blend Nodes", Unreal Engine 5.9 (Inertialization and Dead Blending nodes): https://dev.epicgames.com/documentation/en-us/unreal-engine/animation-blueprint-blend-nodes-in-unreal-engine
- [S14] Epic Games, "Transition Rules", Unreal Engine 5.9: https://dev.epicgames.com/documentation/en-us/unreal-engine/transition-rules-in-unreal-engine
- [S15] Epic Games, `FAnimNode_DeadBlending` reference: https://dev.epicgames.com/documentation/unreal-engine/API/Runtime/Engine/FAnimNode_DeadBlending
- [S16] Epic Games, "Editing Animation Montages", Unreal Engine 5.9 (blend in and out): https://dev.epicgames.com/documentation/en-us/unreal-engine/animation-montage-editor-in-unreal-engine
- [S17] Unity, "Transitions", Unity 6.7 manual: https://docs.unity.com/en-us/engine/6000.7/manual/animation-section/animation-mecanim/animation-animator-controller/animation-state-machines/class-transition
- [S18] JC Delannoy, "Common Mistakes in Game Animation", Game Developer, 2016-10-06: https://www.gamedeveloper.com/programming/common-mistakes-in-game-animation
- [S19] Peyman Massoudi, "The role of animations in hit effects", 2016-03-25 (hit clips start from a damaged pose, zero cross-fade): https://peyman-mass.blogspot.com/2016/03/the-role-of-animations-in-hit-effects.html
- [S20] Riccardo Lasagno, "Half Pound Filter for Real-Time Animation Blending", arXiv 2602.21702, 2026 (crossfade over-smoothing, inertialization overshoot on fast motion): https://arxiv.org/html/2602.21702

**This project (commit `daf6986`, read):**
- [P1] `game/battle/pose_inertializer.gd`
- [P2] `game/battle/combatant_view.gd`: `_setup_model()`, `_play_clip()`, `_set_blend()`, `_switch_started()`, `begin_ready()`, `tick()`
- [P3] `game/content_types/motion_smoothing.gd`, `content/animation_map/motion_smoothing.tres`
- [P4] `content/skins/welt_default.tres`, `archer_default.tres`, `mydei_default.tres`, `saber_default.tres`, `phainon_default.tres`, `gilgamesh_default.tres`; `game/content_types/skin_data.gd`
- [P5] `tools/anim/move_clip.gd`; `.claude/skills/animate-moves/SKILL.md`; `tools/anim/stances/stance_relaxed.json`
- Earlier results: `../../results/13-animation-quality-and-retargeting.md`, `A01-stiff-and-janky.md`, `A04-showing-speed.md`, `first-pass/our-clips-measured.md`; [B01] `B01-honkai-star-rail.md` (section on how Star Rail chains its clips)

**Own measurements (2026-12-23, Godot 4.8-stable Linux, headless, throwaway copy of the project; the lab scripts were scratch and are not in the repo):**
- [M1] The game's own test `tests/unit/animation/test_clip_switch_fade.gd`: 3 cases, 0 failures; per-move numbers printed to the Godot log.
- [M2] Switch lab: poses rebuilt from each clip's rotation and hips tracks at 60 frames a second, forward kinematics to 7 points (both hands, both forearms, head, both feet). Six heroes; scenarios idle → each move, ready loop → each move, each move → idle, idle → each hit, each hit → idle, a hit restarted at 0.1 s, and a mid-swing switch into the heavy hit (at the frame of fastest hand travel): 102 switches × 11 methods. Pop = worst extra one-frame move beyond the new clip's own, frames 0 to 6 (frame 0 counts the whole move). Kept at frame 3 = the farthest point's travel from the old pose at frame 3, divided by the same for a hard cut.
- [M4] Gap measurement on 9 characters (welt, archer, mydei, saber, phainon, gilgamesh, flame_reaver, aml_minion02, aml_minion03): first and last frame of every clip against `Ani_StandBy` frame 0, plus named links between clips.
- [M5] Join lab: idle (first 0.5 s) → each attack, each attack → idle (first second), and the basic cut 3 frames after its fastest frame → the skill from 10 frames before its fastest frame; blends 0.08, 0.15, 0.25 and 0.45 s; three join methods; 504 rows. Extra pop = worst one-frame move in the blend (±2 frames) minus the two source clips' own worst moves around their cut points.
- [M6] First and last frame of every clip in `welt_anims.res`, `archer_anims.res`, `mydei_anims.res`, `saber_anims.res` against each hero's `Ani_StandBy`.
