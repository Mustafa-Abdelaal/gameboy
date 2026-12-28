# Making a move fluid

How Welt's basic, light and heavy were brought closer to Honkai: Star Rail, and how to do the same to another hero.

**In one sentence:** a move looks stiff when something in the picture stops and starts again, so find every stop with
the probe, and replace it by one curve, or by a small slow movement.

## Words used here

- **Clip:** a recorded body movement that is played on the hero's skeleton.
- **Hold:** a named position of the weapon (`content/presentation/weapon_holds/<hero>.tres`). A **steer path** is the
  list of holds a move goes through, one line per hold: `"<frame> <hold> <how it gets there>"`.
- **Camera key:** a named position of the camera at one frame. A **camera move** is a list of keys. A **cut** is two
  keys on the same frame: the picture changes at once.
- **Hit-stop:** a short freeze of both fighters at a hit. It gives the hit weight.
- **Follow-through:** what goes on moving after the body has stopped: coat, scarf, hair, weapon.
- **Frame:** 1/30 of a second in timelines and camera moves. (Effect lists that say `contact-N` count 60 a second.)
- **Jerk:** the speed changes so much from one picture to the next that the eye sees a jolt.

## What makes Star Rail look fluid

Read from its films picture by picture (60 a second):

1. **Something always moves.** When the body holds a pose, the coat, the weapon or the camera still drifts.
2. **One action is one curve.** The weapon speeds up, passes through and slows down. It never pauses at the poses between.
3. **The camera has one intention per shot:** creep in, swing wide, or ease back. It stops at the end, not on the way.
4. **Fast moments are allowed to be very fast.** Fluid does not mean slow: the whip of Welt's arm takes 0.15 s. It is
   smooth because what comes before and after fits to it.
5. **After a hit the target stops and the attacker settles.** His coat and scarf swing on.

## The steps

1. **Measure before changing anything.**
   `tools/heavy.sh tools/anim/fluid_probe.sh <hero> <basic|light|heavy> <before.json>`, then
   `python3 tools/anim/fluid_probe.py <before.json>`. It plays the move without a window and prints, for the body, weapon,
   camera and cloth: how often each jerks, how long each stands still, and at which second. It takes a minute, a film
   takes much longer. Keep the before file. The limits it uses are at the top of the `.py` file.
2. **Look at the reference at those seconds**, picture by picture, and write a shot table (as below) before building.
   No footage of this hero? See "Heroes without Star Rail footage".
3. **Check the clip first.** If the *body* jerks in the middle of the move, away from a camera cut or a hit, or stands still for
   more than 0.2 s before the hit, the clip or its pace is at fault; fix that first (`docs/animation/move-brief.md`).
   Welt's body was fine, so his clips were not touched.
4. **Put the weapon on one curve.** In the steer path write `flow` instead of `linear` or `in_out`:
   - neighbouring `flow` lines are one smooth curve through all their holds. It rests only where the row of `flow` lines
     begins and ends, and where the weapon turns back. It never swings past a hold;
   - keep the turn going one way. Two holds 180 degrees or more apart: add one between, or it takes the short way round;
   - give holds that are one swing about even spacing; bunch them where it should be slow;
   - never write the same hold twice to "wait". Make a second hold 5 to 15 degrees further (Welt: `raise_on`,
     `aim_on`, `beside_on`) and flow to it. Below 10 degrees a second looks like standing still.
5. **Put the camera on one curve.** Set `flows = true` in the camera move. The keys stay where they are, but the camera
   passes them. Then:
   - put the last key *after* the frame where the timeline hands over to the idle camera, so it is still drifting then;
   - spread a big change of place over at least 10 frames with a key in the middle of the speed-up (Welt's heavy: 2 m in 4
     frames became 2 m in 19 frames), or make it a cut;
   - a cut stays a cut, and the camera is already moving when the new picture starts;
   - it does not work with orbit keys or `even_turn` (the content check says so).
6. **Let the attacker go on through his own hit-stop.** Give the `hitstop` cue an `amount`: the share of his own pace the
   attacker keeps while the target stands completely still. 0.35 for a heavy, 0.7 for a quick light. The length is
   unchanged, so the hit keeps its weight. Leave it out when the weapon is *inside* the target (a sword that bites): there
   both must stop.
7. **Give the cloth a reason to move.** Add a `gust` cue on the hero himself (`who = 1`): a push of air through coat and
   scarf. Welt: `away`, strength 0.5 (basic), 0.6 (light), 1.0 (heavy) for 10 to 14 frames at the hit, and a small `up`
   of 0.3 in the close-up. It needs cloth bones that swing; the probe says how many ends ever move.
8. **Measure again, with the before file next to it:** `python3 tools/anim/fluid_probe.py <now.json> <before.json>`.
   Only then film, at normal speed, and compare with the reference.

**Not every jerk is a fault.** Leave these: the first two pictures of a move that starts with a cut, a camera shake at a hit
(the probe shows it as even numbers around 0.9 and 1.8), and a real fast swing. Leave a weapon still when it is planted
in the ground, as Star Rail does.

**Keep in step:** if a contact frame or the length of a move changes, the effects, sounds and damage numbers must move with
it. For Welt none changed.

## Heroes without Star Rail footage (Madara, Alice)

- Take the *poses and the order of events* from their own reference (anime or game), and the *way of moving* from the
  five points above. Use a Star Rail hero with the same kind of move as the measure for speed: probe Welt's or Archer's
  finished move and aim for the same or fewer jerks and stops.
- Drawn animation holds a pose for 2 or 3 pictures on purpose. Copy the pose, not the hold: let it drift.
- **Alice and Archer** have no steer path in basic, light and heavy, so step 4 does not apply until they get holds; for
  them begin with steps 3, 5 and 6. **Madara** has a steer path in his light only.
- **Madara's and Alice's heavies** have six camera moves each. Every handover between two moves is a stop
  or a cut: join the ones that are one shot into one move with `flows = true`.
- Their clips come from other sources than Star Rail, so step 3 matters most there.

## Worked example: Welt's shot table (written before building)

The clips themselves are fine. They are Star Rail's own, 60 poses a second, played evenly. What stops and starts is
what we put around them: the cane's path, the camera's path and the hit-stop (the short freeze of both bodies at a hit).
Seconds count from the start of the move. References: `inbox/welt/references/` (60 pictures a second).

| Move, moment | What the reference shows | What ours shows today (measured) | What ours will show |
|---|---|---|---|
| Basic 0.0-0.7 | camera drifts in and pans round him the whole time | camera slows to a stop at 0.7, then jolts away (2 m/s in one picture) | one drift in, no stop |
| Basic 0.2-0.7, cane swings up | one round swing that speeds up and slows down | six fixed speeds, nearly stops half way (113 deg/s between 230 and 1050) | one swing, one direction |
| Basic 0.7-0.85, cane raised | arm and cane keep floating a little | cane dead still | a slow float of a few degrees |
| Basic 0.95-1.8, cane planted | cane stands still; scarf, coat and camera go on | same cane; camera almost still from 1.45 (0.03 m/s) | camera eases back to the end, a push of air through the coat at the hit |
| Light 0.0-0.8, twirl and charge | cane goes round without a stop, body drifts, camera creeps in | cane still 0.07-0.18 and 0.53-0.78, camera stops three times | twirl on one curve, slow float while charging, camera one creep in |
| Light 0.8-1.05, arm whips across | cane follows the arm through, camera swings wide in 0.15 s | cane jumps 160 degrees in one picture at 1.02 | the same turn spread over the whip; same fast camera swing |
| Light 1.05-2.4, after the hits | body slows down, coat and scarf swing on, nothing freezes | body, cane and cloth exactly still for 0.2 s, then the cane is dead still | the enemy freezes, Welt goes on slowly; cane sinks a few degrees; air through the coat |
| Heavy 0.0-0.65, face shot | (the technique film has no face shot; Star Rail's close-ups always keep drifting) | nearly a photo from 0.3 to 0.55 | steady push in, coat and hair moving |
| Heavy 0.65-0.9, cane sweep | one hard sweep, whole body in it | same, fast and hard | unchanged |
| Heavy 0.9-1.4, the crush | camera rises and comes back without a stop | camera crawls, stops at 1.28, then leaps 2 m in 0.13 s | one move that speeds up into the hit |
| Heavy 1.4-2.5, after the hit | body and coat settle slowly, camera drifts on | body, cane and cloth still for 0.2 s, camera almost still from 2.1 | the enemy freezes for the full time, Welt settles slowly through it; camera drifts to the end |

### The result, measured with the probe (before, then after)

"Jerk" = the speed changes suddenly from one picture to the next; the number in brackets is the worst one.
"Still" = seconds in which that part does not move at all.

| Measure | Basic | Light | Heavy |
|---|---|---|---|
| Cane jerks (deg/s) | 7 (7380), now 2 (6975) | 17 (9960), now 15 (4988) | 9 (10030), now 10 (7635) |
| Cane still | 0.97, now 0.82 (planted, as in Star Rail) | 1.22, now 0.27 | 1.92, now 0.55 |
| Camera jerks (m/s) | 5 (2.9), now 3 (1.8) | 27 (25.6), now 25 (6.2) | 9 (22.9), now 7 (4.1) |
| Body jerks | 7, now 7 | 25, now 25 | 12 (2129), now 13 (2461) |
| Body still | not the problem here | 0.72, now 0.53 | 0.18, now 0.07 |
| Cloth still | not the problem here | 0.30, now 0.12 | 0.18, now 0.00 |

So the gain is fewer stops and much smaller worst jerks, not fewer jerks everywhere. The body's own jerks did not
drop: they are the fast swings in Star Rail's clips.

### What still differs from the reference

- **All three:** the step from the move's camera back to the waiting camera is still one small jolt (light at about 2.45 s,
  heavy at about 2.52 s). It comes from the blend every hero shares, so it was left alone.
- **Light:** Welt stands smaller and further left than in Star Rail, and a black-and-white picture with speed lines
  flashes at the hit; the reference strip does not show one.
- **Heavy:** in the reference Welt stands on the right of the vortex and the camera cuts to that view; ours keeps him on
  the left and pushes in without a cut. Our vortex is bigger. The reference is the field version of the
  move, so its order of events (sweep, walk, vortex) is not the battle one, and there is no footage of our face shot.

### Trap: a before film without its effects

After joining new work into a folder, run the import (Godot reading in new files) *before* the first film. The first
before films of Welt had no glow, sky or vortex: the script that plays effects used a new class that Godot had not
registered yet, so it did not load and every effect was skipped without an error on screen. Check that both films show the
same effects. If they don't, the film flatters the change.

## Worked example: Archer's shot table (written before building)

His clips are Star Rail's own too, and he has no steer path in these three moves. What stops and starts is the camera,
the freeze at each hit, one jump inside the light's clip, and a long held pose in the heavy that nothing moves around.
References: `inbox/archer/references/` (basic, followup = our light, skill = our heavy). Seconds are of our own move.

| Move, moment | What the reference shows | What ours shows today (measured) | What ours will show |
|---|---|---|---|
| Basic 0.0-0.25, dash | the camera flies along with him, he stays about 40% of the picture high | camera leaps up to 68 m/s, then brakes to a stop at once | the same dash, speeding up and braking over more pictures |
| Basic 0.25-0.7, crouch and first cut | the camera keeps creeping closer, he grows | camera nearly still (0.04 m/s), then four jolts while it backs off | one slow creep that turns into the backing off, no stop |
| Basic 0.8, second cut | he goes straight through into the deep lunge | body, blades and coat exactly still for 0.08 s | the target freezes; his blades go on through it slowly, his coat swings |
| Basic 0.8-1.5, lunge with the X | he sinks on, the picture keeps drifting | camera 0.04 m/s | a visible slow drift, one direction |
| Basic 1.5-2.1, leap back | camera goes with the leap, then a cut to the waiting view | goes, stops, goes, stops | one path to the end |
| Light 0.0-0.23, face | slow push in | same, small | a little more push, already moving after the cut |
| Light 0.23-0.77, swords fly out | camera flies far back, fast at first, slower and slower | flies back at 33 m/s and stops dead at 0.4 s | the same speed at the start, running out slowly |
| Light 0.77-1.5, view of the target | swords cross; the camera barely creeps | target view creeps, good; his clip jumps 0.3 s ahead at 1.23 and freezes 0.17 s | creep stays; no jump and no full stop in his clip |
| Light 1.5-2.2, shards and lightning | very slow drift, never dead still | slows to 0.03 m/s | drift to the end |
| Heavy 0.3-0.77, close-up, bow overhead | he lowers the bow, camera drifts | body, bow and coat dead still from 0.28 to 1.78 | camera pushes in clearly; hair and coat blow |
| Heavy 0.77-1.17, aim, going red | slow drift, hair moves | camera 0.04 m/s | clear drift, hair and coat blow |
| Heavy 1.17-2.3, side view, red to blue | he is smaller, coat blows hard in the charge, camera drifts | nothing on him moves, he fills more of the picture | wider view, steady drift, strong wind up through the coat |
| Heavy, lightning at about 2.0 s | long unbroken bolts that fade at their ends | straight vertical steps in the line, one end cut off square | joined bends, soft ends |
| Heavy 2.8-3.3, three hits | flash after flash, he is hardly in the picture | body and coat still for 0.15 s three times | target freezes, he goes on slowly, a push of air away from the blast |
| Heavy 3.1-4.1, red dome | he stands left, 55-60% high, feet in the picture, coat blowing, camera drifts | he is larger, feet cut off, coat still, camera 0.04 m/s | whole body in the picture, coat blowing, slow drift |
| Heavy 4.1-6, back home | cut to the waiting view | camera 0.04 m/s for two seconds | slow drift to the end |

### Archer, second pass: shot table (written before building)

What was still wrong after the first pass. Seconds are of our own move; Star Rail's start at about 0.42 s in its file.

| Move, moment | What the reference shows | What ours shows after the first pass | What ours will show |
|---|---|---|---|
| Basic 0.0-0.17, dash | the waiting view hardly moves, he and the ground are a blur, he runs from the left edge to the middle | camera flies along at 70 m/s, he is 25-35% high | the waiting view with a small push; he runs into the picture's middle |
| Basic 0.17, still rushing | no cut: Star Rail's enemy stands close, so one camera move is enough | the camera brakes in jolts | one cut hidden in the blur. Our enemy is 11.6 m away, too far for one smooth flight |
| Basic 0.2-0.6, crouch and first cut | camera moves in fast, then creeps; about 60%, then 84% high | 42-48%, later 65% | about 60%, then 80-85% |
| Basic 0.93-1.65, the X | thin crossing lines between him and the enemy, white only at the crossing, thinner in every picture, a dark blue thread at the end | a thick white X over both, unchanged for half a second | lines a third as thick that thin and shorten evenly until they are gone |
| Basic 1.53-1.73, leap back | the camera stays put, he goes up past the left edge, very large | the camera flies home with him | the camera stays put |
| Basic 1.73, home | a cut to the waiting view, he already stands there | a glide until 2.4 | the same cut; the body jumps home in that picture |
| Light 0.23-0.77, pull-back | one flight back that slows down evenly | ten small jolts | even slowing down |
| Heavy 4.1, home | cut from the dome straight to the waiting view | a second close view that drifts for 2 s, then a glide | the same cut, and a shorter end |

### Archer's result, measured with the probe (before, after the first pass, after the second)

A jerk is a speed change too big for one picture. "Still" is time spent with nothing of that kind moving.

| Measure | Basic | Light | Heavy |
|---|---|---|---|
| Body still | 0.08 s, 0, 0 | 0.17 s, 0, 0 | 1.95 s, 2.15 s, 2.15 s |
| Weapon still | 0.08 s, 0, 0 | 0.17 s, 0.23 s, 0.23 s | 4.12 s, 4.12 s, 4.12 s |
| Cloth and hair still | 0.08 s, 0, 0 | 0.17 s, 0, 0 | 2.82 s, 0.55 s, 0.55 s |
| Body jerks | 39, 37, 37 | 6, 16, 16 | 12, 12, 12 |
| Weapon jerks | 30, 29, 29 | 0, 6, 6 | 2, 2, 2 |
| Camera jerks | 51, 45, 7 | 5, 10, 1 | 9, 7, 7 |
| Worst camera jerk (m/s in one picture) | 23.9, 13.9, 3.1 | 13.9, 2.6, 2.6 | 1.8, 1.8, 1.8 |

The light has more jerks than before because his clip used to jump 0.3 s ahead over the swing, and now the swing is
played. The heavy's still body is Star Rail's own held bow pose: camera drift and wind on the coat cover it.
The light's swords spin in place during their 0.23 s, so it does not read as a stop. The heavy's last 7 camera jerks
lie under the white flashes of the hit.

### What still differs from Archer's reference

- Basic: he is small during the dash (about a quarter of the picture's height, Star Rail about half), and there is one
  extra cut at about 0.25 s. Our enemy stands 11.6 m away, too far for Star Rail's single camera move.
- Basic: after the cut home he is still in the air and lands by about 2.1 s. In Star Rail he already stands there.
- Basic: the X looks paler than Star Rail's, because our sky is bright and theirs is dark. The floating enemy's head
  touches the top edge of the picture.
- All three: the waiting view shows him at about half the picture's height, Star Rail's at almost nine tenths. That is
  the shared battle camera, not his data.

### Traps found on Archer

- **A cut home needs two cuts, one for the body and one for the camera.** The body path runs on the clip's time, which
  is 2 to 3 pictures behind the camera after a hit freeze. For one shared picture, his body cuts at 51 and the camera at 54.
- **Cut into a dash only when he is already in the new picture.** Two pictures too early and the shot is empty.
- **In a dash, the body and the camera must travel together.** His camera ran ahead of him, so he left the picture at
  the edge. Give the body path an `in_out` stretch over the same pictures as the camera's keys, then check a still from
  the middle of the dash.
- **Name the beat `wind-up` when a clip has to stretch.** `CuePlayer.fit_keys` only slows the wind-up of a beat with
  that name. Without it the clip jumps ahead when the marks are further apart than the time allows.
- **More jerks is not always worse.** Look at the pictures the probe names before undoing a change.
- **Straight cuts inside an effect look like low resolution.** Two switches on `gravity_fx_ribbon.gdshader` cure
  lightning: `joined` (the bends of a zigzag meet) and `far_soft` (the far end fades). `seamless` on
  `gravity_fx_torn.gdshader` cures smoke puffs with straight, square borders. All are off unless an effect asks.

## Worked example: Alice's shot table (written before building)

Alice has no Star Rail footage and no weapon, so the numbers below come from the probe alone. She is relaxed and lazy:
the cure is never more arm movement. It is breath, a slow shift of weight, parts that stop one after another, and
hair and skirt that live on. Seconds are film seconds.

| Move, moment | What looks stiff today (measured) | What ours will show |
|---|---|---|
| Heavy, proud while the bomb swells (0.50-2.18) | body almost dead for 1.7 s (0-4 degrees a second), hair and skirt too from 0.9 | she swells with the bomb: weight goes slowly from one leg to the other, chest lifts, chin follows a little later. Arms only ride along |
| Heavy, one-finger boop (2.32-2.35) | two jumps (350) | still on purpose: it is the hit, and fast is allowed |
| Heavy, hand home (2.70-3.05), then the silent beat (3.12-3.48) | body dead, hair and skirt nearly | the silence stays: no gesture. Only breath, and hair and skirt that swing out |
| Heavy, the freeze on the blast (3.48-3.68) | everything stops, cloth too | she keeps a third of her own pace; the target still stops fully |
| Heavy, leaning back in the blast (3.88-4.97) | 8 body parts stop on the same picture (4.27), then dead twice; camera dead 4.70-4.95 | the lean arrives hips first, head last, and goes on slowly; the camera's one move lasts until the cut |
| Heavy, soot, two blinks, smile (5.55-6.82) | body dead for 1.3 s | a breath out and a small settling of the weight under the smile. Face and arms unchanged |
| Light, waiting for the stamp (0.42-0.72) | body dead for 0.3 s | a slow turn of the trunk towards the target. Hand stays on her hip |
| Light, three stamps (2.00, 2.23, 2.47) | full stops, hair and skirt too, the last one 0.11 s | she keeps most of her pace through the stamps |
| Light, end of the gesture (2.62-2.70) | everything reaches its last key together | trunk, head and arm end one after another, straight into the way home |
| Light, flight of the camera (1.03-1.38) | 32 jumps | still on purpose: one even flight, shared with another hero |
| Basic, the two rests (0.43-0.65, 1.35-1.62) | trunk stops at both, 3 parts on the same picture | trunk drifts through the first rest and settles through the second |
| Basic, the freeze (1.55-1.60) | full stop | she keeps most of her pace |
| Basic, camera (1.82-2.08) | dead for 0.27 s | only if it is not the shared battle camera |
| Ultimate, opening close-up (0.08-1.20) | body dead for 1.1 s, 1-5 degrees a second; hips, chest, thighs still | one slow breath in while she thinks of the story: weight sinks into one hip, chest lifts after it, head tilts last. Arms only ride along |
| Ultimate, hovering between the set pictures (3.10-5.50) | body dead for 2.2 s (hidden 2.77-4.63), cloth too | she sways in the air like something that floats: hips lead, chest and head follow late |
| Ultimate, glow in the cupped hands (5.93-6.42) | hips, chest and thighs still, only the hands live | she leans slowly over the light, breath included. Hands unchanged |
| Ultimate, the palm press (7.98) | the whole pose jumps in one picture | the same press on the same picture, but the body glides into it |
| Ultimate, the release (8.98) | one jump (1831) | left: it lies inside the explosion, where nobody sees her |
| Ultimate, landed (9.77-10.07) and home (10.53-10.95) | body dead twice, 8 body parts stop on the same picture (10.53) | a breath out: the hips settle first, head last, and it goes on until the cut home |
| Ultimate, camera (4.42-4.63, 5.28-5.45, 8.20-8.28) | the camera stands dead at the end of a move | it still creeps when the picture changes. Same cuts, same pictures |
| Idle (4.00 s, looping) | 2.3-4.5 degrees a second on average | left: it is Star Rail's own clip, and Welt's and Archer's idles move less (2.3-2.6) |

"Everything still at once" is 0 in all three moves, because the camera always creeps. So for her the number to watch is
the still time of the body and of the cloth.

### Alice's result, measured with the probe

Before, then after. "Still" is time in which that part stands completely still. The heavy was done in two runs; its
"after" is the second one (after the first: body 1.17 s, cloth 0.60 s, added up 26.57 s).

| Measure | Basic | Light | Heavy | Ultimate |
|---|---|---|---|---|
| Body still | 0.10 s, 0.00 s | 0.65 s, 0.08 s | 4.13 s, 0.33 s | 4.07 s, 0.45 s |
| Hair and skirt still | 0.05 s, 0.00 s | 0.22 s, 0.00 s | 2.58 s, 0.23 s | 2.13 s, 0.32 s |
| Camera still | 0.27 s, 0.27 s | 0, 0 | 0.25 s, 0.00 s | 0.47 s, 0.05 s |
| Everything still at once | 0, 0 | 0, 0 | 0, 0 | 14 pictures, 0 |
| Still time added up over 14 body parts | 8.98 s, 6.48 s | 15.52 s, 9.57 s | 56.07 s, 21.37 s | 37.55 s, 11.47 s |
| Body jerks | 3, 3 | 1, 1 | 3, 3 | 7, 8 |
| Camera jerks | 3, 3 | 32, 32 | 4, 4 | 35, 35 |
| Length in pictures (60 a second) | 129, 126 | 194, 190 | 410, 407 | 658, 658 |

What did it: slow drifts of hips and trunk in place of held keys, ends spread over several pictures, a share of her
own pace during the hit freeze (0.7 in basic and light, 0.35 in the heavy), and a camera key moved past the cut. No arm
gesture was added. The two hit reactions, the defeat and the victory got the same drifts, but were not measured with
the probe. In the strong hit reaction her left hand now holds the hat brim beside her head, so the face shows (hidden
for 0.10 s instead of about half a second).

The ultimate and the heavy's second run used one new tool: a breath recipe laid over the finished clip (`"over"`, see
the lessons). The palm press of the ultimate (7.98) fell from 1826 to 262 with a 0.1 s blend instead of a hard join.

### What is still stiff on Alice

- Heavy, 3.23-3.37, 3.50-3.65 and 6.72-6.77: the silence, the freeze and the last pictures. The first two are meant.
- Ultimate, 0.63-0.68, 3.40-3.57 and 4.53-4.77: the short moments in which her sway turns round. In the last two she is
  hidden or tiny.
- Ultimate, 8.97-9.00: a jump (1426) inside the explosion, where nobody sees her. Left.
- Ultimate, 10.53: 4 parts stop together (it was 8): the planted feet and legs.
- Idle: unchanged. It is Star Rail's own clip and moves more than Welt's and Archer's.
- Basic, camera 1.82-2.08: untouched. It is probably the shared hand-over to the battle camera (not proven).
- Light, the 32 camera jerks: the shared flight behind the thrown toy, untouched.
- Planted feet are a large share of the added-up still time, so that number will never reach zero.

### Lessons for Madara, who has no footage of his body either

- **Read the real idle pose before you write a recipe that ends in it.** Guessed idle angles made a jump (188 degrees
  a second from one picture to the next) at the end of the heavy. For each bone, recipe degrees = `E_parent * local_rotation * E_bone^-1`, read as
  Euler XYZ, with the `eff` values of `tools/anim/pose_lib.gd`. With `legs` set to idle, hips keys are added on top.
- **A hitstop `amount` shortens the move** by the freeze times the amount, because the attacker does not wait. Give
  the time back after the last hit, never before, or the hits move.
- **Blend seconds add to a clip's length.** To lengthen the way home, raise either the recipe or the last blend. Raising
  both made a new still stretch.
- **`flows` does not work with `even_turn` camera keys.** If the camera stops just before a cut, move its last key past
  the cut, with the same end pose, so it is still travelling when the picture changes. It also travels a little slower.
- **Ask what a hold was for before you remove it.** Comic silence stays: let only breath, hair and cloth live in it.
- **Hair and skirt follow the trunk.** Nothing had to change in the cloth settings: once hips and chest drifted, the
  heavy's dead cloth fell from 2.58 to 0.60 s.
- **A stop spread over many joined parts needs one layer, not ten edits.** `"over": "<recipe>"` in a `.move.json` lays a
  recipe with only trunk keys on top of the finished clip, in seconds of the finished clip. Only what differs from its
  first key counts, and the feet stay planted. See `.claude/skills/animate-moves/references/joining.md`.
- **One slow drift of the hips is enough** (7-10 degrees a second), because hips turn every part above them.
- **Drift the way the body already turns.** Against its own turn the two cancel out and make a new still stretch.
- **End the layer at the clip's real length** (`move.sh try` prints it), near its first key, or the hand-over jumps.
- **A camera that parks before a cut:** give it one more mark a little further on for its last key. No frame or cut moves.

## Worked example: Madara, first pass (basic, light, heavy)

His shot table is in `docs/plans/madara-moves.md` ("Fluid movement"). His clips are made by our own scripts
(`pipeline/madara/make_basic.gd`, `make_light.gd`, `make_idles.gd -- heavy`). Each row is before, then after. The number
in brackets is the worst jerk.

| Measure | Basic | Light | Heavy |
|---|---|---|---|
| Body jerks (deg/s) | 42 (6995), now 19 (1575) | 2 (198), now 0 | 5 (283), now 0 |
| Weapon jerks (deg/s) | 22 (9378), now 3 (2168) | 0, now 0 | 0, now 0 |
| Camera jerks (m/s) | 3 (1.8), now 3 (1.8) | 17 (2.4), now 12 (2.4) | 9 (2.4), now 10 (2.4) |
| Body still | 1.43 s, now 0 | 0.08 s, now 0 | 0.63 s, now 0 |
| Weapon still | 1.35 s, now 0.10 s | 3.08 s, now 2.85 s (the fan stands in the ground) | 0.97 s, now 0.23 s |
| Camera still | 0.27 s, now 0 | 0, now 0 | 0, now 0 |
| Cloth and hair still | 1.45 s, now 0 | 0, now 0 | 0.73 s, now 0.13 s |
| Feet slide, left and right | 2.32 and 0.98 m, now 0.07 and 0.17 m | 0.04 and 0.09 m, now 0.05 and 0.07 m | 0.01 and 0.01 m, now 0.04 and 0.05 m |

The basic's last body jerks are the strike itself, and about 7 of them happen while he is out of the picture. The camera
jerks left over are the first cut and the shake of the hits.
### Second pass: the ultimate and the small moves

The ultimate, measured in the battle over the same 480 pictures. Its hits, cuts and length did not move.

| Measure, ultimate | Before | After |
|---|---|---|
| Body jerks (deg/s) | 2 (171) | 0 |
| Body still | 5.68 s | 0.72 s |
| Fan still | 5.75 s | 0.73 s |
| Camera jerks (m/s) | 62 (47) | 36 (47) |
| Camera still | 0.93 s | 0.58 s |
| Cloth and hair still | 3.85 s | 0.52 s |
| Everything still at once | 51 pictures | 2 pictures |

The camera jerks left over are the slow tilt over the sky, the shake of the first impact and the blast shot. They belong to the
later rebuild of the ultimate's shots.

The small moves, measured in the clip itself (whole-body turning, before then after):

| Clip | Average turning (deg/s) | Body still | Jerks over 150 (worst) |
|---|---|---|---|
| Light hit, 0.5 s | 49, now 81 | 0, now 0 | 1 (286), now 0 |
| Heavy hit, 1.3 s | 92, now 92 | 0.13 s, now 0 | 3 (612), now 0 |
| Defeat, 2.2 s | 60, now 64 | 0.20 s, now 0 | 3 (283), now 0 |
| Victory, 2.6 s | 57, now 59 | 0.93 s, now 0 | 0, now 0 |
| Waiting idle, 2.33 s, now 7 s | 1.3, now 6.0 | all of it, now 3.20 of 7 s | 0, now 0 |
| Idle with crossed arms, 9.33 s | 26, now 29 | 2.63 s, now 0.27 s | 0, now 0 |
| Idle with the fan, 7 s | 7.6, now 11.7 | 4.60 s, now 2.10 s | 0, now 0 |

An idle under 6 degrees a second counts as "still" here, but Star Rail's own idles average 2.3 to 4.5, so the waiting idle is
not meant to reach zero. His entrance was left as it was.

### What Madara taught

- **Let the parts of the body overlap.** Each blow's movement starts before the last one ends: trunk first, then upper
  arm, forearm, hand and head, each a few hundredths of a second later. He also drives on a little after the blow.
- **A waiting arm of the giant floats** by about 3 degrees, the blade a little behind it, and the float fades out
  around that arm's own blow.
- **The last camera move decides when the move ends.** With `holds_camera` on, the battle waits for its last key. A last
  key 10 frames later kept the camera 0.32 s too long. Push last keys past a handover only when another camera move takes
  over. The probe's stops and jerks don't show this, so compare the picture numbers of the cuts too.
- **A new camera move must be listed in `content/presentation/camera/camera_rig.tres`.** Without it the move is skipped
  without an error.
- **A camera that follows the body jerks when the body's path starts at full speed.** Use `in_out` in the path cue, and
  the same curve for the feet in the clip.
- **Hips may only move if the legs bend for it.** Outside a running scene, `get_bone_global_pose` can answer with an old
  pose, so the feet travel with the hips. Work the places out from the bone poses (`_where` in `make_idles.gd`).
- **Hair in front of the face needs to be stiff** (about 2.6 in `madara_cloth.tres`; the back is 1.3). At 0.9 a push of
  air from below flipped it up like horns.
- **Hands that hold a sign drift by the same amount,** or the fingertips come apart.
- **Fast clips made by script need 60 poses a second.** At 30 a blow shows corners.
- **A borrowed idle can be nearly a photo.** His came from another hero at 1.3 degrees a second. The new one
  (`Madara_Idle_Stand`, made by `make_idles.gd`) starts and ends in the same pose, so every move that begins or ends there
  still fits, and only the skin's `anim_idle` had to change.
- **A calm pose can stay calm.** In the ultimate he still stands with one hand up while the meteor comes. Weight from leg to
  leg, breath, a drifting arm and soft gusts on his own cloth (`who = 1`) took the dead time out without changing the pose.
- **A hand that turns nearly half a round between two keys jumps.** A hand key says where the weapon points and where its face
  looks. Halfway between two far-apart keys both can point the same way, so the hand has no clear pose and snaps round in one
  picture. Put middle keys in between, worked out by turning evenly from the first pose to the second.
- **A small sway moves the tip of a long weapon a lot.** Fourteen degrees spread over three arm joints lifted the fan 0.3 m,
  right in front of his chest in the opening close shot. Start the sway in the direction that takes the weapon out of the
  picture, and compare the films shot by shot: the probe's numbers looked fine.
- **Foot slide is counted per picture.** A clip saved at 60 pictures a second instead of 30 counts more of each step's lift and
  landing as "on the ground". Compare the slide by moment before you believe it got worse.
