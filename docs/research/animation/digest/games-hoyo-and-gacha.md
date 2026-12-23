# Digest: Star Rail, Genshin, Honkai Impact 3rd, Zenless, Wuthering Waves, Gray Raven (B01-B06)

f = one frame at 60 a second (6 f = 0.1 s). "Strike" = the fast part up to the hit. "Hold" = staying in a pose. "Hit stop" = a short freeze on contact. "Lint" = `tools/anim/lint_recipe.py`, the automatic recipe check. "Clip" = one saved movement.

Trust: B01 (HSR clips), B06 (PGR game files) and B05 (WW, community extraction) are measured. B02 has community frame counts. B03 and B04 have almost no frame data. All games but HSR are real-time, so copy their ratios, not their fast openings. No sample recipe was watched on a model.

## Top 10

1. HSR holds are not frozen: ordinary clips have 0-4 frozen frames and drift 0.1-0.3 deg per f. Our skill's "freeze pose" (0.7 s) does the opposite.
2. The HSR strike is a spike: full speed in 1-3 f, back under a quarter of it in 2-6 f, after a near-still wait (Welt: 13 f).
3. Every clip must end on the next clip's first pose (HSR hits and most attacks: 0-7 deg from idle). This is a script check.
4. After the hit the body holds (13-39 f in 4 of 6 heroes) while hair and coat keep moving. They peak on the strike frame.
5. Hit reactions have no wind-up: top speed at f1-3; push 50% done by f6, 90% by f15 (PGR).
6. Big moves spend extra time after contact: contact-to-end about 1.8 times the basic's (WW). Heavy contact 1.6-2.0 times the basic's.
7. Give each heavy and skill an ending move: held pose, one gesture that suits the character (sheathe, spin), then home. ZZZ: inside 50 f.
8. Carry the body into the hit: 40-60% of the forward lunge is done at contact (PGR median 53%).
9. Shake the target 12 f on every hit, turn the camera at most 2 deg for 9-12 f in the blow's direction, save the longest hit stop for finishers.
10. Alice (our test character) has a Genshin-style face: 49 blend shapes (saved face shapes). Our `FacePlayer` drives bones only, so it cannot move them as is.

## Style cards (pick one by the game the owner names)

Baseline for blanks (motion-quality digest), light / heavy: wind-up 16/26, wait 6/14, strike 4/5, contact at f26/f45, hold 15/28, home 26/39, total 80/127. "Ours" lines are adaptations (untested guesses); other numbers are from the game.

**Honkai: Star Rail** (turn-based; the default; any weapon)
- Feel: calm, then a snap, then a dead stop with hair still swinging.
- Numbers (Welt basic): step in f0-33, flourish f33-46, wait f47-60, strike f61-64, hold f65-96 (body under 1 deg per f from f73), home f96-150.
- Travel: 0.35-0.45 m forward and back. Skill variant: hold about 60 f.
- Support: camera cuts and lens changes only in skills and ultimates.

**Genshin Impact** (performer with personality; heavy weapons welcome)
- Feel: a small stage act with an opening and a closing pose.
- Numbers (real-time): contact sword f12.5, greatsword f24; back to idle f27/f40. Last hit of a chain: 2 times later, rests 2.6 times longer.
- Ours: baseline heavy, then slide hips back 10-15 cm over 12 f, hold 24-36 f, turn home 36-46 f, head first by 6 f.
- Travel: no data beyond that slide. Landing: light character hips drop 2 cm or less; heavy one 5-10 cm over 4-6 f.
- Support: effects and ribbons trail the motion; hit stop 2 f (sword), 6 f (greatsword), 4 more on tough targets.

**Honkai Impact 3rd** (acrobatic, weapon-led; no frame data exists)
- Feel: fast, not humanly possible, flashy (reported).
- Ours: baseline light timing; one spin or leap; on the big moment slow everyone but the hero for 12 f; blush or eye shadow on the face.
- Travel: no data. Hands or feet scaled bigger toward the camera only in close shots (promo films).
- Warning: held elbows and knees 110 deg or less on our fan models.

**Zenless Zone Zero** (cool, urban; one signature gesture each)
- Feel: hand-posed, very clear outlines, a showy finish.
- Numbers: each swing 12-20 f; ending move inside 50 f (slow draw-back, quick snap, small overshoot). A new action every 15-20 f.
- Ours: strike rise 1-3 f (borrowed from HSR), ending as in `B04-example/B04_SlashSheathe.json`: wind to f16, wait to f20, strike to f25, follow to f31, hold to f42, gesture to f92, end f108.
- Travel: no data. Weapon bigger than the body: weapon moves first, body 2-4 f later (guess).
- Support: effects only at contact; camera moves only on key frames.

**Wuthering Waves** (dancer or athlete with one movement theme)
- Feel: quick opening, all the weight after the hit.
- Numbers (real-time): contact f12 for every weapon; finisher f21 (greatsword f25); control back f70.
- Ours (quick heavy): wind f16, wait f22, contact f26, follow to f38, guard pose f52, hold to f92 with 0.5-1 deg drift, home by f122, end f128.
- Travel: the game moves the body to just in front of the target.
- Support: hit stop 2 f first hit, 5 f finisher (greatsword 8, guns 0); attacker slowed to 5%, easing out over the last fifth.

**Punishing: Gray Raven** (fast swords, multi-hit, cyber)
- Feel: the step and the cut are one movement.
- Numbers (real-time): contact f12 (greatsword f21); 50% of lunge done at contact; control back f42; clip 99 f.
- Ours: baseline light timing, hips 40-60% of the way at contact.
- Travel: 1.1-1.9 m per chain hit; finisher 4.9 m (one character).
- Support: target shake 12 f, camera kick 2 deg (finisher 3-5 deg), afterimage 60 f on dashes, no hit stop on light hits.

## Rules for MOVES

| Rule | Numbers | Moves | Script check | Source | Tested here |
|---|---|---|---|---|---|
| End on the next clip's first pose | under 1 deg aim (HSR 0-7) | all | `b01_tables.py` table T3 | B01 R1 | no |
| Idle: breathe in the upper chest; lock hips and feet; still fingers | loop 100-141 f; upper chest 1-3 deg, chest 0.4-2, head 0.8-1.4, upper arm 0.7-3.1; hips under 0.2 cm; under 0.16 deg per f | idle | T1 | B01 R3 | no |
| Spike strike, hard stop | rise 1-3 f, fall 2-6 (whole-body moves up to 12) | basic, skill | T2 | B01 R5 | no |
| Slow wait before the strike, fingers re-grip | 13 f (one hero) | attacks | `keyposes.py` | B01 R6 | no |
| Never freeze the whole body | drift 0.1-0.3 deg per f | all but puppets | T5 | B01 R10 | no |
| Hit reaction: no wind-up, settle, home | peak f1-3; light 62-98 f, heavy 122-137 | hits | T4 | B01 R8 | no |
| Hit push: one hips key with ease `out` | at f27: 53% by f6, 91% by f15 | hits | `curve_check.py` | B06 5.2 | lint only |
| Heavy push about 3 times the light one | 0.25 vs 0.78 m (PGR) | hits | compare hips travel | B06 2.7 | no |
| Stagger: snap in, then loop a heavy breath | upper chest 2.4-12 deg, hips 0.5-1.6 cm | stagger | T1, T4 | B01 R9 | no |
| Build get-ups slowly | peak speed f5-31 | revive, recover | T4 | B01 R11 | no |
| Heavy and finisher contact later than basic | 1.6-2.0 times | heavy | compare contact frames | B02, B05 | no |
| Contact-to-end longer | 1.8 times basic (Genshin 2.6) | heavy | length minus contact | B05, B02 | lint only |
| Ending move for heavy and skill | 50 f or less; home about 30 f | heavy, skill | last hit to clip end | B04 Z6, B05 | lint only |
| Outline: weapon or limb off the body's centre in the wind-up | no number | attacks | eyes only | B04 Z8 | no |
| Feet step with the hips | any travel over 0.1 m | attacks, hits | eyes only | B06, B01 | no |
| Half the lunge done at contact | 40-60% | stepping attacks | hips z at contact / max | B06 | no |
| Bend budget on models without helper bones | held over 6 f: 110 deg or less; in passing: 140 for 6 f or less; never past 145 | all, Kiana and Raiden Mei | `bend_frames.py` | B03 | skin maths only |
| Do not key twist bones on Genshin-type rigs | names with `Twist` | all | grep recipe and bone map | B02 | no |
| One personality line per character, shown in the recovery | lazy 30-50% slower (guess) | moveset | eyes only | B05, B04 | no |
| Animate the face apart from the body | HSR body clips never move face bones | all | eyes only | B01 R14 | no |

## Rules for ULTIMATE

| Rule | Numbers | Moves | Script check | Source | Tested here |
|---|---|---|---|---|---|
| Jump pose, move body or change lens only on a cut | HSR moves bodies 17.5-38.6 m out of shot | ultimate | jump frames vs cut list | B01 R12 | no |
| New lens per shot (FOV = how wide the camera sees) | 10-77 deg | ultimate | read camera track | B01 2.5 | no |
| Full freeze of a body only while the camera is elsewhere (guess) | Welt 151 f, Saber 206 | ultimate | T5 vs shots | B01 2.4.5 | no |
| Camera shake length | 0.13-0.98 s (8-59 f) | ultimate | cue length | B01 2.5 | no |
| Hand-set camera per character: body, tilt up, push in | no number | skill, ultimate | eyes only | B04 Z15 | no |
| Formal character: end on a symmetrical frame | none | ultimate | eyes only | B04 | no |
| Fix faces from the shot's camera; narrow them for low angles | none | close-ups | eyes only | B05, B03 | no |
| Scale a hand or foot toward the camera (recipes cannot yet) | none | close-ups | eyes only | B03 | no |
| Finisher gesture: slow, stop, turn, draw, sheathe | 50 f or less | ultimate end | count f | B04 | no |

## Rules for EFFECTS

| Rule | Numbers | Moves | Script check | Source | Tested here |
|---|---|---|---|---|---|
| Big effects on contact frames only, body visible otherwise | no number | attacks | effect start vs hit f | B04 Z13 | no |
| Hair and cloth fire with the arm, settle after | 26 to 8 to 4 deg per f at +0, +6, +11 f | attacks | spring-bone capture | B01 R7 | no |
| Target shake along the blow | 12 f (6-9 very light), strength 0.1 (unit unstated) | all hits | read feedback | B06 | no |
| Camera kick: turn only, peak at once, swing back and forth to 0 | 2 deg; strong 3; huge 4-5; 9-12 f, finisher 12-18 | melee | curve peak and length | B06 | no |
| No camera kick on gun basics | 1 kick in 45 hits | ranged | feedback | B06 | no |
| Hit stop grows along a chain, then eases back | finisher 2.5-3 times the first; freeze 6-9 f, ease 6 f (ease is a guess) | all | feedback | B05, B06, B02 | no |
| Reaction side follows the swing; knock-ups only on finishers | 4 kinds: left/right, light/heavy | hits | move's hit list | B06 | no |
| Every hit lists: hit frame, reaction, shake, stop, camera | all five | attacks | missing field fails | B06 | no |
| Cut into hit clips fast | 3 f (others 6) | hits | blend value | B06 | no |
| Offset several targets' reactions | a few f (no number) | area hits | start frames differ | B03 | no |

## Presets and formulas

- Ready recipes (JSON, all pass lint, none seen on a model): `results/B04-example/B04_SlashSheathe.json` (1.8 s heavy with sheathe), `results/B05-scripts/B05AfterHitHeavy.json` (weight after the hit, 2.13 s), `results/B06-scripts/B06HitLeft.json` (light hit, 1.1 s; `mirror` for the right side). The Genshin closing-pose heavy `B02ClosingPose` exists only as text in `results/B02-genshin-impact.md` section 5.2.
- Add a closing pose to any recipe: 12 f after follow-through move `Hips_pos` 0.10-0.15 m back and turn `Hips` 5-6 deg more (`out`); hold 24 f with 0.5-1 deg drift on spine, chest, neck, head (`inout`); home 36-46 f, head 6 f early, arms 2-4 f late.
- Hit push for any reaction: flinch head and chest by f5-6, pushed pose at f27 with `out`, hold to f36, home by f60-63.
- Attack chain used by HSR: idle, ready clip, ready loop, attack, idle.
- Face emotion names (WW): angry, sad, happy, serious, eyes closed, smile eyes closed, surprised, speechless, afraid, sorry, contempt, half-closed smile, threatening. Blink off on closed eyes.

## Scripts worth adopting

All under `docs/research/animation/results/`.

| Path | Does | Runs as is? | Plug-in |
|---|---|---|---|
| `B01-scripts/b01_tables.py` (with `godot_res.py`) | idle, strike, start/end, hit and freeze tables | report says yes, from repo root with `python3 -I` | new check after `move.sh try`; adapt to judge one clip |
| `B01-scripts/keyposes.py`, `measure.py` | per-frame speeds, moving fingers | not stated | diagnosis |
| `B03-scripts/bend_frames.py <char> <clip> <joint>` | elbow and knee bend per frame | usage given | bend-budget check |
| `B05-scripts/speeds.py <lint_recipe.py> <recipe>` | movement per phase | usage given | recipe check |
| `B06-scripts/curve_check.py <recipe> [channel]` | share of travel every 3 f | edit its `sys.path` line | hit-push check |

## What to change or delete in today's skill (`animate-moves/SKILL.md`)

- Freeze piece (`from 1.9, to 1.92, hold 0.7`): replace with a slow drift, for example `from 1.9, to 2.0, speed 0.14` (about 0.71 s). My arithmetic, untested; check the drift is visible but small.
- "Strike keys closer than 0.08 s apart: it flickers": 0.08 s is 4.8 f, which forbids the measured 4 f strike (0.067 s). Lower to 0.065 s after one look.
- "Attacks start on the idle clip": allow a ready pose as the start (HSR does). Keep "end on idle".
- Add: the ending move, the lunge-at-contact rule, the style-card choice, face handling for blend-shape faces.
- Lint suggestion (B03): warn on held `LowerArm` x below -110.

## Conflicts and doubts

- Heavy weapon opening: Genshin 24 vs 12.5 and PGR 21 vs 9 (twice as late); WW 11 for all, only the finisher later (25). Two games against one. Use later contact for greatswords.
- Hit stop: ours 6-20 f full freeze. Genshin 2-6 f (slow to 1%), WW 2-10 f (5%), PGR none on light hits. Those players must keep control; in turn-based, ours may be right. Needs a side-by-side look.
- Hit reaction peak: HSR speed peaks f1-3; motion-quality digest has jolt f4, peak f10. Speed peak and furthest point differ; both can hold.
- Basic length: skill says 1.2-2.0 s; HSR attack clips are 1.95-2.9 s including walk home; motion-quality total 1.33 s. Owner's pace budget decides.
- Hold: motion-quality says SR holds 19 (basic), 3-4 (light, heavy) f; B01 finds 13-39 f in four heroes and 1-4 in two. Method and heroes differ.
- Rest ratio: Genshin 2.6, WW and our A03 1.8. Keep 1.8.
- HI3's 90 and 140 deg fixes come from a journalist; the 110 deg budget is B03's judgement.
- ZZZ "12-20 f per swing" is one promo article; unclear what a swing includes.
- How studios animate: PGR and ZZZ hand-posed; Genshin and WW recorded actors then fixed by hand; HSR unknown.

## Not used

- Developer history, team sizes, engines, rigging software: no rule follows.
- Mocap studio details, puppet villain: we cannot record actors; the puppet is one special case.
- Corrective shapes at 90/140 deg: hand sculpting per model, not a Haiku job.
- Dodge windows, poise bars, interrupt ranks, evade timings: gameplay, not our combat.
- Idle actions, second idle, entrance and victory lengths: outside the current move set (PGR: idle 3.35 s, victory 5.7 s if needed).
- Zenless and HI3 frame-by-frame breakdowns: the reports have none.
