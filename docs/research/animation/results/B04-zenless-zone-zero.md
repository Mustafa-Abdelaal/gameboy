# B04: Character animation in Zenless Zone Zero

Research date: 2026-12-23. Every web page in the source list was opened on that date. This report rests on what the makers have said in interviews and articles; nothing here was measured on Zenless Zone Zero clips (section 2.2 says why).

## 1. Read this first

1. **The answer:** Zenless Zone Zero (ZZZ) feels the way it does because its fight moves are posed by hand at a full 60 frames a second, around very clear poses, and every character gets its own small "ending moves" (the pose and gesture after a skill) and its own camera. The studio hand keys combat because, in its words, motion capture loses the force, and it spends the saved attention on tiny details: each swing is "a dozen to twenty frames", one finisher packs a slow-down, stop, turn, draw and sheathe into 50 frames, and one hero has 25 ending moves out of 130 clips.
2. **How sure:** high on *how* it is made (several developer interviews in Japanese, Chinese and English agree). Low on exact frame counts for each phase: the studio publishes only a few, video sites are blocked in this research setup, and the project holds no ZZZ clips, so every per-phase number below that is not in a quote comes from our own earlier Star Rail measurements and is marked so.
3. **Try this first:** give every skill and heavy attack its own ending move: after the hit, a held pose, then a short, character-specific gesture (sheathe, spin the weapon, sit on it, brush the coat) that takes the momentum out of the body, inside about 50 frames, before going back to the idle. Section 5 has a tested recipe for one.

**How to read the marks**

- **verified**: I read the original source myself (an interview or the studio's own article). Translations from Japanese and Chinese are mine.
- **reported**: someone else says so: a player's article, a fan video summary, or a magazine retelling.
- **guess**: my judgement, or a number borrowed from another of our reports. Test it before you trust it.

## 2. Findings

### 2.1 Words you need

| Word | Meaning |
|---|---|
| Frame | One picture. All counts are at 60 frames per second unless said otherwise, so 1 frame is 1/60 second and 60 frames is 1 second. |
| Clip | One saved movement, such as one attack. ZZZ's makers call each one a "motion module" (动作模组). |
| Hand keyed | A person sets the poses by hand and the computer fills in between. The Chinese word is 手K ("hand K", K for key). |
| Motion capture (mocap) | Recording a real performer's movement with sensors. |
| Reference | Video the animator films of themselves or someone else acting the move, to copy from. |
| Key pose | A pose set at one time. A **recipe** in this project is a small file of key poses. |
| Silhouette | The outline of the body. A clear one reads even as a black shape. |
| Wind-up | The pull-back before a strike. |
| Strike | The fast part of an attack, from wind-up to contact. |
| Follow-through | Parts that keep moving after the main action stops (hair, coat, the weapon). |
| Ending move (收招, 後隙のモーション) | What a character does after a skill lands and before it can act again: a pose, a weapon gesture, a settle. ZZZ treats these as designed moments, not filler. |
| Momentum disposal (卸力) | Showing where the force of a move goes when it ends: into a turn, into a prop, into the ground. |
| Hit stop | The game freezing both bodies for a few frames at contact. |
| Held frames | Showing the same pose for 2 or 3 frames in a row, like hand-drawn anime. The opposite is smooth "ones": a new pose every frame. |
| Impact frame | One or two flashed frames at a big hit, often high-contrast or black and white, from anime. |
| Bone scaling | Making a limb longer, shorter or thicker for a few frames to exaggerate a pose. |
| Cinematic rig | The rig used for cutscenes. ZZZ's has more controls than the in-game one. |
| Chain attack, perfect dodge, perfect assist | ZZZ's real-time combat moments: a team-mate jumps in after a stagger; a dodge at the last moment slows time; a team-mate parries for you. They matter here because each comes with its own slow-down and camera. |

### 2.2 What I could and could not do

- **No ZZZ clips in this repository.** `assets/characters/` holds Star Rail, Honkai Impact 3rd (Kiana) and other models, but no ZZZ ones, so I could not measure clips the way B01 did for Star Rail. **verified** (file list read on 2026-12-23)
- **No video.** YouTube and its video servers are refused by this setup's network rules, so I could not step through gameplay frame by frame. The brief asks for a frame-by-frame breakdown of an idle, a basic attack, a skill, a hit and a return; **I could not do that from footage.** Section 5 rebuilds one move from the frame counts the studio itself published, and section 6 lists what is missing.
- **What I did instead:** read every developer interview and studio article I could find in English, Japanese and Chinese (ten developer sources, section 7), separated them from player articles, and wrote and checked one example recipe with the project's own lint script.

### 2.3 What the makers have said

**Combat moves are hand keyed. Motion capture is kept for a few idles and background people.**
The animation team told the Japanese magazine Animedia (December 2024, reprinted by Game*Spark) that they rarely use motion capture for character motion, "sometimes for specific idle motions and NPCs", and that "character combat is basically built by animators." Their reasons: capture struggles with powerful movement and "often depends on the actor's ability." They say they accept some lost efficiency for better staging. **verified** [S1] A Chinese translation of the same interview says main characters' combat moves are "almost entirely made by hand." **verified** [S2] An interview with the head of action design (December 2025) says the game is known for "character animation at a full 60 frames and close to fully hand keyed." **verified** [S3]

**Animators act the move out and film themselves.**
The animators test moves on their own bodies. For Nekomata (a cat girl) an animator lay on the floor copying how a cat crouches. They use an acting room, film reference, and where possible learn the character's real skill, such as boxing for Lighter and skating for Jane Doe. **verified** [S1, S2] Famitsu's interview says the same: they draw on other anime and "act out the character themselves in an acting room to use as filming reference." **verified** [S4] The team also filmed a member doing a sword-flourish for Ye Shunguang. **verified** [S3]

**The numbers the studio has published.** From the Hoshimi Miyabi behind-the-scenes article (HoYoverse, December 2024) **verified** [S5]:

- Characters "can perform three to four skills in one second", where most 3D games allow about one. At 60 frames a second that is one action every 15 to 20 frames.
- Each swing, slash or attack is made in "a dozen to twenty frames" (12 to 20).
- Her ultimate's finishing move: "within 50 frames" she slows, stops abruptly, changes direction, draws her blade and sheathes it.
- She has 130 motion modules, 25 of them ending moves. The sheathe includes the slow draw-back of the blade, the quick return into the scabbard, the metal click and the body's inertia.
- Each Agent (playable character) has roughly 100 to 140 motion modules.
- The team expected players to miss the final frames of the ending moves in fast play and kept them anyway, "as an Easter egg for close viewers".

**Every frame is tuned; the producer judges feel in frames.**
Producer Li Zhenyu: the team tried to make each animation, "especially ult animations," different "in each frame", because "the feelings can be measured in a frame." **verified** [S6] He told 3DJuegos that what he learned from Street Fighter is "how they give players feedback on every frame of combat", and that ZZZ's attack and movement animations work frame by frame to give the same feedback. **verified** [S7] He wants "each punch [to] really feel like it's on flesh." **verified** [S6, S8]

**Clean pictures: effects only at the instant of the hit.**
Li says the team avoided Genshin Impact's heavy effects, because in an action game the player must see the movement clearly; ZZZ takes "a more subtle approach." **verified** [S6, S8] A GameGrape writer's play notes say the flashy effects "appear only in the instant of the attack" rather than as screen-filling particles. **reported** [S9]

**Posing: silhouette first, wind-ups off the body's axis, momentum shown going somewhere.**
The head of action design [S3] **verified**:

- "A clear pose silhouette is key to keeping the character readable" in fast combat.
- Follow-through is stressed.
- Wind-ups push the weapon or limbs off the body's centre line to show power gathering; recoveries show whole-body flow.
- Ye Shunguang sits on her sword case after attacks: the body turn and the case absorb the momentum (卸力). A variant tilts the case to suggest charging.
- Her motion deliberately plays down physical heaviness. An early meditation pose was cut because it did not fit her personality.
- Zhao, a small character with a blade twice her size, has a low centre of gravity; her weapon leads the motion and her body follows it. Stopping after a run has at least four animation states.

**Recovery poses are checked one by one, and some characters are designed from the animation.**
Li says he always checks a character's "hand feel, control feel and camera work", and reviews "each character's pose after a skill (the recovery motion)." Recently the team has tried "working backward from the animation team" to design characters, starting from how they move and how the weapon is shown. Earlier, weapon designs finished first sometimes failed once animated. **verified** [S10]

**Camera: a hand-set camera per character is "a second animator".**
Many characters have custom, hand-placed cameras for their moves, which the team calls a "second animator." Examples: for Ye Shunguang's ultimate the camera shows her body, tilts up to the sword formation, then pushes in; when she jumps off a sword the camera rises first, then comes closer; Alice's finisher ends on a perfectly symmetrical first frame and the camera pulls up to show a pentagram. The team sees the action-game camera as "the player's eye." **verified** [S3] A writer's play notes say camera moves join only "the few frames of a parry." **reported** [S9]

**Cinematics use a richer rig with free limb scaling. That is for cutscenes, not fight clips.**
After the first closed test the team rebuilt the cutscene rig "from scratch" on top of the game rig, adding "dozens of controllers to the face alone" and making "hands and feet freely scalable." They add more controls when a camera shot needs them. **verified** [S1, S2] Nothing I found says combat clips scale bones. **guess** that they do not, or not much (see section 6).

**Hair is the hardest part.**
The team calls hair "the main technical challenge", because ZZZ's blocky, striped hair styles do not simulate well. They use Maya's dynamics inside the rig and simple plug-ins for easy scenes; a physics specialist does part of it and the rest is fixed by hand, and "in action scenes the hair shape has to be controlled frame by frame." **verified** [S1, S2] These statements are about cutscenes; in-game hair is not described. **guess** that the game uses springs with hand-made limits.

**Several versions, pick the best.**
For Hoshimi Miyabi's first-encounter scene they made three versions (one strictly on the storyboard, one with the animator's changes, one with added ideas) and chose one. They also make unrequested alternative versions. "Animation quality is often decided by very small details." **verified** [S1, S2] (Game*Spark's reprint renders her name as "Masa" and the Chinese translation as "Yae"; both stand for 雅, Miyabi.)

**Separate teams; long move lists.**
Cutscenes and combat motion have separate teams, each with direction, storyboard, animation, lighting and effects roles. Most members come from film or CG. The character "action module" is "a fairly complex type that demands advanced design and production capacity." **verified** [S4] The project began in 2020 with 12 people and passed 400 by mid-2024. **verified** [S8]

**Small character touches in ordinary moves.**
An official behind-the-scenes video on combat design (summarised by Icy Veins, mid-2025) says Alice's animations stress symmetry, with "perfectly centered" ultimate cameras, and that she does rabbit-like gestures such as a back-kick on her dodge counter. Ukinami Yuzuha's first idea (blades from her umbrella) was reworked "after the visuals did not land". **reported** [S11]

**Reference and timing in cutscenes.**
HoYoverse's ZTALK story video (December 2025, summarised by Icy Veins) says animators act scenes and record themselves for "expressions, gestures and timing" and combine that with "classic animation" principles. **reported** [S12] A fan analysis video of combat says the team uses squash and stretch, anticipation, smear meshes on Billy's gun spin, and impact frames mainly in ultimates and some cutscenes. **reported** (a fan's reading, not the studio) [S13]

### 2.4 How the parts of a move fit together (what the sources add up to)

This is my reading of the sources above, not a frame count from the game.

1. **Idle:** the studio says capture is sometimes used for "specific idle motions" [S1], so idles may be the one place where captured, softer motion is fine. No numbers published. **guess**
2. **Basic attack string:** each swing 12 to 20 frames [S5]; a new action can start every 15 to 20 frames in fast strings [S5]. Within that, the strike itself must be very short: our Star Rail measurement found strike rises of 1 to 3 frames and falls of 2 to 6 (B01, R5). **guess** that ZZZ is similar.
3. **Skill or heavy:** a wind-up off the centre line, a clear silhouette at the hit, effects only at contact [S3, S6, S9].
4. **Ending move:** a held pose, then a character-specific gesture that takes the momentum somewhere (sheathe, sit on the case, spin the gun), up to about 50 frames for a finisher [S3, S5, S10].
5. **Return:** smooth, at 60 frames, back to the idle. No numbers published.
6. **Hit reaction:** a writer counted "over ten" different enemy reactions depending on the attack [S9] **reported**. No frame counts published.
7. **Camera:** per-character hand-placed shots on skills and ultimates; camera moves held back to the key frames [S3, S9].

### 2.5 Methods: what is known, what is not

| Method | ZZZ | Mark |
|---|---|---|
| Hand keyed or motion capture | Combat hand keyed; capture for some idles and NPCs | verified [S1, S2, S3] |
| Frame rate | Smooth 60 frames a second | verified [S3] (the interviewer's words, in an interview with the head of action design) |
| Held frames ("on twos") | None mentioned in any source for combat | not found |
| Bone scaling | Free limb scaling in the cutscene rig | verified [S1]; combat not found |
| Swapped meshes | Ye Shunguang's 1,000-sword ultimate uses "effect swords" instead of model swords | verified [S3] |
| Extra bones | Cutscene rig: "dozens of" face controls and more added per shot | verified [S1] |
| Camera cheats | Hand-set per-character cameras; symmetric framing (Alice); scale the effect up and the character down in one shot (Ye Shunguang) | verified [S3] |
| Faces | Cutscene face rig with dozens of controls; in-game face method not described | verified [S1] / not found |
| Hands | Nothing published | not found |
| Hit stop | Nothing published with numbers; slow motion on perfect dodge and chain attacks | verified (the slow-motion idea) [S14]; numbers not found |
| Effects | Kept off the screen except at contact; hand-made effect models (150 frost models for Miyabi) | verified [S5, S6] |

### 2.6 What a one-person project can copy, ranked by gain for the effort

All rankings are my judgement (**guess**), built on the findings above.

| Rank | What | Why it pays | Cost |
|---|---|---|---|
| 1 | An ending move for every skill and heavy: hold, then a short character gesture, inside 50 frames | The studio's clearest signature; the producer checks it per character [S5, S10] | One extra recipe part per move |
| 2 | Write one line per character before posing: real skill (boxing, skating, fencing) and personality, and pose from it | Their reference process starts here [S1, S3]; it gives a small AI model something concrete to aim at | Free |
| 3 | Push the wind-up off the body's centre line and check the silhouette at the hit | Stated rules [S3]; cheap to check by eye on a black outline | Free |
| 4 | Show where the momentum goes at the end of a move (a turn, a prop, a foot slide) | Stated rule [S3]; fixes moves that just stop | Small |
| 5 | Effects only on the contact frames | Keeps the picture clean [S6, S9]; we already have hit effects | Free |
| 6 | Make two or three timing versions of each key attack and pick one | The studio does it [S1]; recipes make versions cheap | Some build time |
| 7 | A hand-set camera per character for its skill, moving only on key frames | "Second animator" [S3]; we already have a cue player | Medium |
| 8 | Small personality ticks in dodges, hits and idles | Alice's rabbit kick [S11]; makes a reused clip feel owned | Small per tick |
| 9 | For a huge weapon, let the weapon lead and the body follow | Zhao [S3] | Small |
| 10 | Limb scaling and extra face controls | Cutscenes only [S1]; recipes cannot scale bones yet | Large; leave for the cinematic skill |

## 3. Rules table

Numbers are frames at 60 per second. "Lint" means `python3 tools/anim/lint_recipe.py <recipe> --moment <moment>`. A number marked "from B01" is our own Star Rail measurement, used because ZZZ has published none.

| # | Rule | Numbers | Which moves | How to check | Source | Mark |
|---|---|---|---|---|---|---|
| Z1 | Hand key every attack, skill and hit. Captured or stock clips are fine only for idles and background characters. | none | All combat moves | Check where each clip came from in the animation catalog | S1, S2, S3 | verified (the studio's practice) / guess (that it suits us) |
| Z2 | Before posing a character, write its real skill and personality in one line each and pose from them. | none | All | Eye: does the pose fit the line? | S1, S3 | verified practice |
| Z3 | Keep each swing of an attack inside 12 to 20 frames, wind-up to the end of the follow-through. | 12 to 20 per swing | Basic attack, each hit of a string | Count frames from the wind-up key to the follow-through key | S5 | verified (the published number) / guess (that their "swing" means wind-up to follow-through) |
| Z4 | Inside the swing, keep the strike itself very short and the stop hard. | Strike rise 1 to 3, fall 2 to 6 (from B01) | Basic attack, skill | Lint; B01 script T2 | B01 R5 | guess for ZZZ |
| Z5 | In a multi-hit string, start a new action every 15 to 20 frames. | 3 to 4 actions per second | Basic attack strings, combo skills | Count frames between strike keys | S5 | verified (published) |
| Z6 | Give every skill, heavy and finisher its own ending move: hold the hit pose, then a short gesture that suits the character, then return. | Finisher ending inside 50 frames; Miyabi has 25 ending moves out of 130 clips | Skill, heavy, finisher | Eye; count frames from the last hit to the start of the return | S5, S10 | verified |
| Z7 | In the ending move, make a slow part and a fast part: a slow draw-back, then a quick snap home, then the body's small overshoot. | Inside 50 frames; split guessed in section 5 | Sheathes, weapon spins, ending gestures | Eye; lint (no FAIL) | S5 | verified (order) / guess (split) |
| Z8 | Push the weapon or limbs off the body's centre line in the wind-up. | none | Wind-ups | Eye from the battle camera: is the weapon outside the body outline? | S3 | verified |
| Z9 | Check the silhouette at the hit pose and the held pose. | none | Every key pose | Eye on a black outline | S3, S10 | verified |
| Z10 | End a move by showing where the force goes: a body turn, a prop taking the weight, a foot slide. Do not just stop. | none | Recoveries, ending moves | Eye | S3 | verified |
| Z11 | With a weapon much larger than the body, move the weapon first and let the body follow a few frames later. | Offset not published; try 2 to 4 frames | Heavy-weapon characters | Eye; compare the first moving frame of the weapon and the chest | S3 | verified (rule) / guess (offset) |
| Z12 | Animate at a full 60 frames a second; do not step ordinary moves on twos. | 60 frames a second | All combat moves | Clip sample rate | S3 | verified (interview wording) |
| Z13 | Keep big effects to the contact frames; leave the body visible the rest of the time. | none | Attacks, skills | Eye; effect start and end against the hit frame | S6, S8, S9 | verified (aim) / reported (observation) |
| Z14 | Move the camera on the key frames of a move (the parry, the hit), not all through it. | none | Skills, parries | Camera cue times against hit times | S9 | reported |
| Z15 | Give each character a hand-set camera for its skill and ultimate, framed for that move (symmetric for a formal character). | none | Skills, ultimates | Eye | S3 | verified |
| Z16 | Make two or three timing versions of each important attack and keep the best. | 3 versions | Signature attacks | Build the versions; compare strips | S1 | verified |
| Z17 | Add one personality tick to small moves (dodge, hit, idle). | none | Dodges, hits, idles | Eye | S11 | reported |
| Z18 | Give enemies different reactions for different hits, not one flinch. | Over 10 per enemy | Hit reactions | Count hit clips per enemy | S9 | reported |
| Z19 | Keep bone scaling and extra face controls for cinematics. | none | Ultimates, cutscenes | none | S1 | verified (their split) / guess (that combat does not scale) |

## 4. Symptoms table

| What looks wrong | Likely cause | Fix |
|---|---|---|
| The move hits, then the character just stands back up; it feels unfinished | No ending move | Add a hold and a short ending gesture (Z6, Z7) |
| The character stops dead after a big swing, as if hitting a wall | Momentum has nowhere to go | Turn the body or put the weight into a prop or a foot slide (Z10) |
| The wind-up is hard to read from the battle camera | The weapon stays inside the body outline | Push it off the centre line (Z8); check the silhouette (Z9) |
| Two characters with the same clip feel identical | No character-specific details | Add a tick or a different ending move (Z2, Z6, Z17) |
| Big attacks look like a cloud of particles | Effects last too long and cover the body | Show effects only on the contact frames (Z13) |
| A captured or stock clip feels floaty in a fight | Captured motion lacks force | Hand key the strike or replace it with a recipe (Z1) |
| A string of hits feels slow | More than 20 frames per action | Tighten to 15 to 20 frames per action (Z5), keep the strike short (Z4) |
| A huge sword looks weightless | Body and weapon move together | Let the weapon lead (Z11) |
| The camera keeps moving and the move is hard to follow | Camera moves through the whole move | Move it only on key frames (Z14) |
| A move looks fine but nobody can say why it is dull | One version, never compared | Make three versions and pick one (Z16) |

## 5. Worked example: a sword heavy with a Miyabi-style sheathe ending

**What is from ZZZ:** the order and the size of the ending: within 50 frames, a slow draw-back, a quick return into the scabbard, the click, and the body's inertia [S5]; a swing of 12 to 20 frames [S5]; the ending as a character's own moment [S5, S10].
**What is mine:** every frame number below. I built them on the project's existing `HeavySlash` recipe and our measured Star Rail strike numbers (B01). **guess**

The recipe is `results/B04-example/B04_SlashSheathe.json` (108 frames, 1.8 seconds, eased keys). It passes the project's lint as a heavy attack with 0 FAIL and 0 WARN, both as written and with the hand-placement keys removed so that the strike checks run. **verified** (lint run 2026-12-23). I could not build it in Godot here, so nobody has looked at it moving yet.

| Frame | Time (s) | Key pose | ZZZ idea it shows |
|---|---|---|---|
| 0 to 16 | 0 to 0.26 | Ease into the wind-up: sword arm back and up, hips and chest turned away, weight on the back foot | Wind-up off the centre line (Z8) |
| 16 to 20 | 0.26 to 0.34 | Hold the loaded pose (moves only slightly) | Clear silhouette before the strike (Z9) |
| 20 to 25 | 0.34 to 0.42 | Strike: arm whips across, hips and chest snap round, front foot steps in | Short, hard strike (Z4) |
| 25 to 31 | 0.42 to 0.52 | Follow-through with a small overshoot, head and chest keep turning | Follow-through (S3) |
| 31 to 42 | 0.52 to 0.70 | Hold the finish pose (frames 16 to 42 make one swing of about 26 frames; trim the hold to 3 to 5 frames to land inside the 12 to 20 of Z3 for a basic attack) | Swing length (Z3) |
| 42 to 66 | 0.70 to 1.10 | Ending move, slow part: the body unwinds, the sword hand draws the blade back towards the left hip | "Slow draw-back of the blade" (S5) |
| 66 to 72 | 1.10 to 1.20 | Ending move, fast part: the hand snaps onto the hilt at the left hip, the chest dips with the push | "Quick return to the scabbard" (S5); put the click sound and the sword's change to the hip slot on frame 72 |
| 72 to 81 | 1.20 to 1.35 | The body's inertia: hips, chest and head overshoot a little and come back | "Body inertia" (S5) |
| 81 to 92 | 1.35 to 1.53 | Settle into a calm, sheathed pose (frames 42 to 92 are the 50-frame ending) | "Within 50 frames" (S5) |
| 92 to 108 | 1.53 to 1.80 | Return to the stance | Smooth 60-frame return (Z12) |

To use it: the sword has to switch from the hand to the hip slot on frame 72 through the character's `weapons` track (see `docs/pipeline/authoring-animations.md`, worked example A), which this example leaves out because the weapon name depends on the character.

## 6. What is unknown or disputed

- **No frame-by-frame data for ZZZ.** I found no developer or player source with frame counts for an idle, a hit reaction, a return or a hit stop, and could not step through footage (video sites blocked here). Best next step: if the project can export ZZZ clips the way it exports Star Rail ones, measure them with the B01 scripts. **guess** that the same tools would open them; I did not check.
- **What "a dozen to twenty frames" counts.** The Miyabi article [S5] does not say whether a swing includes its wind-up and hold, or whether its frames are 60 per second (the game runs at 60, so this is likely). Rule Z3 assumes both. **guess**
- **"Three to four skills in one second"** [S5] is a promotional comparison, not a measured rule. Treat Z5 as a ceiling for fast strings, not a target for every move.
- **Bone scaling.** Free limb scaling is stated for the cutscene rig only [S1]. Our first pass (`first-pass/anime-games.md`) lists ZZZ under "bone scaling on fists and feet"; nothing I read supports that for fight clips. That line should be read as cutscenes only.
- **"Animation team proposed movement ideas first"** was marked reported in the first pass [3]. The producer now says it directly [S10], so it is verified.
- **Held frames.** No source mentions anime-style held frames in ZZZ's combat; the head-of-action-design interview describes full 60 frames [S3]. A fan video says impact frames appear mainly in ultimates and some cutscenes [S13]. **reported**
- **Disney.** A social media post claims the team confirmed its cutscenes are "inspired by Disney". The summary of the official video I read [S12] does not say so. Not confirmed.
- **Recipe easing.** The brief says recipes cannot set easing per key. They can now (ease words in `docs/pipeline/authoring-animations.md`); the example uses them.
- **In-game hair and faces.** The hair and face statements [S1] are about cutscenes. How the game itself drives them is not published.

## 7. Sources

All opened on 2026-12-23. Translations are mine.

| # | Source | Used in | Mark |
|---|---|---|---|
| S1 | Game*Spark, 11 Dec 2024, interview with ZZZ's design and animation teams, reprinted from Animedia, December 2024 (Japanese): https://www.gamespark.jp/article/2024/12/11/147674.html | 2.3, 2.5, Z1, Z2, Z16, Z19 | verified |
| S2 | GCORES, 23 Dec 2024, Chinese translation of the same Animedia interview: https://www.gcores.com/articles/192638 | 2.3 | verified (translation of S1) |
| S3 | 动画学术趴 (Pel), interview with ZZZ's head of action design, Bilibili 31 Dec 2025 (Chinese): https://www.bilibili.com/read/cv44564737 ; also on GCORES 4 Jan 2026: https://www.gcores.com/articles/209117 | 2.3, 2.5, Z2, Z8 to Z12, Z15 | verified |
| S4 | Famitsu, 2 Jan 2025, interview with the ZZZ development team on version 1.4 (Japanese): https://www.famitsu.com/article/202501/27956 | 2.3 | verified |
| S5 | HoYoLAB, version 1.4 special issue, "Hoshimi Miyabi: Behind the Scenes with the Dev Team" (about 17 Dec 2024): https://www.hoyolab.com/article/35641363 | 1, 2.3, Z3, Z5 to Z7, section 5 | verified |
| S6 | Pocket Tactics, 19 Jun 2024, interview with producer Li Zhenyu: https://pockettactics.com/zenless-zone-zero/interview-2 | 2.3, Z13 | verified |
| S7 | 3DJuegos, 19 Jun 2024, interview with Li Zhenyu (Spanish): https://www.3djuegos.com/juegos/zenless-zone-zero/noticias/one-piece-spider-man-han-convertido-tendencia-street-fighter-parte-su-adn-ahora-zenless-zone-zero-quiere-llevarlo-paso-alla | 2.3 | verified |
| S8 | GameGrape via Tencent News, 24 Jun 2024, Li Zhenyu interviews collected (Chinese): https://news.qq.com/rain/a/20240624A09DG800 | 2.3, Z13 | verified (compiled from several interviews) |
| S9 | GameGrape (Yan Jinyan), TapTap, 5 Jul 2024, "聊聊《绝区零》" (Chinese): https://www.taptap.cn/moment/558510497486344118 | 2.3, Z13, Z14, Z18 | reported (the writer's play notes; developer quotes in it are verified) |
| S10 | Denfaminicogamer, 19 Aug 2025, interview with Li Zhenyu, page 1 (Japanese): https://news.denfaminicogamer.jp/interview/250819z | 2.3, Z6, Z9 | verified |
| S11 | Icy Veins forum post by Jaym0 (mid 2025), summary of HoYoverse's "Expert Challenge: Behind the Combat Design of Zenless Zone Zero": https://www.icy-veins.com/forums/topic/84375-zenless-zone-zero-devs-reveal-combat-design-secrets/ | 2.3, Z17 | reported (summary of an official video I could not watch) |
| S12 | Icy Veins, 22 Dec 2025, summary of HoYoverse's "ZTALK: Behind the Scenes of Zenless Zone Zero's Story": https://www.icy-veins.com/zenless-zone-zero/news/how-zenless-zone-zero-build-its-storytelling-and-cutscenes/ | 2.3, 6 | reported |
| S13 | LilysAI note of the fan video "The BIG Secret Behind the Animations of Zenless Zone Zero": https://lilys.ai/notes/807607 | 2.3, 6 | reported (a fan's analysis) |
| S14 | HoYoLAB, "Ridu Creator Notes Vol. 1", interview with Li Zhenyu (about 30 Apr 2024): https://www.hoyolab.com/article/27972591 | 2.5 | verified |

Read but not used for rules, because they hold no animation facts: GAME Watch interview with Li Zhenyu, 28 Jun 2024 (https://game.watch.impress.co.jp/docs/interview/1604021.html); TechRaptor interview, 12 Sep 2023 (https://techraptor.net/gaming/features/zenless-zone-zero-interview-hoyoverse); GamesRadar+ 2.0 interview, 6 Jun 2025; player articles on GCORES (185725, 175469, 185088); the Bilibili wiki combat page (no frame numbers); Game8's dodge guide (no frame numbers).

Searched without finding developer material: GDC and CEDEC talks on ZZZ animation; ZZZ frame data for dodges and hit stop in English and Chinese.

Project files read: `docs/research/animation/first-pass/anime-games.md`, `results/B01-honkai-star-rail.md` (rules R5 and the strike numbers), `docs/pipeline/authoring-animations.md`, `tools/anim/lint_recipe.py`, `tools/anim/recipes/HeavySlash.json`.
