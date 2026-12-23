# C04: Dashing to the target, returning, jumping, dodging

Research date: 2026-12-23. Web pages were opened on that date through a fetch tool; for some the tool served a stored copy made a few days or weeks earlier (the source list says when). Measurements were run on that date on the repository at commit `b2f03e0`, with the scripts in `C04-scripts/`.

## Read this first

1. **The answer:** move the whole body only while **both feet are off the floor** (or while the fighter is hidden), and move it at an **even speed** there, because nothing pushes a body in the air. Push off and brake with the feet in the clip, not with the game's slide. Distances in this arena (5.7 to 9.4 m today) are too long to run, so leap them, vanish through them, or cut the camera away.
2. **How sure:** sure about the physics, the measurements of our own game and clips, and the foot-slide rule. The frame counts for the leap and the hop are my own design, tested only with scripts, never watched in Godot.
3. **Try first:** replace the way home. Today a hero **glides backwards in the idle pose** for 42 frames at up to 26 m/s, with both feet on the floor. Play `C04-example/C04_HopBack.json` instead, with the game's travel set to linear between 0.15 s and 0.50 s of the clip. It passes the recipe check and the new sliding-feet check (`travel_check.py`) with 0 sliding frames.

**Marks.** **verified**: I read the original source, or I measured or calculated it myself (measurements M1 to M6, section 7). **reported**: someone else says so (a fan wiki, a secondhand report). **guess**: my own suggestion, not tested in the game.

## Words used here

| Word | Meaning |
|---|---|
| **Travel** | The game moving the whole fighter across the floor (`CombatantView.move_to()`), separate from the clip. |
| **Root motion** | Travel that is stored inside the clip itself, on the top bone, instead of being added by the game. |
| **In-place clip** | A clip whose travel was removed, so the body stays on one spot and the game must move it. |
| **Planted foot** | A foot resting on the floor. Here: within 2 to 4 cm of the floor. |
| **Foot slide** (skating) | A planted foot moving along the floor. Real feet do not do that, so the eye reads it as ice-skating. |
| **Airborne** | Both feet off the floor. Travel in these frames never shows as sliding. |
| **Push-off / brake** | The frames where a foot on the floor speeds the body up (push-off) or slows it down (brake). |
| **Vanish dash** | The body is hidden for a few frames, moved, then shown again (A04 section 2.9). |
| **Afterimages** | Fading copies of the body left behind along a fast path (A04). |
| **Ease** | How a move speeds up and slows down. `linear` = even speed, `out` = fast start then slowing, `in` = slow start then fast, `inout` = slow, fast, slow, `over` = goes past the end and comes back. |
| **Apex** | The top of a jump. |
| **Back-dash, hop, backflip** | A quick jump backwards; a small jump; a jump that turns the body over backwards. |

## 2. Findings

### F1. Today the battle slides a fighter 5.7 to 9.4 m in 12 frames

The battle moves a melee attacker with a tween (a code-driven change of position over time). The numbers, from `battle_presentation.tres`, `motion_smoothing.tres` and the timelines (**verified**, M1, M5):

- Heroes and enemies stand **9.5 to 15.7 m** apart (4 heroes against 3 enemies). The dash covers 60% of that (`lunge_fraction = 0.6`): **5.7 to 9.4 m**.
- The dash first **pulls back 12% of its own length**: 0.7 to 1.1 m backwards in 5 frames.
- Then it covers the distance in the time left before contact: **12 frames** for hero melee timelines (6 frames at the timelines' 30 a second), 14 for small enemies, 18 for Flame Reaver. That is **28 to 47 m/s on average**. The fastest group of sprinters in S8 reaches 9.4 m/s.
- The dash uses Godot's back ease (`arrive_overshoot = true`). That puts **35% of the dash in the first frame** (2.2 to 3.7 m in one frame), **overshoots the stop by 0.6 to 1.1 m**, and then slides the fighter **backwards** over its last 5 frames, at 4 to 19 m/s, just around the hit.
- The attack clip playing meanwhile is in place with its feet on the floor (F3), so every planted foot slides at the full travel speed.
- **The way home** glides the fighter backwards in the idle pose: heroes over **42 frames** (mean 8 to 13 m/s, peak 16 to 26 m/s), enemies over **12 frames** (peak 52 to 86 m/s).

Two code details stop a recipe writer from fixing this alone (**verified**, read `combatant_view.gd` `move_to()`):
- A travel cue named `linear` asks for an even speed, but with `arrive_overshoot` on, the code switches the curve to the back ease anyway. So **an even-speed dash is impossible today.**
- The pull-back is a share of the dash (12%), so a long dash gets a 1 m backward slide. A body's own wind-up moves the hips only 0.05 to 0.1 m (the templates' `Hips_pos`).

### F2. The fixed battle camera hides much of the distance, but not the speed

The dash runs only **23° away from the camera's own direction**, so most of it goes into the screen (**verified**, M4). Seen from the default battle camera at 1920 × 1080:
- After the dash, the attacker still stands **3.8 to 6.3 m** from the target in the world, but only **0.9 to 4.0 m across the screen**. Heroes in the two slots nearest the enemies look about 1 m short; the far hero against the far enemy looks 4 m short.
- The body still jumps **18 to 78 px a frame on average** and **37 to 157 px a frame** at the start of the dash.

So the distance is partly hidden by the camera angle, the speed is not. The timelines also move the camera for the strike (`light_strike`), which I did not model.

### F3. Our clips carry almost no travel of their own

Of **765 clips** in the character libraries, only **15 move the hips more than 0.5 m and 6 more than 1 m** (**verified**, M2). Star Rail stores travel on its top bone `Main`, which our import drops (B01). The hero basic attacks of Saber, Mydei and Phainon move the hips 0 m along the floor. So all approach travel comes from the game, and the clips' feet stay planted while it happens.

### F4. What Star Rail's own travel looks like, where it survived

Measured frame by frame from the clips (**verified**, M3; 60 frames a second):

| Clip | What it is | Numbers |
|---|---|---|
| Memory minion `Ani_Appear` | A run onto the stage | Starts **already running** (a foot 0.47 m up on frame 0, 4.9 m/s). Even speed **4.4 to 4.6 m/s** for 40 frames, one step every **24 frames**, 1.8 m per step, both feet up 4 frames between steps. **Brakes over 17 frames** (frame 40 to 57, 4.6 → 0.2 m/s, 0.33 m). Then the hips **rock back 0.18 m over 30 frames** with the feet still. Planted feet barely move (median 0.02 to 0.03 m/s). |
| Saber `Ani_Skill02` (heavy) | A low sword glide | 0.77 m forward in 36 frames, feet kept within 9 cm of the floor, a quick **5-frame hop** (both feet up) at frame 83 to 87, back to 0 by frame 90. Here the feet **do** glide on purpose: planted speed median 0.22 m/s, up to 13 m/s. |
| Welt `Ani_Skill01` (basic) | Steps in, casts, walks back | Steps 0.35 m in over 33 frames at 1 m/s at most, walks back 0.44 m from frame 96 to 150 (54 frames). |
| Mydei `Ani_Skill03_Full` (ultimate) | Leaves the shot by leaping | Hips rise 0.5 m over **8 frames**, then the body is **10 m away and 11 m up within 3 frames** and stays there. The move leaves the frame instead of showing the flight. |
| Flame Reaver `Ani_Skill05_Attack` | A dive from the air | Comes down from about 7 m and lands in about **16 frames** (frame 40 to 56), holds the landing about 60 frames, then flies off. |

What this shows: Star Rail's own clips show travel only where it is short (under 1 m) or at a believable speed (4.5 m/s run). Fast long travel is either a leap out of the frame (Mydei) or a jump through the air (Flame Reaver). I found nothing published by the studio about how melee heroes reach the enemy, and video sites were blocked, so how the shipped game covers the distance on screen is **unknown**.

### F5. Real bodies set the honest limits

- **First three steps from standing:** 0.98, 1.12 and 1.27 m long; each foot stays on the floor 0.15 to 0.19 s (9 to 11 frames); the flight between steps lasts 0.04 to 0.06 s (2 to 4 frames); about 4.5 steps a second (**verified**, Standing & Maulder 2017, 10 team-sport athletes). Three steps cover **3.4 m in about 40 frames**.
- **Top speed:** 7.7 to 9.4 m/s; steps 2.0 to 2.2 m; contact 0.11 to 0.13 s (6 to 8 frames); flight 0.12 to 0.13 s (7 to 8 frames) (**verified**, Paradisis, Bissas and others 2019, 50 sprinters).
- So the game's 28 to 47 m/s dash is **3 to 5 times a fast sprinter**. That is fine for anime, but it can never look like running: it needs a stylised cover (leap, vanish, cut, afterimages).

### F6. How the industry avoids foot slide

- **Change the stride to fit the speed.** Unreal's stride warping "dynamically adjusts the animated stride of a character to match the capsule movement speed" with `StrideScale = LocomotionSpeed / RootMotionSpeed` (**verified**, Epic docs). Valve (SIGGRAPH 2021) scales root motion so a character can slow down "without introducing any foot sliding", keeps a ground-locked "footbase" under each foot, and **switches clips only while a foot is on the ground** (**verified**).
- **Play the clip by distance, not by time.** Unreal's distance matching picks the pose that matches the distance still to go, for starts, stops and pivots (**verified**, Epic docs). For us: the stop pose must arrive exactly when the travel ends.
- **Bend the clip's own travel to reach the target.** Unreal's motion warping adjusts root motion so the character reaches a target, with the warp window ending "at the moment the character strikes" (**verified**, Epic docs).
- **Move the body only when the clip moves.** "Look at when the animation is moving and transform the movement speed"; adding travel to a still part gives "a foot sliding effect" (**verified**, Delannoy, Game Developer 2016).
- **A start needs a push-off and a lean**, or the run looks weightless (**verified**, Jonathan Cooper, *Game Anim*, quoted on Game Developer).
- **People notice it.** In a study cited by A01, foot slide changed viewers' scores more than dropped frames (A01 F2).

**When it hides:** the feet are in the air; the body is hidden (vanish) or the camera cuts; the travel runs mostly into the screen (F2); the slide is below about 0.2 m/s (A01). **When it shows:** a standing or idle pose moved by the game (our way home), slow glides with feet in view, and braking with the feet already still (our overshoot).

### F7. Physics of a leap: even speed in the air, height from air time

- In the air, nothing pushes the body forward, so its speed along the floor stays the same: **use `linear` travel while airborne**. Speeding up belongs to the push-off frames, slowing down to the landing frames (**verified**, Newton's laws; our back ease breaks this, F1).
- The apex height follows from the air time T: **h = g × T² ÷ 8**, with g = 9.8 m/s² (**verified**, calculation):

| Air time | Frames | Apex | Use |
|---|---|---|---|
| 0.13 s | 8 | 0.02 m | a skim, barely off the floor |
| 0.27 s | 16 | 0.09 m | low leap-in (example A) |
| 0.37 s | 22 | 0.16 m | back-hop (example B, 0.20 m used) |
| 0.50 s | 30 | 0.31 m | a big hop |
| 0.64 s | 38 | 0.50 m | a standing jump, or a backflip with a tight tuck |
| 0.90 s | 54 | 1.00 m | an anime super jump |

- To keep the body from jumping more than **0.30 m a frame** without cover (A04 rule 21), the most an airborne travel can cover is **0.30 m × its air frames**: 4.8 m in 16 frames, 6.6 m in 22 frames (**verified**, calculation; the 0.30 m limit is A04's guess).
- Anime may hold the apex longer than physics (Cooper, **verified**) and Arc System Works holds air poses while the body keeps moving smoothly at 60 a second (B08 R13).

### F8. Jumps and back-dashes in fighting games

Fighting games are the best public frame data for quick hops and back-dashes, all at 60 frames a second (**reported**, Dustloop's Guilty Gear Xrd system data, taken from the game):

| Character | Back-dash total | Airborne | Jump start-up |
|---|---|---|---|
| Millia (light, fast) | 11 | 1 to 11 | 3 |
| Faust | 13 | 1 to 13 | 3 |
| Sol, Ky (standard) | 16 | 1 to 16 | 3 |
| Chipp, Potemkin (long, heavy) | 21 | 1 to 21 | 3 (Chipp), 5 (Potemkin) |

So a back-dash is **airborne from its first frame** and lasts 11 to 21 frames, and a jump leaves the floor 3 to 5 frames after the press. In Guilty Gear Xrd a run gets faster the longer it lasts, and stopping a run plays a "sliding animation" unless cancelled (**reported**, Dustloop movement page). Sol's back-dash pose is held up to 60 frames in the air while the body moves (B08, **verified** there).

### F9. Three ways to skip the distance

- **Leap** (example A): crouch, push off, a held low leap, land. Up to about 4.8 m without cover; beyond that add afterimages (A04: 3 copies, 2 to 3 frames apart, gone in 12).
- **Vanish**: hide 3 to 6 frames, move, show again; reset hair and cloth while hidden. A04 section 2.9 gives the order and warns that `place()` also resets the home spot (**verified** there). Mydei's ultimate does the same by leaving the shot in 3 frames (F4).
- **Cut**: cut the camera during the walk-up and the walk-back (B10 rule, **verified** idea). For us the cheapest cut is on the way home: the camera already returns to the overview at the timeline's `camera_shot idle` cue.

### F10. Dodges

No turn-based source I found gives dodge numbers. The fighting-game back-dash (F8) is the nearest measured model: airborne from frame 1, 11 to 21 frames, then landing. For a dodged enemy blow in this game I suggest a back-dash of 0.6 to 1.2 m in 12 to 16 frames, airborne the whole travel, and a 10 to 15 frame return step (**guess**). C03 covers being hit.

## 3. Rules table

Frames are at 60 a second. "Travel" means the game's movement of the whole fighter. `travel_check.py` is in `C04-scripts/`.

| # | Rule | Numbers | Which moves | How to check | Source | Mark |
|---|---|---|---|---|---|---|
| 1 | Move the whole body only while both feet are off the floor, or while it is hidden | 0 frames with a planted foot moving over 0.2 m/s | Dash-in, way home, dodge, jumps | Script: `travel_check.py` (SLIDE lines) | A01 rule 20; Valve; Delannoy | verified |
| 2 | Inside the airborne frames, travel at an even speed | ease `linear` | Every leap, hop, back-dash | Script: travel window and ease | Physics F7 | verified |
| 3 | Speed up and slow down with the feet in the clip, not with the travel curve | push-off 2 to 5 frames on the back foot; landing 4 to 8 frames of hip drop | Starts and stops | Eye on the strip: a foot is down at the start and end of the travel | Cooper; F5 contact times | verified idea; frames guess |
| 4 | No more than 0.30 m of travel in one visible frame | max distance = 0.30 m × airborne frames (4.8 m in 16, 6.6 m in 22) | Dashes, hops | Script: `travel_check.py` (JUMP lines) | A04 rule 21 | guess limit |
| 5 | Past that limit, cover the travel | afterimages (3 copies, 2 to 3 frames apart), or a vanish of 3 to 6 frames, or a camera cut | Dashes over 4.8 m, homes over 6.6 m | Eye; script with `--hidden` | A04; B10; Mydei M3 | verified idea |
| 6 | Pick the airborne time from the height you want | h = 9.8 × T² ÷ 8 (table F7) | Leaps, hops, jumps | Script: hips height at the middle of the air time | Physics F7 | verified |
| 7 | Keep the body's own wind-up small and inside the clip | hips back or down 0.05 to 0.10 m over 6 to 10 frames, never the game's 12% of the dash | Dash start | Eye; recipe `Hips_pos` | Templates; F1 | guess |
| 8 | Do not overshoot the stop with the travel | stop dead on landing; let the hips rock forward 0.05 to 0.10 m and back over 10 to 30 frames in the clip | Dash end | Script: travel ease is not `over` | Star Rail minion M3; F1 | verified (measured); numbers guess |
| 9 | Land the front foot first, and before the strike | front foot down 1 to 2 frames before the back foot, and 1 to 2 frames before contact | Dash-in to a melee hit | Eye; `FootPos` y keys | A02 rule; Animation Mentor | verified idea |
| 10 | End the travel on the frame the first foot touches | travel window ends at or before that foot's landing key | Every travel | Script: no SLIDE at the landing | M6 | verified (tested) |
| 11 | Never glide home in the idle pose | hop, back-dash, vanish or cut | Way home | Eye; script on the return | F1 | verified (fault measured) |
| 12 | A back-hop home | crouch 6 frames, airborne about 22 frames, landing 6 frames, settle to idle by about frame 54; apex 0.15 to 0.20 m | Way home up to 6.6 m | `travel_check.py` and `lint_recipe.py` | Example B, M6 | guess (tested by script) |
| 13 | A leap in | crouch 8 frames, push 4 to 5, airborne 16, land 2 to 3, ready for the strike by about frame 36 | Dash-in up to 4.8 m, more with cover | `travel_check.py` and `lint_recipe.py` | Example A, M6 | guess (tested by script) |
| 14 | A dodge is a back-dash | airborne from frame 1, 11 to 21 frames, 0.6 to 1.2 m | Dodged blows | Eye; script | Dustloop (F8) | reported (frames); distance guess |
| 15 | A jump leaves the floor quickly | 3 to 5 frames of crouch for a quick jump, longer only for a big leap | Jumps, hops | Eye on the strip | Dustloop (F8) | reported |
| 16 | Hold the air pose, keep the travel smooth | bone turns may be held; the body's travel stays at 60 a second | Leaps, hops | Eye | B08 R13; A07 R8 | verified |
| 17 | A run must look like a run, or not be shown | about 4.5 m/s, a step every 13 to 24 frames, feet planted firmly | Entrances and runs that are shown | `feet.py` on the clip | Star Rail minion M3; F5 | verified (measured) |
| 18 | Use clips' own travel where it exists; add travel only when the clip has none | short steps (under 1 m) stay in the clip | Steps in place | `hips_travel.py` lists a clip's travel | F3; Delannoy | verified |
| 19 | Check the stop from the battle camera | the weapon must reach the target on screen; today 0.9 to 4.0 m of screen gap remains | Melee dash-ins | Screenshot from the battle camera; `screen.py` | M4 | verified (measured); limit guess |
| 20 | Cut away on long trips home when the turn is too long | no shot shows only travelling | Way home | Eye | B10 | verified idea |

## 4. Symptoms table

| What looks wrong | Likely cause | Fix |
|---|---|---|
| The fighter skates backwards to its spot | The way home moves the body while the idle pose stands still (F1) | Rule 11: a hop (example B), a vanish, or a cut |
| The attacker teleports, then slides a little | The back ease puts 35% of the dash in one frame and overshoots (F1) | Rules 2 and 8: linear while airborne, no overshoot; needs the code change below |
| The attacker slides backwards into the hit | The overshoot's return lands on the contact frames (F1) | Rule 8 |
| A big backward slide before every dash | Pull-back is 12% of the dash, up to 1.1 m (F1) | Rule 7: wind up in the clip, 0.05 to 0.10 m |
| Feet skate during the dash | In-place clip with planted feet while the game moves the body (F3) | Rule 1: lift both feet for the travel |
| A slide at the moment of landing | Travel still running when a foot touches | Rule 10 |
| The body "floats" in a leap | Air time too long for its height, or no crouch and landing | Rule 6 table; rules 3 and 15 |
| The leap looks like a slow hover | Travel eased `out` or `inout` while airborne | Rule 2 |
| A long dash still looks like a teleport | More than 0.30 m a frame with nothing covering it | Rules 4 and 5 |
| The hit lands with the attacker visibly short | 60% of a long distance leaves 3.8 to 6.3 m (F2) | Rule 19; a fixed stop distance (code change) |
| The run looks weightless | It starts at full speed with no push-off or lean | Rule 3, Cooper |

## 5. Worked examples

Both recipes are in `results/C04-example/`. Both pass `tools/anim/lint_recipe.py` with **0 FAIL and 0 WARN** (`--moment basic --part` and `--moment entrance`), and `travel_check.py` with **0 sliding frames** at every distance tried (**verified**, M6). Neither was built or watched in Godot.

### Example A: leap in (`C04_LeapIn.json`, 36 frames, the part before the strike)

Game travel: **linear from 0.217 s to 0.483 s** (frames 13 to 29, 16 frames), nothing before or after.

| Frames | Key pose | What moves |
|---|---|---|
| 0 | Standing | - |
| 0 to 8 | **Crouch** | Hips down 0.10 m and back 0.05 m (`out`), back leans forward 20°, both arms swing back 30°, head up |
| 8 to 12 | **Push-off** | Hips rise and go forward 0.15 m (`in`), back leans 34°, front (left) foot lifts 0.12 m and reaches 0.25 m ahead, left arm swings forward, right arm back |
| 12 to 14 | Back foot leaves | Right foot lifts 0.05 m and trails 0.15 m back, toes pointed |
| 14 to 29 | **Held leap** | Both feet 0.16 to 0.20 m up, hips rise 0.08 m to the apex at frame 22 (physics for 16 frames: 0.09 m), the pose barely changes. Game travel at an even speed |
| 29 to 30 | **Front foot lands** | Left foot down 0.30 m ahead, hips drop |
| 30 to 32 | Back foot lands | Right foot down 0.30 m behind, hips down to -0.12 m |
| 32 to 36 | Ready | Low lunge, weight forward: the strike's wind-up starts here |

Check results: 4.5 m: 0 slides, 0 frames over 0.30 m. 5.7 m and 9.4 m: 0 slides, **16 frames over 0.30 m**, so those need afterimages or a vanish (rule 5).

### Example B: hop back home (`C04_HopBack.json`, 54 frames)

Game travel: **linear backwards from 0.15 s to 0.50 s** (frames 9 to 30, 21 frames).

| Frames | Key pose | What moves |
|---|---|---|
| 0 to 6 | **Crouch** | Hips down 0.10 m, back leans 21° forward, arms back 15° |
| 6 to 9 | Take-off | Hips up, both feet lift 0.05 to 0.06 m |
| 9 to 20 | Rise | Hips up 0.20 m at frame 20, feet tucked 0.16 to 0.18 m up, back straightens, arms forward for balance |
| 20 to 30 | Fall | Feet come down: right foot lands at frame 31, left at 32 |
| 30 to 38 | **Landing** | Hips drop to -0.10 m, back leans 21° again |
| 38 to 54 | Settle | Back to the standing pose (`inout`) |

Check results: 5.7 m: 0 slides, 0 frames over 0.30 m. 6.3 m: 10 frames over 0.30 m. 9.4 m: 21 frames over 0.30 m: add afterimages or vanish instead.

### Example C: today's game, for comparison

The basic slash template under today's dash (pull-back 0.68 m, then 6.35 m with the back ease over 12 frames): **7 frames over 0.30 m**, and every planted-foot frame inside the dash slides. The template's own feet already drag on 91 foot-frames without any travel (A01 noted the same), so the count rises to 115 (**verified**, M6).

## 6. What is unknown or disputed

- **How Star Rail itself covers the distance on screen.** The studio has published nothing on it, and I could not watch gameplay. Our clips lost the `Main` bone, so its travel is gone.
- **The 0.30 m per frame limit** comes from A04 and is a guess.
- **Turn length.** A03 allows 96 to 108 frames for a whole basic turn, dash included. Example A (36 frames) plus a strike plus example B (54 frames) may run past that. Cutting away on the way home (B10) would save it, untested.
- **Example frame counts** are designed, not measured.
- **Saber's heavy clip glides its feet on purpose** (F4), so a short low glide with feet in view is accepted in Star Rail. How long such a glide may be before it reads as skating is unknown.
- **Code changes these rules need** (not done here): a travel ease that really is linear and skips the overshoot and the pull-back; a pull-back in metres, not a share; a fixed stop distance instead of 60% of the gap; a way home that plays a clip (hop) or hides the fighter, instead of gliding the idle pose.

## 7. Sources

### Web (opened 2026-12-23)

- **S1** Epic Games, "Pose warping in Unreal Engine" (stride warping). https://dev.epicgames.com/documentation/en-us/unreal-engine/pose-warping-in-unreal-engine
- **S2** Epic Games, "Distance matching in Unreal Engine". Stored copy 2026-12-14. https://dev.epicgames.com/documentation/unreal-engine/distance-matching-in-unreal-engine
- **S3** Epic Games, "Motion warping in Unreal Engine". Stored copy 2026-12-21. https://dev.epicgames.com/documentation/en-us/unreal-engine/motion-warping-in-unreal-engine
- **S4** van den Heuvel, Cunliffe, Parker (Valve), "The Right Foot in the Wrong Place", SIGGRAPH 2021 talk. https://history.siggraph.org/wp-content/uploads/2022/06/2021-Talks-Heuvel_The-Right-Foot-in-the-Wrong-Place.pdf
- **S5** JC Delannoy, "Common mistakes in game animation", Game Developer, 2016. Stored copy 2026-12-22. https://www.gamedeveloper.com/programming/common-mistakes-in-game-animation
- **S6** Jonathan Cooper, "The 12 principles of animation in video games" (from *Game Anim*), Game Developer, 2019. Stored copy 2026-12-22. https://www.gamedeveloper.com/production/the-12-principles-of-animation-in-video-games
- **S7** Standing and Maulder, first-three-step sprint kinematics, *Journal of Sports Science & Medicine*, 2017. Stored copy 2026-11-18. https://pmc.ncbi.nlm.nih.gov/articles/PMC5358026
- **S8** Paradisis, Bissas, Pappas, Zacharogiannis, Theodorou, Girard, "Sprint mechanical differences at maximal running speed", *Journal of Sports Sciences* 37(17), 2019. Stored copy 2026-12-22. https://eprints.glos.ac.uk/7917/1/7917%20Bissas%20%282019%29%20Sprint%20mechanical%20differences%20at%20maximal%20running%20speed.pdf
- **S9** Dustloop wiki, Guilty Gear Xrd system data (back-dash, jump start-up). https://www.dustloop.com/w/GGXRD/System_Data
- **S10** Dustloop wiki, Guilty Gear Xrd Rev movement. https://dustloop.com/w/GGXRD-R/Movement
- **S11** Animation Mentor, "Tutorial: animate a jump and land" (Jason Martinsen). Stored copy 2026-12-23. https://www.animationmentor.com/blog/tutorial-animate-a-jump-and-land/
- Searched with no usable numbers: Street Fighter 6 movement data (the page blocked the fetch), Honkai: Star Rail developer interviews (TechRadar: no animation detail), Genshin Impact movement tests (KQM: no dash distances or frames), Chinese-language searches on Star Rail battle motion.

### Earlier reports used

A01 (foot slide limits, rule 20), A02 (front foot before contact), A03 (turn budget), A04 (vanish order, afterimages, 0.30 m jump limit), A07 (keep travel smooth), B01 (the `Main` bone is dropped), B08 (held air poses), B10 (cut away from travel).

### Measurements (scripts in `C04-scripts/`, run from the repository root with `python3 -I`)

| | What | Script, output |
|---|---|---|
| M1 | Distances, dash lengths and times, speeds for every timeline and style | `geometry.py`, `geometry.out` |
| M2 | Hips travel, speed and rise in all 765 clips | `hips_travel.py`, `hips_travel.out` |
| M3 | Feet and hips frame by frame in 10 clips that travel (planted, lifted, sliding) | `feet.py` (add `CHAR CLIP` for a frame table), `feet.out`; uses `lib/fk.py` and `lib/rsrc.py` from A08 |
| M4 | The dash seen from the default battle camera | `screen.py`, `screen.out` |
| M5 | Today's dash and way home frame by frame (pull-back, back ease, return) | `dash_curve.py`, `dash_curve.out` |
| M6 | Recipe plus game travel: sliding feet and big jumps | `travel_check.py` on the two examples and three templates; `tools/anim/lint_recipe.py` |
