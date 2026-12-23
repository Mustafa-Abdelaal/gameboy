# A02 answer: the 12 animation principles for a 3D anime game fight

## 1. Read this first

1. **Answer:** a flat move is mostly missing *poses*, not polish. Fix it in this order: whole-body contact and wind-up poses, then strike timing, then the held end pose, then the other arm and head, then small lead and lag offsets. Squash, stretch and extra bounce come last.
2. **How sure:** high that real Star Rail attacks have these features (I measured 18 of them). Medium on the exact order: it comes from a test on two of our own recipes that scores likeness to real clips. No people judged it, and nothing was rendered in Godot.
3. **Try first:** in the `slash` template, stop the wind-up from freezing, let hips and chest leave 2 frames before the arm, spread the strike over 6 frames, and lift the feet when they step. The finished recipe is in section 5. It is ready to copy.

**Marks.** **verified** = I read the original page or file, or measured it myself (then it says *measured*). **reported** = someone else says so. **guess** = my judgement, test it. All frames are at 60 per second, so 1 frame is about 17 ms. All pages were opened and all tests run on **23 December 2026**. Repo files are from `main` at commit `92c1846`.

## 2. Findings

### Words used

- **Pose / key:** a still position the animator sets at one time. The computer fills the frames between.
- **Ease:** the word on a key that says how the speed changes on the way *into* it (`in` = starts slow, ends fast; `out` = starts fast, ends slow; `inout` = slow at both ends).
- **Wind-up (anticipation):** the preparing pose before a strike. **Strike:** the few fast frames. **Contact:** the frame that hits.
- **Follow-through:** moving on past the contact. **Settle:** calming down afterwards. **Hold:** staying near one pose.
- **Overlap:** body parts starting and stopping at different times.
- **Recipe:** our JSON file of poses. **Lint:** `tools/anim/lint_recipe.py`, which checks a recipe.
- **Median:** the middle value. "48 [22-104]" means the middle is 48 and half of the clips lie between 22 and 104.

### What I measured and tested

- **Measured [M]:** 18 Star Rail attack clips from 7 models in our repo, plus 8 light hits, 8 heavy hits, 8 stagger starts and 8 idles. I kept attacks whose strike starts at frame 12 or later and peaks in the first two thirds of the clip, 18 of 27. Six of the 18 are overworld attacks, not battle ones. I rebuilt the skeleton in a script. Its speeds agree with our published clip table (typical error 0.2%). One model, `flame_reaver`, did not agree and is left out.
- **Tested [T]:** I stripped the `slash` and `punch` templates to a flat move (one arm, half-size poses, even timing). Then I switched seven improvements on and off in all 128 mixes. The score is the share of body-part checks that fall inside the range of the real attacks. A real clip scores 75 (48-95).

### The brief is out of date on one point

The brief says recipes cannot set easing per key. They can now: the last item of a key is an ease word (**verified**, P1). Bone stretch is still not possible in a recipe. Our clip importer also copies only rotations and the hips position for body bones, so a stretched limb in a source clip is lost (**verified**, P2).

### The 12 principles

**1. Squash and stretch: a body looks packed before force and long during it.**
- *How games do it:* many engines have poor support for stretching bones, so animators do it with the pose: bend everything, then extend everything (**verified**, 1). A jointed thing can squash by folding, without changing shape (**reported**, 2).
- *Broken on purpose:* Guilty Gear Xrd really scales bones: a slightly bigger fist in a punch, longer legs in a kick. The studio changed its engine for it (**verified**, 3, 12, 15). The Naruto Storm makers enlarge parts near the camera beyond what is possible (**verified**, 9). Zenless Zone Zero describes freely scalable limbs for its movie models (**verified**, 14).
- *Numbers (measured, M):* striking elbow or knee 85° [74-122] at the wind-up, opening to 170° [137-179] in the strike. Widest reach grows from 0.91 to 1.02 of head height. Hips sink to 0.92 [0.71-1.00] of standing height.

**2. Anticipation: prepare before you act, so the eye is ready.**
- *How games do it:* every move has preparation, main action and end. A big action with no preparation is not believable (**verified**, 10). Reach the wind-up pose quickly, then hold it a little (**verified**, 6). A bigger effect earns a longer wind-up (**verified**, 1).
- *Broken on purpose:* player moves in action games cut it short so the button feels instant (**verified**, 1). For some moves even one frame helps (**reported**, 4). Enemies get longer ones as a warning (**verified**, 1). Our game is turn-based, so nobody is waiting on a button. We can afford the full wind-up (**guess**).
- *Numbers (measured, M):* the strike starts at frame 30 [19-58]. By then the hips have turned 48° [22-104], the chest 66° [37-115] and the upper arm 77° [49-91]. The hand itself is pulled straight back only 0.13 m [0.01-0.60]. So a wind-up is **a new whole-body pose**, not only an arm pulled back.
- *Trap:* a cross-fade hides the start of a clip. Put no important pose there (**verified**, 11). Ours lasts 0.1 s, so the first 6 frames are partly hidden (**verified**, P3).

**3. Staging: show one idea, from the angle where it reads best.**
- *How games do it:* key poses need a clear outline (**verified**, 1; **reported**, 4, 8). Wind-up, impact and recovery must already explain the attack before any detail is added (**reported**, 16). A side view reads more clearly than a front view (**reported**, 2).
- *Broken on purpose:* turn the blade so the camera sees its wide side, even when that makes no physical sense (**reported**, 7).
- *Numbers:* none found in a source. The project's own guesses are: hand or blade 15 cm outside the body outline, blade side within 45° of the camera (**guess**, P4). See A05.

**4. Straight ahead and pose to pose: draw frame by frame, or set the main poses first.**
- *How games do it:* pose to pose is preferred, because timing changes later (**verified**, 1). Recipes are pose to pose by nature.
- *Broken on purpose:* Guilty Gear Xrd poses *every shown frame* by hand and uses no in-betweens (**verified**, 12). Each pose stays for its own number of frames, for example 2, 3, 3, 1, 1, 2, 2, 3, 4 (**verified**, 3). Smooth curves thinned out afterwards only looked like dropped frames (**verified**, 3). Do not copy this look with a script. See A07.
- *Numbers:* six poses carry an attack: wind-up, end of wind-up, contact, follow-through, end of hold, home (**verified**, P1 templates).

**5. Follow-through and overlap: parts do not all start and stop together.**
- *How games do it:* everything starting and arriving at once is a common beginner mistake. Head and torso lead, the bent arm drags and snaps through late (**verified**, 1). In a *strong* hit the body speeds up during the swing back and nearly stops before the limb goes. In a *fast, light* hit body and limb move against each other at the same time (**verified**, 5).
- *Broken on purpose:* Guilty Gear Xrd uses no physics for loose parts, because simulated motion does not look hand-drawn (**verified**, 12). Zenless Zone Zero uses physics for part of the hair and adjusts the rest by hand (**verified**, 14).
- *Numbers (measured, M):* hips and chest reach top speed only about 1 frame before the hand (earlier in 10 of 17 and 10 of 18 clips, the same frame in 3 and 4). But 3 frames before the peak the hips already move at 49% of their own top speed, the chest at 34% and the hand at 17%. **The body is already moving when the hand snaps.** After the strike the chest carries on 7° [0-12], the upper arm 7° [2-30] and the forearm 6° [2-15]. The head calms after 12 frames, forearm and hips after 15, chest and upper arm after 23. Hair and skirts lag by 4 frames [1-8].

**6. Slow in and slow out: speed changes near a pose.**
- *How games do it:* a weapon swing goes in fast and comes out slow (**verified**, 1). Total body turn and weight should change smoothly even when the fist is sudden (**verified**, 5).
- *Broken on purpose:* the strike has almost no slow start. Floaty motion comes from giving every gap the same soft ease (**guess**).
- *Numbers (measured, M):* hand speed climbs from a quarter of its peak to the peak in 2 frames [2-4] and falls again in 1.5 [1-2]. Our template strike (4 frames, `in`) puts 58% of the travel into its last frame, and 6 frames `in` puts 42% there (calculated from the ease formula, P1). See A03.

**7. Arcs: limbs travel on curves, because they hang on joints.**
- *How games do it:* a break in the curve catches the eye. But a move with only perfect arcs looks floaty (**verified**, 1).
- *Broken on purpose:* a head can snap on after the body stops (**verified**, 1). Thrusts and straight punches are nearly straight lines.
- *Numbers (measured, M):* in the strike, the hand path bows out by 20% [9-51%] of the straight distance. Turning hips and chest *plus* the arm makes the arc by itself: our slash template gives about 29% and the punch 23%. No extra pose is needed (**T**).

**8. Secondary action: a smaller movement that supports the main one.**
- *How games do it:* it must support the main action and never muddy it (**verified**, 1). In a fight this is the free arm, head, cloth and face.
- *Broken on purpose:* often left out in very short moves (**guess**).
- *Numbers (measured, M):* the free hand travels 0.63 [0.14-0.98] times as far as the striking hand, at 0.38 [0.11-0.82] times its speed.

**9. Timing: the number of frames gives weight and mood.**
- *How games do it:* a punch over 2 frames feels faster than one over 5. Hold the pose after a swing (**verified**, 1).
- *Broken on purpose:* the clock itself is stopped at impact (hit stop, see results 10). In one developer's account the attacker's sword still creeps during it (**reported**, 13).
- *Numbers (measured, M):* the fast part is about 2% [1-5%] of the clip but carries 30% [20-36%] of the hand's whole path. The peak is about 45 times the hand's median speed. Hand peak 25 m/s [13-34]. See A03.

**10. Exaggeration: push the idea further than real life.**
- *How games do it:* accentuate the key poses and hold them longer. Keep one level across the project (**verified**, 1). Pushing one thing alone stands out. Pushing everything looks unreal (**reported**, 2).
- *Broken on purpose:* Guilty Gear Xrd's fighters have enlarged hands and feet for play, and the studio sets the proportions *back to natural* for close-up scenes (**verified**, 15).
- *Numbers (tested, T):* our templates are already as big as real attacks. Making every pose 25% bigger broke joint limits in both (2 and 4 lint failures). Halving them cost up to 11 points.

**11. Solid drawing: in 3D this means weight, balance and believable joints.**
- *How games do it:* body mechanics, balance and a chain of force that works from any angle (**verified**, 1). Force starts at the ankle and runs through knee and hip. Think of a flow of force, not a row of poses (**verified**, 10).
- *Broken on purpose:* Guilty Gear Xrd deforms the mesh on every pose, because perfect perspective gives the 3D away (**verified**, 12). Naruto Storm bends limbs like whips and ignores the joints (**verified**, 9).
- *Numbers (measured, M):* hips and chest face up to 55° [10-63] apart just before the strike. Our lint allows 35° of back twist. Keep 35 in recipes, because real clips are hand-checked on their own model and ours are not (**guess**).

**12. Appeal: the pose is pleasing, simple and clear.**
- *How games do it:* simplicity and a clear outline (**verified**, 1). Avoid a mirror-image body: asymmetry is more appealing (**reported**, 2). A paused screen should still look like a picture (**verified**, 9).
- *Broken on purpose:* fighting games mirror the whole character so both sides of the screen read the same (**verified**, 3). We do not need that.
- *Numbers (measured, M):* at the end of the strike the two upper arms differ from a mirror image by 28° [15-66]. Only 1 of 18 clips was under 10°.

### The order to apply them, biggest gain first

| Step | What to add | Principles | Gain in points: slash / punch (T) | Cost |
|---|---|---|---|---|
| 1 | Hips, spine, chest and feet take part in the contact pose and in every other pose | 11, 7, 1, 3 | **+26 / +26** | medium |
| 2 | A wind-up pose | 2 | **+11 / +15** (removing it from the full move costs 20 / 27) | one pose |
| 3 | Strike timing and ease words | 6, 9 | -5 / +5, but hand speed goes from 9 to 50 m/s and 8 to 32 m/s | nearly free |
| 4 | A held end pose with a small drift | 5, 9 | +1 / -3 | one pose |
| 5 | Free arm and head | 8, 12 | **+11 / +10** | small |
| 6 | Full-size instead of half-size poses | 10 | +3 / +6 | free |
| 7 | Small time offsets, 4° past the pose, creep back | 5 | +3 / +2 | small |
| 8 | Physics on hair and cloth; bone scale or smears | 5, 1 | not tested | high |

How to read this honestly:

- The points are averages over all 64 mixes of the other improvements. The full moves reach 74 and 79. The flat ones start at 23 and 18.
- **Steps 3 and 4 are placed by judgement, not by points.** The score counts every moment equally, and the strike is only 2% of a clip, so it hardly sees timing. Without step 3 the hand reaches only 8 to 9 m/s, below 16 of the 18 real attacks. Cooper wants the fast strike and the held pose after it (1), and Williams wants the follow-through pose held (6).
- **Timing alone does not save a flat move:** 23 became 19, and 18 stayed 18. Fix poses first.

### Hits are different: do not make them bounce

The usual advice is "overshoot, then settle". Real Star Rail hits do not do that with the torso (**measured**, M):

| | Light hit | Heavy hit | Stagger start |
|---|---|---|---|
| Chest at frame 0, compared with its last pose | 4 of 8 clips start already bent 31-77°, 4 start straight | all 8 start bent, 55° [47-67] | all 8 start bent, 45° [35-60] |
| Chest furthest | 44° at frame 4 | 75° at frame 17 | 71° at frame 14 |
| Head furthest | 48° at frame 10 | 77° at frame 17 | 80° at frame 22 |
| Back within 10%, counted from the furthest pose | 32 frames | 52 frames | 35 frames |
| Chest swings past the end pose by | 1° [0-4] | 2° [1-7] | 3° [1-4] |

So: jolt at once, let the head arrive about 2 frames after the chest, then come home in one slow move. A few single clips do rebound (up to 48°), so this is the norm and not a law.

## 3. Rules table

Limits for a script are set from the measured ranges unless marked guess. "Lint" already checks this. "Script" means it can be checked but is not in lint yet.

| Rule | Numbers | Which moves | How to check | Source | Mark |
|---|---|---|---|---|---|
| Build the contact pose first, then the wind-up, then the end pose. Only then fill in the rest | 3 poses | all attacks | eye: three still pictures must explain the move | 1, 16 | verified / reported |
| Key hips, spine, chest and feet in every attack pose | chest turns 30° or more between wind-up and contact | attacks | script: chest turn from strike start to end; eye | M, T | measured; limit is a guess |
| Make the wind-up a whole-body pose | from the start pose: hips 20-25°, back up to 30° more, upper arm 50° or more | attacks | lint warns on "no wind-up"; script for the angles | M, P1 | measured; recipe values are the template's |
| Do not let the strike start too early | strike starts at frame 20-40 for a basic attack | basic | lint (fails before frame 8) | M | measured |
| Put no important pose inside the cross-fade | nothing vital before frame 6 (0.1 s) | attacks | script: first key at 0.1 s or later | 11, P3 | verified |
| Arrive in the wind-up fast, then creep on | first wind-up key = 80% of the pose, ease `out`; second key = 100%, 6-8 frames later, ease `inout` | attacks | script: no channel has two equal wind-up keys | 6, T | verified / tested |
| Let the body leave before the arm | hips, spine, chest, feet: strike starts 2 frames before the arm and arrives 1 frame before it | attacks | script: compare key times | M, 5, T | tested; 2 and 1 are guesses |
| For a heavy hit, nearly stop the body before the limb snaps | body arrives 3-5 frames before contact | heavy, punch, kick | script: compare key times | 5 | verified idea; frames are a guess |
| Spread the strike. If you start from A03's recipes, keep their 4-5 frames | body and arm 5-6 frames each, ease `in` | attacks | script: no more than half of the travel in one frame | T, A03 | tested; A03 owns the final number |
| Step, do not drag. Move one foot at a time and land the front foot before contact | lift 0.03-0.04 m halfway; front foot down 1-2 frames before contact | attacks | eye; script: foot height while it travels | A01 rule 19 | lift height is a guess |
| Fold, then open the striking joint | elbow or knee inside angle about 85-120° at the wind-up, 160-175° at contact | punch, slash, kick | recipe: `LowerArm x` about -60 to -95, then -5 to -20 | M | measured |
| Sink into the hit | hips 5-10% of their height lower at contact or follow-through (template: 0.11-0.14 m) | basic, heavy | recipe: `Hips_pos y`; eye | M, P1 | measured |
| Show the follow-through as its own pose | 6-8 frames after contact, turning on in the same direction | attacks | eye; lint for "no held pose" | 6, P1 | verified |
| Hold the end pose, but let it drift | about 20-33 frames; chest drifts 2-9°, hand 2-7 cm in total | basic, heavy | script: total drift above 1° and below 10° | M | measured |
| Carry a little past the end pose, then creep back during the hold | 15% of the last turn, at most 4° | chest, arms, head in attacks | script: hold key differs slightly from follow-through key | M, T | measured range; 15% is a guess |
| Let outer parts arrive later | after contact: body +7 frames, upper arm +8, forearm +9, free arm +10, hand +11 | attacks | lint gives a NOTE when all keys share a time | 1, M | verified idea; frames are guesses inside the measured range |
| Do not bounce the torso after a hit | swing past the end pose by 0-3°, once at most | hits, stagger | script: turn past the last pose | M | measured |
| Start hits displaced | biggest chest angle by frame 4 (light) or 17 (heavy) | hits | lint: hit starts within 4 frames | M | measured |
| Let the head reach its furthest angle after the chest in a hit | usually 0-4 frames later (typical 2; it was later in 14 of 24 clips) | hits, stagger | script: frame of largest angle | M | measured |
| Use the free arm | it moves about half as far as the striking hand, in another direction | attacks | script: free hand travel 0.15-1.0 of the striking hand | M | measured |
| Keep the face on the target | neck + head turn opposite to hips + back | attacks | eye; script: sum of the turns within about 25° of zero | P1 | verified (template); limit is a guess |
| Avoid mirror-image arms | upper arms 15° or more from mirror image | all key poses | script: mirror angle | M, 2 | measured |
| Do not add poses just to make an arc | hand path bows 9-50% for a slash; under 9% is fine for a thrust | attacks | script: greatest distance from the straight line, divided by its length | M, T | measured |
| Do not enlarge the template poses | keep 100%; at 125% joints break | attacks | lint: joint limits | T | tested |
| Keep back twist inside the lint limit | 35° for the three back bones together; get more from the hips and feet | recipes | lint | P1 | verified (project limit) |
| Turn the wide side of the blade to the battle camera at contact and in the hold | within 45° | sword, axe | eye, in the battle camera | 7, P4 | reported; 45° is a guess |
| Let physics move hair and cloth | lag about 4 frames, calm about 23 frames [14-39] after the strike | all with loose parts | eye; script on loose bones | M | measured |
| Do not stretch bones in a recipe | not possible today; use fold and open instead | all | - | P1, P2 | verified |
| Keep idles nearly still | chest about 1° [1-3], head 1° [0.5-2.4], 120-140 frames | idle | script | M | measured. See A10 |

## 4. Symptoms table

| What looks wrong | Likely cause | Fix |
|---|---|---|
| Only an arm moves, the body is a post | hips, back and feet not keyed (11) | copy the body channels from the template; this is the biggest single gain |
| The hit comes from nowhere | no wind-up (2) | add the wind-up pose at frame 23, whole body |
| There is a wind-up but nobody sees it | it sits inside the cross-fade, or it is only a pulled-back hand (2) | move it past frame 12; turn hips and chest too |
| The character freezes, then teleports | wind-up keys are equal, strike is one spike (6) | creep 80% to 100%; strike over 6 frames |
| Fast but weak | the body starts with the arm or after it (5) | body leaves 2 frames earlier |
| Floaty | same ease everywhere; long strike; perfect arcs (6, 7) | strike 5-6 frames `in`; `out` into the hold |
| Good strike, no impact | no held end pose (5, 9) | follow-through pose, then hold about 25 frames |
| The hold looks like a frozen game | hold keys are identical (5) | drift 2-9° in the chest, a few cm in the hand |
| Feet skate during the attack | foot keys change while the height stays 0 (11) | add a middle key 0.03-0.04 m high, one foot at a time |
| Doll: everything stops on one frame | all keys share the same times (5) | use the offsets in section 5 |
| Jelly: the body wobbles after a hit | overshoot added by habit (5) | remove the bounce; one slow way home |
| The hit reaction feels late | first pose too far from frame 0 | jolt within 4 frames |
| Free arm hangs or copies the other | not keyed, or mirrored (8, 12) | give it its own path, opposite direction |
| Head swings with the chest | no counter-turn (3) | neck and head opposite to hips + back |
| Broken wrist, neck or waist after "make it bigger" | poses scaled past joint limits (10) | go back to 100%, push the hips and feet instead |
| The pose is right but unreadable in the game | limb or blade hidden from the battle camera (3) | turn the pose or the blade, not the camera |
| The attack looks stiff although lint passes | lint does not see frozen wind-ups or spikes | check the two rules "creep on" and "spread the strike" |
| Stepped clip looks like lag | in-between frames removed by script (4) | stay smooth; see A07 |

## 5. Worked examples

### Example A: basic one-handed slash, right hand, 2 seconds (120 frames)

This is the repo's `slash` template with the fixes from this report. The poses are the same, except that the wrist stays at its 60° limit. The timing is new, and the feet now step.

| Pose | Body frame | Arm frame | What the body does | Main numbers | Principle |
|---|---|---|---|---|---|
| 0 Stand | 0 | 0 | relaxed stance | - | - |
| 1 Wind-up | 23 | 23 | right foot steps back (frames 0-11), left foot steps (11-22); 80% of the coil, arrives fast, slows down | hips y -18, each back bone about -8; upper arm raised behind; elbow -55 | anticipation, squash |
| 2 End of wind-up | 29 | 31 | still creeping to 100% | hips -22, back -30 in total, elbow -65, hips 7 cm lower, right foot 16 cm back | slow in, no freeze |
| 3 Contact | 36 | 37 | front foot steps and is down at 35, body lands 1 frame before the arm, arm opens | hips +6, elbow -6, hips 11 cm lower and 12 cm forward | stretch, solid drawing |
| 4 Follow-through | 43 | 45 upper arm, 46 forearm and head, 47 free arm, 48 hand | turns on past the target | hips +22, upper arm y +110 | overlap, follow-through |
| 5 End of hold | 69 | 69 | creeps back 1-2 degrees | hips +20, upper arm y +108 | moving hold |
| 6 Home | 102 | 106-110 (head 98) | left foot back 69-86, right foot 86-104; head first, hand last | stance | slow out |

**Checked by script:** lint gives 0 failures and 0 warnings (the template gets 1 warning, for its wrist). Largest strike speed falls on frame 36, one frame before the contact key.

| | Template | This version | Real attacks |
|---|---|---|---|
| Score, all moments (T) | 66 | 74 | 75 [range 48-95] |
| Score, how sudden each part is around the strike (T) | 59 | 78 | 74 [range 21-95] |
| Hand peak, m/s | 50 | 35 | 25 [13-34] |
| Drift in the hold, chest | 0.1° | 2.7° | 5° [2-9] |

One value is outside the usual range: the hand path bows 58% (real 9-51%), because the hand comes from high behind the head. **Not checked:** how it looks on a model in Godot. Look at a strip before keeping it.

```json
{
  "name": "SlashTwelve", "length": 2.0, "loop": false, "hold_end": false,
  "interp": "eased", "side": "right", "base": "stance_relaxed",
  "keys": {
    "Hips_pos": [[0.383, -0.016, -0.058, -0.072, "out"], [0.483, -0.02, -0.07, -0.09, "inout"], [0.6, 0, -0.11, 0.12, "in"], [0.717, 0.02, -0.14, 0.15, "out"], [1.15, 0.02, -0.14, 0.15, "out"], [1.7, 0, -0.012, 0, "inout"]],
    "Hips": [[0.383, 0, -17.6, 0, "out"], [0.483, 0, -22, 0, "inout"], [0.6, 4, 6, 0, "in"], [0.717, 5.2, 22.1, 0, "out"], [1.15, 5, 20, 0, "out"], [1.7, 0, 0, 0, "inout"]],
    "Spine": [[0.383, -1.5, -8.4, 0, "out"], [0.483, -2.4, -10.5, 0, "inout"], [0.6, 3.5, 4.2, 0, "in"], [0.717, 5.1, 11.4, 0, "out"], [1.15, 4.9, 10.5, 0, "out"], [1.7, 2, 0, 0, "inout"]],
    "Chest": [[0.383, -1.7, -8.4, 0, "out"], [0.483, -2.4, -10.5, 0, "inout"], [0.6, 3.5, 4.2, 0, "in"], [0.717, 5.1, 11.4, 0, "out"], [1.15, 4.9, 10.5, 0, "out"], [1.7, 1, 0, 0, "inout"]],
    "UpperChest": [[0.383, -1.7, -7.2, 0, "out"], [0.483, -2.1, -9, 0, "inout"], [0.6, 3, 3.6, 0, "in"], [0.717, 4.4, 9.8, 0, "out"], [1.15, 4.2, 9, 0, "out"], [1.7, 0, 0, 0, "inout"]],
    "Neck": [[0.383, -0.4, 20, 0, "out"], [0.517, 0, 25, 0, "inout"], [0.617, -2, -8, 0, "in"], [0.767, 0.3, -24.1, 0, "out"], [1.15, 0, -22, 0, "out"], [1.633, -2, 0, 0, "inout"]],
    "Head": [[0.383, -0.2, 20, 0, "out"], [0.517, 0, 25, 0, "inout"], [0.617, -2, -8, 0, "in"], [0.767, 0.3, -24.1, 0, "out"], [1.15, 0, -22, 0, "out"], [1.633, -1, 0, 0, "inout"]],
    "L_UpperArm": [[0.383, -34.4, 0, -49.2, "out"], [0.5, -42, 0, -48, "inout"], [0.617, 5, 0, -44, "in"], [0.783, 19.9, 0, -39.4, "out"], [1.15, 18, 0, -40, "out"], [1.8, -4, 0, -54, "inout"]],
    "L_LowerArm": [[0.383, -33.6, 0, 0, "out"], [0.5, -38, 0, 0, "inout"], [0.617, -32, 0, 0, "in"], [0.783, -32, 0, 0, "out"], [1.15, -32, 0, 0, "out"], [1.8, -16, 0, 0, "inout"]],
    "L_curl": [[0.383, 0.3, "out"], [0.517, 0.3, "inout"], [0.617, 0.3, "in"], [0.75, 0.3, "out"], [1.15, 0.3, "out"], [1.767, 0.25, "inout"]],
    "L_FootPos": [[0.183, 0, 0, 0, "out"], [0.283, 0.03, 0.03, 0.04, "inout"], [0.367, 0.06, 0, 0.08, "inout"], [0.483, 0.06, 0, 0.08, "out"], [0.533, 0.08, 0.03, 0.14, "inout"], [0.583, 0.1, 0, 0.2, "inout"], [1.15, 0.1, 0, 0.2, "out"], [1.283, 0.05, 0.04, 0.1, "inout"], [1.433, 0, 0, 0, "inout"]],
    "L_Foot": [[0.367, 0, -5, 0, "inout"], [0.483, 0, -5, 0, "out"], [0.583, 0, 0, 0, "in"]],
    "R_Shoulder": [[0.383, 0, 0, -7, "out"], [0.517, 0, 0, -10, "inout"], [0.617, 0, 14, 0, "in"], [0.75, 0, 14, 0, "out"], [1.15, 0, 14, 0, "out"], [1.767, 0, 0, 5, "inout"]],
    "R_UpperArm": [[0.383, -20.8, 0, -48.4, "out"], [0.517, -25, 0, -74, "inout"], [0.617, -22, 74, 0, "in"], [0.75, 37.4, 110.1, 0, "out"], [1.15, 34, 108, 0, "out"], [1.767, -4, 0, 54, "inout"]],
    "R_LowerArm": [[0.383, -55.2, 0, 0, "out"], [0.517, -65, 0, 0, "inout"], [0.617, -6, 0, 0, "in"], [0.767, -15.2, 0, 0, "out"], [1.15, -14, 0, 0, "out"], [1.8, -16, 0, 0, "inout"]],
    "R_Hand": [[0.383, -16, 0, 0, "out"], [0.517, -20, 0, 0, "inout"], [0.617, 0, 0, 45, "in"], [0.8, 0, 0, 60, "out"], [1.15, 0, 0, 60, "out"], [1.833, 0, 0, 0, "inout"]],
    "R_curl": [[0.383, 1, "out"], [0.517, 1, "inout"], [0.617, 1, "in"], [0.75, 1, "out"], [1.15, 1, "out"], [1.767, 0.25, "inout"]],
    "R_FootPos": [[0.1, -0.02, 0.03, -0.08, "inout"], [0.183, -0.04, 0, -0.16, "inout"], [1.433, -0.04, 0, -0.16, "out"], [1.583, -0.02, 0.04, -0.08, "inout"], [1.733, 0, 0, 0, "inout"]],
    "R_Foot": [[0.183, 0, -30, 0, "inout"], [0.483, 0, -30, 0, "out"], [0.6, 0, -25, 0, "in"], [1.433, 0, -25, 0, "out"], [1.733, 0, 0, 0, "inout"]]
  }
}
```

### Example B: heavy hit, taken from the measured clips

Targets for a recipe with moment `heavy_hit`. Angles are the turn away from the last pose. This is the middle of 8 clips, not one real clip.

| Pose | Frame | Chest | Head | Hips | Ease into it |
|---|---|---|---|---|---|
| 1 Already hit | 0 (or by 4) | 55° | 44° | start to sink | `snap` if you key from the stance |
| 2 Furthest | 17 | 75° | 77° | 15% lower, 18% of head height back | `out` |
| 3 Nearly home | 69 | under 8° | under 8° | nearly up | `inout` |
| 4 Home | 128 | 0° | 0° | 0 | `inout`; no bounce past zero |

Keep the back inside the lint limit (60° forward, 25° back). Get the rest of a 75° turn from the hips (**guess**).

### How to repair any flat move (steps for the small model)

1. Find the contact time. Do not move it.
2. Compare the channels with the template for that kind of move. Add missing body channels to every pose.
3. If there is no wind-up, add one 14 frames before contact. Add a second key at 100% about 6 frames before contact.
4. Set eases: `out`, `inout`, `in`, `out`, `out`, `inout`.
5. Add or lengthen the hold. Make its last key 1-4° different from its first.
6. Give the free arm, neck and head their own numbers.
7. Shift times: body earlier, forearm and hand later. Lift any foot that travels (Example A).
8. Run lint. Fix every FAIL. Then look at a strip from the battle camera.
9. Stop after three rounds and report what you see.

## 6. Unknown or disputed

- **Order of gains.** My test shows likeness to real clips, not what players like. It uses two templates, one body and equal weight for every moment. A small viewing test (flat, step 1, step 3, step 7) would settle it.
- **Hips first, then chest, then hand?** Developers describe a chain (1, 10). Our earlier measurement found that order in only 4 of 26 attacks, and I find a lead of about 1 frame. Both can be true: the body *starts* early but does not *peak* early. Do not force a long 2-4 frame ripple through every joint.
- **Overshoot.** One developer talk praises a frame of overshoot in attacks (**reported**, 4), and `rules.md` guesses 5-10%. Measured attacks carry on 6-7° in the strike's own direction. Measured hits do not bounce. I would use it in attacks only (**guess**).
- **Physics or hand animation for loose parts.** Arc System Works says no physics (12). Zenless Zone Zero mixes both (14). Our smooth 60-frame style fits the second (**guess**).
- **Frozen or drifting holds.** `rules.md` says "still means still", which is right for idles. Attack holds drift (M).
- **Three repaired slashes.** A01, A03 and this file each give a new version of the `slash` template. They fix the same faults (everything on one frame, a frozen pose, dragged feet) with slightly different times. Build all three, look, and keep one.
- **Strike length.** One developer prefers a 2-frame punch to a 5-frame one (1). A03 recommends 4 frames (basic) or 5 (heavy) with the hips and chest starting early. My test likes 5-6 a little more, because with 4 frames `in` more than half of the travel lands in the last frame. Both agree that the body must start first, and A03 counts 4 to 6 as the natural zone. **If you must choose, follow A03.** Compare both in the game camera.
- **Star Rail's makers.** I found no statement from HoYoverse on how Star Rail's fight clips are animated. The closest is the Zenless Zone Zero interview (14): fight moves are mostly made by hand, and motion capture is little used. Web search was switched off, so "not found" is weak here.
- **Not opened.** Lasseter's 1987 paper (the site refused) and the book *The Illusion of Life*. Points from them come from the SIGGRAPH teaching pages and are marked reported. Three sources are second-hand: 4, 7 and 16 are news summaries, and 13 is a fan translation.
- **Limits of the measuring.** Attack poses are compared with the first frame of the clip, and hit poses with the last frame. Some attacks begin with a run or a turn, so their wind-up angles include that. I left out attacks with a very early strike, so "strike starts at frame 30" leans late. Numbers for staging and exaggeration could not be measured.

## 7. Sources

All opened on 23 December 2026.

| No. | Source | Kind |
|---|---|---|
| 1 | Jonathan Cooper, *Game Anim* excerpt, 13 May 2019: https://www.gamedeveloper.com/production/the-12-principles-of-animation-in-video-games | game animation director's own text |
| 2 | ACM SIGGRAPH HyperGraph teaching pages on the principles (based on Lasseter 1987): https://education.siggraph.org/static/HyperGraph/animation/character_animation/principles/prin_trad_anim.htm | teaching summary |
| 3 | 4Gamer, Guilty Gear Xrd graphics, part 2, 26 July 2014 (Japanese): https://www.4gamer.net/games/216/G021678/20140714079/ | press report with the developers |
| 4 | 80 Level on Mariel Cartwright's Skullgirls talk, 28 March 2020: https://80.lv/articles/tips-on-making-fluid-and-powerful-animations | summary of a developer talk |
| 5 | Evgeny Dyabin (Banzai Games), separation and compensation in strikes, 10 December 2021: https://80.lv/articles/separation-compensation-principle-in-strikes-animation | animator's own text |
| 6 | Eric Williams, Attack Animations Part 1: https://www.derekdaniels.com/attack-animations-part-1 | combat designer's own text |
| 7 | 80 Level on a tip by Avery Adams, 17 June 2024: https://80.lv/articles/tips-on-weapon-attack-animation-from-god-of-war-animator | summary |
| 8 | Jerry Zhang, enemy attacks in Dark Souls 3, 31 May 2022: https://www.gamedeveloper.com/game-platforms/anatomy-of-an-enemy-attack-in-dark-souls-3 | outside analysis, not the makers |
| 9 | 4Gamer, CyberConnect2's Hiroshi Matsuyama on Naruto Storm, 15 February 2010 (Japanese): https://www.4gamer.net/games/074/G007477/20100215011/ | press report of the developer |
| 10 | 4Gamer, Masataka Ishiguro at CEDEC 2025, 6 August 2025 (Japanese): https://www.4gamer.net/games/991/G999104/20250728051/ | press report of a talk |
| 11 | JC Delannoy, Common Mistakes in Game Animation, 6 October 2016: https://www.gamedeveloper.com/programming/common-mistakes-in-game-animation | developer's blog |
| 12 | Junya C. Motomura (Arc System Works), GDC 2015 slides with notes: https://media.gdcvault.com/gdc2015/presentations/Motomura_Junya_GuiltyGearXrd.pdf | developer's own talk |
| 13 | Masahiro Sakurai's column on hit stop, translated by Source Gaming, 11 November 2015: https://sourcegaming.info/2015/11/11/thoughts-on-hitstop-sakurais-famitsu-column-vol-490-1/ | fan translation |
| 14 | Game*Spark, Zenless Zone Zero design and animation teams, 11 December 2024 (Japanese): https://www.gamespark.jp/article/2024/12/11/147674.html | developer interview |
| 15 | Famitsu, Hidehiko Sakamura (Arc System Works) at CEDEC 2015, 27 August 2015 (Japanese): https://www.famitsu.com/news/201508/27087024.html | press report of a talk |
| 16 | 80 Level on Laura Lico's work on Moss: Book 2, 25 September 2026: https://80.lv/articles/breakdown-animating-tiny-character-with-massive-two-handed-weapon | summary of an animator's article |

**This project**

- **M:** my measurements of the repo's clips. Scripts `principles.py`, `summary.py`, `validate.py`, data `principles.json`.
- **T:** my tests. Scripts `ablation.py`, `variants.py`, `example.py`, `strips.py`, data `ablation.json`, `variants.json`, `slash-twelve.json`, picture `slash-principles.png`. All are in the shared research folder "A02 twelve principles".
- **P1:** `tools/anim/lint_recipe.py`, `tools/anim/pose_lib.gd`, `.claude/skills/animate-moves/templates/`.
- **P2:** `tools/anim/import_clip.gd`.
- **P3:** `content/animation_map/motion_smoothing.tres`.
- **P4:** `docs/research/animation/first-pass/posing-and-moves.md`.
- Earlier numbers used for comparison: `docs/research/animation/first-pass/our-clips-measured.md`.

**Related topics:** A01 (stiffness), A03 (frame counts and eases), A04 (smears), A05 (posing), A06 (overlap and settle), A07 (stepped style), A08 (weight), A10 (idle).
