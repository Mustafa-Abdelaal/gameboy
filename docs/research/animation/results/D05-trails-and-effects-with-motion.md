# D05: Weapon trails and small effects that sell the motion

> **Read this first**
> 1. **The answer:** time every effect to a body event you can measure in the clip, not to the hit mark alone. The weapon trail turns on **one frame before the weapon's fast part** (in Star Rail's own files the blade effect starts 1 to 7 frames before the hit), the hit spark, flash and ring start **on the contact frame**, push-off dust on the frame the body leaves the floor, and landing dust on touchdown. Keep the trail ribbon on our own `WeaponTrail`, not Godot 4.8's `Trail3D`.
> 2. **How sure:** high for the start frames of trails and hit effects. They come from Star Rail's own effect and damage tables for 363 basics and skills, checked against the body in 4 of the repo's Star Rail clips. Medium for dust, which I could check against the body in only one character. Low for exact end frames of dust and residue, because those sit inside effect files we cannot read.
> 3. **Try first:** run `python3 -I docs/research/animation/results/D05-scripts/fx_timing.py <char> <clip>` on each attack clip and copy its `trail_on`, `vfx` and `trail_off` frames into the move's timeline. Then change `basic_melee.tres`'s `trail_on` from -6 to the measured value. -6 is right for Saber, but 3 timeline frames (6 clip frames) early for Archer, where it draws 34 to 60 cm of ribbon over the wind-up pose.

Research for brief [`D05-trails-and-effects-with-motion.md`](../D05-trails-and-effects-with-motion.md). Written 2026-12-23 against repo `main` at `d1637f9`. All web sources and data were read on 2026-12-23 unless another date is given.

Every claim carries a mark:

- **verified**: I read the original source (game data files, engine source and docs, the repo's code), or measured or ran it myself.
- **reported**: someone else says so, for example a news report of a talk or a summary of a style guide.
- **guess**: my judgement, with the reason given.

Nothing in the game was changed. All tests ran on copies of data, in Python, outside the game. Godot itself was not run: no Godot binary is on this machine, and downloading and running one needs the owner's yes.

---

## Words used here

| Word | Meaning |
|---|---|
| **Clip frame** | One frame of an animation at 60 frames a second. Every number in this report is in clip frames unless it says "timeline frame". |
| **Timeline frame** | One frame of a move timeline (`content/presentation/timelines/*.tres`). Timelines run at **30 a second**, so one timeline frame is two clip frames. Frame 0 is the contact. Negative numbers are before it. |
| **Contact** | The frame the blow lands. In the game it is the clip's hit mark (`content/clip_marks/<char>.tres`). |
| **Fast part** | The frames where the weapon hand moves faster than a quarter of its top speed. A06 used the same measure. In Star Rail basics it lasts 4 to 8 frames. |
| **Follow-through** | The frames after contact while the weapon is still moving, before it stops. |
| **Hit-stop** | The short freeze on contact. In this game it freezes only the attacker's and target's bodies. The timeline clock and the effects keep running. Light 6 clip frames, heavy 12, crit 16, kill 20 (`feedback.tres`, `feedback_library.gd` FPS 30). |
| **Weapon trail** (ribbon) | The glowing strip drawn along the blade's path. In this game: `game/battle/weapon_trail.gd`, turned on and off by the timeline cues `trail_on` and `trail_off`. |
| **Blade light** | Star Rail's name in its files for a slash effect, "DG", short for Chinese *dao guang* (刀光). |
| **Hit effect** | The spark, flash, star and ring at the target on contact (`EffectsPlayer.hit`, played by the timeline's `vfx` cue). |
| **Dust** | A puff of smoke or ground particles at the feet. |
| **Wind ring / shock ring** | A flat ring or curved lines that race outward from the impact. |
| **Effect prefab** | One effect file in Star Rail. It can delay its own layers after the game starts it. |
| **Effect schedule** | This game's list of effect scenes for one move, each with a start time and a point it follows (`content/presentation/fx_schedules/*.tres`). |

---

## What is already solved

The repo already has most of the machinery. This report is about **when** each piece starts and stops.

| Piece | State today | Source |
|---|---|---|
| Weapon trail | Built: a two-edge ribbon (blade base and tip), one slice per fighter frame, spline smoothing, and it freezes with the body during hit-stop. One look exists (`blade_ember`, lifetime 0.16 s = 9.6 frames), used by one skin (`ashbrand_default`). | `weapon_trail.gd`, `weapon_trail_look.gd`, `content/presentation/weapon_trails/blade_ember.tres` (verified) |
| Trail cues | `trail_on` and `trail_off` exist. `basic_melee.tres` has `trail_on` at timeline frame -6 and `trail_off` at 0, both per hit. | `timeline_cue.gd`, `cue_player.gd` lines 424 to 427 (verified) |
| Trail shape on big turns | A04 found the trail cuts corners when the blade turns far in one frame and wrote an "arc fill" patch. Not repeated here. | A04 section 2.5 (verified) |
| Trail on stepped (held-frame) motion | A07 rule R14: rebuild the ribbon only on new-pose frames. Not repeated here. | A07 (reported there as a guess) |
| Hit effect on contact | The `vfx` cue at frame 0 plays the style's spark, slash crescent, flash and ring at the target's chest. Lengths: flash 0.08 s, slash 0.16 s, sparks 0.35 s, ring 0.35 s, star 0.22 s, hit ring 0.28 s. | `effects_player.gd` `hit()`, `effect_style.gd`, `vfx.tres` (verified) |
| Dust | A `dust()` puff exists, but only the STOMP style uses it, at the **target's** feet on contact. Nothing puts dust at the attacker's feet on a push-off or landing, and no dust scene exists for an effect schedule. | `effects_player.gd` lines 175 to 178 and 246 (verified) |
| Effects that follow a bone or the weapon | An effect schedule entry can follow `BONE`, `WEAPON`, the feet of either fighter, and more, from a start time in seconds. | `fx_schedule_entry.gd` (verified) |
| Effects must not hide the pose | The pose-cover check exists: at most 30% of the fighters' pixels washed out, except a flash of up to 0.1 s. | `pose_cover.gd`, `content/presentation/pose_cover.tres` (verified) |
| Enemy wind-up tell | `tell` cue at timeline frame -16 (32 clip frames before contact) in the enemy timelines. | `enemy_melee.tres`, `aml_minion02_basic.tres` (verified) |

**One correction to the brief's project notes:** recipes still cannot add effects, but the moves they make **do** get effects: through the move timeline's cues (`trail_on`, `trail_off`, `vfx`, `tell`, `fx_schedule`). The `animate-moves` skill tells the small model that effects are "battle code, not yours: list them in the report" (`.claude/skills/animate-moves/SKILL.md`, verified). So this guide gives the small model the **frames to list**, and a script that finds them.

---

## Findings

### 1. Star Rail starts the blade effect on the first fast frame, and the hit effect on the hit

Star Rail's game files list, for each animation of each character, which effect file starts at which point of the animation. The ability files list when each damage step happens, on the same scale (a share of the animation, 0 to 1). I joined the two for every basic (`Skill01`) and skill (`Skill02`) in the public datamine TurnBasedGameData: 104 playable-character basics (87 heroes and 17 "Aether Divide" forms), 61 skills, and 198 enemy moves, 363 in all (**verified**, test T1).

To turn shares into frames for clips we do not have, I multiply by 146 frames, the typical basic length C01 used (**guess** about length). For four clips we do have, I use their real length.

**Blade light (DG) and per-strike trails.** 12 effects named DG, "daoguang" or Trail sit right before a damage step: Jingliu -4, -4 and -2, Pearl -5, Feixiao -3, Yanqing -5 and -1, Argenti -2, Cipher -2, Evanescia -3, Fugue -7, Lingsha -7 frames. Median **-3.5**, range **-1 to -7** (**verified**, `data/trail_offsets.txt`). Each strike of a multi-hit basic gets its own: Jingliu's two blade lights each sit about 4 frames before their own hit (**verified**).

Trails that start at the very beginning of the clip (Fugue's and Lingsha's "Ready" trails, Jade's, Castorice's) are different: they are ribbons that stay on through the whole move, not the slash itself.

**Attack effects against the body.** For four Star Rail characters whose clips are in the repo, I put the effect start next to the weapon hand's speed, frame by frame (**verified**, T2):

| Clip | Effect | Effect starts | Fast part starts | Hand top speed | Damage step | Effect start minus damage |
|---|---|---|---|---|---|---|
| Saber basic | `Skill01_Attack01` | 29 | 30 (speed jumps 2.4 → 7.5 m/s at 28) | 35 (27 m/s) | 36 | **-7** |
| Archer basic, 1st cut | `Skill01_Attack01` | 17 | 14 | 21 (25 m/s) | 21 | **-4** |
| Archer basic, 2nd cut | `Skill01_Attack02` | 43 | 43 | 46 (33 m/s) | 48 | **-5** |
| Phainon basic | `Skill01_Attack01` | 19 | 21 to 22 | 24 | 23 | **-4** |
| Antimatter minion (our `aml_minion02`) | `Skill01_Attack01` | 37 (the landing of its leap) | 39 | 42 (22 m/s) | 44 | **-7** |
| Phainon skill | `Skill02_Dg` | 109 (hand starts to speed up) | 113 | 124 | 127 | **-18** |

Our Star Rail copies were trimmed by 0.05 to 0.08 s at import (B01), so each frame here can be 2 to 5 frames early. That trim moves both columns the same way, so the differences hold (**verified** for the trim, from B01).

So in a Star Rail basic, the slash effect starts **on or within 1 to 3 frames of the first fast frame**, which is **4 to 7 frames before the hit**. A big skill starts it earlier, with the hand's first speeding up.

**The effect file can delay itself.** The repo has two decoded Star Rail effect sets (Welt's basic, Archer's skill). Welt's `Skill01_Start01` is started at 0.114 of his clip (frame 17 or 18), but its layers wait 43 to 47 frames inside the file. So it shows at frames 60 to 65, against his cane strike at frame 62 in our copy (about 66 in the original) (**verified**, T4, `02-vfx-decode/summary.json` and B01). The light appears about 5 frames before the strike and the burst ("baodian") 1 to 2 frames before. So when a Star Rail file starts an effect early, the visible part can still land on the same 2-to-7-frame lead. A start time read from the tables alone is the **earliest** the effect can show.

**Hit effects start on the damage step itself.** Star Rail puts the hit effect inside the damage step (`AttackProperty.HitEffect`), not in the animation's effect list. 118 of the 162 damage steps in the 104 basics carry one, and 81 of the 104 basics have at least one (**verified**, T1). The step also sets the effect's height on the target (`HitEffectHeight` 0.8 to 1.4 when set) and, on about a third of hits, its angle (`HitAngleHorizontal` on 50 of 162 steps, values -90° to 90°; `HitAngleVertical` on 54) (**verified**). Only one hero turns the hit effect at random: Aventurine's second form, up to 40° (C01, **verified** there). The steps also name the kind of hit-stop: `Impact` 21, `Puncture` 20, `Slash` 4, none 117 (**verified**).

This game's hit effects already start on contact (the `vfx` cue at frame 0). But its slash crescent turns by a **random** roll of about ±34° around a fixed tilt (`effects_player.gd` `_slash`, `randf_range(-0.6, 0.6)` radians), so it often cuts against the blade's real direction (**verified** in code). Star Rail sets the angle on purpose on about a third of hits and turns it at random in only one hero.

**This game already does the right thing in one place.** The minion's own effect schedule starts its slash scene at 0.47 s after a cue at timeline frame -16 (-0.533 s). So the slash shows 0.063 s, about **4 frames**, before contact (**verified**, arithmetic on `aml_minion02_basic.tres` and its effect schedule).

### 2. What the trail switch-on frame changes, measured

`weapon_trail.gd` adds one slice per fighter frame while it is on, and each slice dies after the look's `lifetime`. I replayed that rule on the six real strikes above, with the weapon hand standing in for the blade. The timing question only needs to know when slices exist, not their exact shape (**verified**, T3, `data/trail_window.txt`):

| Strike | Fast part (clip frames before the hit) | On at clip -12 (TL -6) | On at clip -6 (TL -3) | On at clip -4 | On at clip -2 | On at 0 |
|---|---|---|---|---|---|---|
| Saber basic | 6 | 100%, 64 cm over the wind-up | 100%, 29 cm | 86% | 65% | 12% |
| Archer basic, 1st | 7 | 100%, 34 cm | 100% | 69% | 44% | 16% |
| Archer basic, 2nd | 5 | 100%, 60 cm | 100%, 25 cm | 100% | 45% | 2% |
| Minion | 5 | 100%, 49 cm | 100%, 22 cm | 100% | 48% | 2% |
| Phainon skill | 14 | 66% (lifetime 0.16 s) / 97% (0.25 s) | 34% | 25% | 9% | 1% |

The percentage is how much of the fast part's path the ribbon still shows at contact. "cm over the wind-up" is ribbon drawn while the weapon is still slow, before the fast part.

What this means:

- **Late by 2 frames halves the trail.** Turning on at contact shows almost nothing.
- **Early only adds a smudge.** Every frame before the fast part draws slow, short ribbon over the anticipation pose, the pose A05 says the player must read clearly. With `basic_melee.tres`'s -6 timeline frames (-12 clip frames), that is 34 to 64 cm of ribbon over the wind-up in these clips. It is faint, because the slices are short and fade, but it is there.
- **Lifetime must cover the fast part.** At 0.16 s (9.6 frames) a 14-frame fast part is only two thirds drawn at contact. Star Rail's trail files use 0.15, 0.3 and 0.38 to 0.4 s (A04 T8, **verified** there).

### 3. The trail switch-off frame does less than it looks, because of hit-stop

The timeline's cue clock runs on game time: `cue_player.gd` adds the engine's frame time to its clock every frame (line 250). Hit-stop only freezes the two bodies (`battle.gd` `_hit_stop` calls `freeze_body` on each, line 2061) (**verified** in code). The trail ticks on the fighter's own clock, after the pose, so it adds no slices while the body is frozen (`combatant_view.gd` line 1065, **verified**).

So **any `trail_off` between contact and the end of the freeze gives the same picture**: the ribbon ends exactly at the contact pose, holds still through the freeze, then ages out. A light hit-stop is 3 timeline frames, so `trail_off` at 0, +1 or +2 all look the same on a light hit. To let the ribbon follow the blade into its follow-through, `trail_off` must come **after** the freeze: timeline frame +5 for a light hit, +8 for a heavy one (**verified** from the code; whether it looks better is a **guess**). A crit's freeze is longer than the author can plan for, because the tier is decided in battle.

For an ordinary basic I recommend keeping `trail_off` inside the freeze (timeline +1). The contact pose then reads clean, as A04 asks, and the ribbon's frozen shape is the whole swing (**guess**). Star Rail's after-hit trails (`Dg_canliu`, "residue", in Phainon's skill 31 frames after the hit; Jingliu's `Skill12_DG_02` at +59) belong to skills and ultimates, not basics (**verified** that they exist; their use is a **guess**).

### 4. Why the trail must stay on our own `WeaponTrail`, not Godot 4.8's `Trail3D`

Godot 4.8 added a `Trail3D` node. For this game's blades it is the wrong tool:

- **It does not freeze with the body.** `Trail3D` ages its points with `get_process_delta_time()` (`scene/3d/trail_3d.cpp` line 697, 4.8-stable). That is the whole scene's time, which our hit-stop does not stop. So the ribbon would keep fading during the freeze (**verified** in source). Our `WeaponTrail` ticks on the fighter's clock and holds still (**verified**).
- **It is a single line with one width,** not a strip between a blade's base and tip (Trail3D docs: "draws a flat line in space"; width is one property for the whole trail) (**verified**).
- **It adds a section only after the head has moved `min_section_length`, default 0.2 m** (**verified**, `Trail3D.xml`). The slow start of a swing gets few or no points.
- **Re-enabling `emitting` clears the old trail** (docs: "Only one active trail is supported") (**verified**). So two quick swings cannot overlap.
- A04 found it draws a flat straight strip across a jump (A04 T6, **verified** there).

Other engines treat a weapon trail the way we do. Unreal's AnimTrails, made for weapon trails, sample "directly from the animation itself" between two sockets (the two edges), and its notify gets a start time and a duration "as it fits with the AnimSequence". In Epic's example the trail starts at the top of a jump and stops on landing (**verified**, UDK AnimTrails page, stored copy 2026-12-14). Unreal's current notify states also have a begin and an end ("Trail Notifies ... spawn a particle system over the duration of the Notify") (**verified**, Unreal docs, stored copy 2026-12-19). That is exactly `trail_on` and `trail_off`.

### 5. Hit effects: what each layer does over time

The two decoded Star Rail effect sets give the life of each layer after contact (**verified**, T4; 60 frames a second):

| Layer | Welt basic hit | Archer skill hit and blast | This game today |
|---|---|---|---|
| Brightest flash (`shine1`, `Cross`, `light`) | 0 to 3 | 0 to 9 (blast cross 0 to 12) | flash 5 frames (0.08 s) |
| Star or spark-star (`shine2`) | 0 to 12 | `Cross` 0 to 9 | star 13 (0.22 s) |
| Soft glow | 0 to 18 | 0 to 12 | (in the flash) |
| Screen distortion | 0 to 12 | 0 to 15; blast 3 to 10 | none |
| Wind lines (`black_wind`, `wavelight`) | (none) | 0 to 12, 0 to 18 to 24 | none |
| Shock ring (`chongpingquan`, ripple) | rings and noise 0 to 27 to 60 | 0 to 12 to 24; ground hit 0 to 36 | hit ring 17 (0.28 s), ring 21 (0.35 s) |
| Sparks (`lizi`, `liziline`) | 1 to 46, 2 to 62 | 0 to 42 | sparks 21 (0.35 s) |
| Smoke | (none) | 3 to 123 and longer | dust 42 (0.7 s), STOMP only |

So **every hit layer starts in the first 0 to 3 frames after contact**. They end in a ladder: the brightest one first (3 to 12 frames), shapes and wind lines next (9 to 24), rings (12 to 36), sparks (40 to 60), smoke last. This game's lengths sit inside Star Rail's ranges. Only its sparks are shorter (21 against 40 to 60).

This matches the League of Legends effects style guide as summarised by VFX Apprentice: impact at "the absolute peak of value and saturation, fully activating within the first quarter of the effect's lifespan", then a smooth fade (**reported**; Riot's own PDF link now redirects to the game's home page, so I could not read it). An anime effects animator at CEDEC 2011 said sparks are drawn in one-frame bursts, the big sparks set the flow, and the small ones can be random (**reported**, GIGAZINE).

**During hit-stop:** this game keeps hit effects running while the bodies freeze (05's spec reading [R7] and the code above, **verified**). So the flash (5 frames) plays out inside a light freeze (6 frames), and the player sees the spark bloom on a still pose. A Sega effects designer at the same CEDEC talk said some fighting games slow briefly at the impact "before the effect bursts out" (**reported**). Which is better for us is not settled (section "Unknown or disputed").

### 6. Dust: push-off and landing

Dust is rare on Star Rail heroes and common on enemies. Dust-named effects appear in **12 of 104** playable basics, and only **7 of the 87 heroes** among them (Aglaea, Boothill, Huohuo, Luka, Sam, Sparkle, Xueyi; the other 5 are Aether Divide enemy forms). They appear in **30 of 130** enemy basics (**verified**, T1). Enemy dust events before the first hit have a median of **-17 frames** (x146; middle half -27 to -6, n = 31). Dust after the last hit has a median of **+55** (middle half +49 to +63, n = 22). That second group is the leap back home (**verified** for the numbers; the reading is checked on one enemy, below).

The one dusty character whose clips the repo has is the Antimatter minion (`aml_minion02`). It leaps in, strikes and leaps back (**verified**, T2; travel is removed from our copy, so only the height moves):

| Event | Body | Star Rail effect |
|---|---|---|
| Leap in | Right foot lifts from frame 9; the hips leave their low point and rise fast at 14 to 18 | `Skill01_Smoke` at **17** |
| Landing on the target | Feet back on the floor and hips at their lowest at 36 to 38 | `Skill01_Attack01` at 37 (the slash), no dust |
| Leap home | Up from 126 to 130, top of the jump at 132, down on the floor at about 156 | `Skill01_Smoke_2` at **142** |
| Leap home in its skill | Up at 178 to 182, top at 194, down at 208 | the same `Skill01_Smoke_2` at **197** |

So the push-off dust sits **on the frame the body leaves the floor**, within about 3 frames. The landing dust file starts **11 to 14 frames before touchdown**, just after the top of the jump, in both moves. Most likely the file delays its own smoke, as Welt's does (section 1), but the minion's effect files are not decoded, so this stays open (**guess**). Unreal's documentation gives "an effect when a character lands from jumping" as the standard use of a particle notify (**verified**). Its automatic footstep tool finds contacts from a foot height near the floor plus a speed near zero (`ground_threshold`, `speed_threshold`, **verified** from the class reference). `fx_timing.py` uses the same test.

### 7. Wind-up glints come long before contact

Effects named Star, Shine, Light or Flash, and effects on the weapon, mostly start long before the hit. Glints have a median of about **-38 frames** (x146; the four groups of hero and enemy basics and skills give -31, -41, -38 and -67; n = 51). Weapon effects have medians of **-33 to -42** (hero basics: middle half -51 to -28) (**verified**, T1). They are the weapon lighting up in the wind-up, a warning to the player. This game's enemy `tell` cue at timeline frame -16 (-32 clip frames) already sits in that range (**verified**). For a hero's ordinary basic, nothing needs it. For enemies it is the tell.

### 8. Slash and hit effects stay where they were made

In Star Rail's field attacks, 45 events stop an effect from following the body (`StopEffectFollow`), most at 0.08 to 0.17 of the clip, right after the slash appears (**verified**, T1, e.g. Jingliu, Pela, Dan Heng, Kafka, Gepard field attacks). The slash then stays in the world while the body moves on. Our ribbon already does this (its slices are world positions, `top_level = true`, **verified**). An effect schedule entry, however, follows its point every frame (`fx_schedule_entry.gd`, **verified**). So a slash scene attached to `WEAPON` or `BONE` would ride the blade into the follow-through. Put slash arcs at `ACTOR` (upright, `face_enemies`) or `TARGET`, and keep `WEAPON` for glows that should ride the blade (**guess** from the Star Rail pattern).

### 9. Cheap Godot 4.8 methods, ranked

| Job | Cheapest way in this game | Why |
|---|---|---|
| Blade trail | `WeaponTrail` + `trail_on`/`trail_off` cues (existing) | Freezes with hit-stop; two edges (section 4) |
| Hit spark, flash, ring | `vfx` cue at frame 0 (existing) | Already on contact; CPU particles are fine up to about 30 sparks (05) |
| Slash arc for a fighter with no held weapon | Effect schedule entry, `ACTOR` or `TARGET`, start = 2 to 4 frames before contact | How the minion already does it (section 1) |
| Dust at the attacker's feet | Effect schedule entry with a small one-shot `GPUParticles3D` scene, `ACTOR`, upright | No such scene exists yet. `one_shot` + `explosiveness` 1 fires all particles at once (**verified**, docs) |
| Weapon glint in the wind-up | `tell` cue (enemies) or an effect schedule entry on `WEAPON` | Rides the blade, which is what a glint should do |

Godot facts that matter for the dust scene (all **verified** in `GPUParticles3D.xml`, 4.8-stable):

- With `one_shot`, setting `emitting = true` again "will not restart the emission cycle unless all active particles have finished". `restart()` does restart, but clears the particles still flying. So use a new instance per puff (an effect schedule entry already spawns one), not one node fired twice.
- `explosiveness` 1 = all particles at once. Use that for a puff and for sparks.
- `visibility_aabb` defaults to an 8 m box. Particles outside it vanish when the box leaves the screen.
- `speed_scale` 0 pauses particles. GPU particles follow `Engine.time_scale` (05 T1), so slow motion and pause work.

---

## Rules table

Frames are clip frames at 60 a second, counted from contact (negative = before). "TL" is the same moment in timeline frames (30 a second), which is what goes into `*.tres` cues. "Script" means `D05-scripts/fx_timing.py` unless another file is named.

| # | Rule (an instruction) | Numbers | Which moves | How to check it | Source | Mark |
|---|---|---|---|---|---|---|
| 1 | Turn the weapon trail on **one frame before the weapon's fast part** (the first frame the weapon hand passes a quarter of its top speed). | Usually 5 to 8 frames before contact in Star Rail basics (TL -3 to -4). Saber with the game's mark: TL -6; Archer: TL -3. If you cannot measure: TL -3 | Every strike with a held weapon and a trail look | Script: `trail_on` line | T1 (blade light -1 to -7, n = 12), T2, T3 | verified range; "one frame before" guess |
| 2 | Never turn the trail on more than 2 frames before the fast part. | Each early frame draws ribbon over the wind-up: 0 to 29 cm when on at clip -6 (TL -3), 34 to 64 cm when on at clip -12 (TL -6) | Same | Script; eye: no strip over the wind-up pose | T3 | verified (measured); limit guess |
| 3 | Never turn the trail on after the fast part has started. | 2 frames late shows only 44 to 65% of the swing; on at contact shows 2 to 16% | Same | Script | T3 | verified |
| 4 | Set the trail lifetime to at least the fast part plus 2 frames, between 0.15 and 0.40 s. | 0.15 s fits fast parts up to 7 frames; a 14-frame skill swing needs 0.25 s | Trail looks | Script: `trail lifetime` line | T3; A04 T8 (Star Rail 0.15, 0.3, 0.38 to 0.4 s) | verified |
| 5 | Turn the trail off inside the hit-stop for basics. | TL +1 (any TL 0 to +2 looks the same on a light hit) | Basics, light skills | Read the timeline; eye: the ribbon ends at the contact pose | Section 3 (code) | verified that it is equivalent; choice guess |
| 6 | To keep the follow-through in the ribbon, turn the trail off after the freeze. | TL = hit-stop frames + 2: light +5, heavy +8 | Heavy swings, big arcs | Same | Section 3 | verified mechanism; look guess |
| 7 | Give each strike of a multi-hit move its own trail window and its own hit effect. | One `trail_on`/`trail_off` pair per hit (scope `EACH_HIT`), one hit effect per damage step | Combos, multi-hit basics | Read the timeline | T1 (Jingliu: one blade light 4 frames before each hit; 118 of 162 damage steps carry their own hit effect) | verified |
| 8 | Start the hit spark, flash and ring **on the contact frame**, never before. | Frame 0 (TL 0). All Star Rail hit layers start 0 to 3 frames after contact | Every hit | Read the timeline: `vfx` cue at 0 | T1 (`HitEffect` on the damage step), T4 | verified |
| 9 | For a slash arc that is a separate scene (not the ribbon), start it 2 to 4 frames before contact so it is fully drawn on contact. | -2 to -4 (TL -1 to -2) | Fighters with no trail look; enemy slashes | Effect schedule start; eye | T1 (median -3.5), minion schedule (-3.8) | verified data; choice guess |
| 10 | Keep the hit layers in a ladder: brightest shortest. | Flash 3 to 9 frames; star, cross, wind lines 9 to 24; ring 12 to 36; sparks 40 to 60; smoke 60 or more | Hit effects | Read the style or scene lengths | T4 | verified |
| 11 | Bring each layer to full brightness at once and fade it out smoothly. | Full by the first quarter of its life | Hit effects, flashes, rings | Eye | Riot style guide via VFX Apprentice; Welt glow keeps full alpha to 72% of its life, then fades | reported; Welt verified |
| 12 | Point the hit slash along the blade's travel at contact; keep any random turn small. | Random part at most ±20° (today ±34°) | Slash hits | Eye from the battle camera; code `_slash` | T1 (angles set on 50 of 162 steps; random in 1 hero, 40°) | verified data; limit guess |
| 13 | Let hit effects play through the hit-stop while the bodies freeze. | The flash (5 frames) fits inside a light freeze (6) | Every hit | Slow look (F6) | Code (cue clock, `freeze_body`) | verified current design; disputed as best |
| 14 | Put push-off dust on the frame the body leaves the floor: the later of the two feet, or the hips' rise. | ±3 frames | Leaps, dashes from standing, heavy lunges | Script: `leaves the floor` lines (use the later foot) | T2 (minion: dust at 17, hips rise 14 to 18) | verified on one character; general rule guess |
| 15 | Put landing dust on the touchdown frame. | Frame of the plant (foot within 2.5 cm of its floor height and slower than 0.6 m/s) | Landings from a leap, slams | Script: `lands (plant)` lines | Unreal notify docs; T2 shows Star Rail starting its file 11 to 14 frames early | guess (see Unknown) |
| 16 | Do not add dust to an ordinary hero basic that only steps or slides a foot. | 0 dust. Star Rail: 7 of 87 hero basics have dust; 30 of 130 enemy basics do | Hero basics | Read the move's effects list | T1 | verified counts; rule guess |
| 17 | Start a weapon glint (enemy tell) when the wind-up pose is reached. | 25 to 55 frames before contact (TL -12 to -28); today's tell TL -16 is inside | Enemy attacks; optional for heroes | Read the timeline | T1 (glints median about -38, weapon effects -33 to -42) | verified data; mapping guess |
| 18 | Leave slash arcs where they were drawn. Attach them to `ACTOR` (upright) or `TARGET`, not to `WEAPON` or `BONE`. Use `WEAPON` only for glows that ride the blade. | Start one frame before the blade gets there | Effect schedules | Read the schedule entry's `attach` | T1 (`StopEffectFollow` at 0.08 to 0.17, n = 45); `fx_schedule_entry.gd` | verified that both exist; rule guess |
| 19 | Keep the blade trail on `WeaponTrail`. Do not swap in Godot's `Trail3D` for blades. | `Trail3D` keeps fading during hit-stop, one width, 0.2 m minimum section | Weapon trails | Code review | `trail_3d.cpp` line 697, `Trail3D.xml` | verified |
| 20 | Fire dust and spark bursts as new one-shot instances with `explosiveness` 1; never re-fire one node. | One instance per puff | Dust, sparks | Code review | `GPUParticles3D.xml` (`one_shot`, `restart`) | verified |
| 21 | No effect may wash out more than 30% of a fighter's pixels, except a flash of up to 0.1 s. | 30%, 0.1 s | Every effect | `pose_cover` check | `pose_cover.tres` | verified |
| 22 | Check the hit mark before timing effects to it: the weapon should reach top speed at, or within 5 frames before, the mark. | Saber's mark is 5 frames after the hand's peak; the minion's 7; Phainon's skill 8 | Every attack clip | Script prints a NOTE or WARNING | T5 | verified (measured); limit guess |

---

## Symptoms table

| What looks wrong | Likely cause | Fix |
|---|---|---|
| A faint strip of ribbon hangs over the wind-up pose | `trail_on` too early (`basic_melee.tres` TL -6 on a clip whose fast part starts at TL -3) | Rule 1: measure with the script and move `trail_on` later |
| The trail covers only the last part of the swing | `trail_on` late, or lifetime shorter than the fast part | Rules 1, 3, 4 |
| The trail appears after the hit, or not at all | `trail_on` at contact or later; or the skin has no trail look (`weapon_trail` empty) | Rule 1; give the skin a look |
| The ribbon does not follow the blade past the target | `trail_off` fired during the freeze (any TL under the hit-stop length) | Fine for basics (rule 5); for a big follow-through use rule 6 |
| The ribbon keeps growing into the return | `trail_off` missing; the cue player turns it off only when a move is cut short | Add `trail_off` (rule 5) |
| The ribbon fades during the freeze | A `Trail3D` was used instead of `WeaponTrail` | Rule 19 |
| The spark appears before the blade arrives | `vfx` cue before 0, or the hit mark is early | Rule 8; check the mark (rule 22) |
| The spark appears after the blade has visibly stopped | The hit mark is late (weapon peak more than 5 frames before the mark) | Rule 22: move the mark to the peak or 1 to 2 frames after it |
| The slash crescent cuts across the swing | Random roll of about ±34° in `_slash` | Rule 12: aim it along the blade's travel |
| A slash arc slides along with the blade after contact | The scene is attached to `WEAPON` or `BONE` | Rule 18 |
| Two quick dust puffs: the second never shows, or the first vanishes | One one-shot node fired twice; `restart()` clears it | Rule 20 |
| Dust floats before the feet touch, or puffs while the foot is still in the air | Dust timed to the jump's top, not the touchdown | Rule 15: the plant frame from the script |
| The leap has no weight | No push-off or landing dust on a jump | Rules 14, 15 |
| The flash hides the contact pose | Flash too long or too big | Rules 10 and 21 (flash 3 to 9 frames) |
| Sparks clump along the swing in stepped animation | Particles fired every frame from a held hand | A07 R12 to R14 |
| The trail cuts the corner on a big turn | One slice per frame | A04 arc fill |

---

## Worked example: the sword basic with its effects

This is `C01BasicSword.json`, the same recipe as A06's worked example. The key frames below come from A06 section 5.1. Contact is clip frame 37. A06 measured its fast part at 6 frames (hand above a quarter of its 28 m/s top speed), so frames 32 to 37. The left foot slides forward on the floor from 0.55 s to 0.62 s (frames 33 to 37) without lifting (`L_FootPos` keys, **verified**).

| Clip frame | TL frame | Body (A06 5.1) | Effect | Rule |
|---|---|---|---|---|
| 0 to 19 | -19 to -9 | Stance, turning into the wind-up | none | |
| 20 to 23 | -9 to -7 | **Wind-up reached** (hips 20, arm 23) | Hero: none. Enemy version: `tell` glint on the weapon here (TL -8) or earlier, up to TL -28 | 17 |
| 24 to 31 | -7 to -3 | **End of the wait**: hips 24, chest 29, upper arm 32, forearm 33 | none: the weapon is still slow | 2 |
| 31 | **-3** | Last slow frame | **`trail_on`** | 1 |
| 32 to 37 | -3 to 0 | **Fast part**; front foot slides 12 cm forward and plants at 37 | Ribbon draws the swing | |
| 37 | **0** | **Contact** (arm's contact key) | **`vfx`**: flash, star, slash crescent along the swing (rule 12), ring, sparks; `hitstop` (light: bodies freeze for 6 frames); `flash`; `shake`. No dust: a slide-step on a hero basic | 8, 13, 16 |
| 37 + freeze | +1 | Bodies frozen; game time goes on | **`trail_off`** (fires inside the freeze; the ribbon holds the whole swing) | 5 |
| 37 to 42 (game time) | 0 to +3 | Frozen | Flash gone by +5 frames, star by +13, ring and sparks by +21 (game time, they run during the freeze) | 10, 13 |
| 38 to 43 (body time) | | **Farthest** follow-through (arm 41 to 43) | Ribbon ages out over 0.16 s (about 10 frames) after the freeze | 4 |
| 48 to 57 | | **Settled** | none | |
| 66 to 72 | | **End of hold** | none | |
| 96 to 104 | | **Home** | If the return cue dashes the hero home: push-off dust on the frame the body leaves (script) | 14 |

As timeline cues (frame, kind), the effect part of the move is:

```
-3  trail_on   scope EACH_HIT
 0  vfx        scope EACH_HIT
 0  hitstop    scope EACH_HIT
 0  flash      scope EACH_HIT
 0  shake      scope EACH_HIT
+1  trail_off  scope EACH_HIT
```

The difference from today's `basic_melee.tres` is one number: `trail_on` -6 → -3. For a heavy version of the same swing that should show its follow-through, `trail_off` goes to +8 (rule 6), and the trail look's lifetime should be 0.25 s (rule 4).

**The script on real clips** (T5, `python3 -I .../fx_timing.py`, game hit marks):

| Clip | Fast part (clip frames) | `trail_on` TL | `trail_off` TL | Dust it lists | Note |
|---|---|---|---|---|---|
| Saber basic, mark 0.67 s (frame 40) | 30 to 37 | -6 | +1 | lands at 30 and 38 | hand peaks 5 frames before the mark |
| Archer basic, mark 0.783 s (frame 47) | 43 to 47 | -3 | +1 | push-off at 46, lands at 53 | |
| Minion basic, mark 0.817 s (frame 49) | 39 to 42 | -6 | +1 | push-off at 9, lands at 42 | weapon peaks 7 before the mark (rule 22) |
| Phainon skill, mark 1.117 s (frame 67) | 52 to 60 | -8 | +1 | | lifetime ≥ 0.28 s; hand peaks 8 before the mark |
| Welt basic (cane spell) | 61 to 64 | -2 | +1 | none | a caster: use C07's hand glow, no trail |

The minion's "lands at 42" plant is its landing on the target at the end of its leap. Star Rail puts no dust there, only its slash (section 6), which fits rule 16's spirit for strikes that land on the target. Use the push-off and the leap home for its dust.

---

## Unknown or disputed

- **Landing dust timing.** Star Rail starts the minion's landing-dust file 11 to 14 frames before touchdown, in two moves. The file probably delays its own smoke, as Welt's slash file delays by 43 frames, but the minion's effect files are not decoded. Rule 15 (dust on touchdown) is the physical answer and Unreal's documented use. Decoding one dust file with `tools/hsr/decode_particles.py` would settle it.
- **Effects during hit-stop.** This game lets hit effects run through the freeze. A Sega effects designer described fighting games where the effect bursts out after a brief slow (**reported**). Smash freezes both fighters and shakes them, but the translated column says nothing about the sparks (**reported**). A talk at Unreal Fest Tokyo 2026 gave attacker and target separate hit-stop lengths and slow-down rates, a punch differently from a cut (**reported**, GameBusiness.jp); Star Rail likewise names `Impact`, `Puncture` and `Slash` hit-stop types. Whether sparks should pause, slow or run is untested here.
- **Follow-through ribbon.** Whether a basic looks better with the ribbon ending at contact (rule 5) or running into the follow-through (rule 6) is a look question. No source gives it.
- **What is inside Star Rail's effect files.** Only Welt's basic and Archer's skill are decoded. For every other character, a start time from the tables is only the earliest the effect can show. That is why rule 1 rests on the body comparison (T2) as well as the tables.
- **The 146-frame clip length** used to turn Star Rail's shares into frames is C01's guess. Where real clips exist, the frames agree within the 2-to-5-frame import trim.
- **Hit angle meaning.** The field names (`HitAngleHorizontal`, `RandomHitAngleHorizontal`) say angle, but no document says in which frame or which way they turn the effect. Rule 12's ±20° limit is a guess.
- **Wind rings for ordinary moves.** Only Archer's skill has decoded wind lines (12 to 24 frames). No ordinary basic was available to check.
- **Not tested in Godot.** All timing tests replay the game's rules in Python on the real clip data. Nobody has watched these cue frames in the running game. The cheapest check: change `trail_on` to -3 in a copy of `basic_melee.tres`, rehearse a sword basic, and slow it with F6.
- **Not found:** no HoYoverse talk or interview about effect timing. A search in English, Japanese and Chinese found effect-making articles but none with frame numbers tied to the body. CyberConnect2's 2026 effects training article covers fire, lightning and ice, not timing to motion (**verified**, CGWORLD report). A GDC 2018 talk on animation principles for effects (Mike Lyndon) has only a description online (**verified**). Riot's style guide PDF redirects to the game's home page.

---

## Sources

**Star Rail game data**

- S1. Dimbreath, TurnBasedGameData (a public community dump of the game's own configuration files, the same source C01 used), commit `9e0b4bdad9cb742669d712f1b89569db39614746` (OSPRODWin4.8.0, 2026-12-23), sparse clone of `Config/ConfigAnimEvents/` and `Config/ConfigAbility/Avatar/`, `Config/ConfigAbility/Monster/`. https://gitlab.com/Dimbreath/turnbasedgamedata (verified: files read, T1).
- S2. Decoded Star Rail effect files in this repo: `docs/research/results/02-vfx-decode/summary.json` (Welt basic) and `archer_skill02_summary.json` (verified, T4).
- S3. The repo's Star Rail clips: `assets/characters/{saber,archer,phainon,aml_minion02,mydei,welt}/*_imported.res` (verified, T2, T5).

**Engines**

- G1. Godot 4.8-stable (`6b1d9928d`, 2026-12-10): `doc/classes/Trail3D.xml`, `doc/classes/LineBase3D.xml`, `doc/classes/GPUParticles3D.xml`, `scene/3d/trail_3d.cpp` line 697. https://github.com/godotengine/godot/blob/4.8-stable/doc/classes/Trail3D.xml, https://github.com/godotengine/godot/blob/4.8-stable/doc/classes/GPUParticles3D.xml, https://github.com/godotengine/godot/blob/4.8-stable/scene/3d/trail_3d.cpp#L697 (verified, sparse clone).
- G2. Epic Games, "Animation Notifies in Unreal Engine" (notify states, Trail notify, particle notify for landing, footsteps). https://dev.epicgames.com/documentation/en-us/unreal-engine/animation-notifies-in-unreal-engine (verified, stored copy 2026-12-19).
- G3. Epic Games, UDK "AnimTrails" (sampled from the animation, two edge sockets and a control point, notify start and duration, jump-to-landing example). https://docs.unrealengine.com/udk/Three/AnimTrails.html (verified, stored copy 2026-12-14).
- G4. Epic Games, `FootstepAnimEventsModifier` class reference (`ground_threshold`, `speed_threshold`, `sample_rate`). https://dev.epicgames.com/documentation/en-us/unreal-engine/python-api/class/FootstepAnimEventsModifier.html (verified, stored copy 2026-12-20).

**Talks, guides and reports**

- W1. VFX Apprentice, "10 Design Tips from the League of Legends VFX Style Guide" (anticipation, impact in the first quarter of an effect's life, dissipation). https://www.vfxapprentice.com/blog/10-league-of-legends-vfx-design-tips (reported; it paraphrases the guide). Riot's PDF, https://nexus.leagueoflegends.com/wp-content/uploads/2017/10/VFX_Styleguide_final_public_hidpjqwx7lqyx0pjj3ss.pdf, redirected to the game's home page on 2026-12-23 (not read).
- W2. Riot Games, "ビジュアルエフェクト" (Visual Effects), art education page, Japanese (effects must show the character's action without getting in its way). https://www.riotgames.com/ja/artedu/visual-effects (verified).
- W3. GIGAZINE, report of the CEDEC 2011 session 「アニメのエフェクト、ゲームのエフェクト」 (Hashimoto Takashi and Iwade Takashi, Sega), 2011-10-19, Japanese. https://www.gigazine.net/news/20111019_anime_effect_cedec2011/ (reported).
- W4. GameBusiness.jp, report of the Unreal Fest Tokyo 2026 talk 「アクションゲームを進化させるキャラクター制御とアニメーション設計」, 2026-11-27, Japanese (effects set on the animation sequence; separate hit-stop for attacker and target). https://www.gamebusiness.jp/article/2026/11/27/28893.html (reported, stored copy).
- W5. Source Gaming, translation of Sakurai's Famitsu column vol. 490 on hit-stop, 2015-11-11. https://sourcegaming.info/2015/11/11/thoughts-on-hitstop-sakurais-famitsu-column-vol-490-1/ (reported).
- W6. GDC Vault, "Visual Effects Bootcamp: Zip! Thwack! Ping! Animation Principles of VFX", Mike Lyndon, GDC 2018, session page only. https://gdcvault.com/play/1025301/contactUs (verified; no timing content on the page).
- W7. CGWORLD, report on CyberConnect2's effects training article, 2026-11-25, Japanese. https://cgworld.jp/flashnews/01-202611-CC2-Effect.html (verified; no timing-to-motion content, stored copy 2026-12-22).

**This repo** (`main` at `d1637f9`, verified)

- R1. `game/battle/weapon_trail.gd`, `game/content_types/weapon_trail_look.gd`, `content/presentation/weapon_trails/blade_ember.tres`, `content/skins/ashbrand_default.tres`.
- R2. `game/battle/cue_player.gd` (line 48 and 250: cue clock in game seconds; lines 280 to 340: cue waits; 424 to 427: trail cues; 612: trail off when a move is cut short; 619 to 640: `vfx` cue and places), `game/content_types/timeline_cue.gd`, `content/presentation/timelines/basic_melee.tres`, `enemy_melee.tres`, `aml_minion02_basic.tres`.
- R3. `game/battle/combatant_view.gd` (`set_trail` line 394, trail tick line 1065, `freeze_body` line 1096), `game/battle/battle.gd` (`_hit_stop` line 2061), `content/presentation/feedback.tres`, `game/content_types/feedback_library.gd`.
- R4. `game/battle/effects_player.gd` (`hit`, `_slash` random roll, `dust`, `play_named_effect`), `game/content_types/effect_style.gd`, `content/presentation/vfx.tres`, `content/presentation/styles/stomp_dust.tres`.
- R5. `game/content_types/fx_schedule_entry.gd`, `content/presentation/fx_schedules/aml_minion02_basic.tres`.
- R6. `content/presentation/pose_cover.tres`, `game/battle/pose_cover.gd`, `content/clip_marks/*.tres`, `game/content_types/clip_marks.gd`.
- R7. `.claude/skills/animate-moves/SKILL.md` (effects are listed, not animated).

**Earlier research in this folder**

A04 (trail arc fill, trail lifetimes T8, `Trail3D` across a jump T6), A05 (readable wind-up pose), A06 (worked example key frames and fast part), A07 (R12 to R14, particles and trails on stepped motion), A08 (hit-stop and the hurt pose), B01 (import trim, Welt's strike at frame 62), C01 (the 146-frame guess, Star Rail hit-angle randomness, 88-hero damage table), C07 (spell glows on the hand), and `../results/05-rebuild-effects-in-godot.md` (effects keep running in hit-stop, GPU particles follow time scale, pose-cover test).

**My own tests** (scripts and outputs in [`D05-scripts/`](D05-scripts/README.md))

| Test | What it is | Scripts and data |
|---|---|---|
| T1 | Star Rail's animation effect events joined with damage steps, 363 moves | `tbgd_d05.py`, `analyse.py`, `data/tbgd_d05_compact.json`, `data/analyse_out.txt`, `data/trail_offsets.txt` |
| T2 | Effect starts against hand, weapon, foot and hip speed in 4 Star Rail characters | `body_vs_fx.py` |
| T3 | `weapon_trail.gd`'s slice rule replayed for switch-on frames -12 to 0 and three lifetimes | `trail_window.py`, `data/trail_window.txt` |
| T4 | Layer start delays and lives inside Welt's and Archer's decoded effect files | read from S2 with a short Python loop (numbers in sections 1 and 5) |
| T5 | The checker on Saber, Archer, Phainon, the minion, Mydei and Welt | `fx_timing.py` (+ `fk.py`, `anims.py`, `glbskel.py`, `gdres.py` from A06) |
| T6 | Reading of the cue clock against the body freeze | R2, R3 |

**Related topics:** [A04](A04-showing-speed.md) (trail shape, smears), [A07](A07-frame-rate-style.md) (trails on held frames), [A08](A08-impact-and-weight.md) (hit-stop and impact), [C01](C01-basic-attacks.md) (hit timing), [C06](C06-melee-weapons.md) (blade paths), [C07](C07-ranged-and-magic.md) (spell glows and projectiles), D04 (feet and ground, for the plant frames), D06 (sound timed to the same frames), F04 (screen effects in cinematics).
