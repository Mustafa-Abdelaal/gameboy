# A05 answer: strong poses, and how a small model can check them

## 1. Read this first

1. **Answer:** a pose looks powerful when the *whole body* has left the idle pose: feet wide, hips and chest turned together a long way, one shoulder higher, hips lower, and an outline that is clearly not the idle outline from the battle camera. Six numbers can check that. Two common tips, "hips and chest turned opposite ways" and "weight on one leg", do **not** match professional attacks: they fit standing poses only.
2. **How sure:** high that professional attacks have these features (I measured 76 animator-made attacks, 12 of them only after the limits were fixed). Medium on the exact limits, because I set them from our clips. Low on "a player will like it more", because no person has judged the result and nothing was rendered in Godot.
3. **Try first:** in every attack recipe, make the three key poses (wind-up, contact, hold) pass the paper check in section 2.9. It needs only the numbers in the recipe. The repaired overhead chop in section 5 is ready to copy.

**Marks.** **verified** = I read the original page or file, or ran the measurement or test myself (then it says *measured* or *tested*). Measured facts are about our clips, not about all games. **reported** = someone else says so, or I read only a summary. **guess** = my judgement; test it. Unless a row says otherwise, every page was opened and every test was run on **23 December 2026**. Project files are from `main` at commit `92c1846`. Codes such as S3, P1 and M1 are listed in section 7.

**What other reports own.** Causes of stiffness: A01. The 12 principles and the order to apply them: A02. Frame counts and ease words: A03. This report owns the *still pose*. Where their numbers and mine touch, section 2.10 says how they fit.

## 2. Findings

### 2.1 Words you need

- **Key pose:** one still pose the animator decides. An attack needs three: **wind-up** (loaded, before the strike), **contact** (the frame that hits) and **hold** (the end pose that stays on screen).
- **Silhouette:** the pose filled in solid black. If you cannot tell the action from it, the pose is unclear.
- **Line of action:** one imagined curve from the head to the pushing foot that shows where the force goes.
- **Twist:** the chest is turned further than the hips. **Coil** means twisted and ready to unwind.
- **Contrapposto:** a standing pose with the weight on one leg, so hips and shoulders tilt opposite ways.
- **Foreshortening:** a limb that points at the camera looks short. Anime exaggerates it on purpose.
- **Overlap (of two outlines):** the area both black shapes cover, divided by the area either covers. 1.00 = the same picture, 0 = nothing in common.
- **Hip height:** the height of the hip bone when standing, about 0.95 m on a 1.7 m character. I use it as a ruler so tall and short models compare fairly.
- **Median:** the middle value. "0.69 [0.43-1.10]" means the middle is 0.69 and half of the clips lie between the other two.
- **Recipe / lint:** our JSON pose file, and `tools/anim/lint_recipe.py`, which checks it.

### 2.2 What I measured and tested

- **M1, measured.** Three key poses from 64 animator-made attacks: 20 Star Rail attacks from six heroes, 28 Mixamo attacks and 16 free library attacks. I compared them with 22 hand-written ones: 14 older recipe attacks and 8 runs of our 4 templates on two models. The script rebuilds the skeleton and draws the body outline from the battle camera.
- **M2, tested.** I turned the differences into a pose checker, then ran it on 12 Star Rail attacks and 11 hand-written attacks it had not seen.
- **M3, tested.** I damaged 16 good attacks on purpose (pushed back toward idle, frozen back, idle legs, tipped over, and so on) to see what the checker catches.
- **Limits of all this:** one studio and six heroes for the Star Rail part; "contact" means the frame where the striking limb is fastest; weapons are not part of the outline; the script is a Python copy of our skeleton maths, not Godot.

### 2.3 What separates strong key poses from flat ones

Medians, all **verified (measured, M1)**. Feet and body movement are in hip heights.

| Sign | Pose | Star Rail | Mixamo | Free library | Old recipes | Our templates |
|---|---|---|---|---|---|---|
| Distance between the feet | contact | 0.69 [0.43-1.10] | 0.63 | 0.80 | 0.32 | 0.42 |
| Chest turn from facing the target | wind-up | 93° | 56° | 26° | 0° | 38° |
| Chest turn between wind-up and contact | both | 109° | 60° | 62° | 1° | 59° |
| Hip turn | wind-up | 51° | 45° | 13° | 0° | 19° |
| Shoulder line tilt | contact | 11° | 19° | 4° | 2° | 3° |
| Outline overlap with idle (lower is better) | contact | 0.43 | 0.46 | 0.40 | 0.62 | 0.67 |
| Average movement of head, hips, hands and feet from idle | contact | 0.42 | 0.37 | 0.46 | 0.22 | 0.23 |
| Hip height | contact | 0.86 | 0.93 | 0.74 | 0.93 | 0.91 |

Read it like this: our old recipes move an arm on a standing body. Our templates turn the chest well, but the feet stay close, the shoulders stay level and the outline still looks like idle.

**Weak or useless for sorting strong from flat** (**verified, measured**; 0.5 = a coin toss, 1.0 = perfect sorting):

- The curve of the body seen from the **side**: 0.38 to 0.51. Useless.
- How different the two arms are (0.30 to 0.66) and balance (0.30 to 0.60). Do not score a pose with them.
- The same body curve seen from the **battle camera** is better: 0.95 at contact against our templates, 0.73 to 0.85 against the older recipes. So a line of action helps when it is judged on the player's screen. I did not make it a seventh sign, because the numbers overlap too much.

For comparison, foot distance scores 0.89 to 0.95 and hip turn in the wind-up and at contact 0.86 to 0.93.

### 2.4 Two tips in our own posing notes do not fit attacks

`references/posing.md` (P1) calls these "guess, common animator advice". I tested them on the 32 Star Rail attacks (20 + 12).

| The tip | What the clips do | Do this instead |
|---|---|---|
| "Hips and shoulders tilt or turn opposite ways" | When the hips are turned more than 10°, the chest is turned the **same** way in 24 of 27 wind-ups, 22 of 25 contacts and 23 of 27 holds. In about 7 of 10 it goes *further* than the hips. Tilts are opposite in only 12 of 39 poses | Turn both the same way, chest further. The gap is 30° in the wind-up and 19° at contact (medians) |
| "Weight mostly on one leg" | With both feet down and apart, the weight sits in the middle fifth between them in 54% to 68% of the poses, and nearer the back foot in 1 of 20 at most | Stand *between* two wide feet, a little toward the front foot (0.53 to 0.56 of the way) |

Mark: **verified (measured, M1 and M4)**. Both tips are real advice for a *standing* pose. Contrapposto made figures more attractive in one study (S16, abstract, **verified**). Keep it for idle and victory, not for strikes.

Why the same way? A body stores power by coiling. In golf, chest and hips were 50° (±12°) apart when the front foot landed (S11), and 22° to 31° in another study (S12). Boxers turned the trunk 43° for a lead punch and 73° for a rear punch (S13). All three **verified** in the abstract or paper. But a larger gap did **not** mean more speed in a third study: the link was weak, r = 0.16 (S14, **verified**, abstract). So use the coil to *show* power. Do not chase a bigger number.

### 2.5 Silhouette and the battle camera

- **Only the player's screen counts.** The Guilty Gear Xrd team placed every pose by hand and treated the player's screen as the only standard. They moved, stretched and enlarged body parts per pose (S1, **verified**). The Naruto Storm team wanted a picture that still looks drawn when the game is paused, and drew near parts at impossible sizes (S2, **verified**). Valve's Dota 2 guide and Team Fortress 2 paper also ask for characters that read by their outline (S5, S6, **verified**).
- **Our strike camera** stands behind the hero, about 5.7 m back and 2.1 m to the hero's **own right**, at eye level, with a 35° to 37° lens (P2, **verified**; the distance from the hero is calculated). It looks past the hero at the enemy, about 20° off the hero's back. The enemy's attacks are seen from the front.
- **So the usual strike direction is the worst one to look at.** Share of a level arm's length that you can still see (**verified, calculated** from P2):

| Arm points | Own right 90° | Right 45° | Right 30° | Right 15° | Straight at enemy | Left 15° | Left 30° | Left 45° | Left 90° |
|---|---|---|---|---|---|---|---|---|---|
| Seen length | 0.96 | 0.88 | 0.73 | 0.54 | **0.31** | **0.07** | **0.19** | 0.42 | 0.93 |

  An arm raised or lowered by 30° still shows about 0.55 when it points at the enemy.
- **The body hides arms too.** Both forearms were hidden at contact *and* hold in 4 of 32 Star Rail attacks and none of the 44 free ones (**verified, measured**). So hidden arms are allowed, but only if the weapon or the effect shows the hit. Star Rail does hide the striking forearm at contact in about 4 of 10 attacks.
- **Give the outline a number.** Compare the pose with idle, from the same camera. A good pose scored 0.52 and the same pose at 30% strength 0.77 (**tested**). Use 0.68 as the limit. It replaces the first pass's guess of "15 cm outside the body", which I could not find in any source.

### 2.6 Foreshortening: what we can and cannot copy

- Guilty Gear's team did **not** widen the lens, because the face then becomes too small. They lengthened the arm toward the camera, enlarged fists in punches and lengthened legs in kicks (S1, **verified**).
- A recipe cannot stretch or scale a bone (P3, **verified**). A04 did stretch an arm while the game runs, with new Godot 4.8 bone settings, and found that it hardly shows when the arm points at the camera. It suggests a 1.1 to 1.3 times bigger fist there (**reported**, A04). So for poses made as recipes, *avoid* foreshortening rather than fake it: strike toward the camera's side, up, or down.
- For moves seen from the front (enemy attacks, victory), pointing a hand **at** the camera makes it big and can look strong. It also shortens the arm, so the other arm must carry the outline (**guess**).

### 2.7 Balance, expanded poses and personality

- **Balance test:** drop a line from the body's centre of weight. In a held pose it should land inside the area of the feet. In a *moving* pose it may land outside; a study shows that speed must be counted as well (S17, **verified**, abstract). Star Rail contacts were 5 cm inside and holds 8 cm inside (medians, **measured**).
- **Expanded or folded:** Masataka Ishiguro (early Tekken and Soulcalibur motion) teaches that a body opened outward reads as bold, and a body folded inward as timid. Wide legs with a folded upper body read as strong *and* skilled (S3, **verified**, press report of the talk). This is the cheapest way to give each hero a personality.
- He also says the force must visibly travel: feet, knees, hips, then the hand (S3, **verified**). In a still pose this means the feet, hips and chest must already point into the hit.
- Evgeny Dyabin (Banzai Games) describes two ways to strike: body first and then limb looks strong; body and limb turning opposite ways at the same time looks fast but not strong (S4, **verified**).
- **Does an expanded pose feel powerful?** Viewers do read body shape: two brain-response studies found that seeing the *start or middle* of an action suggests movement more than seeing its end (S15, **verified**, abstracts). A third study questions the effect (S15). The separate "power pose" claim, that standing big changes the person who does it, did not hold up in later studies (S15, **verified**, abstracts). We do not need it.

### 2.8 Joint ranges: what is human, and how far anime goes

"Human" is the average for adults aged 20 to 44 (S7, **verified**), unless another source is named. "Star Rail" is the largest 5% and the single maximum in the key poses (**verified, measured**).

| Joint | Human average | Star Rail 95% / maximum | Use in a recipe |
|---|---|---|---|
| Elbow bend | 145° to 150° | max 145° | up to 145° (lint) |
| Elbow past straight | 1° to 5° | max 2° | 0°, never past 5° |
| Knee bend | 138° to 142° | max 133° | set by foot and hip position |
| Thigh forward | 130° to 134° | max 131° | set by foot and hip position |
| Thigh backward | 17° to 18° | 24° / **57°** | stay under 25° for a planted back leg |
| Foot bent up | 13° to 14° | 31° / **66°** | under 30° |
| Back twist, one way | 41° to 61° in one test (S8) | 50° / **88°** | 35° (lint). Add the rest with `Hips y` |
| Neck turn, one way | about 78° to 81° (half of S9's total) | 78° / 89° | 75° (lint) |
| Side bend of the back | 30° (S10, **reported**) | 32° / **55°** | 25° (lint) |
| Wrist bend | not confirmed | 121° / **152°** | 60° (lint) |

**The pattern:** elbows and knees stay human even in anime. The exaggeration sits in the **spine, the wrists and the thigh behind the body** (**verified, measured**). A bent-backward elbow is always an error. A 60° twisted back is a style choice, but a recipe on our models should reach a big turn with the hips, because the lint limit is 35° and larger values can crush the mesh (the crushing is a **guess**; A02 reports joints breaking when a whole move is pushed to 125%).

### 2.9 How a small model can check a pose

**Use numbers for angles and sides. Use a picture only for coarse questions.** In a 2026 test, small vision models (8 to 9 billion parameters) got 32% to 51% on telling a person's left from right, where guessing gives 50%. The best model without help reached 61%. With body parts marked on the picture, results rose to 77% to 80% (S18, **verified**). So never ask a small model "is the left arm forward?" from a picture. Read it from the recipe.

**Check 1: on paper, from the recipe only.** Do it for the wind-up, contact and hold keys.

| Compute | Pass |
|---|---|
| **Chest turn** = `Hips y + Spine y + Chest y + UpperChest y` | contact minus wind-up is 40° or more |
| **Hip turn** = `Hips y` | 15° or more in the wind-up or at contact |
| **Same way** | in the wind-up, hips and back have the same sign |
| **Tilt** = `Hips z + Spine z + Chest z + UpperChest z` | 8° or more, plus or minus, in the wind-up or at contact |
| **Feet** = `L_FootPos z - R_FootPos z` | 0.35 m or more, plus or minus, at contact or hold |
| **Sink** = `Hips_pos y` | -0.08 m or lower at contact |
| **Face** = chest turn + `Neck y + Head y` | within 25° of 0 at contact |

I compared these sums with the full skeleton on 168 poses. The chest sum was off by 0.1° in the typical pose and by at most 1.6° in 9 of 10. The hip number is exact. The tilt sum is rough: 1.5° typical, more than 7° in 1 of 10, so its limit is set higher (**tested, M5**). The feet number is calculated from the 0.16 m gap in our standing pose. The limits here are a little stricter than the script's, because paper sums cannot see the outline (**guess**).

**Check 2: with the script.** `pose_check.py` gives six signs and lists broken joints.

| Sign | Passes when |
|---|---|
| Feet apart at contact or hold | 0.40 hip heights or more |
| Outline overlap with idle at contact or hold | 0.68 or less |
| Chest swing: turn between wind-up and contact, or the turn in either pose if that is larger | 25° or more |
| Hip turn, in the wind-up or at contact | 10° or more |
| Shoulder tilt, in the wind-up or at contact | 4° or more |
| Body moved from idle | 0.18 hip heights or more |

5 or 6 signs = GOOD, 4 = LOOK AT IT, 3 or fewer = DULL. BROKEN overrules all: in the hold, weight more than 10 cm outside the feet; in any of the three poses, spine twist over 90°, neck over 95°, side bend over 60°, elbow over 150°, knee over 145°, or an elbow more than 8° the wrong way.

```
python3 pose_check.py recipe <recipe.json> <model> <wind-up s> <contact s> <hold s>
python3 pose_check.py clip <model> <library> <clip>
python3 pose_check.py picture <idle.png> <pose.png>
```

**How well it works (tested, M2 and M3).**

| Test | Result |
|---|---|
| 12 unseen Star Rail attacks | 11 show 5 or 6 signs, 1 shows 4. But 2 of the 12 are wrongly called BROKEN |
| 11 unseen hand-written attacks | 1 shows 5 or more, 1 shows 4, 9 are DULL |
| Same attack at 35% strength (mixed with idle) | loses at least one sign in 10 of 16; 8 of 16 no longer GOOD |
| Back frozen | loses a sign in 11 of 16; 10 of 16 called BROKEN |
| Legs left in idle | loses a sign in 11 of 16 |
| Body tipped 25° | BROKEN in 10 of 16 |
| Body slid 30 cm off its feet | BROKEN in 13 of 16 |
| Neck turned 110°, or elbow bent backward | BROKEN in 16 of 16 each |
| Arms made into mirrors | noted in 16 of 16 |
| The same 16 attacks undamaged | 1 wrongly called BROKEN, 2 show 4 signs or fewer |

Use it to find dull or impossible poses. It cannot say that a pose is beautiful, and it misses 3 to 8 of 16 for some kinds of damage.

**Check 3: one still picture.** Make two pictures with a plain background from the strike camera: idle and the pose. Run the `picture` command, or ask only these questions, which need no left or right:

1. Filled in black, can you name the action in one word?
2. Can you see at least one whole arm or the whole weapon outside the body?
3. Is there clear empty space between the legs?
4. Is it obviously not the idle picture?

Any "no" means: fix the pose, not the camera. These four questions are a **guess**; I did not test them on a small model.

### 2.10 How this fits A01 to A04

| Topic | They say | I found | Use |
|---|---|---|---|
| Arms like a mirror | A01: 15° or more apart; its script found none under 10° in its clips. A02: 1 in 18 under 10° | One of the three key poses had arms within 8° of a mirror in about 25% of Star Rail attacks and 31% of free ones | Keep 15° as the target for **one-handed** moves. For two-handed weapons and wide spreads a mirror is normal, so it is a note, not a fault |
| Chest swing | A02: 30° or more | 109° median; script limit 25° | Aim for 40° or more; below 25° it is dull |
| Hips to chest gap | A02: up to 55° [10-63] just before the strike | 30° in the wind-up, 19° at contact | They fit: the gap peaks as the hips lead, then closes |
| Hip height at the strike | A02: 0.92 at the start | 0.86 at contact | They fit: the body keeps sinking |
| Silhouette | A01 rule 36: by eye only | overlap number, 0.68 | Do both |
| Balance script | A01: weak | Catches 13 of 16 slides, but gives false alarms | Trust it only for the hold |
| Frame counts | A03 owns them | Chop uses A03's heavy beats | A03 |
| Speed effects | A04: fix the two clear poses first, then add a trail | Same order | Pose first, effect last |

I ran the repaired slashes from all three reports through my checker, on two models each. A01's and A02's passed 6 of 6. A03's heavy slash passed 5 or 6, its light slash 4 or 5 (feet at the limit, hips turned only 9°). On one model all of them hide both forearms from the battle camera at contact and hold (**tested**). So those repairs hold up as poses. What the slash still needs is an arm that travels outside the body, and for the light version wider feet and more hip turn.

One warning for all frame numbers: `feedback.tres` counts the hit freeze at **30** per second. Its 3, 6, 8 and 10 are 6 light, 12 heavy, 16 critical and 20 kill frames at 60 (P4, **verified**). The freeze shows your contact pose for that long, so contact must be a finished pose, not a blur between two.

## 3. Rules table

Do them in this order. "Paper" is check 1, "script" is `pose_check.py`, "lint" is `lint_recipe.py`.

| Rule (an instruction) | Numbers (frames at 60 per second, degrees, metres) | Which moves | How to check it | Source | Mark |
|---|---|---|---|---|---|
| 1. Make three finished poses before anything else: wind-up, contact, hold | 3 poses | Attacks | Eye: three still pictures explain the move | S1, S3 | idea verified; three poses: guess |
| 2. Put the feet wide apart, one forward and one back | 0.35 m or more front to back; Star Rail about 0.65 m. Limit: 0.40 hip heights | Attacks, at contact and hold | Paper; script | M1 | verified (measured); limit: guess |
| 3. Turn the hips themselves, not only the back | `Hips y` 20-35° in the wind-up, 10-20° the other way at contact | Attacks | Paper; script fails under 10° | M1, M6 | verified (measured); recipe values tested on one move |
| 4. Turn the chest the same way as the hips, and further | wind-up: chest 20-30° past the hips | Attacks | Paper: same sign | M1, S11 | verified (measured) |
| 5. Swing the chest a long way from wind-up to contact | aim for 60-90°; 40° at least; under 25° is dull | Attacks | Paper; script | M1, A02 | verified (measured); limits: guess |
| 6. Make one shoulder higher | about 10° in the wind-up, 10-20° at contact; under 4° is dull | Attacks | Paper (rough); script | M1 | verified (measured) |
| 7. Sink into the hit | `Hips_pos y` -0.08 to -0.16 m at contact, a little lower in a heavy hold | Basic, heavy | Paper; eye | M1, M6 | verified (measured); metres tested on one move |
| 8. Stand between the feet, slightly forward | centre of weight 50-60% of the way to the front foot; up to 85% in a heavy lunge | Attacks while both feet are down | Script `weight_share.py` | M4, M6 | verified (measured); 85%: guess |
| 9. In a hold, keep the weight inside the feet | 0 cm or more inside; look again at 2 cm outside; broken at 10 cm outside | Holds, idle, stagger | Script | S17, M1 | idea verified; limits: guess |
| 10. Change the outline from idle | overlap 0.68 or less; Star Rail 0.43 | Attacks, victory, hits | Script `picture`; eye | M1, S5, S6 | verified (measured); limit: guess |
| 11. Keep an arm or the weapon outside the body for the battle camera | 25% or more of one forearm outside at contact or hold | Player attacks | Script "look" note; eye | S1, S5, M1 | idea verified; 25%: guess |
| 12. Do not strike along the blind line | avoid a level arm from straight ahead to 30° toward the hero's own left; go toward the own right, or 30° up or down | Player attacks | Paper: arm direction; eye from the strike camera | P2 | verified (calculated) |
| 13. For a chop or overhead move, wind up over the left shoulder and end on the hero's own right | right foot forward | Two-handed chops | Eye | M6 | verified (tested) on one move only |
| 14. Turn the face back to the target | `Neck y + Head y` = minus the chest turn, up to 75° | Attacks | Paper: within 25° of 0 at contact | M1, A02 | verified (measured, 9° at contact); limit: guess |
| 15. Make the arms differ | 15° or more from a mirror | One-handed attacks, idle, victory | Script notes under 8° | A01, M1 | 15°: reported (A01); 8° note: guess |
| 16. Never bend an elbow or knee the wrong way | elbow past straight: 5° at most | All | Script fails over 8°; lint | S7, M1 | verified |
| 17. Get extra twist from the hips, not the back | back 35° in total, neck 75°, side bend 25°, wrist 60° | Recipes | Lint | P5 | verified (project limits) |
| 18. In a strong pose open the body outward; fold it for timid or tricky characters | wide legs + folded arms = strong and skilled | Idle, wind-up, victory | Eye | S3 | verified (press report); no number exists |
| 19. Use weight on one leg and opposite tilts only when standing | hips and shoulders 3-8° each | Idle, victory | Eye | S16 | idea verified; degrees: guess |
| 20. Turn an idle body away from the enemy, face toward them | hips 34°, chest 40°, head 10°, feet 0.46 hip heights apart | Idle | Script | M1 | verified (measured, six heroes) |
| 21. Make a heavy hit look bigger than a light one by pose, not only by time | feet 0.67 against 0.40 hip heights; hips turned 59° and hips at 0.89 height in the heavy one | Hits | Script | M1 | verified (measured, six heroes) |
| 22. Drop the body for defeat | hips at 0.33 of their height | Defeat | Script | M1 | verified (measured, six heroes) |
| 23. Judge the line of action from the player's camera, never from the side | no reliable limit | All | Eye, from the strike camera | M1 | verified (measured) |
| 24. Do not ask a small model left or right from a picture | use recipe numbers or the script | All | None | S18 | verified |
| 25. Do not scale a dull pose up; add the missing parts | feet, hips, tilt, sink first | Repairs | Lint after each change | A02, M6 | reported (A02); verified (tested) on one move |

## 4. Symptoms table

Marks: a fix that names a rule has that rule's mark. The rest are **guess**, except the blind-line fix, which I tested on the chop.

| What looks wrong | Likely cause | Fix |
|---|---|---|
| Only the arm attacks; the body is a post | `Hips`, feet and tilt not keyed | Rules 2, 3 and 6 before touching the arm |
| Pose looks like idle with a raised arm | overlap above 0.68 | Lower and shift the hips, open the feet, take one arm outside the body |
| The arms vanish at contact | the strike points along the blind line, or the body covers it | Mirror the move so it ends on the hero's own right, or aim 30° up or down |
| The end pose is just a hunched back | all the bend is in `Spine x`; feet close | Step forward, sink, turn hips and chest past the target |
| Strong wind-up, weak hit | the body unwinds only to facing forward | Turn past the target: hips 10-20° and chest 30-50° on the other side |
| Looks like a stiff toy soldier | shoulders level, hips and chest at the same angle | Add `z` to the back bones; turn the chest further than the hips |
| Looks twisted and painful | back twist over 35° in the recipe | Move the turn into `Hips y` and turn the back foot outward |
| Looks like it will fall over in the hold | weight outside the feet | Move `Hips_pos` toward the feet, or widen them |
| Looks heavy but slow or lazy | weight far behind in the contact pose | Move `Hips_pos z` forward; the weight should be past the middle |
| Broken wrist in the hold | wrist past 60° | Clamp it; turn the upper arm instead |
| Face points away from the enemy | head follows the chest | Rule 14 |
| Pose is fine in the side view, poor in the game | judged from the wrong camera | Look only from the strike camera |
| Both arms do the same thing | mirrored keys | Fine for two-handed weapons. Otherwise move the free arm 15° or more |
| The checker says GOOD but it looks odd | the checker sees six numbers only | The four picture questions, then ask a person |
| The checker says BROKEN on a real studio clip | false alarm; 2 of 12 did this | Keep the clip. The broken limits are meant for recipes |

## 5. Worked example: the overhead chop

### 5.1 What is wrong today

Our template `overhead_chop.json` passes lint, with 2 warnings. My checker calls it DULL, 3 of 6: chest swing 10°, hips turned 6°, shoulders tilted 2°. At contact, hips, chest and head all face exactly 0°. From the battle camera the hold is a bent back with no arms (**measured**, and seen in the picture).

### 5.2 The key poses

Heavy attack, both hands, with A03's heavy beats. The hips and the striking foot arrive 2 frames before the arms and the back 1 frame before, as A01 to A03 advise.

| Pose | Frames (hips, back, arms) | What the body does | Main numbers |
|---|---|---|---|
| 0. Stand | 0 | Relaxed stance | |
| 1. Step | 0 to 24 | Feet open one at a time: right foot lifts and lands by 12, left foot by 24, each 0.04 m high | right foot 0.10 m forward, left foot 0.24 m back and turned 25° out |
| 2. **Wind-up** | 24, 25, 26; held to 38, 39, 40 | Coil to the own left, weapon over the left shoulder, eyes still on the enemy | `Hips y` 32 to 34, back `y` 20 to 23, neck and head -46 to -50, tilt sum +18, hips 0.10 m back |
| 3. **Contact** | 43, 44, 45 | The front foot lands with the hips at 43; the body unwinds past the target | `Hips y` -14, back `y` -14, tilt sum -15, neck and head +24, hips 0.16 m down and 0.13 m forward, right foot 0.38 m forward |
| 4. **Follow-through** | 52, 53, 54 | Keeps turning and sinking | `Hips y` -20, back `y` -17, hips 0.24 m down |
| 5. **Hold** | to 82 | Drifts about 1° | almost the same |
| 6. Home | 119, 120, 121; clip ends at 130 | Right foot steps back from 94 to 107, then the left from 107 to 121 | standing pose |

The arm keys are the template's own. Only the wrists were clamped to 60°. **All the improvement comes from feet, hips, back and head.**

### 5.3 Before and after

| Check (model `welt`) | Template | A: ends on own left | **B: ends on own right** |
|---|---|---|---|
| Signs | 3 of 6, DULL | 6 of 6 | **6 of 6** |
| Feet, hip heights | 0.47 | 0.64 | 0.64 |
| Overlap with idle | 0.58 | 0.56 | **0.40** |
| Chest swing / hip turn | 10° / 6° | 89° / 32° | 89° / 32° |
| Shoulder tilt | 2° | 23° | 23° |
| Best forearm outside the body at contact | 37% | 0% | **45%** |
| Same in the hold | 5% | 3% | **27%** |
| Lint, `--moment heavy` | 0 FAIL, 2 WARN | 0 FAIL, 0 WARN | 0 FAIL, 0 WARN |

A and B are mirror images in the body, so every body number matches. **The only difference is what the camera sees.** That is why rules 11 and 12 exist. B also passed on `saber` and `mydei`. In the hold, B shows only 27% of its best forearm (25% on `saber`), at the limit, so the weapon has to finish the outline (**measured**).

B's limits: it was never rendered in Godot, its weapon is not drawn, and only I have looked at the picture. The weight sits 78% to 85% toward the front foot, further than most Star Rail attacks. That suits a heavy lunge, but it is a choice.

### 5.4 The recipe (B)

Copy it as it is. Each key is `[seconds, x, y, z, ease into this key]`.

```json
{
  "name": "overhead_chop_B",
  "length": 2.1667,
  "loop": false,
  "hold_end": false,
  "interp": "eased",
  "side": "right",
  "base": "stance_relaxed",
  "keys": {
    "Hips": [[0.4, -4, 32, 4, "out"], [0.6333, -4, 34, 4, "inout"], [0.7167, 8, -14, -4, "in"], [0.8667, 12, -20, -5, "out"], [1.3667, 12, -21, -5, "inout"], [1.9833, 0, 0, 0, "inout"]],
    "Spine": [[0.4167, -6, 7, 5, "out"], [0.65, -7, 8, 5, "inout"], [0.7333, 9, -5, -4, "in"], [0.8833, 13, -6, -4, "out"], [1.3667, 13.5, -6.5, -4, "inout"], [2.0, 2, 0, 0, "inout"]],
    "Chest": [[0.4167, -6, 7, 5, "out"], [0.65, -7, 8, 5, "inout"], [0.7333, 9, -5, -4, "in"], [0.8833, 13, -6, -4, "out"], [1.3667, 13.5, -6.5, -4, "inout"], [2.0, 1, 0, 0, "inout"]],
    "UpperChest": [[0.4167, -5, 6, 4, "out"], [0.65, -6, 7, 4, "inout"], [0.7333, 8, -4, -3, "in"], [0.8833, 11, -5, -3, "out"], [1.3667, 11.5, -5.5, -3, "inout"], [2.0, 0, 0, 0, "inout"]],
    "Neck": [[0.4333, 7, -23, -6, "out"], [0.6667, 7, -25, -6, "inout"], [0.75, -7, 12, 5, "in"], [0.9, -15, 16, 5, "out"], [1.3667, -15, 17, 5, "inout"], [2.0167, -2, 0, 0, "inout"]],
    "Head": [[0.4333, 7, -23, -6, "out"], [0.6667, 7, -25, -6, "inout"], [0.75, -7, 12, 5, "in"], [0.9, -15, 16, 5, "out"], [1.3667, -15, 17, 5, "inout"], [2.0167, -1, 0, 0, "inout"]],
    "Hips_pos": [[0.4, 0.04, -0.03, -0.09, "out"], [0.6333, 0.04, -0.035, -0.1, "inout"], [0.7167, -0.02, -0.16, 0.13, "in"], [0.8667, -0.03, -0.24, 0.17, "out"], [1.3667, -0.03, -0.245, 0.17, "inout"], [1.9833, 0, -0.012, 0, "inout"]],
    "R_FootPos": [[0.1, -0.035, 0.04, 0.05, "inout"], [0.2, -0.07, 0, 0.1, "out"], [0.6333, -0.07, 0, 0.1, "inout"], [0.6833, -0.09, 0.04, 0.26, "linear"], [0.7167, -0.1, 0, 0.38, "linear"], [1.5667, -0.1, 0, 0.38, "inout"], [1.675, -0.05, 0.04, 0.18, "inout"], [1.7833, 0, 0, 0, "out"]],
    "L_FootPos": [[0.2, 0, 0, 0, "inout"], [0.3, 0.05, 0.04, -0.12, "inout"], [0.4, 0.1, 0, -0.24, "out"], [1.7833, 0.1, 0, -0.24, "inout"], [1.9, 0.05, 0.04, -0.12, "inout"], [2.0167, 0, 0, 0, "out"]],
    "L_Foot": [[0.2, 0, 0, 0, "inout"], [0.4, 0, 25, 0, "out"], [1.7833, 0, 25, 0, "inout"], [2.0167, 0, 0, 0, "inout"]],
    "L_Shoulder": [[0.4333, 0, 0, 6, "out"], [0.6667, 0, 0, 6, "inout"], [0.75, 0, -8, 0, "in"], [0.9, 0, -8, 0, "out"], [1.3667, 0, -8, 0, "inout"], [2.0167, 0, 0, -5, "inout"]],
    "L_UpperArm": [[0.4333, -92, -68, 0, "out"], [0.6667, -100, -68, 0, "inout"], [0.75, -22, -103, 0, "in"], [0.9, 4, -103, 0, "out"], [1.3667, 4, -103, 0, "inout"], [2.0167, -4, 0, -54, "inout"]],
    "L_LowerArm": [[0.4333, -82, 0, 0, "out"], [0.6667, -82, 0, 0, "inout"], [0.75, -20, 0, 0, "in"], [0.9, -24, 0, 0, "out"], [1.3667, -24, 0, 0, "inout"], [2.0167, -16, 0, 0, "inout"]],
    "L_Hand": [[0.4333, 0, 0, 0, "out"], [0.6667, 0, 0, 0, "inout"], [0.75, 0, 0, -45, "in"], [0.9, 0, 0, -60, "out"], [1.3667, 0, 0, -60, "inout"], [2.0167, 0, 0, 0, "inout"]],
    "L_curl": [[0.4333, 1.0, "out"], [0.6667, 1.0, "inout"], [0.75, 1.0, "in"], [0.9, 1.0, "out"], [1.3667, 1.0, "inout"], [2.0167, 0.25, "inout"]],
    "R_Shoulder": [[0.4333, 0, 0, -6, "out"], [0.6667, 0, 0, -6, "inout"], [0.75, 0, 8, 0, "in"], [0.9, 0, 8, 0, "out"], [1.3667, 0, 8, 0, "inout"], [2.0167, 0, 0, 5, "inout"]],
    "R_UpperArm": [[0.4333, -100, 68, 0, "out"], [0.6667, -108, 68, 0, "inout"], [0.75, -27, 100, 0, "in"], [0.9, 0, 100, 0, "out"], [1.3667, 0, 100, 0, "inout"], [2.0167, -4, 0, 54, "inout"]],
    "R_LowerArm": [[0.4333, -70, 0, 0, "out"], [0.6667, -70, 0, 0, "inout"], [0.75, -10, 0, 0, "in"], [0.9, -14, 0, 0, "out"], [1.3667, -14, 0, 0, "inout"], [2.0167, -16, 0, 0, "inout"]],
    "R_Hand": [[0.4333, 0, 0, 0, "out"], [0.6667, 0, 0, 0, "inout"], [0.75, 0, 0, 45, "in"], [0.9, 0, 0, 60, "out"], [1.3667, 0, 0, 60, "inout"], [2.0167, 0, 0, 0, "inout"]],
    "R_curl": [[0.4333, 1.0, "out"], [0.6667, 1.0, "inout"], [0.75, 1.0, "in"], [0.9, 1.0, "out"], [1.3667, 1.0, "inout"], [2.0167, 0.25, "inout"]]
  }
}
```

### 5.5 The same steps for any flat attack

1. Run check 1 on paper. Write down which lines fail.
2. **Feet:** open them 0.35 m or more. Give each travelling foot a middle key 0.04 m high.
3. **Hips:** `Hips y` 20-35 in the wind-up, then 10-20 with the opposite sign at contact. Lower `Hips_pos y`.
4. **Back:** same sign as the hips; 35 in total at most. Add 4 or 5 of `z` to each back bone and the hips in the wind-up, with the opposite sign at contact.
5. **Head:** cancel the turn with `Neck y` and `Head y`.
6. **Follow-through:** go 30-50% past the contact turn, in the same direction.
7. **Camera:** if both forearms are hidden, mirror the move: swap `L_` and `R_`, flip `y` and `z`, and flip `x` in the position keys.
8. Run lint, then `pose_check.py`, then look at the two pictures.

## 6. What is unknown or disputed

**Unknown**

- **No source I could reach gives a number for a good pose.** I looked in game talks, tool manuals and research. Cascadeur's manual shows an outline and a centre of mass but gives no score (S22, **verified**). Papers on line of action and on expressive poses exist, but I could open only their abstracts, and those give no limit (S20). My limits come from our clips.
- **Whether players prefer the fixed poses.** No person has judged them.
- **How the poses look in Godot,** with cloth, hair, weapon and effects. I did not run Godot, because running a downloaded program needs the owner's OK. This is the most useful next test: play B from the strike camera.
- **Whether a small model can follow the four picture questions.** Not tested.
- **How Star Rail's animators decide on poses.** I found no talk or interview by them about posing. General web search was not available, so a page may exist.
- **Human limits for the wrist, the shoulder behind the body and hip rotation.** Not confirmed in an original source.

**Disputed**

- **Line of action.** Teachers put it first (P6, **reported**). In our clips the curve seen from the side sorted nothing, while the curve seen from the battle camera helped (section 2.3). Use it as an idea, judged on the player's screen, not as a number.
- **Counter-twist.** Common advice says opposite ways; attacks show the same way (section 2.4). During the few frames between the poses the hips may well lead so far that the two point opposite ways. I did not measure that frame by frame.
- **Human ranges.** Skullgirls animator Mariel Cartwright says a couple of broken limbs for power go unnoticed (S19, **reported**), and Naruto Storm bends limbs that have no joint there (S2, **verified**). Our lint forbids both. For a small model the lint is right, because it cannot tell a stylish break from a mistake.
- **The studies behind "powerful" poses** measure photos and brain signals, not game characters (S15).

**Could not be opened:** the full *Line of Action* paper (its archive refused access), Lasseter's 1987 paper (behind a human check), the Guilty Gear GDC 2015 slides (blocked here; A02 read them), and the videos of the Skullgirls and Guilty Gear talks (only a summary and an overview were read). The slides of S3 are said to be on CEDiL, the Japanese talk library; I could not search it. One useful article came from CGWORLD (S21): a studio corrects its 3D poses by drawing over them from the camera (**verified**).

**Weak points of my own test:** the limits were chosen after seeing the first 64 attacks. The 12 unseen attacks come from the same game. The outline is a body without weapon, hair or cloth. Two of 12 studio attacks were wrongly called BROKEN, one for weight and one for spine twist and side bend.

## 7. Sources

All opened on 23 December 2026.

**Makers and tools**

| No. | Source | Kind |
|---|---|---|
| S1 | 4Gamer, Guilty Gear Xrd graphics, part 2, 26 July 2014 (Japanese): https://www.4gamer.net/games/216/G021678/20140714079/ | press report with the developers |
| S2 | 4Gamer, Hiroshi Matsuyama (CyberConnect2) on Naruto Storm, 15 February 2010 (Japanese): https://www.4gamer.net/games/074/G007477/20100215011/ | press report of a developer talk |
| S3 | 4Gamer, Masataka Ishiguro at CEDEC 2025 on motion and posing, 6 August 2025 (Japanese): https://www.4gamer.net/games/991/G999104/20250728051/ | press report of a developer talk |
| S4 | Evgeny Dyabin (Banzai Games), separation and compensation in strikes, 10 December 2021: https://80.lv/articles/separation-compensation-principle-in-strikes-animation | developer's own text |
| S5 | Valve, Dota 2 character art guide: https://help.steampowered.com/en/faqs/view/0688-7692-4D5A-1935 | developer's own guide |
| S6 | Valve, Illustrative Rendering in Team Fortress 2, 2007: https://cdn.akamai.steamstatic.com/apps/valve/2007/NPAR07_IllustrativeRenderingInTeamFortress2.pdf | developer's own paper, pages 1-2 |
| S19 | 80 Level on Mariel Cartwright's Skullgirls talk, 28 March 2020: https://80.lv/articles/tips-on-making-fluid-and-powerful-animations | summary of a developer talk |
| S21 | CGWORLD on the Dorohedoro anime, part 3 (Japanese; 3D poses corrected for the camera by drawing over them): https://cgworld.jp/article/202612-dorohedoro-3.html | maker interview |
| S22 | Cascadeur manual, silhouette and centre of mass tools (they show, they do not score): https://cascadeur.com/help/tools/animation_tools/silhouette and https://cascadeur.com/help/tools/physics_tools/center_of_mass | tool documentation |

**Body and perception**

| No. | Source | Read |
|---|---|---|
| S7 | CDC, normal joint range of motion study (over 600 people): https://archive.cdc.gov/www_cdc_gov/ncbddd/jointrom/index.html | page |
| S8 | Johnson and others 2012, upper-back rotation: https://pmc.ncbi.nlm.nih.gov/articles/PMC3418115/ | paper |
| S9 | Ferrario and others 2002, neck movement: https://pubmed.ncbi.nlm.nih.gov/11853078/ | abstract |
| S10 | US rating rules for the spine, 38 CFR 4.71a: https://www.law.cornell.edu/cfr/text/38/4.71a. I did not find the 30° side bend in the text I read, so it is reported from the first pass | page |
| S11 | Orishimo and others 2023, golf: https://pubmed.ncbi.nlm.nih.gov/35836313/ | abstract |
| S12 | Johnson AL and others 2026: https://pubmed.ncbi.nlm.nih.gov/41327821/ | abstract |
| S13 | Wan and Liu 2026, boxing: https://pmc.ncbi.nlm.nih.gov/articles/PMC13285485/ | paper |
| S14 | Jump and others 2026, link to speed: https://pubmed.ncbi.nlm.nih.gov/41389727/ | abstract |
| S15 | Urgesi and others 2006 and 2010, implied movement in still pictures: https://pmc.ncbi.nlm.nih.gov/articles/PMC6674209/ and https://pubmed.ncbi.nlm.nih.gov/20051359/. A study that questions the effect: https://pubmed.ncbi.nlm.nih.gov/34585450/. On power posing: https://pubmed.ncbi.nlm.nih.gov/25810452/ and https://pubmed.ncbi.nlm.nih.gov/27840104/ | abstracts |
| S16 | Pazhoohi and others 2020, contrapposto: https://pubmed.ncbi.nlm.nih.gov/31214904/ | abstract |
| S17 | Hof and others 2005, balance while moving: https://pubmed.ncbi.nlm.nih.gov/15519333/. Body part weights: de Leva 1996: https://pubmed.ncbi.nlm.nih.gov/8872282/ | abstracts |
| S18 | Vision models on left and right of a person, 2026: https://arxiv.org/abs/2612.30357 | paper |
| S20 | Line of action and expressive pose research: https://doi.org/10.1145/2508363.2508397, https://doi.org/10.1145/2766893, https://doi.org/10.1145/1073204.1073246 | abstracts |

**This project**

- **P1:** `.claude/skills/animate-moves/references/posing.md`. **P2:** `content/presentation/camera/moves/basic_strike.tres`; `heavy_strike.tres` uses nearly the same direction. **P3:** `tools/anim/pose_lib.gd` and the recipe format. **P4:** `feedback.tres`; conversion checked with A03. **P5:** `tools/anim/lint_recipe.py`. **P6:** `docs/research/animation/first-pass/posing-and-moves.md`.
- **M1** key-pose measurements, **M2** unseen clips, **M3** damage tests, **M4** weight between the feet, **M5** paper sums against the skeleton, **M6** the chop.
- Scripts, data, both recipes and pictures are in the shared research folder "A05 posing". They are **not in the repository yet**. To use the checker, copy the whole `scripts` folder, set `GAMEBOY_REPO` to the repository path, and install `numpy`, `scipy` and `Pillow`. It needs no Godot.

**Related topics:** A01 (stiffness), A02 (principles), A03 (timing), A04 (trails, smears and stretch), A08 (weight), A10 (idle).
