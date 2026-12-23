# Digest: ultimates and camera

`Fxx` = `docs/research/animation/results/Fxx-*.md` (scripts in `Fxx-scripts/`). `10`, `11`, `12` = `docs/research/results/` (older, 2026-12-14: parts may be built since, check code first). `W` = `docs/plans/welt-ultimate-cinematography.md`. `f` = frame at 60 per second (60f = 1 s). "SR" = Star Rail.

Words: **shot** = one camera placement and its one move; **cut** = instant jump to a new shot; **FOV** = lens angle in degrees, up-down (small = zoomed); **roll** = tilted horizon; **hit-stop** = short freeze on contact; **impact frame** = a few black-and-white frames; **kime** = frozen strong pose after the hit; **ease** = how speed changes; **size** = screen heights a 1.7 m body would fill (8 eyes, 4 face, 2 chest, 0.9 full body).

## Top 10

1. **One clock, one sheet** (F05). Every camera, effect, sound and hit names a beat (`"impact-4"`). Today 4 clocks drift: the body ends up 16f late.
2. **The ultimate body is mostly still** (F01): still 32-63% of the time, fast only 10-35%, one big hit at about 85%, held afterwards.
3. **Few shots, one move each** (F02): 4-5 shots per 7-8 s, median 87f, never under 30f. Each cut changes a lot.
4. **Long lens on faces** (F02): FOV 10-17, camera 1.0-1.8 m. Ours use 24-34 and fail the lint.
5. **Fixed layer order around a hit** (F04): dim, travel blur, hit-stop, then impact frame OR flash, then blur and speed lines. Never both frame and flash.
6. **Clear the stage** (12, F01): HUD hidden (98 of 98 SR heroes), arena hidden till about 80%, enemies at 0.2 speed for about 1 s on the last hit.
7. **Cheat for the camera** (F03): fist or weapon bone x1.3-1.45, chest turned 20-40 deg to lens, boss shrunk, enemies moved back.
8. **Small model picks, script resolves and checks** (F05, F02): only beats, offsets and names from fixed lists; linters exit 1 on a break.
9. **Hit weight** (10): pure white flash (ours was 60%), victim jitters during hit-stop, one capped shake budget.
10. **Radial blur at contact** sells travel (F04). Not built.

## Rules for MOVES (battle camera)

The camera and effects here are battle code, shared by all moves, not per recipe.

| Instruction | Numbers | Moves | Script check | Source | Tested on ours |
|---|---|---|---|---|---|
| Hit-stop by tier | light 6f, heavy 12f, crit 16f, kill 20f | all attacks | feedback.tres value | 10 §1.1, F04 | in game |
| Keep hit-stop short so it does not eat the reaction | ≤24f | attacks | yes | 10 §1.1 | no |
| Shake the victim, not the attacker, during the freeze | 0.02 / 0.05 / 0.07 m light/heavy/crit, fading | hits | eyes | 10 §7 | scratch only |
| One shake budget (shake = stored value squared, capped at 1) | add 0.2 / 0.45 / 0.6 / 0.75; drains 1.5 per s | hits | yes | 10 §1.2 (guess) | no |
| Flash the body pure white | alpha 1.0 heavy up, 0.8 light; hold 4f fade 8f | hits | yes | 10 §4, F04 | scratch only |
| No impact frame or screen flash on light hits | - | light | yes | 10 §2.3, F04 | no |
| Multi-hit: light tier on middle hits, big only on last | - | multi-hit | yes | 10 §1.1, F04 | no |
| Knockback the victim | 0.15 / 0.5 / 0.8 / 1.2 m over 10-20f | hit reactions | eyes | 10 §7 (guess) | no |
| Radial blur at contact when the move travels | 9f, 8 samples, length ≤0.1, centred on target | basic, heavy | frame diff | F04 | shader only |
| Cheats: only chest/head turn and fist/weapon scale | 20-40 deg; x1.3-1.45, camera within 6 m | all | B07/B08 scripts in F03 | F03 R5, R6, R17 | no |
| Weapon stays off the camera line | ≥30 deg (10 deg shows 17%) | all | angle script (to write) | F03 R12 | no |

## Rules for ULTIMATE

| Instruction | Numbers | Script check | Source | Tested on ours |
|---|---|---|---|---|
| Five beats in order; big hit late | ~85% of length | beat times | F01 | no |
| Fast motion is a small share | 10-35%; main burst at 59-92%; hands 10-17.5 m/s | F01 `segments.py` | F01 | no |
| Change pose or position only on a cut | 0 visible jumps | pose diff at cuts | F01 R5 | no |
| Ready pose still | ≤1 deg per frame, 60-165f | yes | F01 | no |
| Hold the aftermath | 1-3 s; end freeze 106-196f | yes | F01 | no |
| Shot length | aim 55-100f, face 53-160f, never <30 or >200 | `lint_camera.py` C1 | F02 R2, R3 | lint |
| Each cut changes something big | turn ≥30 deg, or size ≥1.7x, or jump ≥5 m | C4 | F02 R7 | lint |
| Do not cross the hero-target line | 0 crossings | C5 | F02 R8 | lint |
| Lens by size | >2 screens: FOV ≤20 (eyes 12-15); wide 43-53, no zoom | C2, C6 | F02 | lint |
| Ease out after a cut; speed up into the next | 40-85% of travel in first quarter; or hold 20-30f then move | `ease_fit.py` | F02 R10, R11 | no |
| Roll | 0 on straight close-ups, 10-17 moving; Welt lens shot 30-40 (owner) | C3 | F02, W | lint |
| Face never hidden, stays in the middle 4:3 | - | eyes | F02 R17 | no |
| Hero solo shots; hero plus targets for impact | Welt solo 0.35-0.65 of clip | layer list | F03 R3 | no |
| Switch cheats only at a cut, flash or wipe | 0 visible frames | cheat frame = cut frame | F03 R2 | no |
| Hide part by scale; shrink boss; move enemies | 0.001; 0.5-0.8 (bosses 0.2-0.3); 1-5 m | restore check | F03 R8-R10 | no |
| Key light turns with the camera in close-ups | - | eyes | F03 R13 | no |
| Enemy-only slow motion on last hit | 0.2 speed, 60f real (≈1 s) | yes | 12, F04 | scratch |
| No body-only freeze inside a cinematic; a hold stops all tracks | - | resolver | F05 | model |
| Every "on" has an "off"; skip runs fast, never seeks | - | resolver | F05 | no |
| Sound within 1 frame of picture | limits: 45 ms early, 125 ms late | `sync_check.py` | F05 | yes (script) |
| Sounds over 1 s live on the sheet; stop on end or skip | fade 6-12f | yes | F05 | no |
| Full version first use, short after, setting for always full | short ≈2 s | - | F01 R13, 12 §4 | no |
| Skip must still apply every result | - | test | 12 §4 | no |

## Rules for EFFECTS (0 = contact frame)

| Instruction | Numbers | Script check | Source | Tested on ours |
|---|---|---|---|---|
| Dim and colour drain come first | dim to 0.3 over 12-15f (scene light 0.35) | order | F04, 12 | no |
| Travel blur ends by the hit | starts -7 to -11 | yes | F04 | no |
| Impact frame OR one flash | 4f; heavy only by per-move flag, crit/kill/ult | yes | F04, 10 | ink shader exists |
| Then blur and speed lines | blur 9f, lines 11f; alpha 0.3 hit, 0.5 ult; 70-80 lines | yes | F04 | lines in game |
| Ultimate big blow: blur and colour split wrap the hit | from -5..-22 to +30..40 | yes | F04 | no |
| Flash safety | starts ≥20f apart, ≤3 in 60f, soft alpha ≤0.5 | `flash_check_frames.py` | F04, 10 | limiter in game |
| No full-screen saturated red | R/(R+G+B) <0.8 | flash script | F04 | no |
| Stripes cover little | <25% of screen or ≤4f (our 110 lines: 27%) | `paper_lines_cover.py` | F04 | yes |
| Effects follow game time, flash gap real time | - | code | F04 | no |
| Screen-reading effects: one shader, or BackBufferCopy | - | code | F04 | scratch |
| HUD stays unsplit | split below HUD layer (ours on layer 3 splits it) | capture | F04 | found |
| Warm up new shaders at load (first draw stalls) | 1 hidden draw | - | 10 §2.4 | scratch |
| Additive glow strokes: hot colour to white core | Welt #FF1E8A | eyes | W | no |
| Arena contrast | warm light behind vs cool hero | eyes | W | no |

## Shot vocabulary

Placement is "centre, inside 4:3" unless said. Angle: 0 front, 90 side, 180 behind.

| Name | Angle, height | Distance / size | FOV | Move | Length | Use, placement | Src |
|---|---|---|---|---|---|---|---|
| Face opener | 0-45, eye | 1.0-1.8 m | 10-17 → 20-50 | hold 20-30f, zoom out | 55-160f | start | F02 |
| Eyes push | dead front | 2.1→0.9 m | 13→12 | push | ~55f | before strike | F02 |
| Low reveal | 30; camera 0.1-0.7 m, looks up 17-24 | 0.9→0.35 size; 5.8→18.6 m | 50-51 | fast pull back, ease out | 70-80f | power up | F02 |
| High power | looks down 35-40 | 3.6→8.7 m | 43.6-77 | pull back/up | ~75f | scale | F02 |
| Bird orbit | 20 m up | wide | ~51 | orbit 131 deg | 165f | build-up | F02 |
| Full body whip | tilt 16 | 2.1 m, size 0.94 | 46-51 | whip 79 deg in 4f | ~200f | change subject | F02 |
| Shoulder strike | 150→120, 1.6 m high, roll 12→8 | medium, aim halfway to target | 45 | orbit, ease out | 95f | the blow | F02 |
| Impact reverse | from target, hero side, 1.3 m high | medium | 34→40 | pull back | 70f | hit result | F02 |
| Far still | any | ≥20 m | 43-53 | almost none | ~140f | body moves big | F01 |
| Splash card | 2D frontal art | medium-full | - | slide, 2D | 60-117f | first beat; title right third; blurred dark battle behind | W, F01 |
| Ready / target pick | behind, very low | thighs up | - | still | until input | hero left third, right two thirds open | W |
| Lens thrust | low, pitched up, roll 30-40 | close | - | hard cut in | ~60f | weapon at lens, body diagonal low-left to up-right, dark void | W |
| Effect centre | straight | medium to wide | - | zoom in, then still | 60-120f | symmetrical sphere or slash, void | W |
| Calm face | eye, 3/4, slightly left | chest up | - | still | ~60f | after blast, lenses flare | W |
| Return pull-back | 3/4 front-left | medium | - | pull back and pan | ~60f | hero left half, enemies right | W |

## Beat templates

**A. Full, 6.0 s (F01)**, seconds / frames: ready pose or card 0-0.6 (0-36); long-lens close-up, one small gesture under 5 m/s 0.6-1.5 (36-90); far nearly-still build-up 1.5-3.9 (90-234); one fast strike 10-60f, torso leads 3.9-4.8 (234-288); big hit, kime, targets 0.2x 4.8-5.3 (288-317); pull back, hold, blend to idle 5.3-6.0 (317-360).

**B. Short, 2.0 s (F01)**, linted not watched, `F01-scripts/F01UltShort.json`: f0 base; f18 crouch 18 cm; hold to 48; f52 hips forward 20 cm, down to 26 cm; f53 spine; f54 arm strikes, front foot 40 cm ahead (hit); f55-56 head; f59 follow-through; 59-84 kime; 84-120 back.

**C. Game takeover, 6.0 s (12 §1.6, guess):** HUD out, bars, duck, dim 0-0.3; face cut-in, name, voice 0.3-1.3; wipe, arena gone 1.3-1.6; wind-up 1.6-3.6; big hit, targets 0.2x 3.6-4.6; hold 4.6-5.4; return, music up 5.4-6.0.

**D. Camera for a sword ultimate, 6 s (F02, lint pass, not played)**, `F02-scripts/example_sword_ult.json`: face 0-60; low reveal 60-140; eyes 140-195; shoulder strike 195-290 (blow f225); impact reverse 290-360.

**E. Cheats, 6 s Saber (F03):** 0-90 low, HUD and arena off, sword hidden till f20; f90 face, near 0.05; f150 front thrust, wrist x1.35 f180-186, back by 200; f210 wipe to wide, arena back, boss x0.3, team 2 m back, slash hit f270; 270-330 enemies 0.2x; f330 flash cut to battle camera, restore all.

**F. Welt sheet, 11.65 s (F05, `F05-scripts/F05_WeltSheet.json`)**, start frames: windup 0, card 60 (sound at card-9), gather 117, surge 200, hole 267 (hit 1), slash 436, vision 486, scar 519, release 621, impact 639 (hit 2), return 684, end 699.

**G. Owner's demo, Welt (W)**, demo seconds (game = +0.85): 0 card; 1 target pick; 3 hard cut lens thrust; 4 zoom to black sphere; 5 warp streaks, colour fringe, blackout; 6 violet disc, diagonal slash, short freeze; 7 calm face; 8 pull back, arena fades in; 9 line across enemies, shatter; 10 fade.

**H. SR data (12 §1.1):** hide HUD and arena at 0; enemies+hero 0-0.35, hero only 0.35-0.65, enemies +2 m at 0.59, arena back 0.60; hits 0.10 and 0.91; enemies 0.2x at 0.91.

## Presets and formulas

- **Camera distance** = 1.7 / (2 × tan(FOV/2) × size).
- **Face nose swell** by FOV: 9.8 +4%, 15 +7%, 20 +9%, 26 +13%, 34 +17%, 51 +30% (F02).
- **Shot list line** (F02, 60 keys/s; converter makes our `CameraMove`):
```json
{"name":"face","frames":60,"anchor":"ACTOR","look_at":"ACTOR","from_head":true,"size_start":4.0,"size_end":2.6,"fov_start":14,"fov_end":20,"angle":25,"height":0.02,"look_height":0.0,"roll":0,"hold":30,"ease":"SINE_IN_OUT"}
```
  No ease-in exists: use a hold, then `SINE_IN_OUT`. The loader rejects FOV under 10.
- **Ultimate last hit** (F04): start HUD off, dim 12f, drain closes 12f; cut-in (≈2 s) ends near -120; -15 blur+split; 0 hit-stop 16f + impact frame; 4 flash, lines 0.5, enemies 0.2x for 60f; blur off ~35; ≥24 white-out allowed; ~64 drain opens 12f, dim back 60f, HUD back.
- **Crit/kill hit** (F04): -10 blur 0.08; 0 hit-stop 16f + impact frame; 4 body flash 4+8, lines 11f, blur 0.1 for 9f; next flash ≥ f24.
- **Screen shader:** `F04-scripts/godot_test/f04_screen.gdshader` (blur, drain, dim, invert, flash). **Stencil impact frame:** 10 Appendix A (solid fighter shapes).
- **Bone cheat:** `skeleton.set_bone_pose_scale(skeleton.find_bone("Wrist_R"), Vector3.ONE*1.4)` (F03).
- **Missing to build** (F03, F05): bone-scale channel in recipes, timed character scale, per-shot who-is-drawn list, move-enemies cue, one playhead, beat names on cues.

## Scripts worth adopting

| Path (under `docs/research/animation/results/`) | Does | Runs? | Plugs into |
|---|---|---|---|
| `F02-scripts/lint_camera.py <moves.tres>` (run with `python3 -I`) | 6 camera rules, exit 1 | yes; 4 of 27 moves fail | `verify.sh` |
| `F02-scripts/shotlist_to_move.py in.json out.tres` | shot list to camera file | yes, unplayed | ultimate skill |
| `F05-scripts/resolve_sheet.py sheet.json` | resolves beats, exit 1 on errors | yes | sheet linter |
| `F05-scripts/sync_check.py` (needs ffprobe) | picture/sound drift | yes | new check |
| `F04-scripts/flash_check_frames.py` (numpy, Pillow) | flash safety on captured frames | yes, rough | capture check |
| `F04-scripts/paper_lines_cover.py` | stripe area | yes | check |
| `F01-scripts/segments.py`, `shots.py`, `beats.py` | hold/slow/fast shares of clips | need `GAMEBOY_REPO` | ultimate timing check |
| `tools/anim/lint_recipe.py --moment ultimate` (ours) | pose faults | yes | short ultimates |

## What to change or delete in today's skill (`animate-moves`)

- `references/timing.md` ultimate row (8.0 s, strike 1 frame): replace with a pointer to the ultimate skill. Strikes there last 10-60f (F01).
- `SKILL.md` moment list includes `ultimate`: keep only the body recipe there and link the ultimate skill for camera, effects, sound.
- "Strike keys closer than 0.08 s flicker": allow 1-2f offsets between different body parts (F01 short recipe passes the linter; unwatched).
- Keep "effects and hit timing are battle code", but point to the effects skill.
- Nothing in this group contradicts its move lengths.

## Conflicts and doubts

- **Roll (biggest):** F02 measured never above 17 deg (14 SR shots, lint C3). Owner's demo wants 30-40. Owner wins for that shot: add a per-shot override to C3.
- **Length:** `docs/art/target.md` 5.5-6.5 s skippable; SR footage 10.4-14.75 s; ours 5.8-11.65; Welt agreed ~11.4. Owner decides.
- **Opening:** F02 says 3D face; W and F01 show a 2D card first. Card, then face (F02 measured after the card).
- **Face FOV:** F02 ≤20 (measured) beats F03's example ~30 and 11/12's 24-30.
- **Flash + impact frame:** 10 gives both on crit; F04 says one (safety). Follow F04.
- **Hit times:** our clip hit marks are 1.0-4.4 s earlier than footage big hits (F01). Unresolved.
- **Skip:** art target wants it; SR has none (12).
- **SR radial blur:** ability data shows it in 5% of ultimates, yet all 4 studied timelines use it (F04).
- **Unmeasured guesses:** shake, knockback, victim jitter and impact-frame length (10); beat order "hips, chest 1f, head 2f" (F01); all of 11's and 12's shot numbers.
- **Whip-pan on basics** (11) is untested against "camera barely moves". Owner judges.

## Not used

- Phantom Camera addon (11): already rejected.
- Framing-vs-HUD test (11 §2.4): battle camera, not moves or ultimates; still worth a task.
- Dolly zoom (11): no measured use.
- Godot code recipes for wipe, bars, ducking (12 §3): build work, read there.
- Genshin, Granblue, Persona timings (12): wiki-only.
- F01 study of per-hero footage times and F05 research citations: evidence, not rules.
- Video-to-beats shell script (12 §1.7): handy for the owner, not a skill rule.
