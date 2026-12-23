# C01: basic attacks that are seen hundreds of times and never get old

Research date: 2026-12-23. Every web page in the source list was opened on that date. Every measurement and test was run on that date: repo files from `main` at commit `fdd7085`, Star Rail's battle data from TurnBasedGameData commit `9e0b4bda` (game version 4.8.0, 2026-12-23), and the official Godot 4.8-stable Linux build (`4.8.stable.official.6b1d9928d`), headless, in a throwaway copy of the project. All frame counts are at 60 frames per second (1 frame = 1/60 s, so 30 frames = 0.5 s).

## 1. Read this first

1. **The answer:** a basic attack stays fresh when it is **short, always the same, and lands its hit early**. In Star Rail's own battle data for 88 heroes, the first hit lands at a median of **23 % of the clip** (about frame 33, 0.55 s), and in 68 of 88 heroes the move is marked as finished on the last hit. The rest of the clip is a held pose and a calm way home. Variety goes **around** the body, not into it: Star Rail gives every hero one fixed basic clip and one fixed camera, and varies the voice line (90 of 91 heroes fire a voice event at the start of every basic) and the hit sound. The recipe for all four weapons is one rhythm: idle, wind-up, a short loaded wait, a 3 to 5 frame strike, a held pose, the way home, idle, in 96 to 120 frames.
2. **How sure:** high for the Star Rail timing, because it comes from the game's own data files for 88 heroes and from 7 of its basic clips that I measured frame by frame, plus 32 other clips. High for what Star Rail varies and what it keeps fixed (its own data and sound file names). Medium for converting Star Rail's "share of the clip" into frames, because only 7 clip lengths are known. Low for the feeling "it never gets old": no study of it was found, and nobody has watched the new templates in the game yet.
3. **Try this first:** give one hero's basic three voice lines and three hit sounds that never repeat twice in a row (the game's sound code already does this, section 2.7), and build that hero's basic from the matching template in `C01-scripts/` (sword, fist, gun or magic). Each passes the project's recipe check with 0 FAIL and 0 WARN and hits on its planned frame.

**How to read the marks**

- **verified**: I read the original source, or measured or tested it myself. My measurements are called M1 to M4 (section 2.2).
- **reported**: someone else says so, including other reports in this folder when I did not redo their work.
- **guess**: my judgement. Test it before you trust it.

## 2. Findings

### 2.1 Words you need

| Word | Meaning |
|---|---|
| Basic attack | The cheapest attack, used most often. Star Rail names its clip `Skill01`; the project's moment is `basic`. |
| Clip | One saved movement. A **recipe** is the project's small JSON file of key poses that the build turns into a clip. |
| Key, key pose | A pose set at one time. The computer fills in the frames between keys. |
| Ease | How the motion arrives at a key: `out` (fast start, slow arrival), `in` (slow start, fast arrival), `inout` (soft both ends), `snap` (almost at once). |
| Wind-up | The pull the other way before the strike (also called anticipation). |
| Loaded wait | A short, almost still moment at the end of the wind-up, just before the strike. |
| Strike | The fast part, from the end of the wait to contact. **Rise** = frames from a quarter of top speed up to the top. **Fall** = frames from the top back under a quarter. |
| Contact | The frame where the blow meets the target. For a shot or a spell it is the **release** (the moment the bullet or spell leaves). |
| Hold | Staying in the pose after the strike. A **moving hold** drifts very slowly so it never looks paused. |
| Return | Going back to the idle (stand-and-wait) pose. |
| Hand speed | How fast the striking hand moves, measured from the hips (so walking does not count), in metres a second for a person about 1.7 m tall. |
| Normalized time | Star Rail's way of writing a time: a share of the clip, from 0 (start) to 1 (end). 0.25 of a 2.4 s clip is 0.6 s. |
| Damage step | One place in Star Rail's move script where damage is dealt. A step can show as one or several hits. |
| Motion capture (mocap) | Movement recorded from a real performer. **Hand keyed** means an animator posed it. |
| Hit mark | The time in a clip where the project's battle code shows the hit (`content/clip_marks/`). The battle waits for it (`game/battle/battle.gd`, `_wait_for_mark`). |

### 2.2 What I measured, and how far to trust it

| Test | What it is | Scripts (in `C01-scripts/`) |
|---|---|---|
| M1 | 39 attack clips from the repo, sampled at 60 frames a second with plain forward kinematics (working out where every bone is from its parents): 7 Star Rail hero basics (Welt, Archer, Saber, Mydei, Phainon, Gilgamesh, and Acheron's on Gintoki), 3 Star Rail enemy basics, Saber's enhanced basic, 2 more Star Rail basics on Gintoki, 16 clips from Quaternius's free Universal Animation Library (UAL, hand keyed at 30 keys a second), 10 Mixamo clips (motion capture). For each: length, strikes, rise and fall, hand speed, the slow wait before the strike, the near-still frames after it, travel. | `c01_sample.gd`, `phases.py`, `phases2.py`, `curve.py`, `bones.py` |
| M2 | Star Rail's own battle scripts and sound and effect timing for every playable hero, read from the public datamine TurnBasedGameData [S1]: when each basic deals damage, when it is marked finished, which voice and effect events it fires, and whether anything in it is chosen at random. 88 heroes have a damage step in their basic. | `tbgd_basic.py`, `tbgd_effects.py`, output `tbgd_rows.json` |
| M3 | The four C01 templates built with the project's own `build_library.gd` on Saber's skeleton, checked with `lint_recipe.py`, then measured with M1's scripts and the project's `measure_clips.gd`. | `make_c01.py`, `make_gun.py`, `recipes/` |
| M4 | What the repo already varies: sound files, the sound map, the sound code. | (read by hand) |

**Limits (verified):**

- Our Star Rail copies were cut by 0.05 to 0.08 s at the start at import (B01 section 2.2), so their frame numbers are 3 to 5 frames early, and most had their travel removed.
- To turn Star Rail's normalized times into frames for heroes whose clips we do not have, I multiply by **146 frames**: the median length of our 7 copies (142) plus about 4 trimmed frames. This is a **guess** about typical length. Where we have the clip, I use its real length, and the times agree with the measured strikes within 1 to 3 frames for Saber, Phainon, Gilgamesh and Acheron (table in 2.4).
- Hand speeds are scaled by each skeleton's head height, so a tall and a small model compare fairly. As a check, the Mixamo motion-capture punch came out at 9.0 m/s, the same as real Olympic boxers (9.1 m/s [S11]), so the scaling is sound.
- UAL clips are keyed at 30 per second, so their speeds come in pairs of equal frames. That does not change the counts below by more than one frame.

### 2.3 When the hit lands: turn-based games can wait longer, but not long

**Star Rail (M2, verified, 88 heroes):**

| What | Median | Middle half (quartiles) | Range |
|---|---|---|---|
| First damage step, share of the clip | **0.229** | 0.169 to 0.298 | 0.07 to 0.529 |
| ... in frames (× 146, guess) | **about 33 (0.55 s)** | 25 to 44 | 10 to 77 |
| Last damage step | 0.288 | 0.224 to 0.348 | |
| Number of damage steps | 1 in 58 heroes, 2 in 22, 3 in 7, 4 in 1 | | |
| Gap between steps (39 gaps) | 0.113 (about 16 frames) | 0.049 to 0.159 (7 to 23 frames) | |
| Move marked finished (`SkillPerformFinish`) | 0.312 | 0.238 to 0.424 | on the last hit in **68 of 88** |

What this means:

- The hit comes in the **first quarter** of the clip. In a typical basic about 70 % of the clip comes **after** the last damage (median 0.288): the hold and the way home.
- In most heroes the script marks the move finished on the frame of the last hit. My reading is that the battle can move on (camera, next turn) while the hero settles, so the long tail costs the player little time. That is a **guess**: the data names the step, but not what the battle does with it.
- Welt is the latest of the 88 (0.529, about frame 79 of his 150): his cane strike is at frame 62, and the damage waits 17 frames for his gravity spell to land (radial blur on the target from 0.529 to 0.589, verified in his script). A spell or shot whose effect travels lands later than the body's strike. C07 rule R19 gives 9 to 12 frames for a basic bolt.

**Other games, for scale (all from earlier reports in this folder):**

| Game | First hit of a basic | Source |
|---|---|---|
| Fighting games (light attacks) | start-up 2 to 6 frames: Street Fighter 6 standing light punch 5 (C02, from Capcom's frame data), Dragon Ball FighterZ lights 6 (B08); Smash Ultimate Ryu's jab hits on frame 2 (C02) | C02, B08 [R3] (reported) |
| Smash Bros Link's jab | strike pose on frame 7, follow-through to about frame 28 | video essay transcript [S7] (reported) |
| Genshin Impact, sword | 12.5 frames (claymore 24) | B02 [R3] (reported) |
| Wuthering Waves | about 12 frames, whatever the weapon | B05 [R3] (reported) |
| Punishing: Gray Raven | about 0.2 s (12 frames) | B06 [R3] (reported) |
| **Honkai: Star Rail** | **about 33 frames** (25 to 44) | M2 (verified data, guess conversion) |

Action games hit fast because the player reacts and chains the next press. A turn-based basic is not interrupted, so it can afford a readable wind-up about three times as long. It still lands inside about 0.4 to 0.75 s in half of Star Rail's cast.

### 2.4 Star Rail's basics, measured (M1, verified)

"Damage" is the game's normalized time × our clip length. Our copies lost 3 to 5 frames at the start, so this can be 2 to 4 frames later than the true damage frame in our timeline. "Still after" counts frames after the fastest frame where every main bone turns less than 2° a frame (a moving hold).

| Hero (how they attack) | Our clip | Damage (frame) | Fastest strike (frame) | Hand speed | Rise / fall | Still after |
|---|---|---|---|---|---|---|
| Saber (sword) | 162 | 36 | 35 | 34 m/s | 5 / 2 | 29 frames, from 22 after |
| Phainon (sword) | 135 | 23 | 24 | 42 m/s | 2 / 2 | 19, from 21 after |
| Acheron (katana, on Gintoki) | 170 | 37 | 35 | 32 m/s | 1 / 3 | 25, from 12 after |
| Archer (twin blades) | 172 | 21, 48 | 15, 46 | 63 m/s | 3 / 1 | 27, from 8 after |
| Mydei (bare fists) | 117 | 33 | 21 (then an upward follow-through to 31) | 35 m/s | 1 / 7 | 14, from 23 after |
| Welt (cane, then gravity spell) | 150 | 79 | 62 (a flourish at 36) | 9 m/s | 1 / 2 | 38, from 4 after |
| Gilgamesh (open-hand command; weapons fly from portals) | 130 | 22, 25, 31 | 22 | 5 m/s | 3 / 4 | 46, from 6 after |

What this means:

- For melee heroes the damage frame **is** the fastest frame of the strike, within 1 to 3 frames (Saber, Phainon, Acheron, Archer's second hit; Archer's first is 6 frames off). For Mydei the damage lands at the end of the upward follow-through, about 10 frames after the punch's top speed.
- Casters barely move their hands: Welt 9 m/s, Gilgamesh 5 m/s. Their basic is a pose and a gesture; the effect does the travelling.
- After the strike, all of them settle into a near-still hold of 14 to 46 frames, then use most of the rest of the clip (often 60 to 100 frames) to settle home.
- The enemies' basics are longer and later (Flame Reaver's first hit at frame 112 of 221; the minions at 13 and 41), probably so the player can read the threat (guess). Not used for heroes here.

### 2.5 Hand speed: keyed strikes are three to seven times faster than real ones

| Source | Kind | Peak hand speed in a basic strike | Mark |
|---|---|---|---|
| Real boxers | people | lead straight punch 7.2 m/s (elite), 6.3 (junior) [S12]; Olympic boxers 9.1 m/s [S11] | verified (papers) |
| Mixamo | motion capture | hook punch 9.0; sword slashes 10.5 to 15.1 (a slow 8-second fight clip: 4.7); kicks 8.8 to 14.3 | verified (M1) |
| UAL (Quaternius) | hand keyed | sword cuts 31 to 62; hook 52; jab 13, cross 10 | verified (M1) |
| Star Rail | hand polished (method unknown, B01) | melee basics 32 to 63 | verified (M1) |
| C01 templates | recipes | sword 32, fist 19, magic 16, gun kick 16 | verified (M3) |

So a motion-capture attack that looks right in real life will look slow next to Star Rail's. If a mocap clip is used for a basic, speed up **only the strike** (the project's `--segments` import option does this), not the whole clip, so the hold and the way home stay calm. That is a **guess** from these numbers; B05 reports that Kuro Games does the same kind of push on its mocap.

### 2.6 One rhythm, four versions

All the measured basics share one shape (verified for Star Rail, UAL and Mixamo in M1; the same as A02, A03 and A06):

1. **Start** on the exact idle pose.
2. **Wind-up** away from the target, ease `out`.
3. **Loaded wait**: almost still, 4 to 15 frames (Star Rail melee basics 1 to 13, C02; Welt 13, B01; ranged basics 10 to 15, C07 rule R7).
4. **Strike** in 3 to 5 frames (rise 1 to 5 in Star Rail), body first: hips about 2 frames and chest about 1 frame before the arm (A06).
5. **Stop dead** at contact: the fall is 0 to 3 frames for the hand (Star Rail 1 to 7).
6. **Moving hold** of 14 to 46 frames while hair and cloth keep swinging (B01 R7).
7. **Return** home and end on the exact first pose.

What changes per weapon is **where the speed goes and what stops**:

| Version | Where the speed is | What stops at contact | What happens after | Body rules owned by |
|---|---|---|---|---|
| Sword | the hand and blade travel a long arc | the arm stops, the blade carries a little | hold the end of the cut, then home | C06 (grips, stance, arc) |
| Fist | short and straight: the elbow snaps straight | the elbow, fully straight (cannot go further) | hold the extended fist, guard hand up | C06, A08 |
| Gun | almost none: the arm is already aimed | the kick: hand back and up in 1 to 2 frames | recover over 15 to 30 frames, hold the aim | C07 rules R2, R3, R9 |
| Magic | a short push or flick of an open hand | the hand, opened, pointed at the target | hold the pointing pose while the effect flies | C07 rules R10, R12, R14 |

Gun details measured on the UAL `Pistol_Shoot` clip (M1, verified, one clip): the forearm kicks up 24°, the upper arm 13.5° and the collarbone 10.7°, all in 2 frames; the chest does not move; the head nods 6.6°, peaking 6 frames after the shot; everything is back by frame 30. C07 rule R9 measured the same clip as hand position (back 0.06 hip-metres in 2 frames, half back by frame 15).

Magic details measured on the UAL spell set (M1, verified): `Spell_Simple_Enter` raises the casting arm 77° and turns the hips 27° and the head 34° over 26 frames with a slow arrival; `Spell_Simple_Shoot` pushes the hand 32° and the forearm 27° in 8 frames and is back by frame 28; `Spell_Simple_Exit` is the reverse of the enter. Gilgamesh's basic (Star Rail) is the same idea in one clip: 20 frames to raise the hand, a 6-frame flick (forearm 10°/frame), a 40-frame hold under 0.3°/frame, and a 60-frame return.

The two classic ways to make a strike, from the technical director of the Shadow Fight games [S9] (verified): **separation** (the body builds up, almost stops, then the energy goes into the arm: strong) and **compensation** (the body moves the other way at the same moment as the arm: fast but less strong). A basic attack in this game is a separation strike with a short wait; for a quick character, a little compensation (the hips turn back as the arm goes) makes it snappier. The last part is a **guess**.

### 2.7 Variation between repeats: keep the body the same, change what surrounds it

**What Star Rail keeps fixed (verified, M1 and M2):**

- **One body clip per basic.** Every hero in our repo has exactly one `Ani_Skill01`. A different clip appears only when the gameplay state is different: Saber's enhanced basic is its own clip (`Ani_Skill01_V2`, 210 frames), and the wiki lists Dan Heng • Imbibitor Lunae's 2-, 3-, 5- and 7-hit versions as separate enhanced basics [S3] (reported).
- **Almost no random choice in the presentation.** None of the 88 heroes' basic scripts picks between animations or effects at random. Black Swan's and Qingque's contain a random-chance step that decides a gameplay effect (Black Swan: whether a damage-over-time effect is added; Qingque: a 50 % chance tied to her tile state), and Sushang's and Serval's pick a random extra enemy to hit. The only random touch on the picture is in one hero, Aventurine's second version (`AventurineW`): its basic turns the hit effect by a random angle of up to 40° sideways (`RandomHitAngleHorizontal: 40`, 1 of 89 heroes' basic damage steps).
- **One fixed camera move per hero.** All 94 basic-attack camera scripts are free of random steps. They are placed relative to the attacker and the target: Welt's cuts in at 0.011 of the clip, then moves as `CasterToTargetPerform` with a 0.73 s ease. So the framing follows where the target stands, which gives some natural variety across enemy slots (**guess** about the effect on screen).

**What Star Rail varies (verified):**

- **Voice.** 90 of 91 heroes' sound timing files fire `Ev_vo_avatar_atk_cast_<hero>` in every basic, at a median of 0.006 of the clip (75 % before 0.047). Our repo holds three numbered lines each for Welt, Saber and Mydei (`_01` to `_03`) and Archer's `_06` to `_08`, so heroes have at least three basic lines and some up to eight. The game picks among them in its sound engine; result 03 found that this engine (Wwise) stores random choices as "random containers" with an "avoid repeat" count [R5]. That the basic voice is one of those is a **guess**.
- **Hit and swing sounds.** Welt has three basic hit sounds (`atk_cast_hit_welt_01` to `_03`) and two swing sounds (`atk_cast_welt_01`, `_02`) in the repo (verified files).
- **The target's side.** Star Rail enemies have four heavy hit reactions, one per side hit (`Ani_Hit_HF`, `_HB`, `_HL`, `_HR`) (verified in our enemy clips). The same basic looks different depending on where it lands. C03 owns hit reactions.

**What other makers say:**

- Fire Emblem Engage: "the battling motions will change as the characters level up" (early on they dodge, later they parry or cut arrows) [S6] (verified, interview). Variety is tied to progress, not to chance.
- Fighting games keep every move's frames identical so players can read and learn them (B08: start-up equal in 18 of 19 moves checked against fan data [R3], reported).
- A God of War combat designer's blog, read by C03: the standard hit reaction is the most common one and "needs the most variety" (C03 [R3], reported). That puts variety on the receiving side, which fits what Star Rail does.
- Sakurai's episode on lead-ins: some attacks have little or no lead-in because they must feel instant, and the elaborate ones belong to big attacks or heavy characters [S8] (reported, a summary of the video).

**What the repo already does (verified, M4):** `game/audio/audio_hub.gd` picks one of an entry's `path` and `variants` at random, never the same file twice in a row, and adds `pitch_random` (± a share of the pitch) and `volume_random_db`. The sound map `content/audio/audio.tres` already uses pitch ranges of 0.03 to 0.08, and the hit sounds have 2 to 5 variants. The plan `docs/plans/welt-polish.md` already asks to add Welt's unused hit sounds as variants. So sound variety is **solved**; it only needs filling in per hero.

**So the order to add variety, cheapest and safest first (guess, built on the facts above):**

1. Voice: 3 lines per hero, no repeat, on frame 0 to 3 of the basic.
2. Hit sound: 3 variants, no repeat, pitch ± 0.04 to 0.06.
3. Swing sound: 2 variants.
4. The target's reaction picks a side (front, left, right) from where the blow comes from.
5. The hit spark turns by a small random angle (Star Rail does this in one hero, up to 40° sideways).
6. The camera framing follows the target's slot, as Star Rail places its basic camera from the attacker to the target (how much this shows on screen is a guess).
7. An "enhanced" basic clip only when the gameplay state is different (a buff, a stance, a level milestone), like Saber's `V2`.
8. Never: random timing, random speed or a random second body clip for the same basic. They move the hit mark, make the move harder to read, and Star Rail does none of them. A mirrored or "B" version would need its own hit marks and check; I found no maker that does it for a turn-based basic.

### 2.8 The C01 templates, built and measured (M3, verified)

Four recipes in `C01-scripts/recipes/`, one per version. The sword is A06's worked example copied unchanged (A06 already fixed the slash template's timing). Fist and magic reuse the poses of the skill's `punch` and `cast` templates and get new key times plus A06's lead and lag per body part (`make_c01.py`). The gun reuses the poses of the project's `Shoot` and `HeavyHeadshot` recipes (`make_gun.py`). Built on Saber's skeleton with `build_library.gd`, sampled at 60 frames a second:

| Template | Length | Contact (fastest frame) | Rise / fall | Hand speed (from hips / project meter) | Fast part (project meter) | Still frames after (< 2°/frame) | Recipe check |
|---|---|---|---|---|---|---|---|
| `C01BasicSword` | 120 | 37 | 4 / 2 | 32 / 27 m/s | 7 frames | 32 | 0 FAIL, 0 WARN |
| `C01BasicFist` | 96 | 26 | 3 / 0 | 19 / 16 m/s | 5 | 46 | 0 FAIL, 0 WARN |
| `C01BasicMagic` | 120 | 40 | 4 / 0 | 16 / 14 m/s | 5 | 57 | 0 FAIL, 0 WARN |
| `C01BasicGun` | 120 | shots on 30 and 46 | kick in 1 frame | 16 / 16 m/s | 5 | 59 | 0 FAIL, 0 WARN |

- All four start and end on the same pose (0.0° apart), except the gun: its left upper arm ends 5.9° from where it started. I rebuilt it with `--no-clearance` and the gap was 0.0°, so the cause is the build's **body clearance** step, which turned the aiming arm by up to 39° on every sampled frame to keep it out of the chest. The fix belongs in the aim pose (turn the chest and shoulder toward the target, as `docs/pipeline/authoring-animations.md` advises), not in the timing. Until then, check that the joining code hides the gap.
- In the fist, the hips are fastest on frame 24, the chest on 25, the arm on 26 and the head on 27: the A06 order. The elbow stops dead at full reach (forearm 70°/frame, then 0), which is why the fall is 0. Mydei's punch falls over 7 frames because his arm keeps going upward.
- The fist (19 m/s) is slower than Star Rail melee strikes (32 to 63 m/s) because a punch travels a shorter path than a sword. Mydei's punch reaches 35 m/s, and his hand then rises 0.9 m in an upward follow-through. A bigger, rising follow-through might close the gap (**guess**).
- Nobody has looked at these four in the game or in a picture strip (this environment cannot render). They pass the numbers, not yet the eye.

### 2.9 What is already solved in the repo

- The slash, punch, overhead chop and cast templates and their tested repairs: A01, A02, A05, A06, B10 (`.claude/skills/animate-moves/templates/`, the shared research folder).
- The recipe check `tools/anim/lint_recipe.py` and the clip meter `tools/anim/measure_clips.gd` (both used here unchanged).
- Sound variants, no-repeat and pitch range (2.7).
- Hit marks: the battle waits for the clip's mark before showing each hit (`_wait_for_mark` in `game/battle/battle.gd`). A basic's mark should sit on its contact frame: `tools/anim/detect_hits.sh` finds it.
- Dashing to the target and back is battle code (`lunge_duration` 0.22 s, `lunge_return_duration` 0.2 s in `content/presentation/battle_presentation.tres`); C04 owns it. The templates stand in place.

## 3. Rules table

Frames at 60 per second. "Script" checks use the files in `C01-scripts/` or the repo's tools; "eye" means the picture strip or the game.

| # | Rule | Numbers | Which moves | How to check it | Source | Mark |
|---|---|---|---|---|---|---|
| R1 | Keep a basic attack short and give it one rhythm: idle, wind-up, loaded wait, strike, moving hold, return, idle | 96 to 120 frames in total (project budget 72 to 120). Star Rail clips are 117 to 173, but the move is marked done at the hit | All basics | Clip length; recipe `length` × 60 | M1, M2, project skill rule 4 | verified (Star Rail); our length: guess |
| R2 | Land the first hit in the first quarter to third of the clip | Frame 24 to 40 (Star Rail median about 33, middle half 25 to 44) | All basics | Contact frame ÷ length = 0.20 to 0.35 | M2 | verified share; frames: guess |
| R3 | Start and end on the exact idle pose | Largest bone difference under 1° | All basics | `bones.py` first vs last frame; B01 T3 | B01 R1, M3 | verified |
| R4 | Wind up away from the target with a slow arrival | Wind-up reached at frame 11 to 24 (fist 14, sword 23, magic 24); ease `out` | Sword, fist, magic | Recipe keys; lint "no wind-up" | M3, A03 | verified (templates) |
| R5 | Hold a short loaded wait before the strike | Melee 4 to 13 frames, almost still (Welt 13); ranged and magic 10 to 15 | All basics | `phases2.py` column "valley" (frames before the strike under 20 % of its top speed) | B01 R6, C02 R3, C07 R7, M1 | verified |
| R6 | Make the strike a spike | Rise 3 to 5 frames; the hand back under a quarter of top speed within 0 to 3 frames | Sword, fist, magic | `phases2.py` rise and fall; lint | M1 (Star Rail rise 1 to 5, fall 1 to 7), A03 | verified |
| R7 | Body first, arm next, head last at contact | Hips fastest 2 frames before the arm, chest 1 before, head 1 after | All basics | `bones.py` turn speeds around contact | A06, M3 | verified |
| R8 | Hold the pose after the strike, slowly drifting | 14 to 46 frames with every main bone under 2°/frame (templates 32 to 59); drift 3 to 4 % toward home | All basics | `phases2.py` / M3 "still after" | M1, B01 R10 | verified |
| R9 | Go home calmly and end on the idle | Return 24 to 32 frames from the end of the hold to the home key in a recipe (Star Rail 60 to 100 with travel), last key `inout` | All basics | Recipe keys | M1, M3 | verified (Star Rail); recipe length: guess |
| R10 | Put the hit mark on the contact frame (melee) or on the effect's arrival (shots, spells) | Melee: contact ± 1 frame. Spell or shot: release + flight (Welt +17, C07 R19: 9 to 12) | All basics | `tools/anim/detect_hits.sh`; compare with `content/clip_marks/` | M1, M2, C07 | verified |
| R11 | For a two- or three-hit basic, space the hits about 8 to 16 frames apart and finish by about frame 50 | Star Rail gap median 0.113 of the clip (about 16 frames), middle half 7 to 23; 2 hits in 22 of 88 heroes, 3 in 7 | Multi-hit basics, gun bursts | Hit marks | M2 | verified share; frames: guess |
| R12 | Do not use a motion-capture strike at its own speed | Real and mocap hands 7 to 15 m/s; keyed game strikes 31 to 63 m/s. Speed up only the strike part | Basics built from mocap | `phases2.py` hand speed | M1, [S11], [S12] | verified numbers; fix: guess |
| R13 | Sword: copy `C01BasicSword` (A06's timing) | Contact 37, hold to 66, home 98 to 104, length 120 | Sword, cane, any blade | Lint, M3 | A06, M3 | verified (numbers); eye: not yet |
| R14 | Fist: short wind-up, elbow snaps straight, hold the extended fist | Wind-up 14, wait to 22, contact 26, push 30 to 32, settled 38 to 43, hold to 56, home 84, length 96 | Punches, open-hand strikes | Lint, M3 | M3, punch template | verified (numbers); eye: not yet |
| R15 | Gun: grip, raise, aim, kick, recover, hold the aim, lower | Grip at 8 to 12, raised 20, aimed 26; shots on 30 and 46, kick in 1 to 2 frames, the second shot 80 % of the first, back on aim by 64, hold to 86, lowered 110 | Pistols, one-hand guns | Lint, M3; C07 R9 | M1 (UAL), M3, C07 | verified (numbers); eye: not yet |
| R16 | Magic: gather with hands in, a tight loaded wait, release with the hand opening, hold the pointing pose | Gather 24, wait to 34, release 39 to 40 (hand open, curl 0.6 → 0.05), farthest 44 to 46, settled 52 to 57, hold to 80, home 110, length 120 | Bolts, push spells | Lint, M3; C07 R14 | M1 (UAL, Gilgamesh), M3, C07 | verified (numbers); eye: not yet |
| R17 | Casters may barely move: the pose and the effect carry the attack | Hand 5 to 16 m/s; hold 40 to 60 frames | Command spells, summons | `phases2.py` | M1 (Welt, Gilgamesh, UAL), C07 R12 | verified |
| R18 | Keep one body clip per basic; never randomize its timing, speed or poses | 1 clip; 0 random steps (Star Rail: 0 of 88 scripts pick between animations, 0 of 94 cameras are random; only 1 hero turns its hit spark at random) | All basics | Count clips per moment in the skin | M1, M2 | verified |
| R19 | Give each basic 3 voice lines, never the same twice in a row, on frame 0 to 3 | Star Rail: 90 of 91 heroes, median 0.006 of the clip; 3 to 8 numbered lines | All basics with voice | `audio.tres` entry has `variants`; listen | M2, repo voice files, `audio_hub.gd` | verified (Star Rail); 3 lines: guess |
| R20 | Give the hit and swing sounds 2 to 3 variants and a small pitch range | Pitch ± 0.04 to 0.06 (repo uses 0.03 to 0.08); no repeat | All basics | `audio.tres` | M4, Welt sound files | verified (repo); numbers: guess |
| R21 | Let the target's reaction, not the attacker, show where the hit came from | Front, back, left, right reactions | Every hit | Eye | Star Rail enemy clips, C03 | verified (Star Rail has them) |
| R22 | Make a different body clip only for a different gameplay state | Enhanced basic, level milestone | Basics with a stance or buff | Skin entries | Saber V2, [S3], [S6] | verified (examples); rule: guess |
| R23 | Keep the weapon-specific body rules of C06 (melee) and C07 (ranged and magic) | Strike 3 to 8 frames for every melee weapon (C06); pistol square to the target, under 20° (C07 R2) | Per weapon | As those reports say | C06, C07 | reported |

## 4. Symptoms table

| What looks wrong | Likely cause | Fix |
|---|---|---|
| The basic feels slow after the tenth turn | The hit lands late (after frame 45) or the clip is over 2 s | R1, R2: contact at frame 24 to 40; cut the return, not the strike |
| The basic feels weak | No loaded wait, or the strike takes over 6 frames | R5, R6 |
| The fist punch looks soft | The elbow arrives at full reach slowly, or the body moves with the arm | R7: hips 2 and chest 1 frame ahead; contact key ease `in` |
| A mocap attack looks like slow motion next to Star Rail clips | Real-world hand speed (about 10 m/s) | R12: speed up only the strike part with `--segments` |
| The gun shot does not read | Kick too small or too slow, or the body moves too | R15: 1 to 2 frame kick, chest still; muzzle flash on the shot frame |
| The gun arm swings away from the aim during the move | Body clearance pushed it out of the chest (up to 39° in M3) | Turn the chest and shoulder toward the target so the arm clears the body; rebuild |
| The clip pops at the end | Last pose differs from the idle; or body clearance changed the arm | R3; check with `bones.py`; for the gun see 2.8 |
| The spell looks like a wave | The hand stays closed, or the release takes over 8 frames | R16, C07 R14: open the hand on the release |
| The spell hits before it arrives | The hit mark is on the release, not on the effect's arrival | R10 |
| Repeats feel robotic | Same voice line and same hit sound every time | R19, R20 |
| Repeats feel random or unreadable | Random speed or poses in the body | R18: keep the body fixed |
| A three-hit basic feels like a skill | Hits spread over most of the clip | R11: hits 8 to 16 frames apart, done by about frame 50 |
| The pose looks paused during the hold | Two identical keys and nothing else moving | R8: drift 3 to 4 % toward home; let hair and cloth swing (B01 R7) |

## 5. Worked examples

All four are in `C01-scripts/recipes/` and pass `python3 -I tools/anim/lint_recipe.py <file> --moment basic` with 0 FAIL and 0 WARN. Frame numbers are those of the striking arm; the hips, back and head keys sit a few frames earlier or later (R7), as the files show. To use one, copy it to `pipeline/<id>/recipes/`, change its `"name"`, and run `tools/anim/move.sh <id> try <Name> --moment basic` (the `animate-moves` skill).

### 5.1 Sword: `C01BasicSword` (120 frames, right-handed)

A06's timing on the repo's slash poses (A06 section 5.1 lists every value).

| Frames | Pose | What the body does | Ease |
|---|---|---|---|
| 0 | Start | The idle pose | |
| 20 to 23 | Wind-up | Blade raised by the head, body turned away; hips reach it first (20), arm last (23) | `out` |
| 24 to 33 | Loaded wait | Same pose a little deeper; hips finish the wait at 24, arm at 32 to 33 | `inout` |
| 35 to 38 | **Contact on 37** | Hips 35, chest 36, arm and upper chest 37, head 38 | `in` |
| 40 to 43 | Carry on | Arm 15 % past the follow pose | `out` |
| 48 to 57 | Settled | Back to the held pose; torso first (48), arms last (56, 57) | `inout` |
| 66 to 72 | End of hold | 3 % drift | `inout` |
| 96 to 104 | Home | Head first (96), arms last (102 to 104) | `inout` |
| 120 | End | The idle pose | |

Measured on Saber's skeleton: fastest on frame 37, rise 4, fall 2, hand 32 m/s, 32 still frames after the strike.

### 5.2 Fist: `C01BasicFist` (96 frames, right-handed)

| Frames | Pose | What the body does | Ease |
|---|---|---|---|
| 0 | Start | Idle | |
| 11 to 14 | Wind-up | Fist pulled back by the ribs, other hand up as a guard, hips turned away 24° | `out` |
| 14 to 22 | Loaded wait | Coil a little tighter; the hips finish first (14), the arm last (22) | `inout` |
| 24 to 27 | **Contact on 26** | Hips turn through (24), chest (25), the arm drives straight out with a step (26), head (27) | `in` |
| 29 to 32 | Push through | 12 % further | `out` |
| 34 to 43 | Settled | Torso first (34), arm last (42, 43) | `inout` |
| 52 to 58 | End of hold | 4 % drift | `inout` |
| 78 to 85 | Home | Head first (78) | `inout` |
| 96 | End | Idle | |

Measured: fastest on frame 26, rise 3, the elbow stops dead at full reach, hand 19 m/s, 46 still frames after.

### 5.3 Gun: `C01BasicGun` (120 frames, left-handed like the repo's `Shoot`; add `"mirror": true` for the right hand)

| Frames | Pose | What the body does | Ease |
|---|---|---|---|
| 0 | Start | Idle | |
| 5 to 8 | Grip (the wind-up) | The gun hand goes back to the hip and grips; hips 3 frames and back 2 frames first | `out` |
| 12 | Grip held | 4 frames of grip | `inout` |
| 17 to 20 | Raise | The arm comes up toward the target, the body turns about 8° | `out` |
| 26 to 29 | Aim | Almost still on the aim (the loaded wait) | `inout` |
| **30 to 31** | **Shot 1** | Kick: hand back and up in 1 to 2 frames; the head nods 4 frames later (35) | `snap` |
| 45 | Part recovered | 30 % of the kick left | `out` |
| **46 to 47** | **Shot 2** | 80 % of the first kick; head on 51 | `snap` |
| 64 | Back on aim | 10 % of the kick left | `out` |
| 86 | End of hold | Aim held, 3 % drift | `inout` |
| 107 to 110 | Lower | Body first (107, 108), gun arm last (110) | `inout` |
| 120 | End | Idle (2.8: the build's body clearance leaves the arm 5.9° off; fix the aim pose) | |

Hit marks: shots on frames 30 and 46; the muzzle flash on the same frames; the bullet's hit on the target 0 to 12 frames later depending on the effect (C07 R19, R20).

### 5.4 Magic: `C01BasicMagic` (120 frames, right-handed)

| Frames | Pose | What the body does | Ease |
|---|---|---|---|
| 0 | Start | Idle | |
| 21 to 24 | Gather | Crouch a little, both hands in at the chest, hips turned 16° away | `out` |
| 26 to 34 | Loaded wait | Curl in tighter; the hips finish first (26), the casting arm last (34) | `inout` |
| 37 to 40 | **Release on 39 to 40** | Hips 37, chest 38, arm 39, head 40; the palm throws forward and opens (curl 0.6 to 0.05) | `in` |
| 43 to 46 | Farthest | 8 % further | `out` |
| 48 to 57 | Settled | The pointing pose | `inout` |
| 76 to 82 | End of hold | 4 % drift | `inout` |
| 104 to 111 | Home | Head first (104) | `inout` |
| 120 | End | Idle | |

Hit mark: the spell's arrival, release + flight (C07 R19: 9 to 12 frames for a bolt).

### 5.5 For comparison: Phainon's real basic (Star Rail, 135 frames in our copy, measured)

| Frames | What happens |
|---|---|
| 0 to 23 | Crouch, sword raised high overhead; the game's damage step at 0.17 of the clip (frame 23 in our copy) |
| 22 to 26 | **Strike**, fastest on frame 24: rise 2, fall 2, hand 42 m/s |
| 26 to 45 | Settles into a deep lunge |
| 45 to 64 | Near-still hold (19 frames under 2°/frame) |
| 64 to 133 | Hop and stand up with the sword upright; still from frame 133 |

## 6. What is unknown or disputed

- **What `SkillPerformFinish` does.** The data marks most basics finished on the last hit (68 of 88). That the battle moves on while the hero settles is my reading, not a published fact.
- **Real frame numbers for Star Rail heroes we do not have.** Normalized times are exact; frames assume a typical clip of 146 frames. A hero whose clip is 200 frames long hits later in seconds.
- **How the voice line is chosen.** Several numbered lines exist and the event fires every basic; whether the sound engine picks at random, in turn, or sometimes plays nothing is not in the files I read (the sound banks are on the owner's machine; result 03 explains how to dump them).
- **Whether players tire of a basic less with these rules.** No study of repetition fatigue in game attacks was found. The rules copy what a long-running, popular turn-based game does.
- **The four templates have not been seen.** This environment cannot render pictures. They pass the numbers (lint, timing, start equals end), and the gun has a known 5.9° end gap from body clearance.
- **The fist is slower than Star Rail's strikes** (19 against 32 to 63 m/s). It may need a bigger follow-through; not tested.
- **Smash Bros numbers** come from a fan video essay transcript, not from Sakurai's own channel, and the Sakurai episode on lead-ins was read only as a news summary.
- **Disputes with earlier notes:** C07 said Star Rail's ability timing data was not in the repository and marked that part guess. It is public (TurnBasedGameData) and is now measured here (M2) and in result 03. Its hit times agree with C07's rule that a spell's hit lands after the body's release (Welt +17 frames).
- **Dan Heng • Imbibitor Lunae and other enhanced basics** are known from the wiki's description, not from clips.

## 7. Sources

All pages opened on 2026-12-23. "Read" means I read the page itself through a summarising tool, so check the original before quoting it word for word.

**Star Rail's own data**

- **S1** Dimbreath, TurnBasedGameData, commit `9e0b4bdad9cb742669d712f1b89569db39614746` (OSPRODWin4.8.0, 2026-12-23). Read with a sparse git clone: `Config/ConfigAbility/Avatar/Avatar_*_00_Ability.json` (damage steps, `SkillPerformFinish`, random steps), `Config/ConfigAbility/Avatar/Camera/Avatar_*_00_Camera.json`, `Config/ConfigAnimEvents/Avatar/Audio/Avatar_*_00_Audio_AnimEvent.json` (voice events), `Config/ConfigAnimEvents/Avatar/Effect/Avatar_*_00_Effect_AnimEvent.json`, `Config/ConfigCharacter/Avatar/Avatar_Welt_00_Config.json`. https://gitlab.com/Dimbreath/turnbasedgamedata
- **S2** The Star Rail clips and voice and sound files in this repo: `assets/characters/{welt,saber,phainon,archer,mydei,gilgamesh,flame_reaver,aml_minion02,aml_minion03,gintoki}/*_imported.res`, `assets/audio/{welt,saber,mydei,archer}/voice/`, `assets/audio/welt/sfx/`.
- **S3** Honkai: Star Rail Wiki (Fandom), "Basic ATK" (enhanced basics, hit splits). Read. https://honkai-star-rail.fandom.com/wiki/Basic_ATK

**Makers and players**

- **S6** Nintendo, "Ask the Developer Vol. 8: Fire Emblem Engage, Part 2". Read. https://www.nintendo.com/us/whatsnew/ask-the-developer-vol-8-fire-emblem-engage-part-2/
- **S7** Fan video essay "How to Animate a Smash Bros Attack" (Link's jab), English subtitles on Amara. Read. https://amara.org/subtitles/I8Bnr4dEmv1u/en/1/download/How%20to%20Animate%20a%20Smash%20Bros%20Attack%20%20LINK.en.txt
- **S8** Nintendo Wire, "This Week In Sakurai (12/12-12/18): Impactful Windups and Game Dev Jobs", 2022-12-19, summary of Sakurai's episode "Making Lead-Ins Instant and Impactful" (かまえは瞬時に極端に, 2022-12-14, episode listing on TheTVDB). Read. https://nintendowire.com/news/2022/12/19/this-week-in-sakurai-12-12-12-18-impactful-windups-and-game-dev-jobs/ and https://thetvdb.com/series/masahiro-sakurai-on-creating-games/seasons/official/2022
- **S9** Evgeny Dyabin (Banzai Games, Shadow Fight), "Separation & Compensation Principle in Strikes Animation", 80 Level, 2021-12-10. Read. https://80.lv/articles/separation-compensation-principle-in-strikes-animation/
- **S10** GoNintendo, "Sakurai details the process of making snappy attack animations". Read (no numbers in it). https://www.gonintendo.com/contents/13757-sakurai-details-the-process-of-making-snappy-attack-animations

**Science**

- **S11** Walilko, Viano and Bir, "Biomechanics of the head for Olympic boxer punches to the face", British Journal of Sports Medicine 39(10), 2005 (fist speed 9.14 ± 2.06 m/s). Read (abstract). https://pubmed.ncbi.nlm.nih.gov/16183766/
- **S12** Liu et al., "Biomechanics of the lead straight punch of different level boxers", Frontiers in Physiology 13:1015154, 2022 (peak 7.16 m/s elite, 6.32 junior). Read. https://pmc.ncbi.nlm.nih.gov/articles/PMC9798280/

**Free clips measured**

- **S13** Quaternius, Universal Animation Library 1 and 2 (CC0), in `assets/animations/ual1/` and `ual2/` (licence files there).
- **S14** Mixamo clips in `assets/animations/stock/` (`docs/assets.md`).

**Searched with no useful result:** Persona 5 interviews on battle tempo (Famitsu 2016-06, Denfaminicogamer 2026-10: nothing on attack length), Iwata Asks on Fire Emblem Awakening (no animation numbers), Game Developer's "Common mistakes in game animation" (no attack numbers), Darkest Dungeon II's GDC 2024 talk page (abstract only), boxing paper by Piorkowski et al. (blocked).

**This project**

- **R1** `.claude/skills/animate-moves/` (SKILL.md, `references/timing.md`, `references/rules.md`, `references/real-clips.md`, `templates/`).
- **R2** `tools/anim/lint_recipe.py`, `tools/anim/build_library.gd`, `tools/anim/measure_clips.gd`, `docs/pipeline/authoring-animations.md`.
- **R3** Earlier reports: `results/A01` to `A10`, `B01`, `B02`, `B05`, `B06`, `B08`, `B10`, `C02`, `C06`, `C07`, `C08` in this folder.
- **R4** `game/audio/audio_hub.gd`, `content/audio/audio.tres`, `game/battle/battle.gd` (`_wait_for_mark`), `content/presentation/battle_presentation.tres`, `docs/plans/welt-polish.md`.
- **R5** `docs/research/results/03-extract-audio-and-voice.md` (TurnBasedGameData layout, Wwise random containers).
- **R6** A06's worked example recipe, from the shared project folder `research/A06 arcs overlap settle/data/A06_example_slash.json`, copied as `C01-scripts/recipes/C01BasicSword.json`.
- **Scripts** `docs/research/animation/results/C01-scripts/` (see its README).
