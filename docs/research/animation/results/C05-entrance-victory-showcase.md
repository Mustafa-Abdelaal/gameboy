# C05: Entrance, victory, defeat and showcase poses

Researched and tested on 2026-12-23 against commit `b2f03e0`. Outside sources were opened on that date. **Every frame number is at 60 frames per second.** Seconds = frames ÷ 60.

## 1. Read this first

1. **The answer:** these moments show who a character is through **one held pose** and the **pace of the way into it**, not through a lot of movement. Build each one as three beats: a short **lead-in** (a dip, a step, an exhale), **one pose** that only this character would strike, and a **moving hold** (the body drifts by a few degrees in total while hair and cloth keep swinging). A calm character gets there slowly and does little. A bold one gets there fast and wide. A cheerful one bounces and overshoots. Kabuki's *mie*, Chinese opera's *liàngxiàng*, Persona's "move, stop dead, pose" and every fighting game's win pose all work this way.
2. **How sure:** sure about the three-beat shape and the moving hold. Several animation teachers say so, and the project's own Star Rail clips measure that way. Sure about this game's timing limits, because I read them in its code and settings. **Not sure** about frame counts in other games. No studio publishes entrance or victory timings, and video could not be studied here. The lengths below are this game's own limits plus measured clips, and the personality table is my judgement built on published examples.
3. **Try first:** make the victory pose stay up while the result panel is open. Today `play_moment(&"victory")` queues the idle clip after the victory clip ends (`game/battle/combatant_view.gd`, `_play_clip`), so the shared 84-frame `Victory` recipe falls back to idle about a third of a second after the panel appears at frame 60. Either give victory a `victory_loop` that is queued after it, as `begin_ready` already does with `ready` and `ready_loop`, or skip the idle queue for victory. This needs a small code change. Section 5 has two victory recipes that are ready for it.

**Marks.** **verified** = I read the original page, file or code, or ran the test myself (then it says *measured* or *tested*). **reported** = someone else says so, or a wiki or press report does. **guess** = my judgement; test it. Codes such as S3 and M1 are listed in section 7.

**What other reports own.** Holds after attacks, *kime* and *tame*: B10 and B11. Poses, outline and the battle camera: A05. Idles and breathing: A10. Joining clips: A09. Death as a hit reaction, knockdown and stagger: C03. This report owns *entrance, victory, defeat-as-a-showcase, and standby or showcase poses*: their structure and length, holding the last pose, and how to vary them by personality.

## 2. Findings

### 2.1 Words used here

| Word | Meaning |
|---|---|
| **Frame** | One picture out of 60 in a second |
| **Pose** | The whole body's position at one moment |
| **Entrance** | The clip a fighter plays when the battle starts or when a boss arrives (`entrance` moment) |
| **Victory** | The clip the surviving heroes play when the last wave dies (`victory` moment) |
| **Defeat** | The clip a fighter plays when its HP reaches 0 (`defeat` moment; C03 covers the fall itself) |
| **Showcase or standby pose** | A pose for being looked at outside a fight: a team screen, a character page, the workshop. Star Rail calls its version `TeamStandBy` |
| **Lead-in** | The short movement that leads into the pose: a dip, a step, a breath out |
| **Hold** | Staying in a pose on purpose. A **frozen hold** does not move at all. A **moving hold** drifts very slowly, so the picture never looks paused |
| **Overshoot** | Going a little past the pose and coming back, so the stop is soft |
| ***Mie*** (見得) | Kabuki: a strong pose the actor strikes, then freezes for a moment, at the peak of the emotion |
| ***Liàngxiàng*** (亮相) | Chinese opera: a held pose an actor strikes when entering or leaving the stage |
| **Ease word** | A word on a recipe key that sets how the move arrives at it: `in`, `out`, `inout`, `snap`, `over` (overshoot), `hold`, `linear` (`docs/pipeline/authoring-animations.md`) |
| **Lint** | `python3 tools/anim/lint_recipe.py <recipe.json> --moment <moment>`, our recipe checker |

### 2.2 How this game plays these moments today

All of this was read in the code and settings, not watched in Godot. **verified** (code read [M2])

- **Opening of the first wave:** enemies play `entrance` at 0 s, the first hero at **1.25 s (frame 75)**, each next hero **0.12 s (7 frames)** later, and the HUD starts to slide on at **2.9 s (frame 174)** (`content/presentation/battle_presentation.tres`). So with four heroes the last one starts at about frame 97 and has **77 frames** before the HUD arrives. With one hero there are 99 frames. A skipped opening jumps every fighter straight to idle (`skip_opening`, `settle()`).
- **A boss in a later wave** plays `entrance` under its own camera move (`boss_arrival`), with boss music and the boss bar. Nothing else waits on it except the camera move.
- **Victory:** the music stops, the jingle plays, the HUD goes, every living front-row hero plays `victory`, the camera plays `victory_pose`, and the result panel opens **1.0 s (frame 60)** later (`camera_rig.tres`, `victory_panel_delay = 1.0`). The camera also slides sideways during that second to leave room for the panel.
- **After any moment clip** (`play_moment`), the clip is set not to loop and **the idle clip is queued behind it** (`_play_clip`). So a victory clip shorter than the time the panel stays open always ends in idle on screen.
- **Star Rail heroes have no entrance or victory clip**, so the importer borrows one: `entrance` = `Skill01_Ready` (picking up the weapon at the start of a turn), `victory` = `TeamStandBy` (a still standby loop) (`content/clip_marks/hsr_guess_limits.tres`, `borrowed_moment_keys`). Star Rail heroes therefore do not celebrate at all.
- **Defeat:** a hero stays down, an enemy's body dissolves after its death clip; the hold is at least `defeat_duration = 0.6 s` (`combatant_view.gd`, `play_defeat`).

### 2.3 What the project's own clips measure

Measured with `C05-scripts/moments.py` on the imported libraries [M1]; "moving" means the fastest main body bone turns more than 0.5° a frame. **verified** (measured)

| Clip group | Clips | Length (frames) | Moving until | Still at the end | Top body speed (°/frame) | Notes |
|---|---|---|---|---|---|---|
| Star Rail `Skill01_Ready` (borrowed entrance) | 5 heroes | 80 to 200 | 40 to 89 | 1 to 150 | 4 to 12 | Calm: no fast part |
| Star Rail enemy `Appear` | 3 enemies | 92 to 210 | 92 to 207 | 0 to 11 | 6 to 29 | Enemies arrive with more motion than heroes |
| Star Rail `StandBy`, `TeamStandBy` (idle, standby) | 6 heroes, 12 clips | 100 to 140, loops | never | all | 0.1 to 0.2 | Chest drifts **1.0 to 2.9°** per loop; hair and cloth keep moving |
| Star Rail `Die` (defeat) | 6 heroes | 86 to 120 | 84 to 120 | 0 to 20 | 18 to 73 | Hips drop from about 1.03 m to 0.31 to 0.35 m |
| Star Rail `Die_Loop` (lying down) | 3 heroes | 120 to 135, loops | never | all | 0.2 to 0.4 | Chest drifts **0.8 to 2.9°** per loop: even lying down they breathe |
| Gintoki `HSR_Show_BladeLevel` (a showcase) | 1 | 270 | 184 | 86 | 47 | A 3-second action, then a long hold with 2.8° of chest drift |
| Mixamo-style `Victory Idle` (stock) | 3 | 100 to 112 | to the end | 0 | 16 to 20 | They move all the way to the end: there is no pose to hold |
| Mixamo-style `Entry` (stock) | 1 | 622 | to the end | 0 | 6.6 | A 10-second walk-on, far too long for our opening |
| Our recipe `Victory` (as built on Welt) | 1 | 84 | 48 | 36 | 3 | |
| Our recipe `SonicVictory` | 1 | 72 | 36 | 36 | 1.1 | Frozen hold: 0.0° drift after it settles [M3] |

What this shows:

- **F1. Star Rail keeps heroes calm and enemies busy.** Hero ready clips peak at 4 to 12° a frame; enemy arrivals reach 29. Earlier reports found the same calm entrances (B01, B03). **verified** (measured)
- **F2. A still pose in Star Rail is never frozen.** Every standby and lying-down loop keeps the fastest body bone at or under 0.4° a frame, yet the chest drifts 0.8 to 2.9° over each loop of 1.7 to 2.3 seconds, and hair and cloth keep swinging. That is a moving hold. B01 measured the same 0.1 to 0.3° a frame in attack holds. **verified** (measured)
- **F3. Stock victory clips have no hold.** The three Mixamo-style victory clips are still moving on their last frame (16 to 20° a frame at their top). Played once and followed by idle, as our game does, they never show a pose to remember. **verified** (measured); that this reads as weaker is a **guess**.

### 2.4 What other games and teachers say

**F4. One strong pose at the peak, then freeze.** In kabuki the *mie* is "a powerful and emotional pose struck by an actor, who then freezes for a moment", used at the most important moment of a scene, with the eyes opened as wide as possible (crossed for an angry character) [S3]. **verified** (read). Genshin's animators borrowed the Chinese opera *liàngxiàng*, a held pose struck on entering or leaving the stage, and made the start and end of Yun Jin's attack chain her "entrance and exit" (B02, F2). **reported**. Atlus built Persona 5 on "a character moves and then stops dead and shows off with a pose" (B10, F1). **verified** in B10.

**F5. A hold must be alive, but only just.** Shawn Kelly (Animation Mentor) calls the moving hold "a way to have your character hold a key pose for a long time without looking dead". His tools: overshoot the pose and come back "maybe even just a couple frames after", ease in instead of slamming to a stop, keep the eyes alive, and add "tiny chest rotations that feel… like breaths". He gives no numbers [S1]. **verified** (read)

**F6. How long a held pose needs.** Brian Lemay's timing notes (for 24 frames a second): "Never hold a character for 2 - 5 frames"; 6 frames "would be the absolute minimum"; "12 frames (1/2 second) is just about enough for a facial expression to register"; 16 to 18 frames is better when the scene allows; a second or more is usually too long outside comedy [S2]. **verified** (read). At 60 frames a second that is 15 frames at the least, 30 for a face to read, and 40 to 45 for comfort. These are for film shots that cut away; our victory pose stays on screen under the panel, so it needs a moving hold, not a cut (**guess**).

**F7. Fighting games end on a held pose, slowly posed.** In Guilty Gear Strive (fan dump of the game's scripts, measured in B08) entrances and win poses change pose about 13 times a second against about 22 for attacks, and most of them end on a pose held until the game moves on: 32 of 40 win states, 20 of 80 entrance states, 14 of 20 defeats (B08 R10, R11). **reported** (B08 measured a fan dump)

**F8. Long and showy only where nothing waits.** Punishing: Gray Raven's 2026 build has a median entrance (`Born`) of 5.35 s and victory (`Win`) of 5.7 s, and its later characters have longer ones than its first (B06, 2.9). **reported** (B06 measured). Our opening gives a hero about 1.3 s and our victory 1.0 s before the panel, so we cannot copy those lengths.

**F9. Several poses, chosen at random or by the player.** Smash Bros. gives most fighters three victory poses picked at random, which the player can force with a button; the losers clap in a side window [S4]. **reported**. Street Fighter 6 has a separate pose for a perfect win, shown at Japan Expo 2022 [S8]. **reported**

**F10. Personality comes from the character's story and attitude, told in one gesture.** Published examples [S5][S6], all **reported** (fan wikis describing the games):

| Game | Character, attitude | Victory pose |
|---|---|---|
| Final Fantasy X | Auron, calm veteran | Rests his blade on the ground and adjusts his glasses |
| Final Fantasy X | Lulu, cool and composed | Bends down and dusts off her dress |
| Final Fantasy X | Wakka, brash | Thumb to himself, head thrown back, laughing |
| Final Fantasy X | Rikku, cheeky | Points at the beaten enemies and shrugs |
| Final Fantasy X | Yuna, polite | Gasps as if surprised, holds her staff level and bows |
| Final Fantasy X | Kimahri, silent | Sticks his spear into the ground |
| Smash Bros. Brawl | Snake, soldier | Crouches and reports "mission accomplished" on his radio |
| Smash Bros. Brawl | Meta Knight, aloof | Flings out his cape: "You have much yet to learn." |
| Smash Bros. Brawl | Sheik, quiet | Looks off into the distance |
| Smash Bros. Brawl | Peach, playful | Spins and waves to the screen |
| Smash Bros. Brawl | Wolf, contemptuous | Turns to the screen: "Weaklings, the bunch of you!" |

The pattern (**guess**, from the table): quiet characters do **one small, practical action** (adjust glasses, dust off, plant the spear) and stop; loud ones **address the viewer** (point, wave, turn to the screen); proud ones **turn away or look down on** the beaten side. Earlier reports add the body shape: an open body reads bold, a folded one timid, wide legs with folded arms skilled (A05 rule 18, A10 rule 17).

**F11. Small details carry personality.** SNK's lead animator Shunsuke Shimizu on The King of Fighters XV: motion ideas start from the character's setting, he proposes several patterns, and details "barely noticeable at a glance", such as eyelids opening and closing, "add a sense of humanity". He gave Amanda a gesture like brushing dirt off her jacket to show her teamwork with Iskra [S7]. **verified** (read). Sakurai, on Smash Bros. Brawl: a character's movement and its hidden speed and inertia values are often the source of its identity [S9]. **reported** (press report of the talk)

### 2.5 What this means for our moves

- **Entrance (heroes):** must end exactly on the idle pose, inside **77 frames** (four heroes) or **99** (one hero), so the HUD arrives over fighters that already stand still. It is the character's first impression, so one short pose beat is worth it; the walk-on or long show belongs only to a boss. **verified** for the limits; the advice is a **guess**.
- **Entrance (boss):** can be long and loud. It runs under its own camera move, so size it to that move, not to the opening's budget. **verified** (code); **guess** for the advice.
- **Victory:** reach the pose before frame 40 so it reads before the panel opens at 60, then a moving hold. Until the code keeps it up (section 1, try first), anything after the clip's end turns back into idle. **verified** for the timing; **guess** for frame 40.
- **Defeat:** C03 owns the fall. What this report adds: end on one pose that fits the character (a proud one falls to a knee and stays braced, a soft one crumples), and keep the chest drifting 1 to 3° per 2 seconds while the body lies there, as Star Rail does (F2). Our shared `Defeat` recipe reaches its last pose 2 frames before its end and then never moves (0.0° drift) [M3]. **verified** (measured); advice **guess**.
- **Showcase or standby:** the team screen and workshop can show a longer action (Gintoki's showcase moves for 3 s) but must end in a moving hold or a loop, like `TeamStandBy`. **verified** (measured); advice **guess**.

## 3. Rules table

| # | Rule | Numbers (60 fps) | Moves | How to check | Source | Mark |
|---|---|---|---|---|---|---|
| R1 | Build every one of these moments as lead-in, one pose, moving hold | Lead-in 10 to 25 frames, pose arrives eased `out` or `over`, hold the rest | Entrance, victory, defeat, showcase | Eye on the strip; `C05-scripts/measure.py`: "pose reached" | F4, F5, F7 | idea verified; frame ranges guess |
| R2 | Give one pose only, unique to the character; do not chain several poses | One pose key, repeated for the hold | Entrance, victory | Count distinct pose keys after the lead-in | F4, F10 | guess |
| R3 | End a hero's entrance exactly on the idle pose, inside the opening budget | ≤ 77 frames for four heroes, ≤ 99 for one; last frame within 5° of the stance | Hero entrance | Lint `--moment entrance` (checks the return); clip length | §2.2 [M2] | verified limit |
| R4 | Keep a hero's entrance calm | Arms under 12° a frame (lint's slow-moment limit); Star Rail ready clips 4 to 12 | Hero entrance | Lint `--moment entrance` | §2.3 [M1], lint | verified |
| R5 | Reach the victory pose before the panel | Pose reached by frame 40; the panel opens at frame 60 | Victory | `measure.py`: "pose reached" ≤ 40 | §2.2 [M2], F6 | 60 verified; 40 guess |
| R6 | Hold the final pose at least 30 frames, longer when nothing cuts away | ≥ 30 still frames (lint warns below); Lemay: 15 minimum, 30 for a face, 40+ comfortable | Victory, defeat, showcase | Lint `--moment victory`: end-hold warning | F6, lint | verified (source and lint) |
| R7 | Make the hold a moving hold, never frozen | Fastest body bone ≤ 0.3° a frame, but 1 to 3° of total drift per 2 s on chest, head or one arm | Victory, defeat, showcase, standby | `measure.py`: "drift after settle" between 1 and 3 per 120 frames | F2 [M1], F5, B01 | verified (measured) |
| R8 | Keep hair, cloth and the face moving during the hold | Springs on; blink or eye shift every 2 to 4 s | All holds | Eye | F2, F5, F11, B11 | measured for hair; blink timing guess |
| R9 | Land the pose with a soft stop | Ease `out`; `over` for lively characters; never `linear` or `hold` into the pose | All | Read the ease word on the pose key | F5 | verified (source) |
| R10 | Let the head arrive last | Head and neck pose keys 4 to 8 frames after the hips | Entrance, victory | Key times | A06 overlap; tested in `C05VictoryCalm` | guess |
| R11 | Turn the chest and head toward the battle camera in the pose | Back + neck about 35 to 40° toward the camera side (B10) | Victory, showcase | Eye from the battle camera | B10 | reported (B10 tested) |
| R12 | Pick tempo and size by personality | Table in §3.1 | Entrance, victory, defeat | Eye; top arm speed from `measure.py` | F10, F11, A05, A10 | guess |
| R13 | Give a victory 2 or 3 versions where you can, and pick at random | 2 to 3 per character | Victory | Count clips | F9 | reported |
| R14 | Keep the victory pose up while the panel is open | Victory one-shot, then a `victory_loop` built from the held pose | Victory | Code: what `play_moment(&"victory")` queues | §2.2 [M2] | verified problem; fix is a guess |
| R15 | Do not use a stock victory clip that is still moving on its last frame without adding a hold | Last 30 frames under 0.3° a frame | Victory | `moments.py`: `end_hold` ≥ 30 | F3 [M1] | verified (measured) |
| R16 | Keep long, loud arrivals for bosses | Boss: as long as its camera move; hero: R3 | Entrance | Compare with `boss_arrival` | §2.2, F8 | guess |
| R17 | A defeated hero lying still still breathes | Chest drift 0.8 to 2.9° per 2 s | Defeat hold | `moments.py` on the loop | F2 [M1] | verified (measured) |

### 3.1 By personality

Numbers are starting points (**guess**), built on F10, F11 and A05/A10's posture rules. "Pose rate" is how fast the lead-in goes: the top arm turn per frame.

| Type | Lead-in | Pose | Hold | Victory idea | Entrance idea | Defeat idea |
|---|---|---|---|---|---|---|
| Calm, stoic (Welt, Auron) | Slow: arms ≤ 5°/frame, pose by frame 35 to 45 | Small, practical action; body closed, weight on one leg | Drift only, 1 to 2° per 2 s | Lower the weapon, adjust a glove or glasses, look at the camera last | Ready the weapon with no wasted motion | Drops to one knee, braced on the weapon |
| Bold, proud (Wakka, Meta Knight) | Fast: arms 15 to 30°/frame, pose by frame 25 | Wide and open, chin up, chest at the camera | Drift 2 to 3°; cape or coat swinging | Thumb to chest, weapon on the shoulder | Lands or steps in, wide stance, chin up | Falls backward, arm still raised |
| Cheerful, cute (Peach, Rikku) | Dip then pop: `over` on the pose | Asymmetric, head tilted 8 to 12°, one hand up | Drift 2 to 3°; a small bounce in the hips is fine | Arm thrown up, wave or V-sign at the camera | Hop in, wave | Sits down hard, pouting |
| Cold, villain (Wolf, Sephiroth types) | Slow, then still | Turned partly away from the beaten side, looking down | Drift ≤ 1°; let cloth do the moving | Turns its back or looks over the shoulder | Walks in without hurry, head level | Refuses to fall: kneels, looks up |
| Earnest hero (Ike) | Medium: arms 10 to 15°/frame | Weapon forward, square to the camera | Drift 1 to 2° | Two clean weapon swings, then a ready guard | Grips the weapon two-handed | Falls forward, reaching |
| Shy, timid | Slow, small | Folded: arms close, shoulders in, head down 5 to 10° | Drift 1 to 2°, eyes move | Relieved exhale, hands together | Peeks, then steps forward | Curls up |
| Soldier, professional (Snake) | Medium, no flourish | Checks the area, weapon low | Drift 1° | Reports in, or scans left and right | Moves in, checks the line | Goes down covering the weak side |

## 4. Symptoms table

| What looks wrong | Likely cause | Fix |
|---|---|---|
| The hero celebrates, then sags back to idle under the result panel | `play_moment` queues idle after the victory clip (§2.2) | R14: queue a `victory_loop` of the held pose, or do not queue idle for victory |
| Star Rail heroes just stand there when the battle is won | Their `victory` is borrowed `TeamStandBy` (§2.2) | Give them a real victory recipe from §5 on top of the borrowed loop |
| The victory pose looks paused, like the game froze | Frozen hold: 0° drift (`SonicVictory` measures 0.0) | R7: 1 to 3° drift per 2 s on chest and head, springs on |
| The hold looks floaty or swimming | Drift too fast or on every bone | R7: under 0.3° a frame, on two or three bones only |
| The pose never reads; the clip feels like random fidgeting | No single pose (stock clips moving to the last frame), or several poses chained | R1, R2, R15 |
| The pose arrives with a hard thud | `linear` or `hold` ease into the pose | R9: `out`, or `over` for lively characters |
| The HUD slides on while a hero is still moving | Entrance too long for the opening | R3: ≤ 77 frames for four heroes |
| An entrance pops at its end | It does not end on the idle pose | R3; lint shows the parts that do not return |
| The entrance feels like an attack | Arms faster than 12° a frame | R4; keep speed for bosses (R16) |
| All characters celebrate the same way | One shared victory for the cast | R12, R13: one pose per personality, 2 or 3 versions |
| A defeated hero lies there like a prop | No drift after the fall (`Defeat` recipe: 0.0°) | R17 |
| The pose reads from the side but not from the battle camera | Pose built facing straight ahead | R11 |

## 5. Worked examples

Three recipes, written by `C05-scripts/make_recipes.py`, checked with lint and measured with `C05-scripts/measure.py` (the lint script's own curve maths, no Godot, no model) [M3]. All pass lint with 0 FAIL and 0 WARN. **None has been built on a model or watched in Godot.**

### 5.1 `C05EntranceBold`: a hero lands in, strikes a pose, and settles (75 frames)

Fits inside the four-hero opening budget of 77 frames (R3). Bold personality: wide arms, chin up, an overshoot into the pose.

| Beat | Frames | Key poses | Ease |
|---|---|---|---|
| Landing (clip starts already crouched; the appear effect hides the cut) | 0 | Hips 0.14 m low, back bent 16° forward, arms out to the sides for balance | |
| Absorb | 0 to 10 | Hips 0.16 m low, back 18° | `snap` |
| Rise into the pose | 10 to 28 | Hips back up, chest lifted (back -4°), head turned 14° and tilted 4°, right arm swept out to the side, left hand on the hip | `out` |
| Overshoot settles | 28 to 34 | Same pose | `over` |
| Held pose (moving hold) | 34 to 50 | Head drifts 1°, right arm 2° | |
| Back to the idle stance | 50 to 75 | The builder adds the return key | default `inout` |

Measured: top arm speed **6.8° a frame** (under the 12 of R4); longest still stretch **31 frames** in the middle; ends **0.0°** from the stance. **verified** (tested)

### 5.2 `C05VictoryCalm` and `C05VictoryCheerful`: two personalities, same frame plan (120 frames)

| Beat | Calm (frames) | Cheerful (frames) |
|---|---|---|
| Lead-in | 0 to 14: exhale, look down (back 6° forward, head 10° down) | 0 to 10: quick dip, hips 0.07 m down, right fist pulled in |
| Into the pose | 14 to 34 hips, 40 arms, 46 head: turn to the camera (head 12°), right hand up to the chest, left arm behind the back | 10 to 24: arm thrown up (upper arm to -100°), chest up; 24 to 30 overshoot (`over`) to -112°; 30 to 44 settle; head tilts 10° and arrives at 48 |
| Moving hold | to 120: chest -3 → -4°, head turn 12 → 13.5°, arm 0.5° (`linear`) | to 120: chest -6 → -7°, head 12 → 13°, arm 1° (`linear`) |
| `hold_end` | true | true |

Measured [M3]:

| | Top arm speed | Still for good from | Under 0.3°/frame from | Drift after that | End hold |
|---|---|---|---|---|---|
| `C05VictoryCalm` | 4.7°/frame | frame 28 | frame 34 | 2.9° over 86 frames | 92 frames |
| `C05VictoryCheerful` | 28.3°/frame | frame 33 | frame 38 | 1.9° over 82 frames | 87 frames |
| Shared `Victory` (today) | 15.0°/frame | frame 42 | frame 73 | 1.8° | 42 frames |
| Shared `SonicVictory` (today) | 5.9°/frame | frame 35 | frame 36 | **0.0°** (frozen) | 37 frames |

Both new recipes reach their pose before frame 40 (R5) and drift within R7. **verified** (tested). The cheerful one's first try used `snap` on the arm and reached 66° a frame, far above any victory clip measured (7 to 20); slowing it to `out` over 14 frames brought it to 28. **verified** (tested)

To try them: copy a recipe to `pipeline/<id>/recipes/` or `tools/anim/recipes/`, build as `docs/pipeline/authoring-animations.md` says, and map it to the `entrance` or `victory` moment. For the victory to stay up under the panel, the code change in R14 is needed first.

## 6. What is unknown or disputed

- **Frame counts in other games.** No studio I found publishes entrance or victory timings. Smash, Final Fantasy and Street Fighter sources describe poses, not frames. Video could not be studied here.
- **Star Rail itself.** It has no hero entrance or victory clip, so there is nothing of its own to copy for those two moments; its enemies' `Appear` clips are the nearest thing.
- **Whether sagging back to idle under the panel is visible.** The camera slides sideways and the panel covers part of the screen. I read the code but did not watch it.
- **Moving hold or frozen hold.** Star Rail drifts (F2). CyberConnect2 holds "everything that need not move" (B07), and fighting-game win poses end on a held drawing (F7). Our rule R7 follows Star Rail, because our camera stays on the pose for a long time.
- **Blinks.** Our models may not have face shapes to blink with (B03, B02), so R8's face part may not be possible yet on every model.
- **The personality table** is my judgement on published examples, not a measured rule.

## 7. Sources

Outside sources, opened 2026-12-23:

- **S1** Shawn Kelly, "Why All Animators Need to Master the Moving Hold", Animation Mentor blog. https://animationmentor.com/blog/why-all-animators-need-to-master-the-moving-hold (verified)
- **S2** Brian Lemay, "Timing", Animation School notes. https://brianlemay.com/Pages/animationschool/animation/lipsyncbook/timing.html (verified)
- **S3** "Mie (pose)", Wikipedia. https://en.wikipedia.org/wiki/Mie_(pose) (verified for what the article says)
- **S4** "Victory pose", SmashWiki. https://www.ssbwiki.com/Victory_pose (reported, fan wiki)
- **S5** "List of victory poses (SSBB)", SmashWiki. https://www.ssbwiki.com/List_of_victory_poses_(SSBB) (reported, fan wiki)
- **S6** "Final Fantasy X victory poses", Final Fantasy Wiki. https://finalfantasy.fandom.com/wiki/Final_Fantasy_X_victory_poses (reported, fan wiki)
- **S7** Interview with SNK lead animator Shunsuke Shimizu on The King of Fighters XV, Famitsu. https://www.famitsu.com/matome/kof-xv/interview06.html (verified, Japanese)
- **S8** "Street Fighter 6 to Feature Unique Poses for Perfect Wins", Wccftech, 14 July 2022. https://wccftech.com/street-fighter-6-to-feature-unique-poses-for-perfect-wins/amp/ (reported)
- **S9** "Best of GDC: Developing Super Smash Bros. Brawl", Game Developer. https://www.gamedeveloper.com/game-platforms/best-of-gdc-developing-i-super-smash-bros-brawl-i- (reported, press report of Sakurai's talk)

Earlier reports in this folder: A05, A06, A10, B01, B02, B03, B06, B07, B08, B10, B11 (each cited where used).

Our own measurements and reads:

- **M1** `C05-scripts/moments.py` on `assets/characters/*/*_imported.res`, `*_stock.res` and `welt_anims.res`; full output in `C05-scripts/measurements.txt`.
- **M2** Code and settings read: `game/battle/battle.gd` (`_start_opening`, `_enter`, `_boss_arrives`, `_victory_moment`), `game/battle/combatant_view.gd` (`play_moment`, `_play_clip`, `begin_ready`, `play_defeat`), `content/presentation/battle_presentation.tres`, `content/presentation/camera/camera_rig.tres`, `content/clip_marks/hsr_guess_limits.tres`, `content/shared_moves/catalog.tres`.
- **M3** `C05-scripts/make_recipes.py` (writes the three recipes), lint on each, and `C05-scripts/measure.py` on them and on the shared `Victory`, `SonicVictory` and `Defeat` recipes. Recipe curves only.
