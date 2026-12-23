# Digest: motion quality (A01 stiff/janky, A02 principles, A03 timing, A04 speed, A05 posing, A06 arcs/overlap/settle)

`f` = frames at 60 per second (6 f = 0.1 s). "Burst" = frames the fastest hand movement lasts. "Ease" = how speed changes between two keys (`out` starts fast, `in` ends fast). "Key" = a saved pose at a time. SR = Honkai: Star Rail clips. No person has judged any recipe.

## Top 10

1. The whole body must leave idle. In SR contact poses the feet are 0.69 hip heights apart (ours 0.32-0.42) and the chest swings 109 degrees from wind-up to contact (hand recipes: 1). (A05)
2. Keep hips, spine, chest and feet in every pose, then a real wind-up pose. These two matter most in A02's 128 mixes (likeness score +26 and +11 to +15). Good timing cannot save a flat move.
3. Strike 4 f (basic), 5 f (heavy), ease `in`. Never `snap` for the player's strike (82% of the move lands in one frame). Make a hit feel stronger with a longer wind-up, wait, freeze and hold, not a slower strike. (A03)
4. Parts must not start and stop together. Before contact: hips finish waiting 12 f early, torso 7-8, upper arm 5, forearm 4. (A06)
5. Never freeze the whole body at one instant. Come to rest spread over about 20 f; after the strike overshoot once, then creep. (A01, A06)
6. Fill the weapon trail's arc. A straight trail cuts the corner: 0.20 m at a 60 degree gap, 0.73 m at 120; our strikes turn 64-79 degrees per frame. (A04)
7. Freeze the pose at wind-up and at the end (hold 15/28/40 f), with 1-2 degrees drift, never dead still. (A03)
8. Make faults automatic fails: one-frame pops, sliding or floating feet, shake, repeated frames. All are measurable. (A01)
9. Run a numeric pose check on the recipe before rendering; small vision models cannot tell left from right (32-51%). (A05)
10. One special speed effect per move, on the biggest hit. Build order: trail fill, vanish dash + afterimages, stretch, smear. (A04)

## Stiff versus fluid (ranked)

| Viewer sees | Exact change |
|---|---|
| Only an arm moves; looks like a mannequin | Wind-up: hips turn 20-50, chest swing at least 40 degrees to contact, same direction as hips; feet 0.35 m+ apart; hips down 0.08 m+ |
| Arm drifts, no hit | Strike 4-5 f, ease `in`; wait 6/14/21 f before it |
| Everything moves as one block, then stops dead | Hips+feet keys 2 f early, spine/chest 1 f early; settle spread ~20 f |
| Every speed equal, floaty | Top hand speed at least 8x usual (real 5.5-21) |
| Hand teleports, strike invisible | Strike not under 4 f; hand step 0.35-0.60 m per frame; fill the trail |
| Freeze looks like a paused game | No whole-body freeze over 12 f; drift 1-2 degrees |
| Pose snaps back to idle | Home 26/39/40 f, `inout`; arm lags: upper arm +2 f, forearm +3, hand/head +4 |
| Feet skate or float | Planted toe moves under 0.04 m; height within 0.01 m |
| Knee pops on lunge | Standing leg at most 98% stretched |
| Every attack feels the same | Wind-up lengths differ by 10 f+ |
| Robotic straight hand path | Path bows 0.2-0.7 of its chord (hand); add a middle key |
| Mirrored arms | Left and right differ 15 degrees+ (two-handed grip excepted) |

## Rules for MOVES

Game column: yes = built and measured in our Godot (not judged by eye). no = desk or SR data.

| Rule | Numbers | Moves | Script check | Source | Tested |
|---|---|---|---|---|---|
| Strike short, ease `in` | L/H/F strike 4/5/5 f (ranges 3-5, 4-6, 4-6), never >8 | attacks | frames between wind-up and contact keys; burst | A03 3a | yes |
| Frame table | see Presets | attacks | key times vs table | A03 3a | yes |
| Clip length | 80/127/158 f; max with freeze 96/160/180 | attacks | length | A03, docs/art/target.md | yes |
| Ease set | wind-up `out`, wait `inout`, strike `in`, follow `out`, hold `inout`, home `inout` | attacks | read ease words | A03 | yes |
| Wind-up: arrive 80% with `out`, creep to 100% over 6-8 f; no two equal wind-up keys | | attacks | compare keys | A02 | no |
| Body leads | hips+feet -2 f, chest -1 f (minimum); richer: A06 12/7/5/4 f at end of wait; torso never peaks >2 f after hand | attacks | recipe key times only (not detectable on finished clips) | A03, A06 | yes (-2/-1) |
| Chest turns with hips, further | wind-up chest about 93 deg; contact-minus-windup >=40; hips >=15 in wind-up or contact | attacks | sum of Hips/Spine/Chest/UpperChest y | A05 | no |
| Feet wide, hips low | feet z difference >=0.35 m; Hips_pos y <= -0.08 at contact | attacks | recipe values | A05 | no |
| Shoulder tilt | sum of z >=8 at wind-up or contact | attacks | recipe | A05 | no |
| Face the target | chest turn + Neck y + Head y within 25 of 0 at contact | all attacks | recipe | A05 | no |
| Arm visible from camera | one forearm >=25% outside body outline | all | picture: whole arm/weapon outside body? (untested) | A05 | no |
| Elbow wind-up vs strike | ~85 deg [74-122] to ~170 [137-179]; reach 0.91 to 1.02 head heights | attacks | joint angle | A02 | no |
| One follow-through overshoot | 10-15% past, settle key 10-15 f later `inout`; second swing <2 deg; `over` only on follow segment >=10 f, never contact (guess) | attacks | key count/values | A06 | no |
| Follow-through | arm 1/2-3/4 of strike angle, torso ~0.3; stab 5-15 deg | attacks | angle ratio | A01, A03, A06 | partly |
| Hold drifts | 1-2 deg when hold >12 f; use an ease word (else drifts ~4 deg extra) | attacks | difference of hold keys | A03 | yes |
| Upper arm on fastest frame | 25-60 deg; warn <20 or 80, fail <10 or 108 | attacks | lint (exists) | A03 | yes |
| Smooth arcs | off-plane <=2.5%; bend spike <=26 deg hand, <=20 tip; check the built clip | attacks | new script | A06 | no |
| Light hit reaction | jolt at f4 `snap`, chest max 44, head 48 at f10, still 12 f, back by f32-45; chest overshoot <=2, head once 10-18 | hit_light | peak frames/angles | A02, A03, A06 | no |
| Heavy hit reaction | chest 55/head 44 by f4, chest 75 head 77 at f17, hips 15% lower, <8 deg at f69, rest f128; A03: jolt f5, still 22, home ~100 | hit_heavy | same | A02, A03 | no |
| No torso bounce on hits | overshoot 1-3 deg; hips 0 | hits | overshoot | A02, A06 | no |
| Wide hit/sink poses | heavy hit feet 0.67 vs light 0.40 hip heights, hips turn 59, height 0.89 | hits | recipe | A05 | no |
| Idle | chest ~1 deg [1-3], head 1 [0.5-2.4], 120-140 f; turned: hips 34, chest 40, head 10, feet 0.46 | idle | still-moment lint; recipe | A02, A05 | no |
| Loop seam | pose within 1 deg and 0.01 m; speed within 0.15 deg/frame (check missing) | idle | first vs last frame | A01 | no |
| Feet | standing toe slide >0.04 m while >0.2 m/s; float/sink >0.01 m | all | script | A01 | no |
| Pop | step >8 deg and >7.5x neighbours (3 f each side); hard fail >41 deg outside strike | all but burst | script | A01 | measured on planted faults |
| Shake, repeats | >10% of frames turn back; whole body moves <0.02 deg while mid-motion | all | script | A01 | same |
| Spinning the long way | 12 f window turns 200 deg more than net change | all | script | A01 | same |
| Joint limits | elbow 145 (never >5 back), thigh back <25, foot up <30, twist back 35, neck 75, side bend 25, wrist 60 | all | lint / pose check | A05 | no |
| Balance | hold weight within 10 cm of feet; end hips within 0.1 m of start | all | script | A01, A05 | no |
| Real clips joined | never re-time the strike; cut wait/hold/return; keep 10 f around hit at 1x (guess); 6-7 f blend into the attack, not inside the wind-up | from clips | speed field near hit | A01, A03 | no |
| Jumps | air time for 0.10/0.25/0.50/1.00 m: 17/27/38/54 f; landing hips drop 5-15 cm in 3-6 f, rise 10-20 | jump moves | hip curve | A01 | no |

## Rules for ULTIMATE

These reports barely cover ultimates. Only these:

| Rule | Numbers | Moves | Script check | Source | Tested |
|---|---|---|---|---|---|
| Finisher timing | wind-up 34 f, wait 21, strike 5, contact ~60, follow 12, hold 40, home 40 | final blow | key times | A03 | yes |
| Ultimate freeze on hit | 16 f (game value 8 at 30 fps); multi-hit: early 6, last 12; hits 12-24 f apart, >=8, last gap 1.5-2x | ult hits | timeline | A03 | no |
| Radial blur on first frame after a camera cut | 12 samples, strength 0.12, clear circle 0.18 screen heights | ult | eyes | A04 | no |
| Impact frame only on crit/kill/ult | 4 f, one per 0.34 s, <=3 flashes/s | ult | timeline | A04 | built |

## Rules for EFFECTS

| Rule | Numbers | Moves | Script check | Source | Tested |
|---|---|---|---|---|---|
| Fill trail arc around upper-arm pivot | a point every 12 deg when gap >30, skip >170; max_samples 24 to 40 (guess) | weapon swings | trail distance from arc | A04 2.5 | patch run in scratch copy; wiring lines NOT run; not in repo today |
| Trail ends after contact, not on it | trail_off 1 sheet frame later (1/30 s) (guess) | swings | timeline | A04 | no |
| Trail lifetime | SR 9 / 18 / 23-24 f; ours 0.16 s (~10 f) | swings | value | A04 | no |
| Hit stop per tier | existing 6/12/16/20/16 f | hits | feedback.tres | A03 | in game |
| Shake the target sideways, decaying | amplitude: none given | hits | eyes | A01 | no |
| One special speed effect | biggest hit only (trail not counted) | all | count cues | A04 | no |
| Loose parts lag | hair 6 f [0-13], cloth 2, +1 per link; damping 0.4-0.5; swing period 26-41 f, calm 25-70 | all | measure | A06, A02 (hair 4) | no |
| Stretch limb 1.2x for 1 frame | `set_bone_skin_scale` Vector3(1,1.2,1); axis Y mannequin, X SR models; one BoneSpaceAdjuster3D per skeleton; fist 1.1-1.3x if pointing at camera (guess) | fast swings | eyes | A04 | mechanism yes; MISSING in game |
| Smear shader | side-on only, swing >75 deg/frame or hand >0.70 m, 1 f before contact; angle x0.7; cull margin 2.0; looks like feathers from behind | rare | speed | A04 2.7 | prototype; MISSING |
| Afterimages | 3 copies every 2-3 f, gone in 12 f (guess); copy bone poses, don't bake mesh (0.06 vs 6 ms) | dash | cue | A04 | prototype; MISSING |
| Vanish dash | hold take-off >=6 f; f0 puff, hide, clear trail; f1 move and `reset()` springs; show f4-6 in landing pose; reset >=1 f before showing | dash | timeline order | A04 | partly (reset tested); MISSING |
| Teleport in one clip | pose smoother melts a jump on a new clip's first frame: keep wind-up and jump in one clip | dash | | A04 | yes |
| No motion blur | | all | | A04 | n/a |

## Presets and formulas

**Frame table (A03; light / heavy / finisher, recommended values).** wind-up 16/26/34; wait 6/14/21; strike 4/5/5; contact at 26/45/60; follow 7/9/12; hold 15/28/36-40; home 26/39/40; tail 6.
Key times (f): stand 0; wind-up end 16/26/34; wait end 22/40/55; contact 26/45/60; follow 33/54/72; hold end 48/82/112; home 74/121/152; end 80/127/158.
Enemy version (game speeds the clip up to 2.2x, `fit_clip`; calculated, not watched): wind-up 18, wait 53, contact 62, follow 70, hold end 84, home 110, end 116; wind-up >=37 f before the hit mark.

**A06 slash keys (f, contact 37):** hips wind-up 20, wait 24, contact 35, far 41, settled 52, hold end 66, home 98. Upper arm 23/32/37/41 (15% past)/56/70/102. Hand 23/31/37/40/51/71/104.

**Two-frame snap (A04 section 5):** add in-between at contact-1 = 62% of the way, ease `hold` on it and on contact. Hand step 0.58 to 0.79 m. Lint gives 2 expected warnings. Use only for a special move.

**Soft knee (A01):** reach d, leg length L, s=0.02 m: if d > L-s use L - s + s*(1-exp(-(d-(L-s))/s)). Knee pop 9.2 to 2.9 deg.

**Full recipes:** A01 section 5.4 (slash_staggered); A02 section 5 (SlashTwelve, contact arm f37 body f36); A03 section 5 (A03Heavy; lint and qa pass); A04 section 5 (A04Snap; built); A05 section 5.4 (overhead_chop_B; pose score 3/6 to 6/6; never rendered); A06 section 5.1.

**Pose check six signs (A05):** feet >=0.40 hip heights; outline overlap with idle <=0.68; chest swing >=25; hip turn >=10; tilt >=4; body moved >=0.18. 5-6 good, 4 look, <=3 dull. Broken: weight >10 cm outside feet, spine twist >90, neck >95, side bend >60, elbow >150, knee >145, elbow >8 wrong way.

**Repair steps for a dull pose (A05):** widen feet; hips 20-35 in wind-up, 10-20 the other way at contact; back same sign (<=35); z 4-5 per spine bone; head cancels; follow-through 30-50% past contact turn; if forearms hidden, mirror (swap L_/R_, flip y, z, and pos x).

## Scripts worth adopting

The research scripts are **not in the repository**; fetch or rewrite them.

| Script | Does | Runs as is? | Plug into |
|---|---|---|---|
| A01 fault_test.py | pop, spin, slide, float, shake, repeat tests | tested on planted faults | `qa_library.gd` / `move.sh try` |
| A05 pose_check.py `recipe <json> <model> <windup s> <contact s> <hold s>` | pose score (needs numpy, scipy, Pillow) | report ran it; 2 of 12 studio clips falsely broken | `move.sh try`, before render |
| A04 check_jumps.gd | frame-to-frame jumps | report ran it | qa; measure drawn frames for sped-up enemies |
| A06 measure.py, arc_tests.py, secondary.py, hits.py | start/rest order, overshoot, arcs (procedure in A06 5.3; held = <0.5 deg/frame for 6 f) | Python, outside Godot | new check |
| A04 trail patch (section 2.5) | arc fill | wiring unrun | `game/battle/weapon_trail.gd`, `combatant_view.gd` |
| Existing: `lint_recipe.py` | strike, hold, pop, limit checks | yes | add: strike keys 4-6 f, leads, chest/feet/face rules |

## What to change or delete in today's skill

- SKILL.md "strike keys closer than 0.08 s flicker": wrong for 4-5 f (0.067-0.083 s). Say "4 f (0.067 s) minimum".
- rules.md and timing.md strike "basic 8 (3-16), light 4, heavy 3": use 4/5/5. Old numbers measure the biggest swing in whole clips.
- symptoms.md "strike key 0.07 s, `in` or `snap`" and timing.md: drop `snap` for player strikes.
- timing.md wind-up and wait (0.35-0.45 s, 0.08-0.15 s): use the per-tier table.
- rules.md lines 34-36 (offset only if it looks like a doll): make offsets always on.
- rules.md "over does about 10%" overshoot (guess) and docs/pipeline/authoring-animations.md `over` on the strike key: move to the follow-through.
- posing.md "hips and shoulders turn opposite ways, weight on one leg": wrong for attacks (measured same way, weight between wide feet). Keep for idle/victory only (3-8 deg).
- symptoms.md doll fix "Hand keys 0.03 s later": move the body earlier instead; the weapon hand settles early.
- rules.md "Still means still: idle, stun loop, victory": add that attack holds drift. Do not apply "still" to an idle (it breathes ~1 deg).
- Real-clip imports: `import_clip.gd` saves 30 fps unless `--fps 60`. Never remove frames. (motion_smoothing curve type: manual advises linear over cubic; test first.)
- Add: feet and chest rules, pose check, never ask the model left/right from a picture.

## Conflicts and doubts

- **Strike length:** A03 4/5 f (Godot sweep + 59 SR strikes, 5 median) vs skill 8/4/3 vs A01 free clips 7 vs A02 slightly preferring 5-6 (defers to A03). Follow A03.
- **Part order:** A01 peaks spread 2-4 f; A03 -2/-1; A06 12/7/5/4. A06 has most data on start/stop; A03 is Godot-tested. Use -2/-1 minimum.
- **Hand last** (A01, hand +12 f) vs A06 (74 strikes: weapon hand rests before upper arm/forearm). Follow A06.
- **Overshoot:** skill 5-10%; A02 <=15% of last turn, max 4 deg; A06 upper arm 25 deg [8-37] in about half. Unsettled: start at 10-15%.
- **Follow-through:** A01/A03 arm 0.5-0.75; A06 upper 0.55, forearm 1.0, torso 0.3.
- **Holds:** drift 1-2 deg (A01/A03) vs SR chest 2-9 deg, hand 2-7 cm over 20-33 f (A02).
- **Hold length:** A03 15/28/40 vs SR measured 19 (basic), 3-4 (light, heavy). A03's are longer by choice.
- **Hit reaction start:** A02 displaced at f0; A03 jolt f4-5; timing.md f4.
- SR's hit mark lands 3 f after the fastest frame; ours puts it on contact. Not compared.
- Opinion or guess: A03 wind-up/hold ranges and 2/1 offsets, most A04 limits, `over` use, A05 limits (set from our own clips).
- Several repaired slashes exist, none judged. Owner should pick one as template.

## Not used

- A01 AI video judge (found 1 of 6 planted faults): not usable as a gate.
- A01 wrist-twist helper, arm-penetration fixes: rigging work.
- A02 physics/smear and 125% poses: untested, or breaks joints.
- A03 speed-percent curve and sweep table: the 4-5 f rule covers it.
- A04 SR track counts, Godot Trail3D (straight strip): no action.
- A05 camera visibility table: stage work (arm aimed at the enemy shows 31%, out to own right 96%).
