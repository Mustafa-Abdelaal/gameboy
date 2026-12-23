# A03: Timing and spacing: frame counts and easing

Researched and tested on 2026-12-23 against commit `92c1846`. All sources were opened on that date. **Every frame number here is at 60 frames per second unless the line says 30.** Seconds = frames ÷ 60.

## 1. Read this first

1. **The answer:** keep the strike at **4 frames (basic) or 5 frames (heavy, finisher)** whatever the strength, and show strength with time around it: a longer wind-up and wait before, a longer freeze, held pose and return after. Use the ease words `out` into the wind-up, `in` into the strike, `out` into the follow-through and `inout` going home.
2. **How sure:** sure about the pattern (it shows in five fighting games, Genshin Impact data and 59 strikes measured in our own Star Rail clips). Less sure about the exact wind-up and hold lengths: they are chosen to fit this game's pace budget and no player has judged them yet.
3. **Try first:** copy the heavy recipe in section 5, or give your recipe the same frames, and start the hips **2 frames** and the chest **1 frame** before the arm. In our test that one change cut the largest one-frame hand jump from 0.93 m to 0.58 m.

## 2. Findings

### Words used here

| Word | Meaning |
|---|---|
| **Frame** | One picture out of 60 in a second |
| **Timing** | How many frames a part lasts |
| **Spacing** | How far the body moves on each of those frames. Big steps look fast, small steps look slow |
| **Easing** | The rule that spreads the movement over the frames (the ease words) |
| **Wind-up** (anticipation) | The move back before the strike |
| **Wait** | The short stop in the wind-up pose |
| **Strike** | The fast part, from wind-up pose to contact pose |
| **Contact** | The frame where the hit lands |
| **Hit stop** (hit hold) | Attacker and target both freeze for a few frames at contact. The game does this, not the clip |
| **Follow-through** | The body carrying on past contact |
| **Held pose** | Staying in the end pose so the player can read it |
| **Return** (recovery) | Going back to standing |
| **Startup, active, recovery** | Fighting-game words. Startup: frames up to the first one that can hit. Active: frames that can hit. Recovery: frames until the fighter can act again |
| **Floaty** | The speed hardly changes, so nothing looks strong |

### F1. A stronger move has more time around the strike, not a slower strike

Typical (median) values for ground attacks. The first line of each pair is a light attack, the second a heavy one.

| Game | Attack | Startup | Active | Recovery | Total | Mark |
|---|---|---|---|---|---|---|
| Street Fighter 6, 32 characters | light | 5 | 3 | 10 | 16 | reported [S2] |
| | heavy | 10 | 3 | 21 | 35 | reported [S2] |
| Street Fighter V, 46 entries | light | 4 | 3 | 8 | 13 | reported [S2] |
| | heavy | 10.5 | 3 | 21 | 35 | reported [S2] |
| Ultra Street Fighter IV, 45 entries | light | 4 | 2 | 7 | 13 | reported [S2] |
| | heavy | 8 | 3 | 19 | 31 | reported [S2] |
| Street Fighter III: 3rd Strike, 19 characters | light | 5 | 3 | 7 | 14 | reported [S2] |
| | heavy | 11 | 4 | 19 | 34 | reported [S2] |
| Guilty Gear Strive, 35 entries | Punch | 6 | 4 | 10 | 17 | reported [S2] |
| | Heavy Slash | 15 | 6 | 25 | 44 | reported [S2] |

- The part that hits stays at 2 to 4 frames in all four Street Fighter games, light or heavy. The time before and the time after both at least double.
- Capcom's own page agrees for Ryu (startup / active frames / recovery): Standing Light Punch 4 / 4-6 / 7, Standing Heavy Punch 10 / 10-14 / 18, Standing Heavy Kick 12 / 12-15 / 20, Collarbone Breaker 20 / 20-23 / 19. **verified** [S1]
- **Read these numbers with care.** "Active" says how long an attack *can hit*, not how long the arm visibly swings. "Startup 10" counts the first hitting frame, so 9 frames come before it. They prove the *pattern*; they are not key times to copy. **verified** by the counting on Capcom's page [S1]

### F2. Real Star Rail strikes: about 5 fast frames, and the hit lands just after the fastest one

We measured hand speed, relative to the hips, in 59 battle strikes from 9 characters (6 playable, 3 enemies) in our own clips. **verified** (own measurement [M1]; bone lengths were approximate, so trust the shape and not the metres)

| What | Typical | Middle half of the strikes |
|---|---|---|
| Fast frames (hand above a quarter of its top speed) | **5** | 3 to 12 |
| Share of the swing covered by the single fastest frame | 29 % | |
| Share covered by the fastest two frames | 55 % | |
| Nearly still frames before the strike | 22 | |
| Hit mark, counted from the fastest frame | **3 frames later** | |

Speed as a share of the top speed, frame by frame around the fastest one:

| Frame | -5 | -4 | -3 | -2 | -1 | 0 | +1 | +2 | +3 | +4 | +5 | +6 | +7 | +8 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Speed % | 15 | 22 | 30 | 42 | 62 | **100** | 55 | 37 | 20 | 20 | 14 | 9 | 8 | 7 |

So a real strike **speeds up over a few frames, runs through the contact, then dies away over about 8 frames**. It never stops dead on contact by itself; the freeze is added by the game.

Strikes with only 1 fast frame exist, but they are pose cuts or teleports hidden behind effects (seen on Archer, Gilgamesh, Saber and Phainon). Do not copy them in a plain move. See A04.

### F3. What each ease word really does

Share of the movement on each frame, from the formulas in `tools/anim/pose_lib.gd`. **verified** (calculated [M2])

| Word | 4 frames | 6 frames | Good for |
|---|---|---|---|
| `in` | 2, 11, 30, **58** | 0, 3, 9, 17, 28, **42** | Strike: fastest at contact |
| `out` | **58**, 30, 11, 2 | **42**, 28, 17, 9, 3, 0 | Into the wind-up, follow-through |
| `inout` | 16, 34, 34, 16 | 7, 19, 24, 24, 19, 7 | Going home, slow drift |
| `snap` | **82**, 16, 2, 0 | **67**, 25, 7, 1, 0, 0 | A body being hit |
| `linear` | 25 each | 17 each | Nothing on a body |
| `over` | 82, 27, -2, -6 | 62, 34, 13, 0, -5, -3 | Cheerful poses |

- **Strike: use `in`.** The top speed is on the contact frame, right before the freeze. With `snap` the arm jumps 82 % on the first frame and is still when it hits: it reads as a jump, then a dead stop. With `inout` the arm is already slowing down at contact.
- **Into the wind-up: use `out`.** A 24-frame `out` has covered 90 % of the way by frame 13, so the pose is readable for the other 11. The same 24 frames with `inout` get there on frame 20. With `in` or `linear` the pose is only seen on its last frame. This matches Eric Williams (God of War), who wants the anticipation pose "achieved quickly and then held for a bit". **verified** [S5]
- **Going home: use `inout`.** Over 90 degrees in 30 frames it peaks at 4.5 degrees a frame, with a soft start and end. `out` jerks out of the held pose. `in` slams into the idle.

### F4. The number of strike frames matters most, but starting everything together is just as harmful

We changed one thing at a time in the heavy example, built it on Mydei in a throwaway copy of the project, and measured the right hand with `measure_clips.gd`. **verified** (own test [M3])

| Change | Top hand speed | Biggest one-frame hand jump | Fast frames |
|---|---|---|---|
| Strike of 2 frames | 47 m/s | 0.78 m | 3 |
| 3 frames | 41 m/s | 0.68 m | 3 |
| **4 frames** | 35 m/s | 0.58 m | 5 |
| **5 frames** | 31 m/s | 0.52 m | 5 |
| 6 frames | 29 m/s | 0.49 m | 5 |
| 8 frames | 26 m/s | 0.43 m | 7 |
| 12 frames | 20 m/s | 0.33 m | 9 |
| 4 frames, `snap` instead of `in` | 44 m/s | 0.73 m | 3 |
| 4 frames, `linear` | 27 m/s | 0.45 m | 7 |
| 4 frames, **hips, chest and arm all start together** | **56 m/s** | **0.93 m** | **2** |

- Typical top hand or foot speed in our game-exported clips is about 27 m/s for basic attacks. **verified** (`first-pass/our-clips-measured.md`) So 4 to 6 frames is the natural zone. At 8 the metres still look fine, but no frame has a clear hit in it (see F3) and at 12 it is slow.
- When every part starts on the same frame, their speeds add up in one or two frames and the hand appears to teleport. The skill's own `slash` template does this: 0.86 m in one frame. Starting the hips 2 frames and the chest 1 frame early fixes it.
- Developers say the same. Jonathan Cooper (Uncharted, Assassin's Creed) lists "all elements start and arrive at the same time" as a beginner's mistake, wants the head and body to lead with the arm dragging behind, and says a punch over 2 frames is faster than over 5. **verified** (paraphrased from [S4]) Masataka Ishiguro's CEDEC 2025 talk builds good attacks on movement passed up from the feet, one part after the other. **verified** as a report of the talk [S8]

### F5. Turn-based and real-time games share the strike and differ in the wind-up

| Game or clip | Frames before the first hit | Mark |
|---|---|---|
| Fighting games, light / heavy | 4 to 6 / 8 to 15 | reported [S2] |
| Genshin Impact, sword, 13 characters | 13 (8 to 14) | reported [S3] |
| Genshin Impact, claymore, 15 characters | 25 (22 to 30) | reported [S3] |
| Star Rail **overworld** attack (real-time), 6 characters | 3 to 18 | verified, our clip marks |
| Star Rail **battle** basic (turn-based), same 6 | about 40 (26 to 64) | verified, our clip marks |
| Star Rail **battle** skill (turn-based), same 6 | about 63 (25 to 82) | verified, our clip marks |

Best proof: the *same six* Star Rail characters strike equally fast in both places (5 fast frames in battle, 4 in the overworld), but before it the hand is nearly still for about **22** frames in battle and only **2 to 3** in the overworld. **verified** (own measurement [M1], 38 and 14 strikes)

Why: in a real-time game the player waits for the button to do something, so the wind-up is cut to the bone and the weight is shown *after* the hit. In a turn-based game the button was pressed on a menu, nobody has to react, and the camera is watching. So the wind-up can be long enough to enjoy. **guess** for the reason; the numbers are measured.

What limits us is boredom, not reaction time. `docs/art/target.md` allows 1.6 to 1.8 s for a whole basic turn (96 to 108 frames, dash included) and 2.5 to 3.0 s for a heavy one (150 to 180). **verified** This is why our numbers are shorter than Star Rail's own basic clips (typical length 162 frames).

**Enemy attacks are different again:** the player should have time to see them coming. A designer who measured Dark Souls III suggests a readable enemy signal and attack of at least 340 ms (about 20 frames), 2 to 4 hitting frames, and an end pose of at least 170 ms (about 10 frames). **verified** as that writer's analysis, not FromSoftware's [S6] Cooper also wants longer wind-ups on enemies than on players. **verified** [S4]

### F6. The freeze at contact belongs to the game, and its numbers are at 30 a second

`content/presentation/feedback.tres` counts in **30ths of a second** (`feedback_library.gd:21`). The first-pass note compared these with ranges at 60, which made them look half as long as they are. **verified**

| Hit | In the file (30 fps) | At 60 fps |
|---|---|---|
| Light | 3 | **6** |
| Heavy | 6 | **12** |
| Critical | 8 | **16** |
| Kill | 10 | **20** |
| Ultimate | 8 | **16** |

- Guilty Gear uses 11 to 15 frames on normal hits and up to 31 on big counter hits. **reported** (`docs/research/results/10-…`) So our heavy, critical and kill values are normal.
- Genshin is much lighter: about 2 to 4 frames for a sword hit, 5 to 7 for a claymore. **reported** [S3], [S9] That fits fast real-time chains.
- Masahiro Sakurai's rules: both bodies freeze together, more damage freezes longer up to a limit, and long freezes suit few targets. **verified** (English translation of his column [S7])
- During the freeze the player stares at the **contact pose**. It has to be a strong pose, not an in-between.
- The three sheets `basic_melee`, `light_melee` and `heavy_melee.tres` hold the same beats, so the game adds no heaviness by itself: it comes from the clip and from the freeze. **verified**

### F7. Recovery: hold first, then go home

- Eric Williams: spend more frames savouring the end poses and fewer returning to the base pose. **verified** (paraphrased from [S5]) Cooper also wants strong poses held in the follow-through. **verified** [S4]
- A single frame of overshoot that then pulls back helps a strong stop, and even one frame of wind-up helps a fast attack, says Mariel Cartwright (Skullgirls). **verified** as a write-up of her talk [S10]
- In Genshin the last hit of a chain takes about twice as long to land as the first (sword 25 against 13 frames, claymore 41 against 25) and has the longest recovery. **reported** [S3] That is a cheap way to make a finisher feel final.

### F8. Corrections to what our files say

| Where | Says | What is true | Mark |
|---|---|---|---|
| The A-topic briefs | A recipe cannot set easing per key | It can: add the word at the end of the key, `[time, x, y, z, "in"]`. The word shapes the move that **arrives** at that key | verified (`docs/pipeline/authoring-animations.md`, `pose_lib.gd`) |
| `references/timing.md` | Strike with `in` or `snap` | Use `in` for a strike, `snap` for a body being hit | verified for the curve, **guess** for the look |
| `slash.json`, `punch.json` | Arrive at the wind-up with `inout` | `timing.md` itself says `out`, and `out` is readable 7 frames sooner in a 24-frame wind-up | verified |
| `slash.json` | All parts keyed on the same frames | Gives a 0.86 m one-frame hand jump. Offset them | verified |
| `first-pass/`, hit stop section | 3 to 10 frames | 6 to 20 at 60 fps | verified |
| `docs/art/target.md` | Heavy hit stop "2–3 frames" | The game uses 6 at 30 fps, twice that. The owner should pick one | verified |

## 3. Rules table

"Light" below is this project's **basic** attack (and quick skill hits). "Finisher" is the strongest ordinary move or the last hit of a chain, not an ultimate. "Lint" is `python3 tools/anim/lint_recipe.py <recipe.json> --moment basic|light|heavy`. "Measure" is `tools/anim/measure_clips.gd`.

### 3a. Frame counts for player attacks

The ranges are **guesses** built on the evidence named in the source column. The three bold values together are tested: they build, and pass lint and `qa_library.gd` without a FAIL.

| Rule (an instruction) | Numbers (frames at 60 fps) | Which moves | How to check it | Source | Mark |
|---|---|---|---|---|---|
| Reach the wind-up pose, arriving with `out` | Light 14-20 (**16**); heavy 20-30 (**26**); finisher 28-36 (**34**) | Player attacks | Script: the key's time × 60. Eye: pose is clear before the strike | F3, F5 | guess |
| Then wait in that pose | Light 4-8 (**6**); heavy 10-18 (**14**); finisher 16-26 (**21**) | Player attacks | Lint warns if there is no wait | F2, F5 | guess |
| Strike from wind-up pose to contact pose, arriving with `in` | Light 3-5 (**4**); heavy 4-6 (**5**); finisher 4-6 (**5**). Never above 8 (enemies: see 3c) | Player attacks | Measure: "Burst lasts" 3-7. Lint warns at 12 fast frames, fails at 16 | F2, F4 | guess, strongly supported |
| Put contact at the end of the strike key. This is also the frame the game uses for the hit | Contact at light 24-36 (**26**); heavy 36-54 (**45**); finisher 50-70 (**60**) | Player attacks | The clip's hit mark equals this frame, or is up to 3 frames later | F2, `cue_player.gd` | guess for the range; verified that the mark sets the hit |
| Do **not** add the freeze to the clip. The game adds it | Light 6; heavy 12; critical 16; kill 20 | All hits | No repeated key at contact in the recipe | F6 | verified |
| Carry on past contact in the same direction, arriving with `out` | Light 5-8 (**7**); heavy 8-12 (**9**); finisher 10-14 (**12**) | All attacks | Lint warns if the clip has no hold after the strike. Eye: the arm does not stop dead | F2 | guess |
| Make the follow-through big enough | Half to three quarters of the strike's angle for the arm: a 100° strike goes on 50-70° | Swings. Use 5-15° for a stab or a block that stops | Script: compare the angles of the last two moves | [M2] | guess |
| Hold the end pose | Light 14-20 (**15**); heavy 24-36 (**28**); finisher 36-60 (**40**) | Player attacks | Measure: "Hold" | F7 | guess |
| Go home with `inout` | Light 24-30 (**26**); heavy 36-45 (**39**); finisher 40-50 (**40**) | Player attacks | Lint warns if the return is the fastest part | F3 | guess |
| Leave a few still frames at the end | 4-6 (**6**) | All one-shot moves | Lint checks that the end matches the start (5°, 0.1 m) | our templates | guess |
| Keep the whole clip inside the budget | Light 72-90 (**80**); heavy 110-145 (**127**); finisher 145-165 (**158**), plus the freeze | Player attacks | Clip length × 60 + freeze: at most 96, 160 and 180 | `target.md` | guess |

### 3b. Speed inside the move

| Rule (an instruction) | Numbers | Which moves | How to check it | Source | Mark |
|---|---|---|---|---|---|
| Use these ease words: wind-up `out`, wait `inout`, strike `in`, follow-through `out`, held pose `inout`, home `inout` | One word on every key | All attacks | Read the recipe | F3 | verified for the curves |
| Never use `snap` for a player's strike | `snap` covers 82 % of a 4-frame move on frame 1 | Player and enemy strikes | Read the recipe | F3, F4 | verified for the curve |
| Start the hips and feet first, then the back and chest, then the arm | Hips and feet 2 frames early, spine and chest 1 frame early, on the wind-up, strike-start and contact keys | All attacks | Measure: "Order" reads +0, +1, +2, not +0, +0, +0 | F4, [S4], [S8] | verified for the effect; guess for the exact 2 and 1 |
| On the way home, let the arms and head arrive later | Upper arm +2, forearm +3, hand and head +4 frames | All attacks | Read the recipe | first pass, A06 | guess |
| Limit the biggest hand step in one frame | 0.35-0.60 m; look again above 0.70 m | Attacks without a teleport effect | Measure: "Hand m" | F4, clip medians | guess |
| Turn each big joint enough on the fastest frame | Upper arm 25-60° in one frame | All attacks | Lint warns under 20° and at 80°, fails under 10° and at 108° | lint, F4 | verified limits; guess for the range |
| Do not freeze the held pose completely | Drift 1-2° in total over back and head across the hold | Holds longer than 12 frames | Compare the two hold keys | `first-pass/jank-and-fixes.md` | guess |
| Write one ease word at least if you want a true hold | Without any, a repeated 40° key drifts to 44° | Every recipe | Read the recipe | `pose_lib.gd` | verified |

### 3c. Other moves

| Rule (an instruction) | Numbers (frames at 60 fps) | Which moves | How to check it | Source | Mark |
|---|---|---|---|---|---|
| React at once: no wind-up | Jolt pose on frame 4 (light) or 5 (heavy), `snap` | Hit reactions | Lint warns if the hit starts after frame 4, fails after 10 | `timing.md`; our clips jolt for 3-4 frames from frame 0 | verified |
| Stay hurt, then recover slowly | Light: still 12, home 45. Heavy: still 22, home about 100 | Hit reactions (more in C03) | Lint wants at least 10 frames of settling | `timing.md`, our clips (95 and 130 frames long) | reported |
| Space hits so each one can be read | 12-24 frames between contacts, never below 8. Make the last gap 1.5-2 times longer | Multi-hit moves | Subtract the hit marks | F7; our clips range from 8 to 102 | guess |
| Freeze less on early hits than on the last | Light value (6) for early hits, heavy (12) for the last | Multi-hit moves | Watch the move | F6, [S7], [S11] | guess |
| Give **enemy** clips a different shape: early wind-up, long wait, slower strike | Wind-up pose by frame 18, strike starts at 53, contact at 62 | Enemies on the shared enemy sheets | Frame of the hit mark: 55 or later, with the wind-up pose at least 37 frames before it | below | verified by calculation; builds and passes lint |

**Why enemies differ.** For enemies the game speeds the clip up, by as much as 2.2 times, so that contact always lands on frame 32 (`fit_clip = true` in the `enemy_*.tres` sheets). We recalculated what the player sees. **verified** (calculation [M4], not watched in the running game)

| Clip | Wind-up pose seen at | Strike seen | Verdict |
|---|---|---|---|
| `slash` template (23 / 33 / 37) | frame 26 | frames 30-32, under 2 frames | Too late to read, too fast to see |
| Enemy shape (18 / 53 / 62) | from the first frame | frames 28-32, 4 frames | Readable |

To build it, use the recipe in section 5 with these frames: wind-up 18, wait 53, contact 62, follow-through 70, end of hold 84, home 110, end 116.

`flame_reaver` has its own slower sheets (contact at 72 to 96), so this shape is not needed there.

## 4. Symptoms table

| What looks wrong | Likely cause | Fix |
|---|---|---|
| Floaty: nothing feels strong | Strike lasts 8 frames or more, or uses `inout` or `linear` | 4-5 frames with `in` |
| Floaty although the strike is short | The wind-up drifts into the strike with no wait | Two wind-up keys, 6 or more frames apart |
| The arm teleports | All parts start on the same frame, or the strike uses `snap` | Hips 2 and chest 1 frame early, ease `in` |
| Fast but weak | The body has stopped and only the arm moves, or hips and arm hit together | Hips lead, and are nearly done when the arm is fastest (Dyabin [S12]) |
| The hit is a dead stop, like hitting a wall | Follow-through too small or missing | Go on 50-70° over 7-12 frames, `out` |
| You cannot tell a heavy hit from a light one | Someone slowed the strike down instead | Keep 5 frames. Add wait, held pose and return |
| The wind-up is not noticed | It arrives with `inout` or `in`, or the blend from the clip before hides it | Use `out`; keep the key pose clear of the first blend frames (Delannoy [S13], A09) |
| Snappy in the preview, sluggish in battle | Freeze put in the clip **and** added by the game | Delete the repeated contact key |
| The end pose looks like a paused video | Two identical hold keys for longer than 12 frames | Drift 1-2° on back and head |
| The character jerks out of the held pose | The home key uses `out` | `inout` |
| The return draws more attention than the attack | Return shorter than about 24 frames | 24-45 frames with `inout` |
| An enemy hit comes out of nowhere | Player-shaped clip, sped up by the game | Use the enemy shape (3c) |
| A light attack feels slow in play | The whole clip is too long, not the strike | Shorten wait, hold and return first. Never the wind-up below 14 or the held pose below 10 |
| Everything is half or double the length you asked for | 30 and 60 frames mixed up | Recipes use seconds. `.tres` sheets use 30ths |

## 5. Worked example: one slash at three strengths

The poses are those of the skill's `slash` template. Only the times, the ease words and two small angles change (right hand follow-through 60° instead of 80°, which lint flags, and a slight drift in the hold). **verified:** built on Mydei with `build_library.gd`; lint gives 0 FAIL and 0 WARN; `qa_library.gd` gives 0 FAIL, with a "very fast move" note that the `slash` template gets too.

| Key pose | What the body does | Ease | Light | Heavy | Finisher |
|---|---|---|---|---|---|
| Stand | Relaxed stance | | 0 | 0 | 0 |
| Wind-up | Right arm up and back, elbow bent 65°, hips turned 22° away and moved 9 cm back | `out` | 16 | 26 | 34 |
| Wait | Same pose, creeping 3-4° further | `inout` | 22 | 40 | 55 |
| **Contact** | Arm nearly straight, across the front; hips have turned 28° and moved about 20 cm forward and 4 cm down; the game freezes here | `in` | **26** | **45** | **60** |
| Follow-through | Arm past the body, down and across; hips turn 14° more | `out` | 33 | 54 | 72 |
| End of the hold | Same pose with a slight drift | `inout` | 48 | 82 | 112 |
| Home | Standing; arms, hands and head come 2-4 frames later | `inout` | 74 | 121 | 152 |
| End | Still | | 80 | 127 | 158 |
| *Clip length* | | | *1.33 s* | *2.12 s* | *2.63 s* |
| *Freeze added by the game* | | | *6* | *12* | *16-20* |
| *On screen* | | | *1.43 s* | *2.32 s* | *2.9-3.0 s* |

The strike is 4, 5 and 5 frames. Everything else grows. Hips and feet use the wind-up, wait and contact frames minus 2, spine and chest minus 1.

**What the tools measured**

| Clip | Top hand speed | Biggest one-frame hand jump | Fast frames | Order hips, chest, arm |
|---|---|---|---|---|
| `slash` template | 51 m/s | 0.86 m | 3 | +0, +0, +0 |
| Light | 36 m/s | 0.60 m | 5 | +0, +1, +2 |
| Heavy | 32 m/s | 0.53 m | 5 | +0, +1, +2 |
| Finisher | 31 m/s | 0.52 m | 5 | +0, +1, +2 |

**The heavy recipe, complete.** Save it as `tools/anim/recipes/A03Heavy.json`. For another strength, change the times by the table above; keep the 2 and 1 frame leads.

```json
{
 "name":"A03Heavy",
 "length":2.1167,
 "loop":false,
 "hold_end":false,
 "interp":"eased",
 "side":"right",
 "base":"stance_relaxed",
 "keys":{
  "Hips_pos":[[0.4,-0.02,-0.06,-0.08,"out"],[0.6333,-0.02,-0.07,-0.09,"inout"],[0.7167,0,-0.11,0.12,"in"],[0.9,0.02,-0.14,0.15,"out"],[1.3667,0.02,-0.14,0.15,"inout"],[2.0167,0,-0.012,0,"inout"]],
  "Hips":[[0.4,0,-22,0,"out"],[0.6333,0,-22,0,"inout"],[0.7167,4,6,0,"in"],[0.9,5,20,0,"out"],[1.3667,5,20,0,"inout"],[2.0167,0,0,0,"inout"]],
  "Spine":[[0.4167,-2.1,-9.1,0.0,"out"],[0.65,-2.4,-10.5,0.0,"inout"],[0.7333,3.5,4.2,0.0,"in"],[0.9,4.9,10.5,0.0,"out"],[1.3667,5.5,10.5,0.0,"inout"],[2.0167,2,0,0,"inout"]],
  "Chest":[[0.4167,-2.1,-9.1,0.0,"out"],[0.65,-2.4,-10.5,0.0,"inout"],[0.7333,3.5,4.2,0.0,"in"],[0.9,4.9,10.5,0.0,"out"],[1.3667,5.5,10.5,0.0,"inout"],[2.0167,1,0,0,"inout"]],
  "UpperChest":[[0.4167,-1.8,-7.8,0.0,"out"],[0.65,-2.1,-9.0,0.0,"inout"],[0.7333,3.0,3.6,0.0,"in"],[0.9,4.2,9.0,0.0,"out"],[1.3667,4.2,9.0,0.0,"inout"],[2.0167,0,0,0,"inout"]],
  "Neck":[[0.4333,0.0,22.0,0.0,"out"],[0.6667,0.0,25.0,0.0,"inout"],[0.75,-2.0,-8.0,0.0,"in"],[0.9,0.0,-22.0,0.0,"out"],[1.3667,0.0,-22.0,0.0,"inout"],[2.0833,-2,0,0,"inout"]],
  "Head":[[0.4333,0.0,22.0,0.0,"out"],[0.6667,0.0,25.0,0.0,"inout"],[0.75,-2.0,-8.0,0.0,"in"],[0.9,0.0,-22.0,0.0,"out"],[1.3667,0.6,-22.0,0.0,"inout"],[2.0833,-1,0,0,"inout"]],
  "L_UpperArm":[[0.4333,-42,0,-48,"out"],[0.6667,-42,0,-48,"inout"],[0.75,5,0,-44,"in"],[0.9,18,0,-40,"out"],[1.3667,18,0,-40,"inout"],[2.05,-4,0,-54,"inout"]],
  "L_LowerArm":[[0.4333,-38,0,0,"out"],[0.6667,-38,0,0,"inout"],[0.75,-32,0,0,"in"],[0.9,-32,0,0,"out"],[1.3667,-32,0,0,"inout"],[2.0667,-16,0,0,"inout"]],
  "L_curl":[[0.4333,0.3,"out"],[0.6667,0.3,"inout"],[0.75,0.3,"in"],[0.9,0.3,"out"],[1.3667,0.3,"inout"],[2.0167,0.25,"inout"]],
  "L_FootPos":[[0.4,0.06,0,0.08,"out"],[0.6333,0.06,0,0.08,"inout"],[0.7167,0.1,0,0.2,"in"],[0.9,0.1,0,0.2,"out"],[1.3667,0.1,0,0.2,"inout"],[2.0167,0,0,0,"inout"]],
  "L_Foot":[[0.4,0,-5,0,"out"],[0.6333,0,-5,0,"inout"],[0.7167,0,0,0,"in"],[0.9,0,0,0,"out"],[1.3667,0,0,0,"inout"],[2.0167,0,0,0,"inout"]],
  "R_Shoulder":[[0.4333,0,0,-10,"out"],[0.6667,0,0,-10,"inout"],[0.75,0,14,0,"in"],[0.9,0,14,0,"out"],[1.3667,0,14,0,"inout"],[2.0167,0,0,5,"inout"]],
  "R_UpperArm":[[0.4333,-22,0,-70,"out"],[0.6667,-25,0,-74,"inout"],[0.75,-22,74,0,"in"],[0.9,34,108,0,"out"],[1.3667,34,108,0,"inout"],[2.05,-4,0,54,"inout"]],
  "R_LowerArm":[[0.4333,-65,0,0,"out"],[0.6667,-65,0,0,"inout"],[0.75,-6,0,0,"in"],[0.9,-14,0,0,"out"],[1.3667,-14,0,0,"inout"],[2.0667,-16,0,0,"inout"]],
  "R_Hand":[[0.4333,-20,0,0,"out"],[0.6667,-20,0,0,"inout"],[0.75,0,0,45,"in"],[0.9,0,0,60,"out"],[1.3667,0,0,60,"inout"],[2.0833,0,0,0,"inout"]],
  "R_curl":[[0.4333,1.0,"out"],[0.6667,1.0,"inout"],[0.75,1.0,"in"],[0.9,1.0,"out"],[1.3667,1.0,"inout"],[2.0167,0.25,"inout"]],
  "R_FootPos":[[0.4,-0.04,0,-0.16,"out"],[0.6333,-0.04,0,-0.16,"inout"],[0.7167,-0.04,0,-0.14,"in"],[0.9,-0.04,0,-0.14,"out"],[1.3667,-0.04,0,-0.14,"inout"],[2.0167,0,0,0,"inout"]],
  "R_Foot":[[0.4,0,-30,0,"out"],[0.6333,0,-30,0,"inout"],[0.7167,0,-25,0,"in"],[0.9,0,-25,0,"out"],[1.3667,0,-25,0,"inout"],[2.0167,0,0,0,"inout"]]
 }
}
```

**Changing any other recipe the same way**

1. Write the frames you want from table 3a. Divide by 60 to get seconds.
2. Give each body part six keys: wind-up, wait, contact, follow-through, end of hold, home.
3. End each key with its ease word: `out`, `inout`, `in`, `out`, `inout`, `inout`.
4. Take 0.0333 s off the first three keys of `Hips`, `Hips_pos` and the feet, and 0.0167 s off those of `Spine`, `Chest` and `UpperChest`.
5. Add 0.03 to 0.07 s to the home key of arms, hands, neck and head.
6. Run lint, build, then measure. Look at "Burst lasts" (3-7), "Hand m" (0.35-0.60) and "Order" (not all zero).
7. Look at the picture strip. The numbers can pass while the pose is poor (A05).

If you join real clips instead (the skill's usual route), do not re-time the strike: a game or motion-capture strike already has good spacing. Cut wait, hold and return, or play them faster, and keep the 10 frames around the hit at normal speed. Speeding up or slowing down is least noticed where the clip already moves, not where it is still (Delannoy [S13], **verified**). The 10 frames are a **guess** from F2.

## 6. What is unknown or disputed

- **No player has judged these numbers.** We measured the clips and looked at a still picture strip of the heavy one. Nobody has compared the clips in a running battle. The first real test should be: play Light, Heavy and Finisher next to the current moves with the game's freeze on.
- **HoYoverse's own frame targets were not found.** The Star Rail numbers are our measurements of exported clips. Genshin's are community counts.
- **The fastest frame and the contact frame.** Star Rail puts the hit about 3 frames *after* the fastest frame. Our recipes put it *on* the fastest frame, because the `in` curve ends there and the game then freezes the pose. Both can look right; we did not compare them side by side. The hit marks were set by hand or by a tool, so 3 may be off by a frame or two.
- **How short may a strike be?** Cooper's example of a faster punch takes 2 frames instead of 5. Star Rail's middle half runs from 3 to 12. Below 3 our rig jumps 0.7 m or more per frame, which needs a smear or a trail (A04, D05).
- **Smooth or stepped frames.** Guilty Gear Xrd's team turned smooth in-betweens *off* and posed every frame by hand, because smoothness looked "more 3D". **verified** (Junya Motomura's own GDC 2015 slides [S14]; no frame counts per phase in the pages we read). Star Rail's clips in our library move smoothly. Our curves are for smooth motion. With stepped motion the eases do nothing, so see A07 first.
- **How long the freeze should be.** `target.md` asks for 2-3 frames on heavy blows; the game uses 6 (at 30 fps). Published games run from about 2 to 31 at 60 fps. It is a matter of style.
- **Whether hips-first order is needed.** The first pass found no steady hips-to-hand order in Star Rail clips. We recommend it because it removes the one-frame jump in recipes and because developers advise it, not because Star Rail always does it.
- **The enemy result is calculated,** from the rules in `cue_player.gd`, not watched in the game.
- **One rig, one move.** The build test used a sword-arm slash on Mydei. Kicks, punches, casts and very small or large bodies may need other angles.
- **Not opened:** Dustloop (our access is blocked, so its Guilty Gear pages were not used), CGWORLD's 2025 Arc System Works article (it did not load), and a public Star Rail data mirror (rate limit). Web search was switched off for this account, so sources were found by going to known official pages and following their links. Good talks may have been missed, above all Chinese and Japanese ones.

**Where to look next:** A01 (stiffness), A02 (the 12 principles), A04 (showing speed), A05 (poses), A06 (overlap and settle), A07 (stepped or smooth), A08 (weight), A09 (joining clips), C01 to C03 (each kind of move).

## 7. Sources

All opened on 2026-12-23. "verified" means the original page was read; "reported" means someone else collected the data.

**Outside sources**

| Id | Source | Used for | Mark |
|---|---|---|---|
| S1 | Capcom, *Street Fighter 6*, Ryu frame data: https://www.streetfighter.com/6/character/ryu/frame | F1 | verified |
| S2 | FAT (Frame Assistant Tool) data files, `src/js/constants/framedata/`: https://github.com/D4RKONION/FAT . Medians are ours, over ground attacks with plain numbers. Some entries are alternate states of one character | F1, F5 | reported |
| S3 | gcsim, Genshin Impact simulator, `internal/characters/<name>/attack.go`: https://github.com/genshinsim/gcsim . Medians are ours, 42 characters | F5, F6, F7 | reported |
| S4 | Jonathan Cooper, "The 12 Principles of Animation in Video Games", 13 May 2019: https://www.gamedeveloper.com/production/the-12-principles-of-animation-in-video-games | F4, F5, F7 | verified |
| S5 | Eric Williams, on Derek Daniels' site, "Attack animations, part 1": https://www.derekdaniels.com/attack-animations-part-1 | F3, F7 | verified |
| S6 | Jerry Zhang, "Anatomy of an Enemy Attack in Dark Souls 3": https://www.gamedeveloper.com/game-platforms/anatomy-of-an-enemy-attack-in-dark-souls-3 | F5 | verified (the writer's own analysis) |
| S7 | Masahiro Sakurai, Famitsu column vol. 490, "Thoughts on Hitstop", translated by Source Gaming: https://sourcegaming.info/2015/11/11/thoughts-on-hitstop-sakurais-famitsu-column-vol-490-1/ | F6 | verified (translation) |
| S8 | 4Gamer, report on Masataka Ishiguro's CEDEC 2025 talk (Japanese): https://www.4gamer.net/games/991/G999104/20250728051/ | F4 | verified as a report. It gives no frame numbers |
| S9 | KeqingMains library, "Frames" and hitlag: https://library.keqingmains.com/combat-mechanics/frames | F6 | reported |
| S10 | 80 Level, "Tips on Making Fluid and Powerful Animations" (Mariel Cartwright's GDC 2014 talk): https://80.lv/articles/tips-on-making-fluid-and-powerful-animations | F7 | verified as a write-up |
| S11 | SmashWiki, "Hitlag": https://www.ssbwiki.com/Hitlag . Linking hits of a chain freeze much less than the last | 3c | reported |
| S12 | Evgeny Dyabin, 80 Level, 10 December 2021, on strikes: https://80.lv/articles/separation-compensation-principle-in-strikes-animation | Section 4 | verified |
| S13 | JC Delannoy, "Common Mistakes in Game Animation", 6 October 2016: https://www.gamedeveloper.com/programming/common-mistakes-in-game-animation | Sections 4, 5 | verified |
| S14 | Junya Motomura (Arc System Works), GDC 2015 slides with notes, pages 26-29: https://media.gdcvault.com/gdc2015/presentations/Motomura_Junya_GuiltyGearXrd.pdf | Section 6 | verified |

Also read, with no usable phase numbers: 4Gamer on Guilty Gear Xrd (https://www.4gamer.net/games/216/G021678/20150317055/) and on CyberConnect2's limited animation (https://www.4gamer.net/games/074/G007477/20100215011/); a write-up of a Wuthering Waves talk (Chinese, https://www.taptap.cn/moment/813736610259534358), which says that moves that are too fast look weightless; GDKeys, "Anatomy of an Attack" (https://gdkeys.com/keys-to-combat-design-1-anatomy-of-an-attack/), whose frame counts are at **30** a second.

**This project's files** (commit `92c1846`, verified): `docs/pipeline/authoring-animations.md`, `tools/anim/pose_lib.gd`, `tools/anim/lint_recipe.py`, `.claude/skills/animate-moves/` (timing notes and templates), `content/presentation/*.tres`, `content/clip_marks/*.tres`, `feedback_library.gd`, `cue_player.gd`, `docs/art/target.md`, `first-pass/`, `docs/research/results/10` and `13`.

**Our own tests** (scripts, data and recipes are in the shared project files under `research/A03 timing and spacing/`; nothing in the game was changed)

| Id | Test | Limits |
|---|---|---|
| M1 | Hand speed around the hit marks in 59 battle and 14 overworld strikes (`hands.gd`, `hsr_strike_shape.py`) | Bone lengths approximate; 9 battle characters; marks set by hand or tool |
| M2 | Ease words, frame by frame (`ease_test.py`) | Arithmetic only |
| M3 | 17 variants of the heavy example built and measured in Godot 4.8 (`make_examples.py`, `make_sweep.py`) | One model, one move |
| M4 | Enemy clip speed-up (`enemy_warp.py`) | Re-calculation of the game's rule, not a recording |
