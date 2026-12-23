# A10 answer: idle stances, and keeping a waiting character alive

## 1. Read this first

1. **Answer:** a waiting character looks alive when the *body* moves very little but never in lockstep, something soft (hair, cloth) keeps moving, and the repeat is longer than the eye can follow. Star Rail's battle idles move the chest less than 1°, loop every 1.7 to 2.3 s, and get their life from hair and cloth that swing 1° to 18°. Personality comes from the stance and from rare gestures, not from bigger breathing.
2. **How sure:** high on what the clips in our repo do (I measured 30 idle and loop clips, body part by body part). High on chest movement, weight shifts and blinks in real people, because I read the studies; the breathing rate comes from a textbook quoted by Wikipedia. Medium on the exact limits I set for our recipes, because nothing was played in Godot or judged on screen. Low on how much players notice any single fix.
3. **Try first:** start each fighter's idle at a different moment instead of all at 0 (one line in `game/battle/combatant_view.gd`, section 2.8), then make our shared `Idle` recipe smaller and out of step, using the ready recipe in section 5.1.

**Marks.** **verified** = I read the original page, paper or file, or ran the measurement or test myself (then it says *measured* or *tested*). Measured facts describe the clips in our repo, not all games. **reported** = someone else says so, or I read only a summary. **guess** = my judgement; test it. Unless a row says otherwise, every page was opened and every test was run on **23 December 2026**. Project files are from `main` at commit `daf6986`. Codes such as S3, P2 and M1 are listed in section 7.

**What other reports own.** Why loops hitch and how to match the seam: A01 (rules 25 to 27). The 12 principles: A02 (its rule "keep idles nearly still" points here). The idle *stance* (turned away from the enemy, feet apart): A05 rule 20. Hair and cloth physics: research 07 and D01. Faces and eyes: D02. This report owns the *small motion on top of the stance*, the loop, and how idles show personality.

## 2. Findings

### 2.1 Words you need

- **Idle:** the clip a character plays while waiting for its turn. It is on screen longer than any other clip.
- **Loop:** a clip that starts again as soon as it ends. The **seam** is the moment it jumps from the end back to the start.
- **Breath cycle:** one breath in and one breath out. Its length in seconds is its **period**.
- **Weight shift:** the body leaning its weight more onto one foot, then the other.
- **Sway:** the slow, small drift of a standing body that keeps its balance.
- **Lockstep:** every body part reaching its highest or lowest point on the same frame. It looks like a machine.
- **Offset (overlap):** one part reaching its peak a few frames after the part that drives it, for example the arms a little after the chest.
- **Idle break (fidget):** a rare one-off gesture, such as scratching the head or checking the weapon, played between loops. Star Rail calls its overworld ones "idle show" clips (P1).
- **Secondary motion:** soft parts (hair, coat tails, belts, ribbons) moving because the body moved.
- **Hair and cloth bones (spring bones):** extra bones in a model that bend hair and cloth. They can be keyed by hand or moved by physics.
- **Recipe / join file / lint:** our JSON pose file; our `.move.json` file that plays clip pieces in a row; and `tools/anim/lint_recipe.py`, which checks a recipe (P4, P5).
- **Frame:** 1/60 of a second. 120 frames = 2 s.

### 2.2 What I measured and tested

Everything below ran on a cloud Linux machine with Python, outside the repo. No Godot was used, so nothing was rendered or played.

- **M1, measured.** I wrote a reader for Godot's binary animation files and opened the clips in our character libraries. For 30 idle-like clips I measured how far each bone swings, how far the chest and head turn (whole spine chain), how far the hips travel, and the main period. The clips: six Star Rail heroes' battle idles (`Ani_StandBy`), their team idles, ready loops and stun loops, three Star Rail enemies' idles, three Star Rail overworld idle shows, Mixamo and UAL library idles, and our own `Idle` recipe as built.
- **M2, measured.** For the same clips, how many frames each body part's swing is offset from the chest's, how many swing peaks land on the same frame, and the speed change at the seam.
- **M3, measured.** In seven Star Rail battle idles, how far the hair, cloth and belt bones swing compared with the body.
- **M4, measured.** A scan of every looping clip in all 52 libraries for a jump in speed at the seam.
- **M5, tested.** The same numbers for our recipes (`tools/anim/recipes/Idle.json`, `templates/idle.json`) and for a new example recipe, plus the lint run on all three.
- **M6, read.** The game code that starts idles (`game/battle/combatant_view.gd`) and the importer's loop option (`tools/anim/import_clip.gd`).

**Limits.** Clips were retargeted to our skeleton, so any motion in bones outside the humanoid set (except where noted in M3) is lost. Angles are taken from the clip's own average pose. My recipe numbers add up the chest bones' tilt angles; on our built `Idle` this gave 4.4° where the built clip measures 5.0°, so treat recipe numbers as about 15% low. Scripts and raw data are in the shared research folder "A10-idle", not in the repository.

### 2.3 Real people at rest

| What | Number | Mark |
|---|---|---|
| Breaths a minute at rest | 12 to 15 for a healthy adult, so 4 to 5 s a breath | reported (Wikipedia quoting Ganong's physiology textbook, S1) |
| Breath in against breath out | breath in 1.85 s, out 2.58 s; breath in is 44% of the breath (range 36% to 54%) | verified table (S2). The table does not say the group was healthy or at rest |
| How far the chest surface moves in a quiet breath | upper chest 1.9 to 2.8 mm sitting, 0.7 to 1.7 mm lying down; belly about 5 mm | verified (S3, 15 healthy men) |
| How often a standing person changes posture | about one change every 20 s, in a 30-minute stand. Quick "fidgets" that return to the same place are the most common kind, then lasting shifts, then slow drifts | verified (S4) |
| How fast the body sways while standing still | half the sway power is below 0.32 to 0.33 Hz, so it is a slow drift of about 3 s | verified (S5). I found no study that gives the sway size in degrees |
| Blinks | women 19 a minute, men 11; about 17 in a lab, 4 to 5 while reading. One blink lasts 100 to 400 ms | 19 and 11: verified abstract (S6). Others: reported (S7) |
| Eye movements | 90% of quick eye jumps are smaller than 15°; large gaze shifts always include a head turn | verified (S8) |

Two things follow. First, a real chest moves about 2 mm. That is about half a pixel at our battle camera, so **every game idle exaggerates breathing**; the question is only by how much. Second, **breath in is quicker than breath out**. The first-pass note says the opposite in one place ("breath in slower than out", P6); it is wrong.

### 2.4 What professional idles do

All **verified (measured, M1)**. "Chest" and "head" are the biggest turn of the whole spine chain on any axis, from the lowest to the highest point. "Hips" is the biggest hip travel. "Arm" is the biggest swing of any upper or lower arm. Frames are at 60 a second.

| Clip | Loop | Chest | Head | Hips | Arm | Swings per loop |
|---|---|---|---|---|---|---|
| Welt, battle idle | 100 | 0.7° | 1.2° | 0.2 cm | 1.1° | 1 |
| Archer, battle idle | 140 | 1.0° | 0.1° | 0.3 cm | 1.0° | 1 |
| Saber, battle idle | 120 | 0.7° | 0.7° | 0.1 cm | 1.3° | 1 |
| Gilgamesh, battle idle | 120 | 0.8° | 0.4° | 0.1 cm | 0.4° | 1 |
| Phainon, battle idle | 120 | 1.0° | 1.0° | 0.0 cm | 1.2° | 1 |
| Mydei, battle idle | 140 | 0.9° | 0.5° | 0.3 cm | 1.6° | 1 |
| Archer / Saber, skill ready loop | 120 | 0.7° / 1.5° | 1.1° / 2.0° | 0.1 / 0.2 cm | 1.0° / 2.0° | 1 |
| Welt / Phainon, stun loop | 150 | 4.7° / 6.8° | 4.3° / 3.5° | 1.9 / 1.7 cm | 4.6° / 4.8° | 1 |
| Flame Reaver (enemy), idle | 120 | 5.2° | 6.9° | 7.4 cm | 7.8° | 1 |
| Minion 02 / 03 (enemies), idle | 120 / 240 | 6.7° / 8.0° | 5.2° / 5.0° | 6.4 / 5.2 cm | 7.9° / 4.1° | 1 / 2 |
| Mixamo idle (`Stock_Idle`) | 500 | 3.0° | 3.2° | 0.9 cm | 7.2° | 2 |
| Mixamo female idle | 198 | 3.9° | 6.9° | 1.3 cm | 7.2° | 1 to 2 |
| Mixamo sword and shield block idle | 84 | 0.9° | 0.8° | 0.7 cm | 1.3° | 1 |
| UAL sword idle (`Set_Idle`, Gintoki) | 100 | 2.6° | 7.0° | 6.7 cm | 5.4° | 2 |
| UAL spell idle (`Set_Idle`, Raiden Mei) | 126 | 6.0° | 5.8° | 0.8 cm | 9.2° | 1 |
| **Our `Idle` recipe, built** | 216 | **5.0°** | **4.2°** | 0.7 cm | 4.0° | 1 |
| Star Rail overworld idle shows (3) | 266 to 660 | 12° to 40° | 11° to 62° | 0.3 to 0.5 cm | 55° to 91° | not loops |

What this says:

- **Star Rail heroes barely move their body in battle.** Six of six keep the chest under 1.0° and the hips under 0.4 cm. One breath fills the whole loop of 1.67 to 2.33 s, which is 26 to 36 breaths a minute: the quick breathing of someone ready to fight, not someone resting (compare 2.3).
- **The team idle is the same clip.** Welt's and Archer's `Ani_TeamStandBy` measure exactly like their `Ani_StandBy`.
- **Size tells the state.** Ready loops are as calm as idles. Stun loops are 4 to 7 times bigger. Enemies (a monster and two minions) move 5° to 8° and bob their hips 5 to 7 cm.
- **Our shared `Idle` recipe moves the chest 5.0°**, five times a Star Rail hero and more than the Mixamo idle. Twelve character libraries hold a 3.6 s clip named `Idle` that matches this recipe; the two I measured (Welt's and Kiana's) are this recipe (P2). A02 already advises chest about 1° (1° to 3°); I agree.
- **Personal gestures are big, rare and separate.** Star Rail's overworld idle shows (Mydei scratching his head, Saber with a hand on the hip, Welt with a hand on the chest) swing the arms 55° to 91° and last 4.4 to 11 s. They are separate clips, never part of the battle loop.

**On our battle camera.** Our idle cameras sit about 5.0 to 5.7 m from the hero with a 38° view (P3). At 1080 lines that is about **3 pixels per centimetre** (**verified, calculated**; assumes Godot's default of a vertical view angle). Tilting the chest 1° moves the head about 1 cm, so about 3 pixels (**guess**: it assumes 0.6 m from the turning point to the top of the head). So a Star Rail hero's breathing moves the head 2 to 3 pixels, and our recipe's moves it about 15.

### 2.5 Where Star Rail's life comes from: hair and cloth

**Verified (measured, M3).** Median swing over the clip, in degrees.

| Battle idle | Body bones | Hair bones | Cloth, belt and coat bones |
|---|---|---|---|
| Welt | 0.6 (largest 1.4) | 8.4 (largest 12.3) | 6.0 (largest 17.7) |
| Archer | 0.4 (largest 1.9) | 5.6 (largest 9.0) | 2.4 (largest 6.9) |
| Mydei | 0.4 (largest 2.4) | 1.0 (largest 8.7) | 2.4 (largest 7.0) |
| Phainon | 0.5 (largest 1.4) | 1.1 (largest 1.5) | 1.0 (largest 2.7) |
| Gilgamesh | 0.2 (largest 0.7) | 1.3 (largest 1.6) | 0 |
| Saber | 0.1 (largest 1.5) | (named differently; one extra bone swings 5.0) | |

So the body is the quiet frame, and the soft parts are the living part: their median swing is 2 to 14 times the body's. **This also explains a note in our clip catalogue** that the Star Rail battle idles look like "one frozen arms-out pose" on Gintoki (P1). When a Star Rail clip is put on another model, only the humanoid bones carry over. The hair and cloth keys are dropped, and what remains is a body that moves under 1.5°. That is my explanation, not a test (**guess**). The cure is soft parts on the new model: our `SkirtPhysicsData` spring bones (research 07, P7), or the model's own hair bones.

### 2.6 Timing between body parts

**Verified (measured, M2).**

- **Star Rail and Mixamo idles do not move in lockstep.** In Star Rail battle idles, about half the moving parts reach their peak 10 to 30 frames away from the chest. In a 100 to 140 frame loop that is a sixth to a quarter of the breath. Shoulders, arms and the hip height are the parts most often offset. (The script cannot tell a part that follows the chest from one that leads it by the same amount, so these are distances from moving in step, not directions.)
- **A number a script can check:** take every moving bone axis, mark the frame of its highest and its lowest point, and count how many marks fall within 3 frames of the busiest frame. Star Rail battle idles: 17% to 29%. Mixamo: 8% to 12%. Enemies: 23%. Our `Idle` as built: 30%. **Our `templates/idle.json`: 50%** (18 of 36), because all its body parts are keyed at the same three moments (0, 1.1 and 2.4 s).
- **The lint does not see this.** All three recipes, including the template with half its peaks on one frame, pass `lint_recipe.py --moment idle` with 0 FAIL and 0 WARN (**tested**).
- Animators teach the same: start the motion at the hips and let it travel up the spine to the arms (S9, an AnimSchool instructor, **verified**), and give each layer its own timing (S9). Perlin's Improv system made a standing character's upper arm swing about once a second and the forearm twice a second, on purpose, and its motions "never repeated themselves precisely" (S10, **verified**).

### 2.7 Loop length and hiding the repeat

**How long loops are** (**verified, measured** unless marked):

| Source | Base loop | Breaths in it |
|---|---|---|
| Star Rail battle idles | 1.67 to 2.33 s (100 to 140 frames) | 1 |
| Star Rail enemy idles | 2.0 to 4.0 s | 1 to 2 |
| UAL library idles | 1.67 to 2.93 s | 1 to 2 |
| Mixamo idle | 8.33 s | 2 |
| Unity's 3D Game Kit hero idle | 3.93 s | reported (S11) |
| Our `Idle` recipe / template | 3.6 s / 2.4 s | 1 |

Short loops are normal. A short loop is not what gives the game away; a loop that ends in a hitch, or many fighters breathing in step, does. The ways games hide the repeat:

1. **Make the seam invisible.** Same pose and same speed at the end as at the start (A01 rules 25 to 27). Star Rail's battle idles change speed at the seam by 0.04 to 0.13° a frame (**measured, M2**).
2. **Layer motions with different timing** (S9, S10), so the whole pose only repeats when all layers line up. In a recipe this means two breaths and one weight sway per loop, with the sway a quarter of the loop out of step (section 5.1).
3. **Start each character at a different point** of the same clip, so two fighters with the same idle do not breathe together. Unity has a "Cycle Offset" on each state for this (S12, **verified**). In Godot, `AnimationPlayer.seek()` moves the playhead (S13, **verified**), and `AnimationNodeAnimation` has a `start_offset` when `use_custom_timeline` is on (S13, **verified**).
4. **Add rare idle breaks.** Unity's 3D Game Kit waits 5 s, then plays one of 3 break clips after a random 0 to 19.7 s (S11, **reported**: read in a third-party write-up of Unity's sample). An AnimSchool instructor suggests changes "over three to six loops" (S9, **verified**). Avalanche's animation director keeps a nose scratch *out* of the main loop because repeating it "break[s] the believability", and saves looking around or checking a weapon for variants "used sporadically" (S14, **verified** quote in a magazine article). Unreal's random player has, per clip, a chance to play and a minimum and maximum number of loops (S15, **verified**). Godot's `AnimationNodeOneShot` can restart itself after `autorestart_delay` plus a random extra up to `autorestart_random_delay` seconds (S13, **verified**).
5. **Let soft parts move by physics** (2.5). Physics never repeats exactly.

A person changes posture about every 20 s (S4). So one break every 10 to 25 s matches life (**guess** from S4, S9 and S11).

**What our game does today** (**verified, read**, M6): `_play_idle()` in `combatant_view.gd` calls `_anim.play()` with no offset. At the start of a battle every fighter starts its idle at 0, so any fighters that play the same idle clip (two copies of one enemy, or heroes on the shared `Idle`) breathe in step until their first move. After any move the idle is queued again from 0, which spreads them out by chance. Pair idles (two partners sharing a clip) restart together on purpose (`battle.gd`, spec 06), so leave them alone.

**A loop hitch in our base idle** (**verified, measured**, M4 and M6). `Mix_Idle`, the "base idle" Gintoki's attacks start and end on (P1), turns the left upper arm 2.2° in its last 1/30 s, about 8 times its usual step. The importer's `--loop` option causes it: it replaces the last frame with the first so the pose closes exactly (`import_clip.gd`, the lines marked "a loop closes exactly"). The original Mixamo clip does not close, so the whole gap is jumped in one step. The same Mixamo clip imported without that option (`Stock_Idle`) has no jump. The scan found no other body-bone hitch of this kind among our looping idles; the other high numbers are hair, cloth and weapon bones, and run cycles.

### 2.8 Personality and weapon

- **The stance carries the personality.** A body that opens outward from the centre reads as bold and confident; one that folds inward reads as timid or passive; open legs with folded arms read as strong but skilled (S16, Namco veteran Masataka Ishiguro at CEDEC 2025, **verified** press report). Gintoki's moves sheet already describes this: weight on one leg, loose shoulders, head tilted, "half bored" (P8).
- **Weapons sit in their ready place.** Our catalogue's Star Rail stances show it (P1, **verified** descriptions): Archer with one sword low and one level, Saber side-on with the sword across the chest, Phainon with the sword straight up, Mydei in a wide brawler crouch with a clawed hand up, Welt with his cane. The weapon pose is held; its motion is the same tiny breath.
- **Motion size shows state, not personality.** Calm and ready: under 1° (Star Rail heroes). Hurt or dazed: 4° to 7° (stun loops). A beast or a minion: 5° to 8° with a hip bob (enemies). All **measured** (2.4).
- **Rare gestures are where character acting goes.** Star Rail keeps them in separate idle shows of 4 to 11 s (2.4). Avalanche puts weapon checks and looking around in rare variants (S14). Perlin's actors convey "moods and personalities" by layering motions and by which actions they choose (S10, **verified**).
- **Breathing can carry a state too.** The Last of Us Part II drives its breath sounds from a 0 to 1 "heart rate" value that rises with sprinting, tension or injury (S17, **verified**, from its sound designer; it is about sound, not animation). In our game the same idea would be a bigger, quicker idle at low health (**guess**).
- **Too much or too little both fail.** Too little looks "frozen like a statue", especially from far away; too much looks "forced and unnatural" (S14, **verified**).

### 2.9 What our files get wrong, and what is already solved

| Item | State | Mark |
|---|---|---|
| `tools/anim/recipes/Idle.json` | Chest 5.0°, five times a Star Rail hero; keys for all parts at the same five times | measured |
| `templates/idle.json` | Half the peaks on one frame; hips move 1.2 cm up and down; 2.4 s | tested |
| Lint | Passes both; has no check for lockstep or for idle size | tested |
| `Mix_Idle` | 2.2° arm jump at the seam, from the importer's `--loop` | measured |
| Gintoki's idle file | Plays `HSR_Idle_Welt`, which the catalogue says "do not use" | read (P1, P8) |
| Battle start | All idles start at 0, so shared idles breathe in step | read |
| First pass | "1 to 2 cm" breathing and "breath in slower than out" | corrected by S2, S3 and M1 |
| Seam rules | Already in A01 (pose within 1° and 0.01 m, speed within 0.15° a frame) | verified (A01) |
| Idle stance | Already in A05 rule 20 | verified (A05) |
| Spring bones | Already in the game (`SkirtPhysicsData`) | verified (P7) |
| Godot tools for offsets and breaks | Built in (`seek`, `start_offset`, `AnimationNodeOneShot`) | verified (S13) |

### 2.10 How this fits with the other reports

- **A02** says chest about 1° (1° to 3°) and head 1° (0.5° to 2.4°), 120 to 140 frames. My measurements agree: 0.7° to 1.0° chest for heroes. I allow up to 3° for calm characters who are not in a fighting stance, because the Mixamo idle sits there.
- **A01** owns the seam numbers. I add one more check: the last step of a loop should not be more than twice the clip's usual step (`Mix_Idle` is about 8 times).
- **A05** rule 20 sets the stance. My example keeps the stance of our current `Idle` so only the motion changes; swap in the A05 stance when it is adopted.
- **A01 and A02 disagree on whether a hold should drift.** For idles there is no dispute: something must keep moving, but the body can be almost still if hair or cloth moves.

## 3. Rules table

| Rule (instruction) | Numbers | Which moves | How to check | Source | Mark |
|---|---|---|---|---|---|
| 1. Keep a hero's battle idle small | Whole chest chain 0.7° to 3° from lowest to highest; head 0.5° to 3°; hips under 1 cm; arms 0.5° to 3° | Hero idle, ready loop | Script: measure the built clip (shared folder) or `recipe_eval.py` (recipes read about 15% low) | M1, A02 | measured range; limits guess |
| 2. A relaxed, out-of-fight idle may be larger | Chest up to 3°, arms up to 8° | Lazy or calm characters | Script | M1 (Mixamo) | measured; limit guess |
| 3. Monsters and minions move more | Chest 5° to 8°, hips bob 5 to 7 cm | Enemy idles | Script | M1 | measured (3 enemies) |
| 4. Show a hurt or dazed state with size | 4 to 7 times the idle; chest 4° to 7° | Stun, stagger loop | Script | M1 | measured (2 heroes) |
| 5. Pick a breath length by state | Fighting stance: one breath of 1.7 to 2.4 s (100 to 144 frames). Calm: 3.6 to 4.5 s | Idle | Script: main period | M1, S1 | measured; split by state guess |
| 6. Make breath in shorter than breath out | In 40% to 45% of the breath | Idle | Script: time from lowest to highest chest point | S2 | verified (one table) |
| 7. Make the loop a whole number of breaths | 1 or 2 breaths; 100 to 288 frames | Idle | Script | M1 | measured |
| 8. Never move every part at once | At most 30% of peaks within 3 frames of the busiest frame | Idle, ready, stun loops | Script: count in `recipe_eval.py` | M2 | measured range; limit guess |
| 9. Delay each part after the one below it | Chest 0 to 3 frames after the spine, neck and shoulders about 9, upper arms about 15, forearms about 18 | Idle | Script or eye | M2, S9 | idea verified; frames guess |
| 10. Key each body part at its own times | More than 10 different key times in the recipe | Idle recipes | Script: count key times | M5 | tested |
| 11. Add one slow weight sway per loop, a quarter loop out of step with the breath | Hips 0.5 to 1 cm side to side, hip roll under 1° | Idle | Script | S4, S5, M1 | idea verified; numbers guess |
| 12. Close the loop in pose and speed | Pose within 1° and 0.01 m; speed within 0.15° a frame; last step at most 2 times the usual step | All loops | Script (`qa_library.gd` checks pose; speed check is missing) | A01, M4 | verified |
| 13. Close an imported loop with a short fade, not one jump | Spread the closing gap over the last 10 to 15 frames | Importing with `--loop` | Script: last-step check of rule 12 | M4, A01 rule 27 | measured fault; fade length guess |
| 14. Start each fighter's idle at a different point | A fixed offset per fighter, anywhere in the loop | Battle code | Eye: two heroes with the same idle | S12, S13, M6 | verified tools; benefit guess |
| 15. Keep fidgets out of the base loop | No head scratch, weapon check or look-around in the loop itself | Idle | Eye | S14 | verified |
| 16. Play an idle break every 10 to 25 s | Randomised; 3 or more break clips if possible | Idle (join file or battle code) | Eye; timer | S4, S9, S11 | numbers reported or guess |
| 17. Put personality in the stance | Open body = bold; folded = timid; open legs with folded arms = skilled | Idle, victory | Eye | S16 | verified |
| 18. Hold the weapon in its ready place, still | Weapon pose fixed; only the breath moves it | Armed idles | Eye | P1 | verified (catalogue) |
| 19. Let hair and cloth carry the life | Soft parts 1° to 18°, body under 1.5° | Idle | Script: soft bones swing more than body bones | M3, research 07 | measured; on other models guess |
| 20. Give each base idle at least a few visible pixels | Head moves 2 to 3 pixels or more at 1080 lines (about 1° of chest) | Idle | Calculation: 1° chest ≈ 1 cm ≈ 3 pixels | P3, S14 | calculated; lower limit guess |
| 21. Blink at random intervals | 11 to 19 a minute (every 3 to 5 s), 100 to 400 ms each | Face idle | Script on face keys | S6, S7, D02 | verified and reported |
| 22. Prefer a small head turn to darting eyes | Head 1° to 3° once per loop; eye jumps mostly under 15° | Idle | Eye | S8 | verified; head numbers guess |

## 4. Symptoms table

| What looks wrong | Likely cause | Fix |
|---|---|---|
| Two or three heroes breathe up and down together | Same idle clip, all started at 0 | Rule 14: start offsets (code in 5.3) |
| The character looks like a machine or a toy | All parts keyed at the same times | Rules 8 to 10; rebuild from 5.1 |
| Looks out of breath or bouncing | Chest over 3° or hips over 1 cm on a hero | Rule 1; halve the breath amounts |
| Looks like a statue | Body motion under 0.5° and no hair or cloth moving | Rule 19 first (spring bones), then rule 1's lower end |
| A Star Rail idle looks frozen on a new model | Its hair and cloth keys did not carry over | Spring bones (research 07), or a Mixamo-style base idle |
| A small twitch every loop | Speed or pose jump at the seam; importer's hard close | Rules 12 and 13; end the clip piece just before the jump (5.2) |
| The same gesture keeps coming back | Fidget inside the base loop | Rule 15; move it to a break played every 10 to 25 s |
| The repeat is easy to spot | One layer, one rhythm | Rule 11 (sway out of step), rule 16 (breaks) |
| Hero and monster feel the same | Same idle size for both | Rule 3 |
| Stunned hero looks fine | Stun loop as small as the idle | Rule 4 |
| Head bobs while the body breathes | Head adds to the chest tilt | Counter-tilt the head a little (5.1); keep head under 3° |
| Personality missing | Neutral stance; big motion used instead | Rule 17; keep motion small, change the stance |

## 5. Worked examples

### 5.1 A calm one-handed idle, built in layers

This keeps the stance of our current `Idle` recipe (A05 rule 20 can replace it later) and rebuilds the motion. Loop 4.8 s = 288 frames. Two breaths of 2.4 s (144 frames), the second 85% as deep. Breath in takes 40% of each breath. Each part follows the one below it. A weight sway once per loop, a quarter loop out of step. One small head turn, out of step with both.

| Layer | Body parts | Frame of the first peak (in, then out) | Second breath | Size at the peak |
|---|---|---|---|---|
| Breath | Spine | in 58, out 144 | in 202, out 288 | 0.4° back |
| Breath | Chest | in 61 (3 frames later) | in 205 | 0.8° back |
| Breath | Upper chest | in 64 (6 later) | in 208 | 0.8° back |
| Breath | Neck and head | in 67 (9 later) | in 211 | 0.4° and 0.6° the other way from the chest, so the face stays steadier |
| Breath | Shoulders | in 67 (9 later) | in 211 | 0.6° up |
| Breath | Upper arms | in 73 (15 later) | in 217 | 0.5° to 0.7° out |
| Breath | Forearms | in 76 (18 later) | in 220 | 0.8° to 1.0° bend |
| Sway | Hips side to side and hip roll | left at 36, right at 180 | | 0.6 cm in all; roll 0.8° in all |
| Sway | Spine side tilt (against the hips) | 48 and 192 | | 0.4° in all |
| Look | Head turn | one side at 108, other side at 252 | | 2.4° in all |

Its numbers (**tested**, M5): chest 2.0° (about 2.3° when built, from the 15% calibration), head tilt 1.1°, arms under 0.8°, hips 0.6 cm, main period 2.4 s, 33 different key times, 6 of 30 peaks on the busiest frame (20%, inside the Star Rail range). Lint: PASS, 0 FAIL, 0 WARN. **Not yet built or looked at in Godot.** Try it with `move.sh <id> try A10_IdleCalm --moment idle`.

```json
{
  "name": "A10_IdleCalm", "length": 4.8, "loop": true, "hold_end": false,
  "interp": "cubic", "side": "none", "base": "stance_relaxed",
  "keys": {
    "Hips_pos": [[0.0,-0.032,-0.014,0.0],[0.6,-0.034,-0.014,0.0],[1.8,-0.031,-0.014,0.0],[3.0,-0.028,-0.014,0.0],[4.2,-0.031,-0.014,0.0],[4.8,-0.032,-0.014,0.0]],
    "Hips": [[0.0,0.0,3.0,-3.25],[0.6,0.0,3.0,-3.5],[1.8,0.0,3.0,-3.1],[3.0,0.0,3.0,-2.7],[4.2,0.0,3.0,-3.1],[4.8,0.0,3.0,-3.25]],
    "Spine": [[0.0,2.0,-1.5,2.463],[0.8,1.629,-1.5,2.7],[0.96,1.6,-1.5,2.693],[2.0,1.919,-1.5,2.5],[2.4,2.0,-1.5,2.419],[3.2,1.686,-1.5,2.3],[3.36,1.66,-1.5,2.307],[4.4,1.941,-1.5,2.5],[4.8,2.0,-1.5,2.463]],
    "Chest": [[0.0,0.996,0.0,1.5],[0.05,1.0,0.0,1.5],[1.01,0.2,0.0,1.5],[2.45,1.0,0.0,1.5],[3.41,0.32,0.0,1.5],[4.8,0.996,0.0,1.5]],
    "UpperChest": [[0.0,-0.022,0.0,0.0],[0.1,0.0,0.0,0.0],[1.06,-0.8,0.0,0.0],[2.5,0.0,0.0,0.0],[3.46,-0.68,0.0,0.0],[4.8,-0.022,0.0,0.0]],
    "Neck": [[0.0,-1.973,0.0,-1.0],[0.15,-2.0,0.0,-1.0],[1.11,-1.6,0.0,-1.0],[2.55,-2.0,0.0,-1.0],[3.51,-1.66,0.0,-1.0],[4.8,-1.973,0.0,-1.0]],
    "Head": [[0.0,-0.959,-2.85,-1.0],[0.15,-1.0,-2.782,-1.0],[0.6,-0.723,-3.0,-1.0],[1.11,-0.4,-3.643,-1.0],[1.8,-0.675,-4.2,-1.0],[2.55,-1.0,-3.555,-1.0],[3.0,-0.774,-3.0,-1.0],[3.51,-0.49,-2.357,-1.0],[4.2,-0.736,-1.8,-1.0],[4.8,-0.959,-2.85,-1.0]],
    "L_Shoulder": [[0.0,0.0,0.0,-5.959],[0.15,0.0,0.0,-6.0],[1.11,0.0,0.0,-5.4],[2.55,0.0,0.0,-6.0],[3.51,0.0,0.0,-5.49],[4.8,0.0,0.0,-5.959]],
    "R_Shoulder": [[0.0,0.0,0.0,5.959],[0.15,0.0,0.0,6.0],[1.11,0.0,0.0,5.4],[2.55,0.0,0.0,6.0],[3.51,0.0,0.0,5.49],[4.8,0.0,0.0,5.959]],
    "L_UpperArm": [[0.0,-5.0,0.0,-53.85],[0.25,-5.0,0.0,-54.0],[1.21,-5.0,0.0,-53.3],[2.65,-5.0,0.0,-54.0],[3.61,-5.0,0.0,-53.405],[4.8,-5.0,0.0,-53.85]],
    "R_UpperArm": [[0.0,-2.0,0.0,49.893],[0.25,-2.0,0.0,50.0],[1.21,-2.0,0.0,49.5],[2.65,-2.0,0.0,50.0],[3.61,-2.0,0.0,49.575],[4.8,-2.0,0.0,49.893]],
    "L_LowerArm": [[0.0,-18.322,0.0,0.0],[0.3,-18.0,0.0,0.0],[1.26,-19.0,0.0,0.0],[2.7,-18.0,0.0,0.0],[3.66,-18.85,0.0,0.0],[4.8,-18.322,0.0,0.0]],
    "R_LowerArm": [[0.0,-52.257,0.0,-12.0],[0.3,-52.0,0.0,-12.0],[1.26,-52.8,0.0,-12.0],[2.7,-52.0,0.0,-12.0],[3.66,-52.68,0.0,-12.0],[4.8,-52.257,0.0,-12.0]],
    "L_Hand": [[0.0,-3.0,0.0,4.0],[4.8,-3.0,0.0,4.0]],
    "R_Hand": [[0.0,-12.0,0.0,-6.0],[4.8,-12.0,0.0,-6.0]],
    "R_curl": [[0.0,0.3],[4.8,0.3]],
    "L_FootPos": [[0.0,0.07,0.0,0.11],[4.8,0.07,0.0,0.11]],
    "L_Foot": [[0.0,0.0,-12.0,0.0],[4.8,0.0,-12.0,0.0]],
    "R_FootPos": [[0.0,-0.01,0.0,-0.01],[4.8,-0.01,0.0,-0.01]],
    "R_Foot": [[0.0,0.0,8.0,0.0],[4.8,0.0,8.0,0.0]]
  }
}
```

A small model should not hand-edit these numbers one by one. To change the size, multiply every breath change (the difference from the frame-0 value) by the same factor. To change the character, change the stance (the frame-0 values) and keep the timings.

### 5.2 Gintoki's lazy idle, with the break made rare

Today's best pick plays the head-scratch every loop, about every 9.5 s (P1). That is the repeated fidget Avalanche warns about (S14). This version plays the base idle twice, then the break, so the scratch comes about every 22 s, and stops each base piece at 8.25 s, before the arm jump in its last 0.08 s (2.7).

```json
{"parts": [
  {"clip": "imported/Mix_Idle", "to": 8.25, "blend": 0.3},
  {"clip": "imported/Mix_Idle", "to": 8.25, "blend": 0.3},
  {"clip": "imported/HSR_Idle_HeadScratch", "from": 0.6, "to": 4.8, "blend": 0.5},
  {"clip": "imported/Mix_Idle", "from": 6.0, "to": 8.25, "blend": 0.6}
], "loop": true}
```

Key moments, at 60 frames a second, from the loop start: base idle 0 to 495; base idle again 495 to 990 (with an 18-frame blend); head-scratch 990 to about 1242 (the hand goes up to the face from about 1038 and is still up when the piece ends); the 30-frame blend from 1242 brings it down into the last base piece, which ends at about 1377, then the loop. **guess**: not built. The join file's blend between the last part and the first, when it loops, was not checked; if the loop seam twitches, end the last part earlier or re-import `Mix_Idle` with a faded close (rule 13). Gintoki's current idle file plays `HSR_Idle_Welt`, which the catalogue says not to use (P1, P8). Changing it is the owner's or the animate-moves session's job, not this report's.

### 5.3 The two code changes this report asks for (battle and import code, not recipes)

Both are **guesses**: written from reading the code, not run.

**Start offsets** in `game/battle/combatant_view.gd`, `_play_idle()`. Use an offset that is the same every run, so the invisible screenshot tests stay repeatable:

```gdscript
elif _has_clip(&"idle"):
	_anim.play(_clips[&"idle"])
	if _pair_clip == &"":  # pair idles restart together on purpose
		var length := _anim.current_animation_length
		_anim.seek(fposmod(float(hash(key)) * 0.618034, 1.0) * length, false)
	_switch_started()
```

`key` is the fighter's own key (`Combatant.key`), so two copies of the same enemy get different offsets; the character id (`_holder_id`) would give them the same one. If a seek after every move looks wrong, only seek on the battle's first idle. If the owner wants it switchable, the switch belongs in `content/presentation/battle_presentation.tres`, because look numbers live in content (CLAUDE.md).

**Faded loop close** in `tools/anim/import_clip.gd`, where `--loop` copies the first frame to the last. Instead of replacing only the last frame, blend the last N frames toward the first pose, with a weight that grows from 0 to 1 (for rotations: `q.slerp(q0, w)`, w = (ti - (last - N)) / N; the same with `lerp` for the hip position). N = 10 to 15 frames.

### 5.4 Steps for any character's idle (for the small model)

1. Choose the state: fighting stance (rules 1 and 5: small, one 1.7 to 2.4 s breath) or calm (rule 2: up to 3°, 3.6 to 4.5 s breaths). Enemies use rule 3.
2. Choose the stance first: personality (rule 17) and weapon place (rule 18). Do not add motion to show personality.
3. Prefer a real clip as the base. If it is a Star Rail battle idle on another model, add spring bones for hair and cloth, or it will look frozen (rule 19).
4. Otherwise copy 5.1 and change only the frame-0 values (the stance). Keep its timings.
5. Check: chest range, peak count (rule 8), seam (rule 12). Then `move.sh try`, and look at the moving result, not a still picture.
6. Put gestures in a separate break clip and play it in a join file after two or more base loops (5.2).

## 6. What is unknown or disputed

- **How much the body should move on our camera.** Star Rail heroes stay under 1°; Mixamo moves 3°. A02 says 1° (1° to 3°). Nobody has looked at our battle in motion with both. Our catalogue calls the Star Rail idles frozen, but on a model without their hair and cloth keys (2.5) and judged from still pictures. **Unknown until played.**
- **Breath speed in a fighting stance.** Star Rail heroes breathe 26 to 36 times a minute; a resting person 12 to 15. I found no developer statement saying why; my reading is "ready to fight" (**guess**).
- **Sway size.** I found no study that gives the angle of normal standing sway; only its speed (S5) and how often posture changes (S4).
- **Head against chest.** First-pass notes and my example tilt the head against the chest so the face stays still. Star Rail's Welt does the opposite (head 1.2°, chest 0.7°). Both are plausible; neither was compared on screen.
- **Whether players notice a synchronised idle.** One study found copies of a *look* far easier to spot than copies of a *motion* in a crowd (S18, **verified** abstract). Ours are different models with the same motion, side by side; I found no study of that exact case.
- **How Star Rail picks idle breaks.** The overworld idle shows exist in the files (P1), but I found no official statement of when they play. Fan pages exist but I did not use them.
- **Whether Star Rail drives hair and cloth by keys or by physics in game.** The exported clips hold keys for them (M3); the game may add physics on top. Unknown.
- **Breath-in share.** 44% comes from one table whose group I could not confirm as healthy and resting (S2). It agrees with the common rule that breath out is the longer half, but I did not find a second primary source.
- **No developer talk on idles from HoYoverse, Arc System Works or CyberConnect2 was found** in English, Japanese or Chinese searches. The Star Rail facts here come from our own files.

## 7. Sources

All opened on 23 December 2026.

**People at rest**

| No. | Source | Read |
|---|---|---|
| S1 | Wikipedia, Respiratory rate (quotes Barrett and others, Ganong's Review of Medical Physiology, 24th ed.): https://en.wikipedia.org/wiki/Breathing_rate | page; reported |
| S2 | Physiological Reports 2017, 5(3):e13124, Table 2, tidal breathing timing: https://pmc.ncbi.nlm.nih.gov/articles/PMC5309576/table/phy213124-tbl-0002 | table |
| S3 | Takashima and others 2017, chest-wall motion during tidal breathing, J Phys Ther Sci 29(1):29-34: https://pmc.ncbi.nlm.nih.gov/articles/PMC5300799 | paper, Table 3 |
| S4 | Duarte, Freitas and Zatsiorsky, "Control of equilibrium in humans: sway over sway", book chapter (describes Duarte and Zatsiorsky 1999): https://bmclab.pesquisa.ufabc.edu.br/pubs/pmcvii.pdf | chapter |
| S5 | Yamamoto and others 2015, postural sway in healthy young adults, Physiological Reports 3(3):e12329: https://pmc.ncbi.nlm.nih.gov/articles/PMC4393163/ | paper |
| S6 | Spontaneous blinking in healthy persons, Ophthalmic Physiol Opt 2008, 28(4):345-53: https://pubmed.ncbi.nlm.nih.gov/18565090/ | abstract |
| S7 | Wikipedia, Blink (quotes Bentivoglio and others 1997, UCL, Harvard BioNumbers): https://en.wikipedia.org/wiki/Blink | page; reported |
| S8 | Lee, Badler and Badler, "Eyes Alive", SIGGRAPH 2002 proceedings, pages 637-644: https://www.cis.upenn.edu/~badler/papers/EyesAlive.pdf (venue from https://repository.upenn.edu/hms/51) | paper |

**Animators and engines**

| No. | Source | Read |
|---|---|---|
| S9 | Seth Kendall (AnimSchool game animation instructor), Breathing life into idle animations, 14 June 2024: https://blog.animschool.edu/2024/06/14/breathing-life-into-idle-animations | page |
| S10 | Perlin and Goldberg, Improv: a system for scripting interactive actors in virtual worlds (NYU, mid-1990s): https://www.cs.princeton.edu/courses/archive/spr01/cs598b/papers/perlin96.pdf | paper |
| S11 | Animancer documentation describing Unity's 3D Game Kit idle: https://kybernetik.com.au/animancer/docs/samples/animator-controllers/3d-game-kit/idle | third-party docs; reported |
| S12 | Unity manual, Animation State (Cycle Offset): https://docs.unity.com/en-us/engine/6000.7/manual/animation-section/animation-mecanim/animation-animator-controller/animation-state-machines/class-state | docs |
| S13 | Godot class reference (source of the docs), AnimationNodeOneShot, AnimationNodeAnimation, AnimationPlayer: https://github.com/godotengine/godot/tree/master/doc/classes | docs (master branch; the project uses 4.8) |
| S14 | Edge staff, "The deceptively complex art of just standing around", 27 August 2015, quoting Jon Maine (Avalanche Studios) and Mick Morris (Audiomotion): https://www.gamesradar.com/au/deceptively-complex-art-doing-nothing-standing-around | magazine interview |
| S15 | Unreal Engine Python API, RandomPlayerSequenceEntry: https://dev.epicgames.com/documentation/en-us/unreal-engine/python-api/class/RandomPlayerSequenceEntry.html | docs |
| S16 | 4Gamer, Masataka Ishiguro at CEDEC 2025 (Japanese): https://www.4gamer.net/games/991/G999104/20250728051/ | press report of a developer talk |
| S17 | Beau Anthony Jimenez (sound designer, The Last of Us Part II), breathing system thread, 18 July 2020: https://threadreaderapp.com/thread/1284544387616104448 | developer's own thread |
| S18 | McDonnell and others 2008, "Clone Attack! Perception of Crowd Variety", ACM Transactions on Graphics 27(3): https://research.gold.ac.uk/id/eprint/15203 | abstract |

**This project**

- **P1:** `.claude/skills/animate-moves/references/real-clips.md` (best picks, "what does not exist", idle list) and `pipeline/gintoki/clips.json` (which Star Rail clip each `HSR_` clip came from, for example the idle shows are `Adv_Ani_Idle_Show_01`).
- **P2:** the libraries `*_anims.res` with a 3.6 s `Idle` (alice, archer, gintoki, kenshiro, kiana, lasignora, mydei, raiden_mei, raiden_shogun, saber, sonic, welt), and `tools/anim/recipes/Idle.json`.
- **P3:** `content/presentation/camera/idle_flat.tres` and `idle_shoulder_a.tres`.
- **P4:** `tools/anim/recipes/Idle.json`, `.claude/skills/animate-moves/templates/idle.json`, `tools/anim/pose_lib.gd`.
- **P5:** `tools/anim/lint_recipe.py`.
- **P6:** `docs/research/animation/first-pass/jank-and-fixes.md` section 7 and `posing-and-moves.md` section 4.1.
- **P7:** `game/content_types/skirt_physics_data.gd`; `docs/research/results/07-cloth-hair-and-physics-bones.md`.
- **P8:** `pipeline/gintoki/moves.md` and `pipeline/gintoki/recipes/Gintoki_Idle.move.json`.
- **Code read (M6):** `game/battle/combatant_view.gd` (`_play_idle`, `_play_clip`), `game/battle/battle.gd` (`_refresh_pair_idles`), `tools/anim/import_clip.gd` (the `--loop` close).
- **M1** to **M5** as in section 2.2. Scripts, raw results and the example recipe are in the shared research folder "A10-idle", **not in the repository**. They need Python 3 and numpy, no Godot.

**Related topics:** A01 (seams), A02 (principles), A05 (stance), A06 (overlap), D01 (hair and cloth), D02 (faces and eyes), research 07 (spring bones).
