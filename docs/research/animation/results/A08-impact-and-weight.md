# A08: Selling weight and impact through the body

Researched on 2026-12-23 against commit `daf6986`. All web sources were opened on that date. **Every frame number here is at 60 frames per second unless the line says 30.** Seconds = frames ÷ 60. The game's own `feedback.tres` counts in 30ths of a second, so its numbers are doubled here.

## 1. Read this first

1. **The answer:** a hit feels heavy when the attacker's body *stops* on a strong contact pose (the chest brakes hard, the arm carries on a little, then holds) and the target's body is *already hurt* during the freeze and then travels away from the blow. The game already does the freeze, the target's shake, the squash and the push-back. What is wrong today is the timing on the target's side: it stands in its old pose for the whole freeze and only starts to flinch after it, through a soft fade.
2. **How sure:** sure about what the game does (read in the code) and about what the Star Rail clips do (measured in 48 strikes and 27 hit clips). Sure about the rules that come from Sakurai, Capcom and Obsidian. The new numbers for squash, total push-back and recoil are my judgement: no developer has published them.
3. **Try first:** show the target's first hurt pose inside the freeze. When the freeze starts, let the target's hit clip run its first **4 frames** (0.067 s), then hold. Today a heavy hit shows the flinch about **16 frames** after contact; with this change it shows at frame 4.

## 2. Findings

### 2.1 Words used here

| Word | Meaning |
|---|---|
| **Frame** | One picture out of 60 in a second |
| **Contact** | The frame where the blow lands. The game uses it as the hit moment |
| **Freeze** (hit-stop) | Attacker and target both stop for a few frames at contact. The game does this, not the clip |
| **Contact pose** | The attacker's pose on the contact frame. The player stares at it during the freeze |
| **Follow-through** | The attacker's arm or weapon carrying on past contact, in the same direction |
| **Recoil** (bounce) | The attacker's weapon or arm springing back the way it came after contact |
| **Hold** | Staying nearly still on a pose so the eye can read it |
| **Flinch** (jolt) | The target's first, fast movement when hit |
| **Hurt pose** | The pose the flinch arrives at: bent, turned or pushed away from the blow |
| **Shake** (victim shake, jitter) | The target's whole body moving quickly side to side during the freeze |
| **Squash** | The body made shorter and wider for a moment, as if pressed |
| **Stretch** | The opposite: longer and thinner |
| **Push-back** (knockback) | The target's whole body sliding away from the attacker |
| **Hit clip** | The target's reaction animation (a clip is one stored animation) |
| **Fade** (inertialization) | How the game hides the jump when one clip replaces another: the old pose fades into the new one over a few frames |
| **Recipe** | A small JSON file of key poses that the project turns into a clip |
| **Tier** | The game's strength class of a hit: light, heavy, critical, kill, ultimate |

### 2.2 What is already built (do not build it again)

All **verified** by reading the code at `daf6986` [P1]–[P5]. I did not run the game.

| Part | What the game does now | Numbers at 60 fps |
|---|---|---|
| Freeze | Holds attacker and target together, on game time, so slow motion stretches it | light 6, heavy 12, critical 16, kill 20, ultimate 16 frames |
| Target shake | Moves the target's body along the blow direction during the freeze, shrinking to 0 by its end. Visual only; the body's place in the battle does not change | peak 0.02 / 0.05 / 0.07 / 0.08 / 0.06 m; wave of 25 per second |
| Squash | Whole model (legs too) squashed at contact, kept at full squash for the whole freeze, then back to normal | 8 / 15 / 22 / 22 / 15 % shorter; back over 8 frames |
| Push-back | Starts when the freeze ends, eases out, then slides home; a kill stays where it was pushed | 0.15 / 0.5 / 0.8 / 1.2 / 0.3 m over 10 / 16 / 16 / 20 / 16 frames; home over 20 frames |
| Which hit clip | A blow from the side or back plays the model's side or back clip; else the light tier plays the light hit clip and every other tier the heavy one | front means within 45° of straight ahead |
| Head | The target turns its head toward the attacker during the hit | — |
| Body flash | White flash, held then faded | 2 + 4 frames (light) up to 4 + 8 |
| Fade into a new clip | Every clip switch, a hit too, fades from the old pose | at least 0.1 s = **6 frames**, up to 30 |

The art target asks the target to "snap back", compress and then stretch, flash and stumble [P6]. Most of that is built. What is not built is the stretch after the squash.

### 2.3 Gap 1: the target shows no flinch during the freeze

**What the code does.** The battle freezes both bodies first and then, in the same frame for a melee hit, asks the target to flash and play its hit clip (`_damage_feedback` and the timeline's `hitstop` and `flash` cues) [P2]. But the target's clip only moves when the fighter's clock ticks, and a frozen fighter's clock does not tick (`tick()` returns early while frozen; the AnimationPlayer and the skeleton are in manual mode) [P1]. So during the freeze the target keeps the pose it had *before* the hit, squashed and shaking. When the freeze ends, the hit clip starts and the fade softens its first frames over at least 6 frames [P3]. **verified** (code reading; not watched in the running game)

**What the sources say.**
- Sakurai, director of Smash Bros.: after the first frame of the flinch, the character goes into a painful hurt pose, and "during hitstop, we take four frames to smoothly transition from the initial flinch to the hurt animation" [S1]. **reported** (English translation of his Famitsu column)
- Peyman Massoudi, animation programmer: hit clips should start from a damaged pose, start very fast and end slowly, and "the cross fade times should be equal to zero while transitioning to hit animations" [S4]. **verified** (his own article)
- Star Rail's own hit clips start moving at once. In the 12 hero hit clips, the upper body changes fastest on frame 0 to 2 in 8 clips and on frame 3 to 6 in the other 4, and by frame 4 a median **37 %** (light) and **51 %** (heavy) of the first 40 frames' bending is already done [M1]. **verified** (own measurement)

**What that means.** On a heavy hit the player sees 12 frames of an unhurt target, then a softened flinch. The first clear hurt pose arrives around frame 16 after contact instead of frame 4. That is the "late flinch" that makes a hit feel weightless (A01 rule 17 says the same). **guess** for the 16, worked out from 12 frozen frames plus about 4 frames of fade.

**Fix (guess, about an hour):** in `CombatantView.play_hit`, when the target is frozen, advance its clip and skeleton by 4 frames (0.067 s) once, so its hurt pose shows inside the freeze; the shake and squash stay on top. Its cloth and hair then also move those 4 frames, which suits a blow. And give hit clips a shorter fade than other switches (2 to 4 frames instead of the shared 6-frame minimum).

### 2.4 Gap 2: the target can be pushed twice

Star Rail's heavy hit clips already move the hips back: 0.23, 0.32, 0.36 and 0.58 m in four of six heroes (two move 0 m) [M1]. The project's own `hit_heavy.json` template moves them 0.34 m back. **verified** (measured; read). On top of that the game slides the whole body 0.5 m (heavy), 0.8 m (critical) or 1.2 m (kill) [P5]. So a heavy hit can travel 0.7 to 1.1 m, up to more than a critical hit (0.8 m) on a clip that stays in place. **verified** (sum of the two)

Capcom says the push grows with the strength of the attack and the reaction gets "more intense as the attack strength increases" [S2]. **verified**. Nobody I found gives distances for a 3D anime battle. **Rule (guess):** treat the game's push-back as the *total* for the tier, and keep hit clips nearly in place (hips moved 0.10 m or less). Or subtract the clip's own hip travel from the game's push.

### 2.5 How strength shows in Star Rail's hit clips

Measured from the clips in the repo, 6 heroes (light and heavy hit) and 3 enemies (directional and "break" hits) [M1]. "Spine bend" adds the turning of the three back bones together, in any direction, compared with the clip's first frame. All **verified** (own measurement).

| | Light hit (6 heroes) | Heavy hit (6 heroes) | Enemy front, back and side hits (12 clips) |
|---|---|---|---|
| Clip length | 94 frames (62-97) | 130 (122-137) | 111 (77-247) |
| Hips travel along the floor | **0.07 m** (0.06-0.08) | **0.27 m** (0-0.58) | 0.24 m (0-0.34) |
| Frame of the farthest hips | 26 (4-47) | **13** (0-29) | 16 |
| Hips drop (knees give) | 0.00 m (0-0.06) | 0.02 m (0-0.09) | **0.14 m** (0.06-0.31) |
| Spine bend, largest | 49° (34-77) | 65° (36-89) | 65° (30-141) |
| Frame of the largest bend | 31 (1-59) | **14** (2-21) | 23 |
| Share of the early bend done by frame 4 | 37 % | 51 % | 53 % |
| Hold after the flinch (from `our-clips-measured`) | 6 frames (1-32) | **32** (2-65) | — |

What it means for a small model writing recipes:
- A heavy hit moves the hips about **four times as far** as a light one, gets there **twice as early** (hips farthest at frame 13 against 26, deepest bend at frame 14 against 31), holds it longer and lasts about 1.4 times as long. The bend itself is only about 1.3 times bigger. **verified** (from the table)
- Enemies sink: their knees give 0.06 to 0.31 m. Heroes almost never sink. **verified**
- No main body bone is ever resized in 185 Star Rail clips [M3]. So Star Rail's clips do not squash the body; if the game squashes, it is our choice. **verified** (from `our-clips-measured.md`)

### 2.6 Direction: away from the blow, and where it lands

- The three Star Rail enemies have five hit clips each: front, back, left, right and "break". In 3 of the 6 left and right clips the hips move 0.16 to 0.33 m sideways to the *other* side, away from the blow; one moves 0.28 m forward instead, and the flame reaver's two stay in place and sink 0.11 m. In 2 of the 3 back hits the hips move forward (0.20 and 0.28 m) [M1]. **verified** (measured; "left" read as "hit from the left" because the hips move to the model's right)
- The heroes have only a light and a heavy hit, no side clips. **verified**
- The game already chooses side clips by the blow's direction when a model has them [P3]. **verified**
- Which way the upper body goes depends on where the blow lands. In the six heavy hero hits, three lean back and three fold forward [M1]. A Chinese developer note says the reaction must match the struck body part and the attack's direction, for example a slash down and to the left bends the enemy down and to the left [S11]. **reported**. **Rule (guess):** a blow to the head or from above sends the head back or down along the blow; a blow to the body folds the body forward around it.

### 2.7 The attacker at contact: stop, carry on a little, hold

Measured around the hit marks of 48 strikes in 9 Star Rail characters (`content/clip_marks/`) [M2]. **verified** (own measurement). One caution: the hit marks were found by a tool that looks for the hand's sharpest slowdown, so "the hand slows at contact" is partly built into the marks. The other numbers are not.

| What | Result |
|---|---|
| Hand's top speed | 3 frames before the mark (median; 0 to 6) |
| Upper chest turning, 10 frames after contact compared with 6 frames before | median **35 %** (middle half 14 % to 75 %), in the 29 strikes with a big turn (30° or more) |
| Hand nearly still after contact | median **9 frames** (middle half 5 to 18); 6 strikes never get still because the next move starts |
| Hand bounces back within 12 frames | **12 of 48** (25 %): 4 in one quick multi-cut clip of Saber's, 3 in the flame reaver's heavy blade, 5 spread over others |
| Hips drop more than 5 cm into contact | 14 of 48 (29 %): 0.06 to 0.78 m; 8 of them drop 0.2 m or more. I did not watch them, so I cannot say which are jumps or slams |

What the makers say:
- Evgeny Dyabin (Banzai Games): the body nearly stops so the energy goes into the weapon; strikes without that are "neither strong nor fast" [S7]. **verified**
- Masataka Ishiguro (motion designer on Tekken and Soul Calibur), CEDEC 2026: moves look light mostly when the arms do the work alone; the force is already delivered one step before full stretch, so a flash at full stretch is a staged exaggeration; and exaggerated follow-through works when the energy has a clear way out, such as a sword that carries on far behind the body after a sweep [S8]. **reported** (event report)
- Kōji Motoume (Bandai Namco), CEDEC 2013: force builds from the legs up and reaches the fist last; each joint stops like a wall so the next one can speed up; pulling the other hand back helps a straight punch [S9]. **reported** (event report)
- Mariel Cartwright (Skullgirls): "Having one frame overshooting your frame and then pulling back might also help you and give more power" [S6]. **verified** (write-up of her talk)
- Sakurai: in Smash the attacker shakes only slightly and keeps moving at a speed too small to see in one frame during the freeze [S1][S3]. **reported**
- A05 already found that Star Rail contact poses keep the weight 50 to 60 % of the way to the front foot (up to 85 % in a heavy lunge). **verified** (A05, measured)

**What that means.** The default is: the chest has almost finished its turn on the contact frame, the arm carries on about a third to three quarters as far as the strike went, the hand is still about 9 frames later, and the pose is held. A03 already gives the follow-through and hold lengths; they agree with these numbers.

### 2.8 Recoil or follow-through: decide by what is hit

| Choose | When | Source | Mark |
|---|---|---|---|
| **Follow-through** (default) | Cuts, punches and kicks against a normal or light target | 36 of 48 Star Rail strikes do not bounce back [M2]; Ishiguro [S8] | verified; reported |
| **Recoil** | The target cannot move: an armoured or much bigger enemy, a wall, a block. Also heavy blunt weapons | Capcom: in the corner "the pushback will be applied to the attacker" [S2]. Obsidian (Avowed): weak weapons "boink off" stronger enemies, which should feel like "hitting an immobile post" [S5]. Cartwright's one-frame overshoot and pull-back [S6] | verified |

A recoil is not a second hit reaction for the attacker. It is the weapon arm springing back 15 to 25° over 3 to 5 frames with `out`, and the hips moving back 0.02 to 0.05 m, then the same hold as before. **guess** (numbers chosen to stay smaller than the strike and within lint).

### 2.9 Shake during the freeze

- Sakurai's rules: the hit character shakes side to side on the ground and up and down in the air; the shake starts large and shrinks; its size depends on camera distance; the body's hit area does not move with it; the attacker shakes only slightly [S1][S3]. **reported**. The game follows most of these, with three differences: it always shakes along the blow (no up-and-down in the air), it does not start large (next point), and the attacker does not shake at all, which is close enough [P1]. **verified**
- I ran the game's shake formula in Python, frame by frame [M4]. On a 60-frame screen it changes side 9 times in a heavy freeze (12 frames): it reads as a shake. On a **30-frame** screen it changes side only 2 or 3 times in 6 to 10 frames: it reads as a slow lean, not a shake. And its first frame is only 12 to 14 % of the peak, not "large first". **verified** (calculation that copies `_tick_shake`; not watched on screen)
- **Fix (guess):** flip the side every 1/30 s of game time with a shrinking size, starting at full size. That looks the same at 30 and 60 frames a second.

### 2.10 Squash: a choice, keep it small

- No developer source gives a squash amount for a hit. Arc System Works scaled limbs in Guilty Gear Xrd for exaggeration and perspective, not tied to impact [S10]. Star Rail's clips never resize a body bone [M3]. **verified**
- The art target wants "brief torso compression followed by a quick backward stretch" on a light hit and "chest compresses, then the entire body stretches backward" on a heavy one [P6]. **verified** (our file)
- Today the game squashes the whole body, legs too, by up to 22 %, and keeps it fully squashed for up to 20 frames [P1][P5]. A body 22 % shorter for a third of a second looks like a different body, not a pressed one. **guess**
- **Rule (guess):** squash 5 to 10 %, ideally the upper body only (the bone squash in `docs/research/results/10-…`, Appendix B), then stretch back 3 to 5 % for 4 frames after the freeze, then settle.

### 2.11 Ranged blows

Capcom: projectile attacks "do not cause any hit/block stop for the attacker" [S2]. **verified**. The game freezes the attacker on every hit, a fireball landing far away too [P2]. **verified**. **Rule (guess):** freeze only the target when the blow has left the attacker's hand.

### 2.12 What other games' numbers say about length

Guilty Gear Strive keeps a standing character stunned for 12, 14, 16, 19 and 21 frames for attack levels 0 to 4 [S12]. **reported** (fan wiki). That is far shorter than Star Rail's hit clips (62 to 137 frames), because in a fighting game the target must be able to act again. In a turn-based battle nobody waits on the target, so keep Star Rail's longer clips. **guess**

### 2.13 Corrections to what our files say

| Where | Says | What is true | Mark |
|---|---|---|---|
| `combatant_view.gd`, `play_hit` | The hit clip plays at once | It is set to play but does not move until the freeze ends | verified (code) |
| `.claude/skills/animate-moves/templates/hit_heavy.json` | Hips 0.34 m back | The game adds 0.5 to 1.2 m on top | verified |
| `feedback.tres`, squash | 0.15 to 0.22 for heavy and up | Star Rail clips never squash; 22 % is my main suspect for "looks like a rubber body". Test 0.08 | guess |
| `references/timing.md`, hit table | Heavy jolt at 0.09 s | Fine for the clip, but nobody sees it until the freeze ends | verified (code) |

## 3. Rules table

"Lint" is `python3 tools/anim/lint_recipe.py <recipe.json> --moment <moment>`. "Slow look" is the battle's slow-motion keys (F6/F7) in a rehearsal. "M" sources are my measurements, "P" the project's files, "S" outside sources (section 7).

### 3a. Attacker

| Rule (an instruction) | Numbers (frames at 60, degrees, metres) | Which moves | How to check it | Source | Mark |
|---|---|---|---|---|---|
| 1. Make the contact pose a whole-body pose, weight forward | Weight 50-60 % of the way to the front foot; up to 85 % in a heavy lunge | All strikes | A05's weight check; eye: not only the arm moved | A05, S8 | verified (measured) |
| 2. Let the chest finish its turn on the contact frame | Chest turns on after contact by 15-75 % of the strike's turn (aim for about 35 %) | All strikes | Script: chest angle change contact→follow-through key ÷ wind-up→contact key | M2, S7 | verified (measured); aim: guess |
| 3. Put the arm's top speed just before contact | Fastest frame 1-6 frames before contact (median 3) | All strikes | Measure: the "Burst" sits right before the hit mark | M2, A03 | verified (measured) |
| 4. Carry on past contact in the same direction, by default | Arm goes on 50-70 % of the strike's angle over 7-12 frames, `out` | Cuts, punches, kicks | Lint: "no held pose" if missing | A03, M2, S8 | guess (A03), supported |
| 5. Come to a stop soon after contact | Hand nearly still 5-18 frames after contact (median 9) | All strikes | Measure: "Settle" | M2 | verified (measured) |
| 6. Then hold | Light 14-20, heavy 24-36 frames | All strikes | Measure: "Hold" | A03 | guess (A03) |
| 7. Use recoil instead of follow-through only against a target that cannot move | Weapon arm back 15-25° in 3-5 frames, `out`; hips back 0.02-0.05 m; then the same hold | Armoured or big enemy, block, wall; heavy blunt weapon | Lint passes; eye: the bounce is smaller than the strike | S2, S5, S6, M2 | idea verified; numbers guess |
| 8. Never put the freeze in the clip | The game adds 6 / 12 / 16 / 20 frames | All hits | No repeated key at contact | A03, P5 | verified |
| 9. Drop the hips into a slam | 0.10-0.30 m down into contact, `in` | Overhead slams, jumping chops | Script: hips height at contact against 10 frames before | M2 | verified (measured: 0.06-0.78 m); range guess |
| 10. Pull the other arm back as the striking arm goes | Same frames as the strike | Punches, one-hand strikes | Eye | S9 | reported |
| 11. Keep the attacker still during the freeze | No shake on the attacker, or at most a fifth of the target's | All hits | Slow look | S1, S3 | reported; fifth: guess |
| 12. Do not freeze the attacker on a projectile hit | Target freezes, attacker plays on | Shots, throws, spells that travel | Slow look | S2 | verified (Capcom); for us: guess |

### 3b. Target

| Rule (an instruction) | Numbers (frames at 60, degrees, metres) | Which moves | How to check it | Source | Mark |
|---|---|---|---|---|---|
| 13. Show the first hurt pose inside the freeze | Let the hit clip run its first 4 frames as the freeze starts, then hold | Every hit with a freeze | Slow look: hurt pose visible before the freeze ends | S1, S4, M1, P1 | idea reported and measured; 4 frames from S1 |
| 14. Start the hit clip with the jolt | Jolt key at 0.067-0.083 s (frame 4-5), `snap` | Hit recipes | Lint fails after frame 10, warns after 4 | P7, M1 | verified |
| 15. Fade into hit clips fast | 2-4 frames (today 6 at least) | Every hit clip | Read `motion_smoothing.tres` | S4, P3 | idea verified; numbers guess |
| 16. Move away from the blow | Hips away from the hit side 0.15-0.35 m in side clips; back hits move forward | Every hit | Script: hips travel direction against the blow | M1, P3 | verified (measured) |
| 17. Pick the bend by where the blow lands | Head or overhead blow: neck +10-16°, head +6-10° along the blow, knees give 0.05-0.12 m. Body blow: back bones +6-11° forward together | Hit recipes | Eye on the strip | S11, M1 | idea reported; numbers guess |
| 18. Make a heavy hit travel and peak earlier, not just bend more | Light: hips 0.06-0.08 m, deepest around frame 26, clip 62-97 frames. Heavy: hips up to 0.6 m (or the game's push), deepest by frame 13, clip 120-140 frames | Light and heavy hit clips | Measure: hips far, length | M1 | verified (measured) |
| 19. Hold the hurt pose before recovering | Light about 6 frames, heavy about 32 | Hit clips | Measure: "Hold" | M3 | verified (measured) |
| 20. Keep hit clips nearly in place; let the game push | Hips 0.10 m or less in the clip | Hit recipes and joined hit moves | Script: hips travel of the clip | M1, P5 | guess |
| 21. Give each tier one total push (clip + game) | Light 0.15-0.25, heavy 0.5-0.8, critical 0.8-1.0, kill 1.2-1.5 m | All tiers | Add the clip's hips travel to `feedback.tres` | S2, P5, M1 | idea verified (S2); numbers guess |
| 22. Push heavier targets less | Bosses and armoured enemies: a third to a half of the push; the attacker recoils instead (rule 7) | Bosses | Slow look | S5, S2 | idea verified; numbers guess |
| 23. Shake the target along the blow, big first, shrinking to 0 | 0.02 / 0.05 / 0.07 / 0.08 m (today's values); change side every 1/30 s; first frame at full size | Every hit with a freeze | Capture two freeze frames; they must differ | S1, M4, P5 | idea reported; side flip guess |
| 24. Squash a little, then stretch | Squash 5 / 8 / 10 / 10 % (light / heavy / critical / kill), upper body if possible; stretch back 3-5 % for 4 frames after the freeze; settle by 8 | Every hit | Slow look: no "rubber body" | P6, S10, M3 | art target verified; numbers guess |
| 25. A kill stays where it was pushed | No slide home | Kills | Already built | P1 | verified |
| 26. Light reactions on early hits of a combo, the strong one on the last | Light tier for early hits, heavy or critical for the last | Multi-hit moves | Read the move's timeline | A03, results/10 | guess (A03) |

## 4. Symptoms table

| What looks wrong | Likely cause | Fix |
|---|---|---|
| The hit lands but the target stands there, then flinches late | The hit clip does not move during the freeze (today's code) | Rule 13: run its first 4 frames as the freeze starts |
| The flinch looks soft or floaty | Fade into the hit clip too long (6 frames or more), or jolt key later than frame 5 | Rules 14 and 15 |
| A heavy hit sends the target sliding much farther than a critical one | The clip moves the hips and the game pushes as well | Rules 20 and 21 |
| The target looks like rubber | Whole-body squash of 15-22 % held for the whole freeze | Rule 24 |
| The freeze looks like the game hung | No shake, or the shake drifts to one side on a 30-frame screen | Rule 23 |
| The attacker looks weak although the arm is fast | Only the arm moves; chest and hips still turning after contact, or not at all | Rules 1 and 2 |
| The hit is a dead stop, like hitting a wall, on a normal enemy | No follow-through | Rule 4 |
| The attacker "slides through" a boss | Follow-through and full push on a target that should not move | Rules 7 and 22 |
| The attacker's arm wobbles after contact | Recoil used on every hit, or a bounce as big as the strike | Rule 7: only against heavy targets, 15-25° at most |
| A spell caster freezes when the fireball lands far away | The attacker is frozen on projectile hits | Rule 12 |
| Light and heavy hits look the same | The heavy clip only bends more | Rule 18: travel farther, peak earlier, hold longer |
| The target bends the wrong way for the blow | One hit clip for every height and side | Rules 16 and 17; side clips where the model has them |
| The slam lacks weight | Hips stay level into contact | Rule 9 |

## 5. Worked example: a heavy overhead chop on a normal enemy

The attacker uses the project's `overhead_chop.json` template. The target uses a new recipe written for this report, `A08_HitHeavyOverhead.json` (listed below). Both pass lint with 0 FAIL and 0 WARN (the template gives 2 WARNs for its hand angles) [M5]. The tier is **heavy**: freeze 12 frames, shake 0.05 m.

The two clocks: the attacker's clip and the target's clip each have their own frame numbers. "Screen" is what the player sees, counted from the start of the attack. The freeze adds 12 screen frames.

### 5.1 The attacker (template `overhead_chop.json`, contact at its frame 52)

| Clip frame | Screen frame | Key pose | What sells weight |
|---|---|---|---|
| 30 | 30 | Wind-up pose reached: arms up behind the head, back bones bent back 6° | — |
| 30 → 47 | 30 → 47 | The wait: nearly still, pulling a little further (arms 8° more, back bones to 8°) | The wait before the strike (A03) |
| 47 → 52 | 47 → 52 | Strike, 5 frames, `in`: arms come down about 80°, back bones swing 16° forward, hips drop 0.14 m and move 0.23 m forward | Weight forward, hips drop into the slam (rules 1, 9) |
| **52** | **52** | **Contact.** The freeze holds this pose | — |
| — | 52 → 64 | Freeze, 12 frames. No shake on the attacker | Rule 11 |
| 52 → 58 | 64 → 70 | Follow-through, `out`: arms on about 27° (a third of the strike), back bones on 5° (30 % of the strike), hips 0.08 m lower | The chest brakes, the arm carries on (rules 2, 4) |
| 58 → 90 | 70 → 102 | Hold, nearly still | Rule 6 |
| 90 → 126 | 102 → 138 | Home, `inout` | — |

**Recoil version** (`A08_ChopRecoil.json`, for an armoured enemy): the same up to contact. Then, instead of carrying on, the arms spring back 21 to 25° (upper arms from -27° to -48° and -52°) and the back bones come back up by 5°, over clip frames 52 to 56 (screen 64 to 68), `out`; the hips stay 0.12 m low and move 0.04 m back. Hold to clip frame 84, home by 120. Lint: PASS, 0 FAIL, 0 WARN [M5].

### 5.2 The target (`A08_HitHeavyOverhead.json`, hit from above)

| Clip frame | Screen frame **today** | Screen frame **with rule 13** | Key pose |
|---|---|---|---|
| 0 | 64 (after the freeze, then faded) | 52 | Blow lands; old pose |
| **4** (0.067 s), `snap` | about 68-70 | **56**, held to 64 | **Jolt:** back bones fold 4-6° forward, hips drop 0.07 m and move 0.06 m back, arms thrown forward and up |
| 6 (0.1 s), `snap` | about 70 | 66 | Head and neck pushed down: neck +16°, head +10° (2 frames after the body, so the head is whipped down) |
| 22 (0.37 s), `out` | 86 | 82 | Deepest pose: knees bent (hips 0.12 m down), back bones +10°, head eases back to +6°, right foot steps back 0.12 m |
| 22 → 57 | 86 → 121 | 82 → 117 | Hold, 35 frames, nearly still (rule 19) |
| 81 (1.35 s) | 145 | 141 | Mostly back up |
| 102-132 | 166-196 | 162-192 | Home, still |

With rule 13 the clip's first 4 frames play inside the freeze, so every later pose also arrives 4 frames sooner.

On top of the clip, from the game (heavy tier): shake 0.05 m along the blow, shrinking to 0, screen frames 52-64. Squash today 15 % held 52-64; with rule 24, 8 % then a 4 % stretch on screen frames 64-68. Push-back 0.5 m along the blow on screen frames 64-80 (the clip itself only moves the hips 0.10 m, so the total stays at about 0.6 m, inside rule 21), then home on frames 80-100.

The difference between "today" and "with rule 13" is the point of this report: the target's hurt pose appears on screen frame 56 instead of about 68-70.

### 5.3 The target recipe

```json
{
  "name": "A08_HitHeavyOverhead", "length": 2.2, "loop": false, "hold_end": false,
  "interp": "eased", "side": "none", "base": "stance_relaxed",
  "keys": {
    "Hips_pos":   [[0.067, 0, -0.07, -0.06, "snap"], [0.37, 0, -0.12, -0.1, "out"], [0.95, 0, -0.11, -0.1, "inout"], [1.35, 0, -0.04, -0.03, "inout"], [1.7, 0, -0.012, 0, "inout"]],
    "Hips":       [[0.067, 6, 0, 0, "snap"], [0.37, 8, 0, 0, "out"], [0.95, 8, 0, 0, "inout"], [1.35, 2, 0, 0, "inout"], [1.7, 0, 0, 0, "inout"]],
    "Spine":      [[0.067, 4, 0, 1.5, "snap"], [0.37, 10, 0, 1.5, "out"], [0.95, 11, 0, 1.5, "inout"], [1.35, 3, 0, 0, "inout"], [1.7, 2, 0, 0, "inout"]],
    "Chest":      [[0.067, 6, 0, 1.5, "snap"], [0.37, 10, 0, 1.5, "out"], [0.95, 11, 0, 1.5, "inout"], [1.35, 3, 0, 0, "inout"], [1.7, 1, 0, 0, "inout"]],
    "UpperChest": [[0.067, 6, 0, 1.0, "snap"], [0.37, 9, 0, 1.0, "out"], [0.95, 10, 0, 1.0, "inout"], [1.35, 2, 0, 0, "inout"], [1.7, 0, 0, 0, "inout"]],
    "Neck":       [[0.1, 16, 0, 3, "snap"], [0.4, 8, 0, 2, "out"], [0.98, 9, 0, 2, "inout"], [1.4, 0, 0, 0, "inout"], [1.75, -2, 0, 0, "inout"]],
    "Head":       [[0.1, 10, 0, 3, "snap"], [0.4, 6, 0, 2, "out"], [0.98, 7, 0, 2, "inout"], [1.4, 0, 0, 0, "inout"], [1.75, -1, 0, 0, "inout"]],
    "L_UpperArm": [[0.083, -30, 0, -20, "snap"], [0.42, -18, 0, -40, "out"], [1.0, -18, 0, -42, "inout"], [1.45, -4, 0, -54, "inout"], [1.8, -4, 0, -54, "inout"]],
    "L_LowerArm": [[0.083, -45, 0, 0, "snap"], [0.42, -30, 0, 0, "out"], [1.0, -28, 0, 0, "inout"], [1.45, -16, 0, 0, "inout"], [1.8, -16, 0, 0, "inout"]],
    "L_curl":     [[0.083, 0.1, "snap"], [0.42, 0.2, "out"], [1.0, 0.2, "inout"], [1.8, 0.25, "inout"]],
    "R_UpperArm": [[0.083, -24, 0, 26, "snap"], [0.42, -14, 0, 42, "out"], [1.0, -14, 0, 44, "inout"], [1.45, -4, 0, 54, "inout"], [1.8, -4, 0, 54, "inout"]],
    "R_LowerArm": [[0.083, -50, 0, 0, "snap"], [0.42, -34, 0, 0, "out"], [1.0, -32, 0, 0, "inout"], [1.45, -16, 0, 0, "inout"], [1.8, -16, 0, 0, "inout"]],
    "R_curl":     [[0.083, 0.1, "snap"], [0.42, 0.2, "out"], [1.0, 0.2, "inout"], [1.8, 0.25, "inout"]],
    "R_FootPos":  [[0.067, -0.02, 0, -0.06, "snap"], [0.37, -0.03, 0, -0.12, "out"], [0.95, -0.03, 0, -0.12, "inout"], [1.35, -0.01, 0, -0.04, "inout"], [1.7, 0, 0, 0, "inout"]]
  }
}
```

Limits of this example: it passes lint, which reads key angles only. It was **not** built into a clip or looked at in Godot (see section 6). The axis signs follow `docs/pipeline/authoring-animations.md` (back bones: x positive leans forward).

### 5.4 The same steps for any hit

1. Name the tier (light, heavy, critical, kill) and what is hit (normal, armoured, boss).
2. Attacker: whole-body contact pose (rule 1), chest done turning at contact (rule 2), then follow-through (rule 4) or, against a target that cannot move, recoil (rule 7). Hold (rule 6).
3. Target: jolt at frame 4-5 (rule 14), direction from the blow's side and height (rules 16, 17), travel and timing from the tier (rule 18), hips nearly in place if the game pushes (rule 20), hold (rule 19).
4. Leave the freeze, shake, squash, flash and push to the game; check its numbers against rules 21-24.

## 6. What is unknown or disputed

- **Not run in Godot.** Godot is not installed on the machine I worked on, and installing a downloaded program needs the owner's yes. So the two recipes were checked by lint only, and the two code gaps (2.3, 2.11) were found by reading the code, not by watching the game. A one-evening check: build both recipes with `tools/anim/move.sh … try`, then watch a heavy hit in rehearsal with F6/F7 before and after rule 13.
- **What Star Rail does in the engine.** I measured only the clips. Whether Star Rail adds its own push-back, shake or squash in battle is not published anywhere I could find. Our measured hip travel is the clip's only.
- **Head lag.** A common tip says the head arrives after the chest. In the 12 hero hit clips the head's largest turn came after the back's in 9 and before it in 3, but the gap ran from 1 to 55 frames, so there is no steady rule [M1]. The worked example delays the head by 2 frames as a style choice, not a measured rule.
- **Squash, total push, recoil angles, faster fade.** No developer has published numbers. Mine are judgement and must be tuned by eye.
- **The fade into hits is disputed.** A09 (landed on main while I worked) advises keeping the game's fade for hits and relying on the hit clip's offset first frame. Rule 15 here asks for a shorter fade (2 to 4 frames). Both agree the jolt must show at once; try rule 13 first, and shorten the fade only if the flinch still looks soft. B01 (also new) agrees that Star Rail hits reach full speed by frame 1 to 3.
- **Hit marks.** The strike numbers lean on marks found by a speed-drop tool, so "the hand slows at contact" is partly circular (2.7).
- **Where the head looks.** The game turns the target's head toward the attacker during the hit. A report of an Unreal Fest Tokyo 2026 talk says a target that looks at the enemy only when it returns to its idle pose, not while being hit, reads as more human [S13]. **reported**. The owner can choose.
- **Sakurai's video.** I read the translated column and a summary of the "Eight Hit Stop Techniques" video, not the video itself.
- **The "break" clips.** The enemies' "break" hits (when their toughness bar breaks) stay in place and sink 0.03-0.15 m. C03 should decide how stagger uses them.
- **30-frame screens.** The shake problem in 2.9 only appears if the game is drawn at 30 frames a second. I did not check which rate the owner's machine reaches in battle.

## 7. Sources

All opened on 2026-12-23. "verified" means I read the original; "reported" means someone else's account or a translation.

**Outside sources**

| Id | Source | Used for | Mark |
|---|---|---|---|
| S1 | Masahiro Sakurai, Famitsu column vol. 490-491 "Thoughts on Hitstop", English translation by Source Gaming: https://sourcegaming.info/2015/11/11/thoughts-on-hitstop-sakurais-famitsu-column-vol-490-1/ | 2.3, 2.7, 2.9 | reported (translation) |
| S2 | Capcom, *Street Fighter V* "SF Seminar, Hour 11: The Basics of Attacking: Damage Part II": https://game.capcom.com/cfn/sfv/column/131545?lang=en | 2.4, 2.8, 2.11 | verified |
| S3 | Masahiro Sakurai on Creating Games, "Eight Hit Stop Techniques": https://www.youtube.com/watch?v=tycbMSjDDLg , as summarised by Nintendo Wire: https://nintendowire.com/news/2022/12/12/this-week-in-sakurai-12-5-12-11-fine-tuning-hit-stop-and-cheating-the-system/ ; and "Damage Animations" (29 Aug 2023): https://www.youtube.com/watch?v=0xHE3ypX96U (page only) | 2.7, 2.9 | reported |
| S4 | Peyman Massoudi, "The Role of Animations in Hit Effects", Game Developer, 25 Mar 2016: https://gamedeveloper.com/programming/the-role-of-animations-in-hit-effects | 2.3 | verified |
| S5 | Wes Fenlon, PC Gamer, 22 Nov 2024, interview with Max Matzenbacher and Ash Kumar (Obsidian, *Avowed*): https://www.pcgamer.com/games/rpg/if-youve-been-worried-about-avowed-not-looking-punchy-enough-obsidians-combat-designer-has-a-hitstop-animation-superpower-that-might-reassure-you | 2.8 | verified (developers quoted) |
| S6 | 80 Level, "Tips on Making Fluid and Powerful Animations" (Mariel Cartwright's GDC 2014 Skullgirls talk), 28 Mar 2020: https://80.lv/articles/tips-on-making-fluid-and-powerful-animations | 2.7, 2.8 | verified (write-up) |
| S7 | Evgeny Dyabin, "Separation & Compensation Principle in Strikes Animation", 80 Level, 10 Dec 2021: https://80.lv/articles/separation-compensation-principle-in-strikes-animation | 2.7 | verified |
| S8 | GameBusiness.jp, 31 Aug 2026, report on Masataka Ishiguro and Taichi Sato's CEDEC 2026 talk (Japanese): https://www.gamebusiness.jp/article/2026/08/31/27830.html | 2.7, 2.8 | reported |
| S9 | Famitsu, 26 Aug 2013, report on Kōji Motoume's CEDEC 2013 talk, Bandai Namco Studios (Japanese): https://www.famitsu.com/news/201308/26038928.html | 2.7 | reported |
| S10 | Junya Motomura (Arc System Works), GDC 2015 slides, slides 26-28: https://www.ggxrd.com/Motomura_Junya_GuiltyGearXrd.pdf | 2.10 | verified |
| S11 | HB铅笔-1, "游戏中怎么实现打击感" (how games make hits feel), Bilibili, 2025: https://www.bilibili.com/opus/935443031017914368 | 2.6 | reported (no numbers) |
| S12 | Dustloop, *Guilty Gear Strive* attack attributes: https://dustloop.com/w/GGST/Attack_Attributes | 2.12 | reported (fan wiki) |
| S13 | GameBusiness.jp, 27 Nov 2026, report on an Unreal Fest Tokyo 2026 talk on character control and animation (Japanese): https://www.gamebusiness.jp/article/2026/11/27/28893.html | 6 | reported |

Also read, with nothing usable for the body: GameBusiness/4Gamer/Famitsu reports on CEDEC 2023 and 2024 *Street Fighter 6* talks (commentary and cloth physics only); a 2018 GCORES article on action-game feedback (no numbers); an Alibaba Cloud developer note on 3D hit feedback (https://developer.aliyun.com/article/1684684), whose numbers are one developer's own prototype settings (light hit: upper body back 15°; heavy: 30° and one knee dips; 0.5 m base push) and are therefore left out of the rules; a Famitsu report on the CEDEC 2024 Motion Actor talk; Gameranx and GoNintendo pages on Sakurai's damage-animation and knockback videos (no details beyond "the reaction grows with the attack" and "the hurt pose must differ clearly from standing").

**This project's files** (commit `daf6986`, verified)

| Id | File |
|---|---|
| P1 | `game/battle/combatant_view.gd` (`play_hit`, `tick`, `freeze_body`, `react`, `_tick_shake`, `_apply_reaction`, `_play_clip`, `hit_clip`) |
| P2 | `game/battle/battle.gd` (`_damage_feedback`, `_hit_effects`, `_hit_stop`), `game/battle/cue_player.gd` (`hitstop` and `flash` cues), `game/battle/effects_player.gd` (`hit`) |
| P3 | `content/animation_map/motion_smoothing.tres`, `game/content_types/motion_smoothing.gd` (fade into clips) |
| P4 | `tests/unit/battle/test_hit_reaction.gd` (confirms: squash is full during the freeze, push-back waits for it) |
| P5 | `content/presentation/feedback.tres`, `game/content_types/feedback_library.gd` |
| P6 | `docs/art/target.md` (refs 06-10, impact beats), `docs/polish-checklist.md` |
| P7 | `tools/anim/lint_recipe.py`, `.claude/skills/animate-moves/` (templates `hit_light`, `hit_heavy`, `overhead_chop`; `references/timing.md`) |

Also used: `docs/research/results/10-impact-frames-hit-stop-and-game-feel.md` (built since: shake, squash, push-back, impact frame), and the A01, A03 and A05 results in this folder.

**My own tests** (scripts, outputs and recipes are in the shared project files under `research/A08-impact-and-weight/`; nothing in the game or its tools was changed)

| Id | Test | Limits |
|---|---|---|
| M1 | Hit clips of 6 heroes and 3 enemies (27 clips, stun clips left out), read straight from `assets/characters/<id>/<id>_imported.res` with a small reader for Godot's binary clip files (`rsrc.py`) and posed frame by frame (`fk.py`, `table.py`, `hits2.py`) | Bone lengths from the `.glb` files; rotations from the clips; not checked against Godot's own pose, but standing poses come out right (hips 1.03 m, head 1.63 m, feet 0.10 m for Welt) |
| M2 | 48 strikes around the hit marks in `content/clip_marks/` (`strikes.py`, `strikes.out`) | Hit marks come from a speed-drop tool; ultimates left out; hips travel is 0 where the import removed root motion |
| M3 | `docs/research/animation/first-pass/our-clips-measured.md` (185 clips, earlier measurement) | Its own limits |
| M4 | The game's shake formula copied into Python and sampled at 60 and 30 frames a second (`shake.py`) | Arithmetic, not a screen recording |
| M5 | `A08_HitHeavyOverhead.json` and `A08_ChopRecoil.json` through `lint_recipe.py` | Lint reads keys only; not built or rendered |

**Related topics:** A01 (late flinch, rule 17), A03 (frame counts for follow-through and hold), A05 (contact pose, weight), A06 (overlap and settle), A09 (fades between clips), B01 (Star Rail's own clips), C03 (hit reactions, stagger, knockdown, death), F04 (screen effects).
