# C02: skills and heavy attacks

Research date: 2026-12-23. Every web page in the source list was opened on that date. Every measurement was run on that date on the clips in this repository (commit `3a44479`), with the scripts in `C02-scripts/`. All frame numbers are at 60 frames per second (1 frame = 1/60 second).

In this game a "skill" is a **light attack** or a **heavy attack**: the two moves that cost skill points. A light attack splits its damage over many small hits, a heavy attack over a few big ones (`CONTEXT.md` [R8]). Star Rail calls the same slot `Skill02` and the project uses Star Rail's `Ani_Skill02` as most heroes' heavy [R9].

## 1. Read this first

1. **The answer:** a skill reads as stronger when it is longer than the basic (about 1.5 times), lands its main blow later after a visible, almost still "loaded" pose, strikes as fast or faster over a longer path, ends on a held committed pose, and **differs from that character's basic on at least one body axis by half again or more** (travel, depth, spin, height of the hands, or stillness for casters). It does **not** come from moving more: Star Rail's own skills move the body no more than their basics. Star Rail adds the rest with a skill camera and effects, which our fixed camera does not have, so our bodies must carry the contrast on their own.
2. **How sure:** high for the Star Rail numbers (I measured basic and skill clips of 6 heroes in this repository) and for the fighting-game ratios (Capcom's own frame data). Medium for the multi-hit rules (game wiki data and other reports in this series). Low for the area, buff and heal templates: no Star Rail support clips are in the repository and no maker has published how they animate them, so those are marked guess.
3. **Try this first:** build `C02-scripts/C02SkillLunge.json` (section 5.1) as one hero's heavy and play it next to that hero's basic. It keeps A03's tested heavy timing and changes only the size: a coil of 34 to 37°, a step back of 16 cm, a lunge of 30 cm and a drop of 22 cm. It passes the project's recipe check with 0 FAIL and 0 WARN.

**How to read the marks**

- **verified**: I read the original source, or I measured it myself. My measurements are M1 to M7 (section 2.2) and can be run again with the scripts in `C02-scripts/`.
- **reported**: somebody else says so. Other reports in this project are in this group when I did not repeat their work.
- **guess**: my judgement. Test it before you trust it.

## 2. Findings

### 2.1 Words you need

| Word | Meaning |
|---|---|
| Frame | One picture. 60 frames make 1 second. |
| Clip | One saved movement, such as one attack. |
| Recipe | The project's small JSON file of key poses that a tool turns into a clip (`docs/pipeline/authoring-animations.md`). |
| Key pose | A pose set at one time. The computer fills in the frames between. |
| Basic | The cheap move that earns skill points (`Ani_Skill01` in Star Rail). |
| Skill | Here: the light or heavy attack (`Ani_Skill02` in Star Rail). |
| Main blow | The fastest moment of the clip, measured as the fastest hand or foot. It is usually the strike the move is built around. |
| Wind-up | The pull-back before a strike. |
| Loaded wait | A short, almost still hold at the end of the wind-up, just before the strike (every main bone under 3° a frame in this report). |
| Strike | The fast part, from the end of the wind-up to contact. |
| Follow-through | The part that keeps going past contact. |
| Finishing pose | The pose held after the strike so the viewer can read it (Japanese *kime*). |
| Return | Going back to the idle (stand-and-wait) pose. |
| Coil | Turning the hips and chest away from the target before the strike, like winding a spring. |
| Hips drop | How far the hips go down from their start height. Deep drops mean crouches, lunges and slams. |
| Trunk tilt | How far the line from hips to head leans from upright. 0° is upright, 90° is lying flat. |
| Hit | One damage event in the game. One move can have several hits. |
| Hit split | How a move's damage is shared out over its hits, for example 30% then 70%. |
| Hit mark | The second inside a clip at which the game shows a hit (`content/clip_marks/<id>.tres`). |
| Single target, blast, area | Star Rail's targeting tags: one enemy; one enemy plus its neighbours; all enemies. **Bounce** means extra hits on random enemies [S9]. |
| Lint | The project's recipe checker, `tools/anim/lint_recipe.py`. It reads key angles, not a built model. |
| Pace budget | How long a whole turn may take on screen: 1.6 to 1.8 s for a basic, 2.5 to 3.0 s for a skill or heavy (`docs/art/target.md` [R14]). |

### 2.2 What I measured, and how far to trust it

The repository holds Star Rail battle clips imported at 60 samples a second (`assets/characters/<id>/<id>_imported.res`). I reused the resource reader and forward kinematics (working out where each joint is in space from the bone turns) written for B01 and B03, and added my own measures.

| Test | What it measures | Script |
|---|---|---|
| M1 | Clip lists and lengths for 9 Star Rail models (6 heroes, 3 enemies), 185 clips | `godot_res.py` |
| M2 | For every clip: main blow, hand and foot speed, hips height and travel, facing turn of hips and chest, trunk tilt, how far the pose leaves its start, how much the body moves per second | `c02_measure.py` |
| M3 | Basic against skill for the 6 heroes, ratios, and the time before and after the main blow (tables T1 and T2) | `c02_compare.py` (output `compare.md`) |
| M4 | Key poses of each basic and skill: frame, hips, facing, hands | `c02_keyposes.py` (output `keyposes.txt`) |
| M5 | Skill ready poses against the idle and the basic ready pose; how far each clip starts and ends from the idle | `c02_ready_and_ends.py` (output `ready_and_ends.txt`) |
| M6 | Recipes built for this report, checked with lint, and the same body measures read from the recipe curves | `make_c02heavy.py`, `make_c02light.py`, `recipe_metrics.py` |
| M7 | Hit-split rows of the Star Rail wiki, counted | by hand from [S9], numbers in 2.5 |

**Limits (verified, read in `pipeline/<id>/clips.json` and `tools/anim/import_clip.gd` [R11]):**

- The importer keeps the hips' height always, but `in-place` removes all sideways hips travel and `no-root-motion` removes the net travel while keeping out-and-back moves. Most skill clips have one of these. Travel numbers are therefore only meaningful for Welt (no flag) and for Saber's out-and-back lunge. Star Rail's top bone (`Main`), which can carry travel, is not in our copies.
- Some clips were trimmed by 0.05 s at the start, so their frames are 3 earlier than in the game.
- "Main blow" is a body measure. Where the game puts the *damage* is not in our copies. The project's hit marks were found by its motion detector and some were guessed to match the game's hit counts (`docs/state-log.md`, `docs/pipeline/*-journey.md` [R10]), so I do not use them as truth.
- Facing turns are only counted on frames where the trunk is fairly upright and the hip and shoulder lines are fairly level. In acrobatic clips (Saber's enhanced basic, Mydei's crouch slam) that leaves few frames, so their turn numbers are rough. My first version counted all frames and gave impossible spins of 570°; I fixed it and re-ran every table.
- Two skill clips contain one-frame jumps of the whole body: Gilgamesh at frames 80 and 180, Phainon at 219. B01 showed such jumps fall on camera cuts in ultimates. Their "height" numbers include those jumps.
- Nobody has watched the recipes of section 5 on a model: Godot is not installed in this research machine. They passed lint only.

### 2.3 What the makers and other sources say

- **Star Rail (HoYoverse), GDC 2025 talk by lead game designer Chengnan An, as reported by 4Gamer.** Battle animation is planned with film-like storyboards and designed "like one scene of a film"; skills are broken into smaller parts while keeping a fast pace, to give a turn-based game an action-game-like feel (**verified**, read [S1]). Nothing on frame counts or body rules.
- **Star Rail's skills come with their own camera clips.** Archer's skill has its own 7.7 s camera clip on a timeline, and Phainon's skill has `_Camera` clips (**reported**, the project's own decoding notes [R12], B01 [R6]). So in Star Rail the body is only one of three layers in a skill: body, camera, effects.
- **Jonathan Cooper, *Game Anim* (excerpt on Game Developer, 2019).** Player and enemy moves both use "longer anticipations for bigger effect (higher damage)". Too little anticipation gives a punch or swing "little weight", too much makes it unresponsive. Poses are "accentuated and held a little longer than in reality". A punch over 2 frames reads faster than over 5 (**verified**, read [S10]).
- **Blue Protocol (Bandai Namco), CGWORLD interview with the battle animators, 2023.** Big-damage attacks get a deliberately longer wind-up before the hit (威力が大きい攻撃は、あえてヒットまでの溜めを長くする); fast parts must be truly fast and the wind-up truly held; after an attack they pose on a wide triangle base for stability; battle moves are hand keyed, not captured (**verified**, read [S15]).
- **League of Legends (Riot), animation dev blog, 2014.** An ultimate has to be "larger than life and highly readable"; an early version failed play tests because the champion was hidden by the effects and the poses were too small in space; the team set the three poses seen longest first, and the animation had to fit a fixed one-second cast time (**verified**, read in an archived copy [S14]).
- **Super Smash Bros. (Masahiro Sakurai's GDC 2008 structure, explained by New Frame Plus).** Every attack is standby, wind-up, strike, follow-through. The strike is a few frames; the follow-through is the longest phase and sells the power (**reported**, video transcript [S13]).
- **Dark Souls 3 enemy attacks (a designer's analysis on Game Developer).** Opening pose, attack signal, a 2 to 4 frame active attack, end pose, return; signal and attack together at least 340 ms (**reported** [S16]). This is about real-time dodging, so only the structure carries over.

### 2.4 What Star Rail's own clips show: basic against skill

#### 2.4.1 The table

Table T1 (**verified**, M3). "Speed" is the fastest hand or foot, in metres per second. "Wait" is the longest almost-still stretch in the 90 frames before the main blow. "Drop" and "up" are the lowest and highest hips height against the start. "Turn" is the range of the hips' facing on upright frames. "Moves/s" is all main-bone turning per second, a measure of how busy the clip is.

| Hero (skill tag) | Clip | Frames | Main blow at | After it | Wait | Speed | Drop cm | Up cm | Turn ° | Trunk tilt ° | Moves/s |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Welt (bounce, 5 hits) | basic | 150 | 62 | 88 | 13 | 9.6 | 2 | 1 | 85 | 9 | 1384 |
| | skill | 206 | 64 | 142 | 15 | 17.6 | 1 | 1 | 110 | 7 | 1529 |
| Archer (single target) | basic | 172 | 46 | 126 | 1 | 32.7 | 7 | 73 | 134 | 63 | 3988 |
| | skill | 268 | 76 | 192 | 54 | 10.9 | 0 | 4 | 43 | 13 | 441 |
| Saber (blast) | basic | 163 | 35 | 128 | 1 | 26.9 | 41 | 31 | 226 | 64 | 5547 |
| | skill | 225 | 79 | 146 | 15 | 34.0 | 30 | 6 | 135 | 36 | 3508 |
| Mydei (blast) | basic | 117 | 21 | 96 | 1 | 23.4 | 10 | 40 | 120 | 68 | 3541 |
| | skill | 200 | 33 | 167 | 2 | 38.2 | 67 | 7 | 264 | 83 | 3682 |
| Phainon (blast) | basic | 135 | 24 | 111 | 1 | 42.3 | 31 | 25 | 219 | 42 | 5012 |
| | skill | 230 | 219 | 11 | 79 | 56.3 | 44 | 66 | 90 | 58 | 1997 |
| Gilgamesh (blast) | basic | 130 | 22 | 108 | 7 | 4.8 | 0 | 1 | 20 | 9 | 475 |
| | skill | 198 | 80 | 118 | 80 | 24.6 | 0 | 51 | 15 | 12 | 561 |

Skill tags and hit counts are from the game text as quoted by fan sites (**reported** [S3][S4][S5][S6][S7][S8]). Welt's skill hits 5 times (1 hit plus 4 bounces); Archer's skill hits once for 360% of his attack and can be used again in the same turn; Saber's, Mydei's, Phainon's and Gilgamesh's skills are blasts.

What it means, skill against basic over the 6 heroes (**verified**, M3):

- **Longer, every time:** 1.37 to 1.71 times as many frames (median 1.54).
- **The main blow comes later, every time:** 1.03 to 9.1 times later (median about 2.0). The time after it is longer in 5 of 6 (1.09 to 1.74 times); Phainon's skill ends right after its last blow and hands over to another clip.
- **A loaded wait before the main blow:** 15 to 80 frames in 5 of 6 skills (Mydei is the exception), against 1 to 13 frames in the basics. C07 measured the same holds for casting heroes (13, 54, 80) [R15].
- **The main blow is faster in the melee skills:** Welt 1.83, Mydei 1.63, Phainon 1.33, Saber 1.26 times the basic's top speed. Archer's skill is slower (0.33, a bow draw), Gilgamesh's faster (5.1) only because his basic is a small hand wave.
- **The skill is not busier and not bigger on average.** Body turning per second: median 0.84 times the basic's (Archer 0.11). How far the pose leaves its start: median 1.01 times. Hips turn, chest turn and trunk tilt: medians 0.68, 0.53 and 1.00. Star Rail's basics are already big moves: Saber's basic spins and drops 41 cm, Archer's jumps 73 cm.
- **But each skill differs from its own basic clearly on at least one axis.** By half again or more in space in 4 of 6: Welt's strike speed (1.8 times), Saber's lunge (0 to 0.77 m out and back), Mydei's depth (10 to 67 cm, trunk tilted to 83°) and facing turn (120 to 264°), Gilgamesh's hands (from 20 cm below head height to 27 cm above it). In the other 2 by time and stillness: Archer's skill moves at a ninth of his basic's rate, holds still 54 frames and then holds his aim for 150; Phainon's skill waits 79 frames and holds a low crouch for about 100 frames before his last blow.

- **Jumps and spins are not skill markers by themselves.** Star Rail's basics already jump (Archer 73 cm, Mydei 40 cm) and turn hard (Saber 226°, Phainon 219°). The enhanced skills go further: Mydei's `Skill22` leaps 134 cm and strikes 4 times, Saber's enhanced basic (an area attack) strikes 3 times with the trunk tilted to 88° (**verified**, M3). A jump or a spin works as the contrast axis only when that character's basic stays on the ground or faces one way (**guess**).

#### 2.4.2 Each skill, key pose by key pose

From M4 (**verified**; hips heights and turns are against the clip's first frame).

- **Welt, skill (bounce).** Frames 0 to 19: turns away (hips 107°, chest 151°) and raises the cane. Frames 19 to 42: keeps coiling to a chest turn of 184° with the cane hand up at head height, slowing to a near stop. Frame 64: the main blow unwinds 87° of hips turn at 17.6 m/s. Frames 66 to 136: holds the strike pose, body at about 1° a frame or less for about 70 frames. Then a short return. His basic does the same shape smaller: coil 107°, strike at 9.6 m/s, hold 24 frames.
- **Saber, skill (blast).** Frames 0 to 58: steps back 38 cm and slows almost to a stop (a 15-frame wait under 3° a frame just before the strike). Frame 79: a lunge kick at 34 m/s, frames 88 and 125: two more strikes while the hips stay 10 to 15 cm low. Ends crouched and turned 80°, and hands over to `Skill02_End`, a 150-frame return clip.
- **Mydei, skill (blast).** Frames 0 to 40: a turning dive into the ground (hips down 56 cm, trunk bent to 83°, left hand at the floor) with the main blow at 33. Frames 69 to 108: holds the crouch about 40 frames. Frame 126: a last strike rising out of it, then a slow stand.
- **Phainon, skill (blast).** Frames 0 to 104: slow preparation, almost still for 79 frames, sword raised. Frame 117: a strike that drops him 26 cm. Frames 183 to 215: held low, hips 44 cm down. Frame 219: the last blow, a jump in one frame (a camera cut, **guess**), then the clip ends.
- **Gilgamesh, skill (blast).** Frames 0 to 78: stands perfectly still (the game's effects open the weapon portals, **guess**). Frame 80: one-frame change into a pose with both hands raised above his head. Frames 80 to 176: holds it, rising slowly. Frame 180: a second one-frame change, then a short gesture. C07 calls this a "command" spell: the hits come out of the portals, not his hands [R15].
- **Archer, skill (single target).** Frames 0 to 48: still. Frames 76 and 97: two quick moves of the bow arms (C07 reads the clip as a full draw and releases). Frames 119 to 268: holds his aim, body under 1° a frame. He returns through `Skill02toStandby`.

#### 2.4.3 More than one clip per skill

- **Its own ready pose (verified, M1 and M5).** Welt, Phainon and Gilgamesh have a separate ready loop for the skill, besides the basic's. Welt's skill ready raises the cane hand 46 cm from the idle, his basic ready only 13 cm; Phainon's two ready poses differ by 32° on average per bone; Gilgamesh's skill ready turns both hands about 80 to 90°.
- **Its own way back (verified, M1 and M5).** Saber (`Skill02_End`) and Archer (`Skill02toStandby`) end their skill 127 to 148° (largest bone) away from the idle and use a separate clip to return, which ends 12 to 20° from it. Welt and Mydei end their skill on the idle (0 and 7°). Welt and Phainon also have clips named `Skill01toSkill02` and `Skill02toSkill01`, which by their names go between the basic and the skill.
- **Start.** Every skill starts 54 to 153° away from the idle, because it starts from its ready pose, not from the idle.

So a Star Rail skill is a small sequence: ready pose, skill, sometimes a return clip, plus a camera clip and effects.

#### 2.4.4 Enemies

The three Star Rail enemies (Flame Reaver and two minions) have 3 to 8 attack clips of 127 to 322 frames. Their slots are not labelled basic or skill in our copies, so I did not use them for ratios. They show the same building blocks: Flame Reaver's `Skill05_Pre` and `Skill05_Attack` are a separate wind-up clip and a strike clip, and its `Skill04` has a nearly still `Skill04_Loop` after it, probably a charge (**verified** for the clips, M1; the charge is a **guess**).

### 2.5 Hit structure: one big body move, many game hits

- **The body does not make every hit.** Welt's skill deals 5 hits, but his body makes 2 fast moves. Archer's single hit comes from a bow release. Gilgamesh's hits come out of portals while he holds still (**verified** for the body, M2; hit counts **reported** [S3][S5][S6]).
- **Star Rail puts the biggest share last.** The wiki's hit-split table [S9] has about 93 rows (all kinds of moves, ability labels are partly missing, read through a summarising tool). 61 put the largest share on the last hit, 27 split evenly, 5 put it first. Typical two-hit splits are 30/70 or 10/90 (**reported**, my count M7).
- **Later hits come later and rest longer.** Granblue Fantasy Versus' 3-hit chain starts its hits at 5, 9 and 12 frames and recovers 6, 15 and 18 (B09 [R3]); Wuthering Waves' chain finisher lands 1.6 times later than the opener and gives control back 1.8 times later (B05 [R2]). A03's rule for this project: 12 to 24 frames between contacts, never under 8, last gap 1.5 to 2 times longer [R1] (**reported**).

For this game's light attack (many small hits), the body can show the count with small, quick strikes and keep the big move for the last hit. For a heavy (few big hits), one or two strikes are enough. Effects can add hits the body does not show, as Star Rail does.

### 2.6 What other games give as ratios

| Source | Light or basic | Heavy or skill | Ratio | Mark |
|---|---|---|---|---|
| Street Fighter 6, Sagat, official frame data (startup / active / recovery) | Standing light punch 5 / 5-7 / 11 | Standing heavy punch 15 / 15-18 / 22 | startup 3 times, recovery 2 times; active part 3 against 4 frames | verified [S11] (the page's table was partly garbled for the supers) |
| Street Fighter 6, 32 characters, medians | startup 5, recovery 10 | startup 10, recovery 21 | 2 times both | reported (A03 [R1]) |
| Smash Ultimate, Ryu | jab: hit on frame 2, 15 in all | forward smash: hit on frame 15, 45 in all, charge hold from frame 5 | 3 times; the big move has a hold built into its wind-up | reported [S12] |
| Granblue Fantasy Versus, close light and close heavy, 23 fighters | | | recovery 3.0 times, whole move 2.4 times | reported (B09 [R3]) |
| Wuthering Waves, opener and finisher, 47 characters | | | finisher lands 1.6 times later, after contact 1.8 times | reported (B05 [R2]) |
| Star Rail, basic and skill, 6 heroes | | | whole clip 1.54, main blow about 2.0 times later, after it 1.33 (medians) | verified (M3) |

The pattern is the same everywhere: the fast part stays short, the time before and after it grows. Star Rail spends more of the extra time before the blow, Wuthering Waves and Granblue after it. A03 already turned this into this project's timing table (heavy wind-up 26, wait 14, contact 45, hold 28, home 39 frames, against 16, 6, 26, 15 and 26 for the basic) [R1]. **This report does not change A03's timing; it adds the size and structure rules A03 does not cover.**

### 2.7 Why our skills need more body contrast than Star Rail's

Star Rail shows a skill with three layers: a body clip, a skill camera clip and effects (2.3). Its body clips alone do not make the skill look bigger than the basic (2.4.1). This project shows ordinary moves from one fixed battle camera, and recipes cannot add effects. So the contrast that Star Rail gets from a camera cut has to come from the body here (**guess**, reasoned from 2.3 and 2.4). The cheapest way is the axis rule: pick one thing the basic does not do and do it clearly, at least half again as much (R5).

The fighting games (2.6) reach the same goal with the body alone and one camera, which supports this (**reported**).

### 2.8 Templates by kind of skill

These are built from the rules in section 3. Only the single-target heavy and the light flurry were made as recipes and checked (section 5). The others are **guess**.

| Kind | What the body does | Star Rail evidence | Key frames (60 fps) |
|---|---|---|---|
| **Single target, heavy** (few big hits) | Coil away and step back, loaded wait, one big strike along a line toward the target (lunge or thrust), low held finishing pose, return | Saber's lunge (0.77 m out and back); Welt's coil and long hold | Section 5.1: wind-up 26, wait 40, contact 45, follow-through 54, hold to 82, home 121, end 127 |
| **Single target, light** (many small hits) | Two or three small, quick strikes from a half wind-up, alternating sides, each 3 to 6 frames, then a bigger last hit with the full coil | Welt's 5-hit skill with 2 body strikes; Star Rail's back-loaded hit splits | Section 5.2: contacts 26, 40, 54 and 77; hold to 108; home 134; end 140 |
| **Blast** (one plus neighbours) | A slam: hands rise above the head in the wind-up, the strike goes down to the ground, hips drop 30 to 45 cm, held low 30 to 40 frames, slow rise | Mydei (drop 67 cm), Phainon (44 cm held low) | Wind-up 30 (`out`), wait 44, contact 50 (`in`), hips lowest 56, hold to 90, home 135, end 140 (**guess**) |
| **Area** (all enemies) | A wide sweep: coil 40 to 45°, then the hips sweep through 90 to 105° and the weapon arm through 150° or more on the spot (no lunge), drop 20 to 25 cm; a second contact at the end of the arc if it should read as "everyone" | Saber's enhanced basic (area): three strikes, trunk tilted to 88°; Mydei's turning dive | Wind-up 26, wait 40, first contact 45, second contact 56, hold to 86, home 125, end 132 (**guess**). Real spins over 180° only from game or stock clips (R12) |
| **Buff** (self or ally, no damage) | "Call and pose": gather (hands in front of the chest, weight a little down), then fling the hands up and out and lift the chest, hips 2 to 4 cm up; hold at least 45 frames; settle | Gilgamesh's still wait then hands-up hold; B10's call-and-pose recipe [R16] | Gather 18 (`out`), wait to 24, release 28 (`in`, 4 frames), hold to 75, home 110, end 115 (**guess**) |
| **Heal** (ally, no damage) | Like the buff, but softer: the release takes 8 to 12 frames with `out` instead of a 4-frame snap, the hands open toward the ally's side, the top hand speed stays about a third of the heavy's, the hold is longer | None in our clips. Genshin's healing skills cast in 24 to 42 frames like its damage skills (gcsim data [S17]), so no maker rule says heals are slower | Gather 20, wait to 28, release 38 (`out`), hold to 90, home 125, end 130 (**guess**) |

The casting details (open the hand at the release, hold the charge, fix the glow to the hand) are C07's [R15]. The finishing pose facing the camera is B10's [R16].

### 2.9 Where this disagrees with what the project has now

| Project text or file | Says | This report found | Mark |
|---|---|---|---|
| Brief (README project notes) | Recipes cannot set easing per key | They can: `"interp": "eased"` and ease words on keys, and hand and blade targets (`docs/pipeline/authoring-animations.md`) | verified |
| `.claude/skills/animate-moves/references/timing.md` | "light" 3.5 s and "heavy" 3.8 s, strike starts at 0.22 and 0.50 s | Those rows mixed Star Rail's map-exploring skills (`Ani_Maze*`) with battle skills (the first pass says so). Star Rail's battle skills are 3.3 to 4.5 s with the main blow at 0.55 to 3.65 s (T1) | verified |
| `.claude/skills/animate-moves/SKILL.md` rule 4 | Heavy 2.0 to 3.0 s, light 2.0 to 3.5 s | Fits our pace budget (2.5 to 3.0 s per skill turn). Star Rail's own skills are longer (3.3 to 4.5 s), because each has a camera clip and the game shows skills less often. Keep our budget | verified (both numbers); keeping it is a guess |
| `tools/anim/recipes/HeavySlash.json` | A heavy slash | It is **shorter** than `Slash.json` (48 against 54 frames) and its arm is slower (29.5 against 31.6° a frame at the top). Only its hips drop is bigger (27 against 10 cm). No skin uses it today | verified (M6) |
| `docs/art/target.md` | "brief 2–3 frame hit-stop on heavy blows" | A03 and B09 already flag that the game uses 12 and fighting games 16 or more. Not this report's topic | reported |

## 3. Rules table

Frames at 60 per second. "Lint" is `python3 tools/anim/lint_recipe.py <recipe> --moment light|heavy`. "Metrics" is `C02-scripts/recipe_metrics.py` (reads a recipe) or `c02_measure.py` (reads a built clip).

| # | Rule | Numbers | Which moves | How to check | Source | Mark |
|---|---|---|---|---|---|---|
| R1 | Make a skill longer than the same character's basic. | 1.4 to 1.7 times the basic's clip. In our budget: basic clip 72 to 90, skill clip 110 to 145 frames, plus the game's freeze, at most 160 to 180 | Light, heavy | Clip length × 60 | M3; A03 [R1]; `target.md` [R14] | verified (Star Rail); budget verified; ratio for us guess |
| R2 | Put the extra time around the strike, not into it: a longer wind-up and wait before, a longer hold and return after. | Main blow about 2 times later than the basic's (Star Rail 1.0 to 9.1, median 2.0); after it 1.3 to 1.8 times. Use A03's frames: wind-up 26, wait to 40, contact 45, hold to 82, home 121 | Light (last hit), heavy | Contact frame and frames after it, against the basic's | M3; S11; A03, B05, B09 [R1][R2][R3] | verified |
| R3 | End the wind-up in a loaded wait: almost still, creeping 3 to 4° further. | Melee skill 10 to 18 frames (A03); cast or summon skill 30 to 80 (C07); basic 4 to 8 | Light, heavy, casts | Lint warns if there is no wait; metrics: frames with every bone under 3°/frame before contact | M3 (Star Rail skills 15 to 80, basics 1 to 13); A03; C07 | verified |
| R4 | Keep the strike short. Make it faster by a longer arc in the same frames, never by cutting the strike below 4 frames. | Strike 5 frames (heavy), 3 to 4 (small hits). Top upper-arm speed 1.3 to 1.8 times the basic's: C02SkillLunge 58° a frame, A03 heavy 51, `Slash` 32. Lint warns at 80 | Heavy, last hit of a light | Metrics "upper arm top"; lint | M3 (melee skills 1.26 to 1.83 times); M6; A03 | verified (Star Rail, lint); look not watched |
| R5 | Make the skill differ from the same character's basic on at least one body axis by half again or more. Pick one: travel, depth, facing turn, hand height, strike speed, or stillness for casters. | Travel 30 to 77 cm; drop 20 to 67 cm; turn 1.5 times the basic's; hands 20 cm or more above the head; speed 1.5 times; for casters body turning per second a quarter of the basic's or less | Light, heavy | Metrics, basic against skill: one measure at 1.5 times or more | M3 (6 of 6 Star Rail heroes) | verified |
| R6 | Do not make the skill busier than the basic. Bigger means one clear thing, not more motion everywhere. | Star Rail skill body turning per second 0.11 to 1.18 times the basic's (median 0.84) | Light, heavy | Metrics "moves/s" | M3 | verified |
| R7 | Coil with the hips, not the back. | Hips turned away 34 to 45°; back (spine + chest + upper chest) at most 35° in all (lint limit), 31 to 34 used | Heavy, area, last hit of a light | Lint (back twist limit) | M6; lint | verified (lint) |
| R8 | Hold a committed finishing pose after the last strike, lower or wider than the start. | Hold 24 to 36 frames, drift under 1°/frame (A03: 28); hips 15 to 25 cm down for a lunge, 30 to 45 for a slam. Star Rail holds still for about 30 to 70 frames, while its camera is busy | Light, heavy | Metrics: frames after contact with every bone under 1°/frame | M4 (Welt about 70, Mydei 40, Phainon 32 after about 100 frames low); A03; B04, B10 [R16] | verified (Star Rail); our lengths guess |
| R9 | If the game can play it, give the skill its own ready pose, different from the basic's. | Welt: skill ready raises the weapon hand 46 cm, basic ready 13 cm | Heavy (and light) | Eye; M5 script against the idle | M5 (3 heroes) | verified; needs a per-move ready moment in the skin (guess) |
| R10 | End on the idle. If the finishing pose is far from it, add a separate return part. | Return part 40 frames or more with `inout`; Star Rail's return clips end 12 to 20° from the idle and run 84 to 150 frames | Light, heavy | Lint end check; largest bone difference to the idle under 5° | M5; B01 R1 [R6] | verified |
| R11 | For many small hits, keep the small strikes small and quick and save the big arc for the last hit. | Small strikes 3 to 6 frames at 28 to 36° a frame; last 5 frames at about 1.6 to 2 times that. Gaps 12 to 24 frames, last gap 1.5 to 2 times | Light | Metrics per strike; hit marks | M6; A03 [R1]; S9 | verified (lint, wiki pattern); look guess |
| R12 | Put the biggest hit last. | Star Rail: 61 of about 93 multi-hit rows put the largest share last (two hits: about 30/70) | Light, heavy with 2 or more hits | Read the move's hit split | S9 (M7) | reported |
| R13 | Key a facing turn in steps of less than 180° between keys, and do not spin a recipe more than about 90° while both feet are planted. | Lint fails at 180° or more between keys. A 360° recipe spin passes lint but the planted feet would twist the legs; use a game or stock clip for real spins | Area | Lint; eye on a built clip | Lint test (M6) | verified (lint); leg twist guess |
| R14 | Let the hips go down for strength, but not too far. | Heavy lunge 15 to 25 cm; slam 30 to 45 cm; lint warns below 60 cm | Heavy, blast | Lint; metrics "hips down" | M3 (Star Rail skills down to 67 cm); lint | verified |
| R15 | For casts, summons and shots, let the body hold almost still while effects make the hits. | Still wait 30 to 80 frames, then one release, then a hold of 28 to 45 frames | Casting skills, buffs, heals | Metrics "moves/s" and still frames | M3 (Archer, Gilgamesh); C07, B10 [R15][R16] | verified |
| R16 | Area and blast skills use wide arcs or the ground; single-target skills use a line toward the target. | See 2.8 | Area, blast, single target | Eye from the battle camera | M4 (Saber, Mydei, Phainon) | guess |
| R17 | Buffs and heals have no hard stop; a heal is softer than a buff. | Buff release 4 frames `in`; heal release 8 to 12 frames `out`, top hand speed about a third of the heavy's | Buff, heal | Metrics; eye | none | guess |

## 4. Symptoms table

| What looks wrong | Likely cause | Fix |
|---|---|---|
| The skill looks like a slow basic | Only the wind-up got longer, or the strike itself was slowed | R2 and R4: keep the 5-frame strike, lengthen the wait and the hold, make the arc longer |
| The skill looks like the basic again | It is longer but the same size and shape | R5: change one axis clearly (lunge, drop, turn, raised hands) |
| The skill looks frantic or messy | Everything was made bigger and busier | R6: bigger in one thing, calmer elsewhere; add the loaded wait (R3) |
| The heavy feels weak although it is long | No still moment before the strike, so nothing builds | R3: 10 to 18 frames almost still at the end of the wind-up |
| The big hit of a light attack does not stand out | All hits use the same arc | R11: small arcs for the early hits, the full coil and lunge for the last |
| The hits of a light attack blur together | Gaps under 8 frames or all the same | R11: 12 to 24 frames apart, last gap 1.5 to 2 times |
| The back looks broken in the wind-up | The coil was put in the spine | R7: put the coil in the hips, keep the back at 35° or less |
| The legs twist like a corkscrew in a spin | A recipe turned the hips past about 90° with both feet planted | R13: use a sweep, or a game or stock clip for the spin |
| A pop at the end of the skill | The finishing pose is far from the idle and the clip ends there | R10: add a return part of 40 frames or more |
| The cast looks like nothing happens | The body holds still and nothing else moves | R15 with C07: fix a glow to the hand during the hold; open the hand at the release |
| The heavy goes off screen or into the floor | Drop too deep or lunge too long for the fixed camera | R14: 15 to 25 cm for a lunge; check with the battle camera |
| A heal looks like an attack | Hard 4-frame snap toward the target | R17: slower release with `out`, hands open toward the ally |

## 5. Worked examples

Both recipes are in `C02-scripts/`, with the scripts that write them. Neither has been built on a model or watched yet: they passed lint only (**verified** for lint, M6). To try one in the game, copy it to `pipeline/<id>/recipes/` and build it as the light or heavy moment (`docs/pipeline/authoring-animations.md`).

### 5.1 A single-target heavy: the coiled lunge (`C02SkillLunge.json`)

Built by `make_c02heavy.py` from A03's tested heavy slash (A03 section 5): the same key times, ease words and arm poses, with only the size changed. SHA-256 starts `bfeedc086ab7236e`.

| Key pose | Frame (hips / back / arm) | What the body does | Ease | Changed from A03's heavy |
|---|---|---|---|---|
| Stand | 0 | Relaxed stance (the idle's first pose) | | same |
| Wind-up | 24 / 25 / 26 | Hips turned 34° away, 16 cm back and 10 cm down; back twisted 31° in all; sword arm further up and back (upper arm keys -30, 0, -82 instead of -22, 0, -70); back foot 22 cm behind | `out` | coil 22 → 34°, back 8 → 16 cm, down 6 → 10 cm, arm 70 → 82° |
| Loaded wait | 38 / 39 / 40 | Same pose, creeping to 37° and 18 cm back | `inout` | same idea, a bit further |
| **Contact** | 43 / 44 / 45 | Hips turned 8° toward the target, 20 cm forward and 17 cm down; front foot steps 30 cm forward; arm across the front. The game's hit mark goes here | `in` | forward 12 → 20 cm, down 11 → 17 cm |
| Follow-through | 52 / 53 / 54 | Lunge: hips 30 cm forward and 22 cm down, turned 28° through; back leans 8° into it; arm past the body | `out` | 15 → 30 cm forward, 14 → 22 cm down |
| End of the hold | 82 | Same low pose, drifting by 1 cm | `inout` | same length (28 frames) |
| Home | 121 (hands and head 2 to 4 frames later) | Standing | `inout` | same |
| End | 127 | Still | | same |

Measured from the recipe's own curves (**verified**, M6):

| | A03 heavy | **C02SkillLunge** | `Slash` (a basic) |
|---|---|---|---|
| Frames | 127 | **127** | 54 |
| Top upper-arm turn | 51.5° a frame | **58.4°** | 31.6° |
| Hips lowest | 14 cm | **22 cm** | 10 cm |
| Hips travel, back to front | 24 cm | **48 cm** | 22 cm |
| Hips facing range | 42° | **65°** | 38° |
| Back twist, most | 30° | **34°** (limit 35) | 26° |
| Lint, heavy | 0 FAIL, 0 WARN | **0 FAIL, 0 WARN** | |

Against a basic like `Slash`, it differs by 1.8 times in arm speed, 2.2 times in depth, 2.2 times in travel and 1.7 times in turn, which is the size of contrast R5 asks for. With the game's 12-frame heavy freeze it takes 139 frames (2.3 s) on screen, inside the 2.5 to 3.0 s skill turn.

### 5.2 A light attack: three small hits and a big one (`C02LightFlurry.json`)

Written by `make_c02light.py` from the same poses, with half-size arcs for the small hits. SHA-256 starts `a72ec14fabf95341`. Hips lead each arm beat by 2 frames and the back by 1, as A03 found best.

| Beat | Frame (arm) | What the body does | Ease | Top upper-arm turn |
|---|---|---|---|---|
| Half wind-up | 16, wait to 22 | Hips turned 18 to 20° away, 6 cm back; arm half way back | `out`, `inout` | |
| **Hit 1** | 26 | Small forehand cut, hips 8° toward the target | `in` | 33° a frame |
| Carry on | 34 | Forehand a little further, sets up the back-hand | `out` | |
| **Hit 2** | 40 | Back-hand cut, hips 14° away | `in` | 36° a frame |
| **Hit 3** | 54 | Small forehand again | `in` | 28° a frame |
| Full wind-up | 66, wait to 72 | Coil 34 to 37°, 12 cm back, 10 cm down; arm far up and back | `out`, `inout` | |
| **Hit 4, the big one** | 77 | Lunge cut: hips 20 cm forward, 17 cm down; front foot steps 30 cm | `in` | 58° a frame |
| Follow-through | 86 | Hips 28 cm forward, 22 cm down | `out` | |
| End of the hold | 108 | Same low pose | `inout` | |
| Home | 134 to 137 | Standing | `inout` | |
| End | 140 | Still | | |

Hit marks for `content/clip_marks/<id>.tres`: 0.4333, 0.6667, 0.9 and 1.2833 s. Gaps are 14, 14 and 23 frames (the last 1.6 times longer, R11); the last hit's arm is 1.6 to 2.1 times faster than the small ones; put the biggest damage share on it (R12). Lint for the light moment: 0 FAIL, 0 WARN. With the game's freezes (6, 6, 6 and 12 frames) it takes 170 frames (2.8 s) on screen.

### 5.3 A spin that the checker cannot judge (`C02SpinSweep.json`)

A copy of 5.1 whose hips turn from 45° away to a full 360° in steps under 180° and stay on the spot. Lint passes it with 0 FAIL and 0 WARN, but lint reads angles only: the feet stay planted, so on a model the legs would twist (**guess**). It is kept as a warning example for R13, not as a move to use.

## 6. What is unknown or disputed

- **Where Star Rail's damage lands inside a skill.** Our copies have no damage timing, and the project's hit marks were partly guessed to match the game's hit counts. The "main blow" in this report is a body measure.
- **Star Rail support skills.** No support or healer hero's clips are in the repository, and no maker has written about them. The buff and heal templates (2.8) are guesses built from casters, B10 and C07.
- **Whether the extra time should go before or after the blow.** Star Rail puts more of it before (main blow about 2 times later, after it 1.3 times), Wuthering Waves and Granblue after (1.8 and 3 times). Both are inside A03's timing table, which grows both sides; nobody has compared them in our game.
- **How much of Star Rail's skill size comes from the camera.** Skills have their own camera clips, but the project has not decoded Star Rail skill cameras (only ultimates). So rule R5's "half again" contrast is set from the body data alone.
- **Travel.** The importer removed most sideways travel, so only Welt's and Saber's travel numbers are real. Star Rail heroes may travel more in the game than our copies show.
- **Facing turns in acrobatic clips** are rough (2.2).
- **The wiki hit splits** were read through a summarising tool, and the table does not label every row with its ability. Treat the 61 of 93 count as approximate.
- **Area moves by body alone.** Star Rail's blast skills do not share one body shape (a lunge, a dive, a two-stage jump, a summon). The "wide arc or the ground" rule (R16) is a guess.
- **The recipes have not been watched.** Godot is not installed in this research machine. The first test should be: build 5.1 and 5.2 on one hero, play them next to the hero's basic with the game's freezes, and judge from the battle camera.

## 7. Sources

All web pages opened on 2026-12-23. "Read" means I read the page itself, through a summarising tool, so check the original before quoting it word for word.

**Makers and official data**

- **S1** 4Gamer, report on Chengnan An's GDC 2025 Honkai: Star Rail talk, Japanese. Read. https://www.4gamer.net/games/599/G059954/20250321048/
- **S10** Jonathan Cooper, "The 12 principles of animation in video games", excerpt from *Game Anim: Video Game Animation Explained*, Game Developer, 2019-05-13. Read. https://www.gamedeveloper.com/production/the-12-principles-of-animation-in-video-games
- **S11** Capcom, Street Fighter 6 official frame data, Sagat. Read; parts of the super-art rows were garbled in the copy. https://www.streetfighter.com/6/en-us/character/sagat/frame
- **S14** Rory Alderton (Riot Games), "Dev Blog: Champion Animation", 2014-09-26, archived copy. Read. https://archive.runeterra.net/na/riot-official/TEleAaEu
- **S15** CGWORLD, interview with the BLUE PROTOCOL battle animators (平下陽二郎, 池田竜治), 2023-05-01, Japanese. Read. https://cgworld.jp/article/202305-blueprotocol1.html

**Game data from fan and community sites** (they quote or extract the game's own text and numbers)

- **S3** Prydwen, Welt. Read. https://prydwen.gg/star-rail/characters/welt
- **S4** Icy Veins, Saber skills. Read (stored copy of 2026-12-15). https://www.icy-veins.com/honkai-star-rail/saber-profile
- **S5** Icy Veins, Archer skills. Read. https://www.icy-veins.com/honkai-star-rail/archer-profile
- **S6** Icy Veins, Gilgamesh skills. Read. https://www.icy-veins.com/honkai-star-rail/gilgamesh-profile
- **S7** Icy Veins, Mydei skills. Read. https://www.icy-veins.com/honkai-star-rail/mydei-profile
- **S8** Honkai: Star Rail Wiki (Fandom), Phainon. Read. https://honkai-star-rail.fandom.com/wiki/Phainon
- **S9** Honkai: Star Rail Wiki (Fandom), Damage: hit split table and target tags. Read. https://honkai-star-rail.fandom.com/wiki/Damage
- **S12** Ultimate Frame Data, Ryu (Smash Ultimate). Read. https://ultimateframedata.com/ryu
- **S17** gcsim (Genshin simulator), `internal/characters/{kokomi,qiqi,barbara,bennett,kaeya}/skill.go` at commit `e86d15dd460a02491ad4d9305525c434d0763de4`. Read (downloaded). https://github.com/genshinsim/gcsim

**Analyses by others**

- **S13** New Frame Plus, "How to Animate a Smash Bros Attack", transcript, on Masahiro Sakurai's GDC 2008 talk. Read. https://amara.org/subtitles/I8Bnr4dEmv1u/en/1/download/How%20to%20Animate%20a%20Smash%20Bros%20Attack%20%20LINK.en.txt
- **S16** Jerry Zhang, "Anatomy of an Enemy Attack in Dark Souls 3", Game Developer, 2022-05-31. Read. https://www.gamedeveloper.com/game-platforms/anatomy-of-an-enemy-attack-in-dark-souls-3

**Searched, nothing usable found:** Star Rail skill animation lengths or support-skill animation notes (English, Japanese); a Japanese motion designer's rule for big against small moves beyond S15; For Honor's official light and heavy attack timings (Ubisoft's article gives only examples). The Fandom wiki's raw text and the Street Fighter wiki mirror refused automated access.

**This project's files**

- **R1** `docs/research/animation/results/A03-timing-and-spacing.md` (timing table, heavy recipe, multi-hit spacing)
- **R2** `docs/research/animation/results/B05-wuthering-waves.md`
- **R3** `docs/research/animation/results/B09-granblue.md`
- **R6** `docs/research/animation/results/B01-honkai-star-rail.md`
- **R8** `CONTEXT.md` (light and heavy attack)
- **R9** `content/skins/*_default.tres`, `content/moves/*.tres` (which clip plays each move, hit counts)
- **R10** `content/clip_marks/*.tres`, `tools/anim/detect_hits.gd`, `docs/state-log.md`, `docs/pipeline/*-journey.md`
- **R11** `pipeline/<id>/clips.json`, `tools/anim/import_clip.gd` (import options)
- **R12** `docs/plans/hsr-ultimate-effects.md`, `docs/state-log.md` (Star Rail camera and effect clips)
- **R14** `docs/art/target.md` (pace budget)
- **R15** `docs/research/animation/results/C07-ranged-and-magic.md`
- **R16** `docs/research/animation/results/B10-persona-metaphor.md`
- Also read: `B04-zenless-zone-zero.md` (ending moves for skills), `B12-action-game-benchmarks.md`, `.claude/skills/animate-moves/SKILL.md` and `references/timing.md`, `tools/anim/lint_recipe.py`, `docs/pipeline/authoring-animations.md`.
