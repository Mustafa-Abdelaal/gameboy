# Posing and moves: how to build each combat animation

> **Read this first**
> 1. Every move is a few **key poses** (the important still pictures; the computer fills the frames between). Copy the move's table, convert with section 2, then check with section 5.
> 2. The pose angles are **reasoned estimates, not measurements**. Only the joint limits and the items marked [verified] come from a source I read.
> 3. Look at a rendered picture of every key pose before calling it done. Numbers that look right on paper can still look wrong on a model.

**Marks:** [verified] = I read it on the source page or in this repo's files. [reported] = from a search summary or second-hand page I did not open. [guess] = my estimate. **In the move tables everything is [guess] unless marked.**

## 1. Rules for every pose

Words used:

- **Hips / chest:** the pelvis and the rib cage. They can turn separately.
- **Twist:** turning around the up axis, like looking over a shoulder.
- **Key pose times:** given in seconds from the start of the clip. A **frame** is one picture; at 30 frames a second, one frame is 0.033 s.
- **Anticipation:** a small move the opposite way first (the wind-up).
- **Contact:** the pose where the hit lands.
- **Follow-through:** the body carrying on past the contact.
- **Recovery:** getting back to the ready stance.

### The rules

| Rule | What it means | Number to use |
|---|---|---|
| Line of action | One smooth curve you could draw from the head to the pushing foot. It shows where the force goes [reported, 1] | Spine, chest and head bend the same way in the big poses [guess] |
| Silhouette | Fill the pose in solid black. You must still tell what it is [reported, 2]. It matters most for fast moves [verified, 3] | Keep hands and weapon at least 15 cm off the body outline as the camera sees it [guess] |
| Blade angle | Turn a blade so the camera sees its flat side, even if that is not realistic [verified, 4] | Flat within 45 degrees of facing the camera [guess] |
| Counter-rotation | Hips and chest turn or tilt against each other. A body turning as one block looks like a statue | 10 to 30 degrees difference in wind-up and contact [guess] |
| Hips first | Power starts at the feet and hips, then chest, then arm [reported, 5][reported, 6] | Offset each step by 0.03 to 0.05 s [guess] |
| Weight over feet | A still pose is balanced only if the body's weight centre (near the pelvis) is above the floor area between the feet [reported, 7] | Hips position stays between the two foot positions |
| Asymmetry | Left and right should not mirror each other ("twinning") | Left and right arm or foot differ by 15 degrees or 5 cm or more [guess] |
| Head and eyes lead | The eyes go first, then the head, then the body [reported, 8] | Head arrives 0.05 to 0.1 s before the chest [guess] |
| Hands | A relaxed hand has curved fingers and a slightly bent wrist, never flat or dead straight [reported, 9] | See hand table below |
| Three poses first | Wind-up, contact, recovery must already read on their own. Polish cannot fix bad ones [reported, 10] | Build these three, look, then add the rest |
| Separate or oppose | A strong strike: body builds up, nearly stops, then the limb snaps. A fast strike: body moves against the limb at the same moment [verified, 11] | Heavy attacks use the first, quick attacks the second |

### Hand shapes (finger curl: 0 = straight, 1 = closed fist) [guess]

| Hand | Curl | Note |
|---|---|---|
| Relaxed | 0.25 to 0.35 | The default. The repo's stance uses 0.25 [verified, 22] |
| Weapon grip, fist | 0.85 to 1.0 | Punching with an open hand is a common miss |
| Magic release, open palm | 0.0 to 0.1 | Wrist bent back 30 to 50 degrees |
| Surprise, hit, fall | 0.1 to 0.2 | Fingers loosen when hurt |
| Bow draw hand | 0.6 | Three fingers hook the string [verified, 12] |

If the rig allows single fingers: curl the pinky most and the index least, so the fingers differ [reported, 9].

### Joint limits (how far a real adult joint goes)

"Stay under" is my [guess] for a pose that looks natural. Anime poses may push about 10 percent past it in a fast strike only.

| Joint movement | Real range, degrees | Stay under |
|---|---|---|
| Shoulder: raise arm forward | about 170 [verified, 13] | 170 |
| Shoulder: swing arm back | about 60 [reported, 14] | 50 |
| Shoulder: roll arm outward | about 90 [reported, 15] | 80 |
| Elbow: bend | 145 to 150 [verified, 13] | 145 |
| Elbow: past straight | 1 to 5 [verified, 13] | 0 |
| Forearm: turn palm up or down | 77 to 91 [verified, 13] | 75 |
| Wrist: bend toward palm / back | about 80 / 70 [reported, 14] | 60 / 55 |
| Hip: raise thigh forward | 130 to 134 [verified, 13] | 120 |
| Hip: thigh back | 17 to 18 [verified, 13] | 20 (lean the pelvis for more) |
| Knee: bend | 138 to 142 [verified, 13] | 135 |
| Ankle: toes up / toes down | 13 / 55 to 62 [verified, 13] | 15 / 50 |
| Neck: forward / back / side / twist | 45 / 45 / 45 / 80 [verified, 16] | 40 / 35 / 30 / 75 |
| Back (chest against hips): forward / back / side / twist | 90 / 30 / 30 / 30 [verified, 16] | 60 / 25 / 25 / 35 |

"Back" means all the spine bones added together, not each one. A bigger body turn than 35 degrees must come from the hips and feet.

## 2. How to write the numbers

The tables below use plain body words. This repo's recipe files (small JSON files in `tools/anim/recipes/`, see `docs/pipeline/authoring-animations.md`) use x, y, z degrees. Convert like this. All characters are right-handed here; `"mirror": true` flips the clip.

| Table says | Recipe channel and value |
|---|---|
| lean F 10 / lean B 10 | x = +10 / x = -10 [verified, 22] |
| tw R 20 / tw L 20 (twist) | y = -20 / y = +20 [verified, 22] |
| tilt R 10 / tilt L 10 (side bend) | z = +10 / z = -10 (worked out from the axes, check on a picture) |
| chest (a total) | split over `Spine` 35%, `Chest` 35%, `UpperChest` 30% |
| head (a total) | split over `Neck` 50%, `Head` 50% |
| head "face target" | head twist = minus (hips twist + chest twist) |
| drop 0.05 | `Hips_pos` y = -0.05 (metres) |
| hips fwd 0.10 / left 0.10 | `Hips_pos` z = +0.10 / x = +0.10 |
| foot fwd / out / up | `L_FootPos`, `R_FootPos`: z = forward, y = up, x = out (+ for left foot, - for right) |
| toe out 25 | `L_Foot` y = +25, `R_Foot` y = -25 |
| elbow 90 (bend) | `LowerArm` x = -90 [verified, 22] |
| curl 0.9 | `L_curl` / `R_curl` = 0.9 |

**Upper arm.** "up 0" = hanging, "up 90" = level, "up 180" = overhead.

| Where the arm points | Right arm `[x, y, z]` | Left arm `[x, y, z]` |
|---|---|---|
| Side, up N | `[0, 0, 54 - N]` | `[0, 0, N - 54]` |
| Front, up N (N under 70) | `[-N, 0, 54]` | `[-N, 0, -54]` |
| Front, up 70 to 180 (90 = level) | `[53 - N, 88, 0]` | `[53 - N, -88, 0]` |
| Back N | `[+N, 0, 54]` | `[+N, 0, -54]` |

These are worked out from the repo's axis notes; the hanging and level cases match its existing recipes [verified, 22]. The other angles and in-between directions need a picture check, and so does the direction the elbow bends (the `y` value also rolls the arm).

Legs are solved from the foot position (this is **IK**: you place the foot and the computer bends the knee). So never write knee angles, move the foot.

Distances assume a character about 1.65 m tall.

## 3. Timing pattern for attacks [guess]

| Phase | Share of clip | Speed |
|---|---|---|
| Wind-up | 25 to 35% | Slow in, then a short hold of 0.05 to 0.1 s |
| Strike | 5 to 10% (2 to 3 frames) | Fastest part. The only place a limb may jump far in one frame |
| Follow-through | 20 to 30% | Fast then slowing. Hold the strong pose so the eye can read it [verified, 17] |
| Recovery | 30 to 40% | Smooth and slower |

Longer wind-up reads as heavier; too long feels laggy [verified, 17].

## 4. The moves

In each table: "R" = right, "L" = left. "Ready" means section 4.1.

### 4.1 Ready stance and idle

One loop of 3.6 s, matching the repo's `Idle` [verified, 22]. Adults breathe 12 to 20 times a minute at rest [reported, 18], so one breath is 3 to 5 s.

| Part | Ready pose |
|---|---|
| Feet | L fwd 0.12, out 0.05, toe out 5. R back 0.14, out 0.04, toe out 25 |
| Hips | drop 0.04, tw R 15, tilt 3 (weight a bit more on one leg) |
| Spine and chest | lean F 4, chest tw R 5, tilt opposite to hips 3 |
| Head | face target, lean F 2 |
| R arm (weapon) | front up 15, elbow 45, curl 0.9 (0.3 if empty) |
| L arm | side up 10, elbow 25, curl 0.3 |

Breathing on top (start, peak in at about 1.6 s, back at 3.6 s):

| Part | Change at full breath in |
|---|---|
| Chest total | 3 degrees back |
| Shoulders | up 1 degree |
| Elbows | 2 degrees |
| Hips | 0.004 m up and down, and a slow 0.01 m side sway |
| Head | 1 degree opposite the chest, so the eyes stay still |

- Start the motion at the hips and let it travel up and out to the arms, a few frames later each step [verified, 19].
- Breathe out slightly longer than in (about 40% in, 60% out) [guess]. One blog says the reverse [reported, 20]; test both.
- **Beginner mistake:** everything bobs together like a spring, or the breathing is so big the character looks exhausted.

### 4.2 One-handed sword slash (high right to low left), 0.9 s

| Part | Wind-up 0.22 (hold to 0.30) | Contact 0.38 | Follow-through 0.46 to 0.60 | Recover 0.90 |
|---|---|---|---|---|
| Feet | R back 0.14 | R steps fwd to 0.24, L stays | planted | R returns |
| Hips | drop 0.05, back 0.06, tw R 17 | drop 0.09, fwd 0.12, tw L 4 | tw L 18 | Ready |
| Spine and chest | lean B 3, chest tw R 22 | lean F 9, chest tw L 18 | lean F 12, chest tw L 24 | Ready |
| Head | face target | face target | face target, chin down 4 | Ready |
| R arm | side up 130, elbow 60, wrist back 20 | front up 75, elbow 5 | across to L hip: front up 40, swept past centre, elbow 10 | Ready |
| L arm | front up 25, elbow 35 (points at target) | swings back 15, elbow 30 | held back | Ready |

The repo's `Slash` recipe already follows this shape [verified, 22].
**Beginner mistake:** only the arm moves; hips and chest stay square, so the slash has no weight.

### 4.3 Two-handed overhead chop, 1.3 s

| Part | Lift 0.40 (hold to 0.52) | Contact 0.62 | Sink 0.70 to 0.90 | Recover 1.30 |
|---|---|---|---|---|
| Feet | L fwd 0.12, R back 0.16, R heel light | L steps fwd to 0.32 | planted | back to Ready |
| Hips | drop 0.0, back 0.06, tw R 8 | drop 0.16, fwd 0.16 | drop 0.20 | Ready |
| Spine and chest | lean B 18 | lean F 25 | lean F 32 | Ready |
| Head | lean F 8 (eyes stay on target) | face target | chin down 5, eyes up | Ready |
| R arm (hand high on grip) | front up 165, elbow 70 | front up 80, elbow 10 | front up 40, elbow 15 | Ready |
| L arm (hand low on grip) | front up 150, elbow 85 | front up 75, elbow 20 | front up 35, elbow 25 | Ready |

Both hands stay within a fist of each other on the grip: check this in a picture from front and side.
**Beginner mistake:** the sword stops dead at the bottom with straight legs. The knees and hips must sink after the hit.

### 4.4 Thrust (stab), 0.85 s

| Part | Coil 0.25 | Extend 0.33 | Hold to 0.55 | Recover 0.85 |
|---|---|---|---|---|
| Feet | R back 0.20 | L lunges fwd to 0.45 | planted | back |
| Hips | drop 0.08, back 0.08, tw R 30 | drop 0.18, fwd 0.28, tw L 10 | drop 0.20 | Ready |
| Spine and chest | lean F 5, chest tw R 20 | lean F 20, chest tw L 20 | same | Ready |
| Head | face target | face target | same | Ready |
| R arm | back 30, elbow 120, fist by ribs | front level, elbow 0 | same | Ready |
| L arm | front up 60, elbow 20 | swings back 40, elbow 10 | same | Ready |

Blade tip travels in a straight line to the target. A straight back leg to shoulder to hand is the line of action.
**Beginner mistake:** the hand swings in an arc (reads as a weak slash), or the back arm hangs.

### 4.5 Gun shot and recoil (one hand), 0.5 s

Start already aiming: body half sideways.

| Part | Aim 0.00 (hold to 0.08) | Kick 0.12 | Return 0.22 | Settle 0.50 |
|---|---|---|---|---|
| Feet | L fwd 0.10, R back 0.16, R toe out 28 | same | same | same |
| Hips | drop 0.03, tw R 8 | back 0.03 | fwd to start | same |
| Spine and chest | lean F 2, chest tw R 12 | lean B 4 | lean F 3 (slight overshoot) | lean F 2 |
| Head | face target, tilt 3 to the gun | lean B 5 | face target | same |
| Gun arm (L in the repo's clip) | front level, elbow 4 | up 18 more, elbow 12, wrist up 10 more | 2 below aim | aim |
| Other arm | side up 5, elbow 40 | swings 3 | same | same |

The kick is fast, the return slower [reported, 21]. The repo's `Shoot` kicks the upper arm 18 degrees [verified, 22]. A heavy gun doubles everything and moves a foot back [guess].
**Beginner mistake:** only the hand flicks. The force must travel wrist, elbow, shoulder, chest, head, one frame apart.

### 4.6 Bow shot (right hand draws), 1.6 s

Stand sideways: left side toward the target, feet shoulder width, weight even, trunk not bent; string to nose and chin; bow elbow turned down and out [verified, 12].

| Part | Raise 0.35 | Full draw 0.80 (hold to 1.05) | Release 1.10 | Hold to 1.35, recover 1.60 |
|---|---|---|---|---|
| Feet | L fwd 0.18, R back 0.18, toes out to the side | same | same | back |
| Hips | tw R 40 | tw R 50 | same | Ready |
| Spine and chest | chest tw R 15, upright | chest tw R 25, chest lifted | lean B 2 | Ready |
| Head | tw L to face target | tw L 70, chin level | same | Ready |
| L arm (bow) | toward target, up 70, elbow 10 | toward target, up 90, elbow 5 | drops 5 | Ready |
| R arm (string) | toward target, up 80, elbow 40 | side-back up 95, elbow 145, hand at chin, curl 0.6 | hand slides back 10 cm, curl 0.15 | Ready |

**Beginner mistake:** facing the target square-on and pulling with the arm. The draw elbow ends behind the head line, level with the shoulder or a bit above.

### 4.7 Punch (right cross), 0.6 s

The shape follows a studied pixel breakdown: rear heel lifts and pivots, hips turn side-on, front knee moves forward, head drops, then a small overshoot on return [verified, 23].

| Part | Load 0.12 | Contact 0.22 | Push 0.30 | Recover 0.60 |
|---|---|---|---|---|
| Feet | L fwd 0.14, R back 0.16 | R heel up, toe turns in to 5 | same | back |
| Hips | drop 0.05, tw R 25 | drop 0.08, fwd 0.12, tw L 20 | tw L 24 | Ready |
| Spine and chest | chest tw R 15 | lean F 14, chest tw L 20 | chest tw L 26 | Ready |
| Head | face target, chin down | face target, 0.04 lower | same | Ready |
| R arm | front up 20, elbow 130, fist by chin | front level, elbow 0, shoulder pushed fwd 10 | same | Ready, fist passes the guard |
| L arm | front up 45, elbow 110 (guard) | pulls back, fist by jaw, elbow 140 | same | Ready |
| Fists | curl 1.0 | curl 1.0 | curl 1.0 | |

**Beginner mistake:** the punching arm starts moving before the hips, and the other arm does nothing.

### 4.8 Kick (right roundhouse, a swinging side kick), 1.0 s

A studied breakdown: knee lifts high first, support foot turns outward, hips turn into the kick, torso tips back about 45 degrees, front arm reaches out along the kicking leg [verified, 23].

| Part | Load 0.18 | Chamber 0.30 (knee up, foot tucked) | Contact 0.40 | Recoil 0.52 | Recover 1.00 |
|---|---|---|---|---|---|
| L foot (support) | toe out 20 | toe out 60 | toe out 100 (pivot on ball) | 80 | Ready |
| R foot (kicking) | on floor, back | up 0.50, fwd 0.05, out 0.25 | up 0.95, fwd 0.55, leg nearly straight | up 0.55, fwd 0.20 | lands |
| Hips | over L foot, tw R 10 | tw L 30, lean B 8 | tw L 70, lean B 20, tilt kick side up 20 | tw L 40, lean B 8 | Ready |
| Spine and chest | lean F 5 | lean B 10 | lean B 20, tilt away 20 | lean B 8 | Ready |
| Head | face target | face target | face target | face target | Ready |
| R arm | front up 40, elbow 90 | side up 30 | swings down and back 30 | guard | Ready |
| L arm | front up 45, elbow 110 | front up 60, elbow 80 | reaches toward target, up 80, elbow 20 | guard | Ready |

Before the foot leaves the floor, hips must move over the support foot (out 0.08 toward it). A **front kick** is the same with no hip turn: chamber the knee at hip height, snap straight forward, lean back 15.
**Beginner mistake:** the leg lifts while the hips stay centred, so the character should fall over.

### 4.9 Magic cast, 1.5 s

Decide first where the magic comes from (palm, weapon, chest), then pose around it [reported, 24].

| Part | Gather 0.45 (hold to 0.65) | Release 0.75 | Hold to 1.10 | Recover 1.50 |
|---|---|---|---|---|
| Feet | R back 0.16 | L steps fwd 0.22 | planted | back |
| Hips | drop 0.08, back 0.05, tw R 15 | drop 0.05, fwd 0.10, tw L 5 | same | Ready |
| Spine and chest | lean F 12 (curled in) | lean B 10 (chest open) | lean B 6 | Ready |
| Head | lean F 12, eyes on hands | face target, chin up 3 | same | Ready |
| R arm (casting) | front up 30, elbow 130, hand at chest, curl 0.6 | front level, elbow 10, palm out, curl 0.05 | drifts 5 up | Ready |
| L arm | front up 40, elbow 100, cupping | side-back up 40, elbow 15, curl 0.15 | same | Ready |
| Shoulders | up 8 | down and back | | |

During the hold, shake the casting hand 1 to 2 degrees so it looks charged.
**Beginner mistake:** hands move but the body does not curl in and open out; or both arms do the same thing.

### 4.10 Staff strike (two hands, sweeping from the right), 1.1 s

| Part | Wind-up 0.32 (hold to 0.40) | Contact 0.50 | Follow 0.62 to 0.72 | Recover 1.10 |
|---|---|---|---|---|
| Feet | R back 0.18, wide stance | L steps fwd 0.28 | planted | back |
| Hips | drop 0.08, tw R 30 | drop 0.12, fwd 0.12, tw L 5 | tw L 30 | Ready |
| Spine and chest | chest tw R 25 | lean F 10, chest tw L 10 | chest tw L 25 | Ready |
| Head | face target | face target | face target | Ready |
| R arm (rear hand) | side up 80, elbow 80 | front up 70, elbow 20 | across the body, elbow 40 | Ready |
| L arm (front hand) | across chest, up 70, elbow 90 | front up 70, elbow 45 | side up 60, elbow 60 | Ready |

Hands stay about 0.4 m apart along the staff. For a **staff slam on the ground**, use the overhead chop (4.3) with the staff vertical and end with drop 0.25.
**Beginner mistake:** the hand distance changes between poses, so the staff bends or slides.

### 4.11 Block, 0.5 s and hold

Based on the repo's `Block` [verified, 22].

| Part | Brace 0.12 | Impact jolt (if hit) +0.06 | Hold |
|---|---|---|---|
| Feet | L fwd 0.12, R back 0.14, both out 0.07 | back foot slides 0.05 | planted |
| Hips | drop 0.10, back 0.04 | back 0.10, drop 0.13 | drop 0.08 |
| Spine and chest | lean F 18 | lean F 6 (pushed) | lean F 14 |
| Head | chin tucked, lean F 14, eyes up | snaps lean F 20 | lean F 10 |
| Arms | forearms up before the face, elbows 135 to 140, one arm 10 degrees higher | pushed 8 toward the face | guard |
| Hands | curl 0.9 | | |

With a weapon: hold the blade across the line of attack, the free hand braced behind it.
**Beginner mistake:** arms up but legs straight and back upright, so nothing looks braced; or elbows flared wide.

### 4.12 Dodge (lean and sidestep to the left), 0.6 s

| Part | Dip 0.06 | Away 0.18 (hold to 0.35) | Return 0.60 |
|---|---|---|---|
| Feet | planted | L steps out 0.30, R follows 0.10 | back |
| Hips | drop 0.06, right 0.03 (tiny opposite move) | left 0.28, drop 0.12 | Ready |
| Spine and chest | lean F 5 | tilt L 18, lean B 6, chest tw L 10 | small overshoot tilt R 3 |
| Head | turns first, eyes on attack | tilt L 10, still facing attacker | Ready |
| R arm | unchanged | trails behind, up 30, elbow 40 | Ready |
| L arm | unchanged | side up 45, elbow 30 | Ready |

**Beginner mistake:** the whole body slides sideways as one stiff block. Head goes first, then hips, then the trailing arm.

### 4.13 Light hit reaction, 0.4 s

Example: hit from the front. Light hits are a short sharp recoil of roughly 5 to 10 frames [reported, 25].

| Part | Snap 0.06 | Peak body 0.10 | Settle 0.40 |
|---|---|---|---|
| Head | snaps lean B 18, tw 10 away from the blow | returning, lean B 8 | face target |
| Spine and chest | lean B 5 | lean B 12, chest tw 8 away | small overshoot lean F 4, then Ready |
| Hips | back 0.02 | back 0.05, drop 0.04 | Ready |
| Arms | unchanged | lag: swing fwd 15, elbows open 15, curl 0.15 | Ready |
| Feet | planted | planted | planted |

The part that was hit moves first; the rest follows 1 to 2 frames later. No wind-up. The first pose is the most extreme for the hit part.
**Beginner mistake:** eases into the hit slowly, or every part moves on the same frame.

### 4.14 Heavy hit reaction, 1.1 s

| Part | Impact 0.08 | Fly back 0.22 | Crumple 0.45 | Recover 1.10 |
|---|---|---|---|---|
| Head | lean B 30 | still back 15 (late) | drops lean F 25 | face target |
| Spine and chest | lean B 10, chest tw 15 away | lean B 22 | lean F 30 | Ready |
| Hips | back 0.10 | back 0.28, drop 0.05 | back 0.30, drop 0.22 | walk back to 0, drop 0 |
| R arm | starts late | thrown front up 70, elbow 30 | hangs, one hand to the hit spot | Ready |
| L arm | starts late | thrown side up 90, elbow 15 | hangs | Ready |
| Feet | planted | R steps back 0.35 and catches the weight | L drags 0.20 | back |

For a hit from the side, use tilt and twist in place of lean.
**Beginner mistake:** same as the light hit but bigger numbers. A heavy hit needs a step, a low point and a slow climb back.

### 4.15 Knockdown and death, 1.6 s and hold

The safe version ends kneeling and slumped. Lying flat is harder with foot-placed legs; try it only after this works.

| Part | Impact 0.10 | Knees give 0.45 | Knees land 0.75 | Slump 1.10 | Still 1.60 |
|---|---|---|---|---|---|
| Hips | back 0.08 | drop 0.22, tilt 8 | drop 0.50 | drop 0.55, side 0.05 | same |
| Spine and chest | lean B 20 | lean F 5 | lean F 25, tilt 8 | lean F 45, tilt 12 | same |
| Head | lean B 30 | lags, lean B 10 | drops lean F 25 | lean F 35, tilt 20 | same |
| R arm | front up 50 | hangs, elbow 20 | weapon tip hits floor | hand slides down | same |
| L arm | side up 60 | hangs late | reaches to floor | braces, then gives, elbow 40 | same |
| Feet | planted | one slides back 0.20 | both back, toes down | same | same |

- Gravity speeds things up: the fall gets faster until the knees land, then one small bounce (hips up 0.02).
- **Full fall on the back (test carefully):** hips drop to 0.12 above the floor, hips lean B 85, feet 0.30 forward, arms flung side up 80, head touches last [guess].
- **Beginner mistake:** the body lowers smoothly like a lift, and both knees and arms move in mirror.

### 4.16 Dash forward, 0.45 s

The game usually moves the character; the clip only makes the pose. Check which your battle code does.

| Part | Crouch 0.10 | Launch 0.20 | Travel 0.20 to 0.35 | Arrive 0.45 |
|---|---|---|---|---|
| Feet | L fwd 0.15, R back 0.20 | R pushes from toe, stays back | L knee up (foot up 0.25, fwd 0.20), R back 0.45 up 0.10 | both plant wide |
| Hips | drop 0.18, back 0.08 | fwd 0.15, drop 0.14 | drop 0.12 | drop 0.15 |
| Spine and chest | lean F 20 | lean F 32 | lean F 35 | lean F 10 |
| Head | face target | face target (neck lean B 25) | same | face target |
| R arm (weapon) | back 20, elbow 30 | back 45, elbow 20 | trails | moves into the next wind-up |
| L arm | front up 40, elbow 60 | front up 60 | front up 50, elbow 40 | Ready |

**Beginner mistake:** running upright, or starting with no crouch.

### 4.17 Return to place (hop back), 0.6 s

| Part | Push 0.10 | Air 0.28 | Land 0.42 | Settle 0.60 |
|---|---|---|---|---|
| Feet | planted | both up 0.12, one higher by 0.05 | back foot lands 1 to 2 frames first | Ready |
| Hips | drop 0.10 | up 0.05 | drop 0.14 | Ready |
| Spine and chest | lean F 12 | lean B 5 | lean F 14 | Ready |
| Head | face target | face target | face target | face target |
| Arms | swing fwd 15 | float out side up 30, elbows 25 | drop past Ready by 8 (overshoot) | Ready |

**Beginner mistake:** the dash played backwards. A hop back stays upright, eyes on the enemy, and ends with a soft knee bend.

### 4.18 Victory pose, 1.8 s and hold

| Part | Dip 0.30 | Rise 0.60 | Pose 0.85 | Settle 1.20, then breathe |
|---|---|---|---|---|
| Feet | planted | R foot steps out 0.10, turns out 20 | weight on L leg | same |
| Hips | drop 0.08 | up to 0 | tilt 8 (L hip high), left 0.06, tw R 15 | tilt 7 |
| Spine and chest | lean F 8 | lean B 8 | tilt opposite 8, chest tw L 8 | lean B 5 |
| Head | lean F 10, eyes closed | lifts first | chin up 6, tilt 8, turn to camera | same |
| R arm | pulls in, elbow 100 | sweeps up | pick one: weapon on shoulder (front up 30, elbow 135), or fist raised (overhead, elbow 30) | drifts 3 |
| L arm | pulls in | follows 2 frames late | hand on hip (side up 25, elbow 100) | same |

Use the character's personality to pick the pose. Aim it at the camera and check the black silhouette.
**Beginner mistake:** both arms up in a mirrored V with legs straight and square.

## 5. Check list after writing the numbers

Fix every "no" before rendering.

1. Does each foot-and-hips pose keep the hips between the feet (unless falling or moving fast)?
2. Is every joint under its "stay under" limit, with the back and neck numbers added up across bones?
3. Is there a small opposite move before the main move (not for hit reactions)?
4. Do hips reach their pose first, then chest, then arm?
5. Do left and right differ?
6. Does the head stay on the target when the body twists?
7. Outside the strike, does any joint move more than 25 degrees in one frame [guess]? If yes, add time.
8. Does the clip end exactly on Ready (or hold its last pose on purpose)?
9. Then render front and side pictures of each key pose and look: does the black outline still read, is anything inside the body, do two-handed grips meet?

## Sources

1. AnimSchool, line of action: https://blog.animschool.edu/?p=886
2. Artemisia College, fighting game animation: https://www.artemisiacollege.com/feeds/blog/fighting-game-animation
3. 80.lv, tips on fluid and powerful animations (Skullgirls talk): https://80.lv/articles/tips-on-making-fluid-and-powerful-animations
4. 80.lv, weapon attack tip from an Insomniac gameplay animator: https://80.lv/articles/tips-on-weapon-attack-animation-from-god-of-war-animator
5. Polycount, combo attack critique: https://polycount.com/discussion/180753/basic-combo-attack-animation
6. University of Lincoln blog on punch sequencing: https://sas.blogs.lincoln.ac.uk/?p=1295
7. Animator Island, animation physics: https://www.animatorisland.com/principles-of-animation-physics-part-4/
8. Game Developer, upper body movement: https://gamedeveloper.com/art/head-over-heels-upper-body-movement-in-gameplay
9. AnimSchool, hands: https://blog.animschool.edu/tag/animating-hands/ and https://blog.animschool.edu/?p=1069
10. 80.lv, small character with a massive weapon: https://80.lv/articles/breakdown-animating-tiny-character-with-massive-two-handed-weapon
11. 80.lv, separation and compensation in strikes: https://80.lv/articles/separation-compensation-principle-in-strikes-animation
12. Human Kinetics, archery form excerpt: https://us.humankinetics.com/blogs/excerpt/establish-perfect-archery-form
13. CDC joint range of motion study (Soucie et al. 2010, ages 20 to 44): https://archive.cdc.gov/www_cdc_gov/ncbddd/jointrom/index.html
14. AAOS values as reprinted in a journal supplement (page would not open): https://cdn-links.lww.com/permalink/prsgo/b/prsgo_8_6_2020_04_17_hendriks_gox-d-20-00155r2_sdc1.pdf
15. Shoulder study quoting AAOS: https://link.springer.com/article/10.1186/s12891-020-03665-9
16. US regulation 38 CFR 4.71a, normal neck and back ranges: https://www.law.cornell.edu/cfr/text/38/4.71a
17. Game Developer, the 12 principles of animation in games: https://www.gamedeveloper.com/production/the-12-principles-of-animation-in-video-games
18. StatPearls, resting breathing rate: https://www.ncbi.nlm.nih.gov/books/NBK541062/
19. AnimSchool, idle animations: https://blog.animschool.edu/2024/06/14/breathing-life-into-idle-animations
20. Blender Artists, character breathing: https://blenderartists.org/t/character-breathing/1208159
21. Roblox developer forum, firing animation: https://devforum.roblox.com/t/help-making-firing-animation-more-natural/1089166
22. This repo: `docs/pipeline/authoring-animations.md`, `tools/anim/stances/stance_relaxed.json`, `tools/anim/recipes/` (Idle, Slash, Shoot, Block)
23. SLYNYRD, punches and kicks breakdown: https://www.slynyrd.com/blog/2024/11/25/pixelblog-53-punches-and-kicks
24. Posemy, spell casting poses: https://posemy.art/blog/drawing-spell-casting-poses/
25. Charios, fighting game animation: https://charios.com/blog/2d-fighting-game-animation-deep-dive
