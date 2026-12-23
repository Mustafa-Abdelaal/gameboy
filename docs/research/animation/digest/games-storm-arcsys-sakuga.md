# Digest: Naruto Storm, Arc System Works, Granblue, Persona, anime sakuga, action games (B07 to B12)

Frames (f) are at 60 a second. B07 to B12 are the reports in `../results/`; `R3` or `§2.9` is a rule or section inside one. **Nothing here was watched in a battle**, so "tested" means yes only where stated.

Words: **wind-up** = the pull back before a blow. **Wait** = the pause on that pose. **Strike** = the fast part up to contact. **Hold** = a pose kept still enough to read. **Hit-stop** = the game freezes both fighters when a blow lands. **Ease** = how speed changes between two key poses (`in` slow then fast, `out` fast then slow). **Recipe** = our JSON file of key poses. **Smear** = a stretched drawing that reads as speed. **Stepped** = poses that jump with nothing in between. **Telegraph** = an enemy's warning pose.

## Top 10

1. A style is mostly **timing around a short strike**. Keep the strike 3 to 6 f and change the wind-up, wait and hold (B07, B10, B11 §5.1, B12 R3).
2. Keep bodies smooth at 60 poses a second in every style. Thinning to stepped poses looks like lag (B08 R1, B09, B11 R2).
3. Stock captured strikes are the weak point: 24 to 50 degrees a frame and 8 to 34 f to speed up, against Star Rail's 81 to 120 and 0 to 4. Playing only the strike part at speed 3 gave 95 degrees a frame and 3 f (B12 M1, M2; not seen in engine).
4. The pose just before contact is the big jump, and the longest hold is just after contact. Arc System Works (Strive): quickest change is in the last two poses in 47 of 57 moves; longest hold 4 to 8 f (B08 M2).
5. A finishing pose sells "anime": follow-through ends 5 f after contact, the pose key 7 to 9 f later, still by contact+13, hold 20 f or more (B10 R-set).
6. Personality lives in poses, not tables. One timing table per move type, wind-up and wait x0.7 for fast characters, x1.6 for heavy ones, strike unchanged (B09).
7. From a camera near 6 m, a fist coming 0.6 m forward grows only 4 to 15%. Scale the hand 1.3 to 1.45 times on the strike (B07 T1; recipes cannot scale bones yet).
8. Effects carry speed: blur only when a hand moves over 0.105 body height in 1 f, shown 2 to 6 f, never on the hit (B07 T2).
9. Volleys: curve each path, flight 34 to 50 f, speed up (ease-in). Arrival goes from 8.5 to 21.5 pixels a frame (B11 T1).
10. **Launch, air hit and fly-away: these six reports have no timing for them either** (see below).

## Launch, air hit, fly-away

| Found | Numbers | Source |
|---|---|---|
| Sol's rising uppercut (Guilty Gear), his own body only | rise poses 4, 4 f; hit poses 3, 3, 8 f; then one pose per 2 f while falling | B08 §2, M5 |
| Air pose held while travel stays smooth | Sol back-dash: 2, 4, 5 f, then one pose up to 60 f | B08 R13 |
| Knockdown and get-up in Strive | middle pose hold 3 f | B08 table |
| Air moves: real take-off and landing clips, posed middle only | no counts | B09 F14 |
| Enemy jump attack: rise and fall take similar time (a mid-air pause was too hard to dodge) | no counts | B12 §2.3 |
| Keep jumps fully on screen | 0 f off screen | B12 R11 |

**No data:** launch height or speed, when the enemy leaves the ground, juggle (air hit) gap, air hit-stop, fly-away distance or speed, landing bounce. Keep the untested starting guess in `kinds-of-moves.md` (leap formula, 22 to 38 f up).

## Base timing (from `motion-quality.md`, report A03), used by the cards

| Move | wind-up reached | wait | strike | contact frame | hold | home | length |
|---|---|---|---|---|---|---|---|
| basic | 16 | 6 | 4 | 26 (0.43 s) | 15 | 26 | 80 (1.33 s) |
| light | 26 | 14 | 5 | 45 (0.75 s) | 28 | 39 | 127 (2.12 s) |
| heavy | 34 | 21 | 5 | 60 (1.00 s) | 36-40 | 40 | 158 (2.63 s) |

## Rules for MOVES

"Script?" names a check; "eyes" means eyes only.

| Rule | Numbers | Moves | Script? | Source | Tested on our game? |
|---|---|---|---|---|---|
| Keep the body smooth | 60 poses/s | all | held-frame count 0 | B11 R2, B08 R1 | yes (A07) |
| Make the strike short and sharp | speeds up 1-3 f (max 4), slows 2-6 f, peak ≥70 deg/f (floor is a guess) | attacks | `strike_scan.py` | B12 R1 | no |
| Stock clip: cut into wind-up, strike, rest; speed only the strike | strike = peak ±0.2-0.25 s at speed 3 (2.5-4); wind-up 0.8-1.0, hold 0.1-0.15 s; after strike hold 0.35-0.45 s | stock attacks | `speed_test.py`, then `strike_scan.py` | B12 R2 | no |
| Nearly still "loaded" moment before the burst | 7-15 f | basic, skills | `strike_scan.py` "quiet before" | B12 R3 | no |
| Hold after contact; do not drift home early | 18-40 f | attacks | body-still count | B12 R4 | no |
| Contact pose must show under hit-stop | on the hit frame | hits | frozen pose = hit mark pose | B11 R6 | yes (A07) |
| In a hold, body barely moves; hair and cloth still move | body <1 deg/f (B07: <0.05) | holds | script: body vs spring bones | B11 R3, B07 R6 | no |
| Fast/heavy character: scale wind-up and wait only | x0.7 / x1.0 / x1.6; heavy total x1.6-1.9 | all attacks | `retime_class.py` | B09 | lint only |
| Basic for a heavy-bodied character | x1.3-1.5 | basic | same | B09 | no |
| Small characters lunge further; same run speed and jump height | none | all | eyes | B09 F17 | no |
| Vary similar slashes between characters | 15-30 deg (guess) | attacks | angle compare | B09 | no |
| Turn the whole upper body toward the strike camera in the finishing pose | 35-40 deg; at most 12 deg in the back (back -11, neck and head -28) | basic, light | key angles | B10 | no |
| Arm swings lead with the upper arm | forearm 1 f later | punches | key times | B07 R10 | no |
| Turning to a target: hips and feet first | 6-10 f, chest 2 f later (guess) | dash, turn | eyes | B12 R6 | no |
| Never jump the picture to look fast | blends 0.15-0.25 s; 0.05 s only between pieces that meet | all | pop check | B12 R5 | yes (A09) |
| Air move: real take-off and landing, posed middle | - | air | join check | B09 | no |
| Hit reaction peaks early, then settles | peak f3, 0.9 by f7, 0.63 f10, 0.36 f14, 0.13 f20, rest f36 | hit_light | lint passes 0/0 | B08 `B08HitLv3.json` | lint only |
| Idle stays neutral, no raised weapon | - | idle | eyes | B12 R12 | no |
| Enemy warning changes the outline, then a sharp stance change | 30-60 f warning (guess), change 3-6 f | enemy attacks | black-shape strip | B12 R10, §5 | no |
| Swap eyes and mouth on the action | - | attacks | eyes | B07 R11 | no |
| Whole body stays in frame | 0 f out | all | capture check | B12 R11 | no |

## Rules for ULTIMATE

| Rule | Numbers | Script? | Source | Tested? |
|---|---|---|---|---|
| A skill cast: body "calls", the effect does the hit | call 18, wait 24, fling 28, settle 33, hold 80, home 110, end 116 f | lint | B10 `B10CallPose.json` (also for skills) | lint only |
| Move the camera and background during travel; cut away from long travel | - | eyes | B07, B10, B11 | no |
| Camera close to a volley needs its own shot | battle attack shot never closer than 5.4 m | `itano_paths.py` | B11 R21 | calculated |
| Impact frame only on crit, kill, ultimate last hit | 4 f | existing limiter | B11 R5 | yes |
| Hit-stop for big fighters' heavy blows | Versus 20-24 f, big counter 35 f | timeline | B09 | no (ours 16-20) |
| Flat effect cards must face the camera | - | eyes | B11 R11 | no |
| Finishing move in the clip is slow | top speed ≤ 1/4 of strike (12 vs 61 deg/f) | `measure.py` | B10 | curves only |

## Rules for EFFECTS

| Rule | Numbers | Which | Script? | Source | Tested? |
|---|---|---|---|---|---|
| Limb blur only when fast | hand/foot >0.105 body height per f; 2-6 f per strike; not on hits | strikes | per-frame speed | B07 R7, T2 | test only |
| Smear changes the outline and has one crisp straight edge | 1-2 f | strikes | eyes | B11 R10 | no |
| Afterimage or radial blur only at strike | 2-6 f (guess) | strikes | cue length | B10 | no |
| Step drawn effects (smoke, fire, sparks, debris); never body, trail, camera | 12/s (5 f) or 8/s (7-8 f) | effects | share changes on step frames | B11 R12, §2.9 sketch | no, not run |
| No computed motion blur on characters | off | all | settings read | B11 R9 | no |
| Big effects behind the fighter, small sparks in front | - | hits | eyes | B08 (reported) | no |
| Mix big and small sparks; strongest first frames | no counts | hits | eyes | B11 R13 | no |
| Focus lines on the hit point, short | 70 lines, 0.18 s, alpha 0.3 | hits | read `vfx.tres` | B11 R7 | yes |
| Volley: curve, stagger, speed up; no extra depth rule | 34-50 f flights; share of path = u²; hits spread ~13 f | projectiles | `itano_paths.py` | B11 R14-R16 | calculated, one shot |
| Shots toward the hero slow down (ease-out) | - | enemy shots | same | B11 R15 | one shot only |
| One big flash per volley; sparks on the rest | limiter gap >1/3 s | volleys | count requests | B11 R17 | yes (limiter) |
| No regular stripes or radial pulses over 3 a second | ≤3/s | all | limiter, eyes | B11 R8 | yes |
| Aim the casting hand at the target in code | - | casts | 3 target heights | B12 R15 | no |

## Style cards

Pick one card per move. "Base" is the table above. All cards: smooth body, start and end on idle. None is watched.

**Naruto Storm (CyberConnect2).** Feel: snappy brawler, big fist, drawn smoke. Basic: wind-up f12, held to f20, strike 3-4 f (contact f24), hold f24-36, follow f48, stance f84 (1.4 s). Hit hold 8-12 f is a guess; no official counts exist. Effects: same-colour stretched triangles as blur, drawn after-image, ink face lines, two-tone smoke and water, spinning background, circling camera (ultimate). Suits: ninjas, martial artists. Recipe: `B07_StormPunch` (report §5, not built).

**Guilty Gear / Dragon Ball FighterZ (Arc System Works).** Feel: pose, snap, pose. Strive holds: wind-up pose 2 f, hitting 2 f, after 3 f; longest 4-8 f just after contact. Ky's far slash: 34 f whole, hit about f12. The original is stepped; **we copy the timing, not the steps**: base basic with a one-key jump into contact and the longest hold after. Far bodies: enlarged fist, longer leg, attacker pushed about 1 m toward camera in depth. Big effects behind, per-character light. Suits: sharp duelists. Cutscene ultimates: 15 poses/s there.

**Granblue Versus / Relink (Cygames).** Feel: clean, readable, weighty. Versus: light startup 5 recover 6; heavy 9 (7-15) recover 18; heavy rest about 3x light. Relink first hit: fast 12, medium 17, heavy 25-27 f. Use base x0.7 / x1.0 / x1.6. Hit-stop 8, 10, 12, 14, 16 f by level. Weapon afterimage bent along the path, hand-keyed capes. Suits: knights, swords, mixed casts.

**Persona 5 / Metaphor (Atlus).** Feel: move, stop dead, show the pose. No frame data exists; numbers are ours. Basic: wind-up 16, wait 22, contact 26 `in`, follow 31, finishing pose 39 `inout`, hold to 60, home 84, end 90 (1.5 s); hold drift 0.6 deg back and head. Back and neck turn to camera. Free forearm bent about 95 deg (guess). Skill/summon: `B10CallPose`. Suits: cool, showy, casters. Recipe: `B10KimeBasic.json`.

**Anime sakuga heavy (Nakamura-like: still, then sudden).** Wind-up f23, held to f36-45, strike ~6 f, contact f49, follow f55, settle f69, finishing pose held to f90-96, home f128, end f144 (2.4 s). Hair and coat keep moving. Impact frame covers the hit. Suits: swordsmen, big single blows. Recipe: `B11SakugaHeavy.json` (lint 0/0). Anime counts: x2.5 gives our frames (on 2s = 5 f; on 3s = 8, 7, 7, 8).

**Itano missile circus.** Volley of 8, curved and twisting, 34-50 f flights, speeding up, 12 f trails (guess), one flash on the last hit. Suits: archers, mages, gunners.

**Kanada.** Uneven timing, flung limbs, black-and-white impact frames, angular lightning. No numbers. Belongs to a whole character, never one move.

**Bayonetta / Devil May Cry 5 / Final Fantasy XVI.** Feel: release in as few frames as possible, clear committed pose after. Strike speeds up in 1-3 f, peak ≥70 deg/f; loaded 7-15 f; hold 18-40 f. Bayonetta: flamboyant, dance and wrestling. DMC5: no skipped frames, real weight shifts. FFXVI: exaggerated warning, "cannot move" pose held after a lunge (to frame 48), reaction takes the swing's direction. None published strike counts.

**One Punch Man, Demon Slayer, JJK, FMAB, Attack on Titan.** Not covered by B07 to B12. Use the sakuga card and say so.

## Presets and formulas

- Recipes (lint clean, not watched): `B07_StormPunch` (B07 §5 inline); `B08-scripts/B08HitLv3.json` (hit reaction; passes light_hit and heavy_hit; report asks an R2 fix first); `B09-scripts/B09HeavyFast.json` (contact f33, length 115, freeze 12) and `B09HeavyBig.json` (contact f69, length 139, freeze 16-20); `B10-scripts/B10KimeBasic.json`, `B10CallPose.json`; `B11-scripts/B11SakugaHeavy.json`.
- B10 basic with a 6 f freeze is 1.60 s (96 f), exactly the budget.
- Stock-clip join for Gintoki's sword hit: B12 §5. Parts (source seconds): 0.35-0.8 hold 0.12; 0.8-1.25 speed 3 hold 0.4; 1.25-1.5. If the stop jolts, end the strike at 1.3.
- Projectile path (B11 §5.2): start 1.3 m up. First control point 1.5-4.5 m up, ±3 m sideways, 0.5-2 m toward camera, 0.5 m back. Second 0.5-2.5 m above target, ±2 m sideways, 1-3 m short. Spiral radius 0.3-0.8 m, 0.75-1.5 turns.

## Scripts worth adopting

Run with `python3 -I` from the repo root. "Ran" = the report ran it, not I.

| Path (under `results/`) | Does | Ran? | Plugs into |
|---|---|---|---|
| `B12-scripts/strike_scan.py` | strike speed, speed-up and slow-down f, quiet-before | ran | new check after `move.sh try` |
| `B12-scripts/speed_test.py` | predicts a join file's sharpness (ignores blends) | ran | before `try` |
| `B09-scripts/retime_class.py` | `A03Heavy.json out.json --contact 45 --strike 5 --factor 0.7 --name X`; heavy adds `--factor 1.6 --trim-hold 12` | ran | character speed class |
| `B10-scripts/measure.py` | timing of a recipe's curves | ran | recipe linter |
| `B11-scripts/itano_paths.py`, `itano_render.gd` | volley paths and pictures | ran | projectile effect |
| `B11-scripts/koma_table.py` | anime frames to ours | ran | reference only |
| `B08-scripts/switch_fade.py`, `depth_bias.py`, `bone_stretch.py`, `hitreact.py` | fade delay, depth push, bone stretch, hit reaction study | read README only | later |

## What to change or delete in today's `animate-moves`

- "Strike keys closer than 0.08 s: it flickers." 0.08 s is 4.8 f, but the good strikes are 3 to 5 f and contact can be a 1 f jump. Replace with a flicker check on the pictures.
- Add a stock-clip step: speed only the strike part (B12 R2). Today's proven formula does this only for a Star Rail clip.
- Add a "style" choice: the cards above, pasted as timing rows.
- Add a speed class per character (x0.7, x1.0, x1.6).
- Add moments for launch, air hit and fly-away once built; none exist.
- Battle code to report, not edit (B12 §2.9): hit side comes from positions, not the swing; three enemy skins use one clip for light and heavy hits.
- Recipes now support an ease word per key (B11 §2.9); remove any text saying otherwise.

## Conflicts and doubts

- **Hold after the hit (biggest).** B07: 8-12 f with a frozen body. B10: 20 f or more. B12: 18-40 f. `motion-quality.md`: 15/28/40 f with 1-2 deg drift and no whole-body freeze over 12 f. Better evidence: the Star Rail measured holds. Treat 8-12 as the Storm card only.
- Strike: B07 3-4 f against base 4/5/5. Small; follow base unless Storm is asked.
- `snap` on contact (B07, B08) against `motion-quality.md` "never snap for the player's strike". Keep that rule.
- Hit-stop: ours 6/12/16/20 f; Versus 8-16; Strive 11-15. No change without the owner's eye.
- Hit reaction: B08 36 f against Star Rail 62-137 f. Keep the long return.
- Heavy rest: Versus 3x light, base about 1.5x.
- Stepped bodies work in Slam Dunk and Sanzigen shows, with hand work on every cut. Not for bulk production.
- Both B10 recipes and all style cards are untested on a model. Persona battle use of finishing poses is the report's own reading.
- Arc System Works numbers are our measurements of their poses; the Storm and Persona ones are mostly guesses.

## Not used

- Maker histories, rig bone counts, physics group counts: background only.
- Cancels, parry and dodge windows: no input during our attacks.
- Itano "near 2x, far 4x" time rule: tested worse from our camera.
- Persona engine file notes, lip sync, menu style: not about moves.
- B08 win, entrance and fidget counts: outside these moves.
