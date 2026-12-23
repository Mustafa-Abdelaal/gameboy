# F02: camera work in ultimates and finishers

Research date: 2026-12-23. Every web page in the source list was opened on that date (some through a stored copy). Every test was run on that date in a scratch folder, on this repo's `main` at commit `d77c3d5`. No Godot was run: the camera files were read with Python. All frame counts are at **60 frames per second** (1 frame = 1/60 second) unless a line says "at 30". The scripts are in [`F02-scripts/`](F02-scripts/).

## 1. Read this first

1. **The answer:** an anime ultimate's camera is a string of short shots, each **about 1 to 1.7 seconds** (55 to 100 frames) with **one camera move**: Star Rail's main ultimate camera is **4 or 5 shots in 7 to 8 seconds**, so a 6-second ultimate needs about 4 shots and an 11-second one about 7. It **opens on a close-up of the hero's face from the front with a long lens** (field of view 10° to 17°) that widens during the shot, then **alternates close and wide shots**. Every cut changes the picture a lot (the view turns 30° or more, or the shot size changes 1.7 times or more), and **no cut ever crosses the line** between the hero and the target. Wide shots use a field of view of about 45° to 53° and barely zoom. These numbers come from measuring all 14 shots of the three Star Rail ultimate cameras already in this repo.
2. **How sure:** sure about the numbers, because I measured Star Rail's own camera files frame by frame (Archer, Mydei, Saber). Fairly sure the patterns are general, because film rules (the 180° and 30° rules, shot lengths in action films) and a 2025 talk on a similar game's special moves say the same things. Not sure about anything I could not measure: no Star Rail developer has explained these choices in public that I could find, and three ultimates is a small sample.
3. **Try this first:** change our face close-up `ult_face` (used by Saber and Mydei, and `archer_ult_face` for Archer) from a field of view of 24° to 26° to **14° opening, widening to 20°**, with the camera about 1.6 to 1.8 m from the face. At 26° the nose draws 12.5% bigger than the face around it; at Star Rail's 15° only 6.8% (test T2). Two numbers per file, nothing else changes.

**How to read the marks**

- **verified**: I read the original source, or I measured it myself (tests T1 to T5, section 8).
- **reported**: somebody else says so, including this project's earlier reports when I did not redo their work.
- **guess**: my judgement. Test it before you trust it.

## 2. Findings

### 2.1 Words you need

| Word | Meaning |
|---|---|
| Shot | Everything the camera shows between two cuts. |
| Cut | The picture jumps instantly from one camera position to another. |
| Field of view (FOV) | How much the camera sees, as an angle. **In this report it is always the vertical angle (top to bottom)**, which is what Godot's `Camera3D.fov`, Star Rail's baked tracks and our `CameraKey.fov` use. Small number = zoomed in. |
| Long lens, telephoto | A small field of view (here 20° or less). Seen from far away, so faces keep their shape and the background looks close and flat. |
| Wide lens | A big field of view (here 45° or more). Near things look big, far things small: depth and speed feel stronger. |
| Focal length (mm) | The film-camera way of saying the same thing. With a 24 mm-tall picture: 15° ≈ 90 mm, 25° ≈ 54 mm, 51° ≈ 25 mm. |
| Zoom | The field of view changes while the camera stays put. |
| Push in / pull back (dolly) | The camera itself moves closer or further. |
| Orbit | The camera travels around the subject in a circle. |
| Whip pan | The camera spins very fast, so the picture smears, and stops on a new subject. |
| Roll, dutch angle | The picture tilts sideways. |
| Close-up, full shot, wide shot | How big the subject is on screen. Here measured as **screen heights**: how many times a 1.7 m body would fill the screen top to bottom. 4 = the face fills most of the screen; 0.9 = the whole body just fits; 0.3 or less = a wide shot. |
| The line (180° rule) | An imaginary line from the hero to the target. If every camera stays on one side of it, the hero is always on the same side of the screen and the viewer never loses track of who is where. |
| 30° rule | Two shots of the same subject in a row should differ by at least 30° of camera angle, or the cut looks like a mistake (a "jump cut"). |
| Ease in, ease out | Ease out: fast at the start, slowing to a stop. Ease in: slow at the start, speeding up. |
| Track (`CameraTrack`) | A camera recorded frame by frame. This repo has Star Rail's ultimate cameras baked into tracks: `content/presentation/camera/tracks/`. |
| Move (`CameraMove`) | Our hand-made camera: a few keys (positions measured from a unit), played between them with an ease. `content/presentation/camera/moves/`. |

### 2.2 What Star Rail's ultimate cameras do (tests T1, T3)

The repo holds Star Rail's own ultimate cameras for three heroes, baked from the game's `*_Skill03_Camera.anim` files by `tools/anim/hsr_camera_bake.py`: Archer (8.12 s), Mydei (8.05 s) and Saber (7.15 s). This is the **main camera clip**, played with the hero's body clip. In real footage the whole ultimate runs longer, 10.4 to 14.75 s: a 1 to 2.75 s wind-up or name card comes before it, and effect-driven shots and the aftermath come after it (F01, from the project's footage timing [P2]). **reported** for the footage. I measured every shot (T1). The battle plays only the start of each (Archer to 2.0 s, Mydei to 5.33 s minus a skipped stretch, Saber to 3.1 s) because later shots show Star Rail scenery, enemies and effects our arena lacks (`game/battle/README.md`), so I mark which shots our game plays. **verified** (measured)

| Hero, shot | Frames | Seconds | Plays in our game | What it shows | FOV start → end (°) | Camera to hero | Moves |
|---|---|---|---|---|---|---|---|
| Archer 1 | 0-52 | 0.88 | yes | Face, straight in front, eye height | 9.8 → 18.5 (zoom out) | 1.0 → 1.4 m | small pull back, speeding up |
| Archer 2 | 53-121 | 1.15 | yes | Whole body, camera on the floor looking up 17° to 20° | 51.3 | 5.8 → 18.6 m | fast pull back, slowing (ease out) |
| Archer 3 | 122-287 | 2.77 | no | Hero hidden; bird's-eye view 20 m up, circling 131° | 51.3 | far | orbit, up to 93 m/s |
| Archer 4 | 288-486 | 3.32 | no | Hero full body (0.94 screens), tilted 16°, then a whip pan away (79° in 4 frames) | 46.1 → 51.3 | 2.1 m, then away | whip pan, then drift |
| Mydei 1 | 0-157 | 2.63 | yes | Face from 42° to the side, looking up 24°, pulling out to a wide shot | 16.6 → 52.7 (zoom out) | 1.6 → 15.7 m | slow start, speeding up |
| Mydei 2 | 158-228 | 1.18 | no (skipped) | Looks away from the hero (scenery) | 52.7 → 68.6 | — | ease out |
| Mydei 3 | 229-327 | 1.65 | yes | Face close-up, still | 15.2 | 0.9 m (from the throne) | nearly still |
| Mydei 4 | 328-361 | 0.57 | no | High wide shot away from the hero, tilted 10° | 43.6 | — | still |
| Mydei 5 | 362-482 | 2.02 | no | Fast move, then still, tilted 14° | 51.0 | — | ease out |
| Saber 1 | 0-62 | 1.05 | yes | Face from above (looking down 35°), tilted 13°, held, then a snap zoom out | 13.7 → 43.7 | 1.5 → 2.4 m | still for 0.5 s, then fast |
| Saber 2 | 63-137 | 1.25 | yes | Whole body from high above (looking down 40°), very wide lens, tilted 14° | 77.3 → 76.3 | 3.6 → 8.7 m | fast pull back and up, slowing |
| Saber 3 | 138-194 | 0.95 | yes | Eyes, dead straight in front, no tilt | 13.7 → 12.4 | 2.1 → 0.9 m | push in, slowing |
| Saber 4 | 195-295 | 1.68 | no | Flies far away (30 → 128 m) | 51.3 | — | straight, fast |
| Saber 5 | 296-428 | 2.22 | no | Very far, coming back | 51.3 | — | ease out |

The patterns, all **verified** (measured on these 14 shots and 11 cuts):

- **Count and length.** 4 or 5 shots per main camera clip. Shots last 34 to 199 frames; the median is **87 frames (1.45 s)**. The shots our game plays last 53 to 158 frames (median 69).
- **The opening is always the hero's face, from the front, with a long lens that widens.** All three start between 9.8° and 16.6° (about 82 to 140 mm) from 1.0 to 1.6 m away, within 42° of straight in front, and end the shot at 18.5° to 52.7°. Opening shots last 53, 63 and 158 frames.
- **Close-ups use long lenses, wide shots use about 25 mm.** The five close-ups (the body would fill 3.4 to 10 screens) all start at 9.8° to 16.6°. The wide shots sit at 43.6° to 52.7° (25 to 30 mm) and barely zoom (Archer 4 widens 5°); 51.3° (25 mm) is the usual one. Only two shots go wider (68.6° and 77.3°), both looking steeply down or flying away.
- **Sizes alternate.** Close, wide, close, wide: Saber is face → whole body from above → eyes; Mydei is face pulling out to wide → (skipped) → face; Archer is face → wide from the floor.
- **Every cut changes the picture a lot.** Across the 11 cuts the view turns 13° to 159° (median 47°). The five cuts that turn less than 30° all change the shot size 1.77 to 4.1 times, or move the camera 7.5 m or more to a new subject.
- **No cut crosses the line.** In all 11 cuts the camera stays on the same side of the hero (the model's −x side after the import mirror) or moves onto the line itself; none goes from one side to the other.
- **The hero is seen from the front.** Every shot that shows the hero comes from within 0° to 71° of straight in front. Our battle camera sits behind the hero, so an ultimate turns the camera round to face the hero.
- **One move per shot, and cuts happen on movement.** Each shot does one thing: pull back (5 shots), push in (1), orbit (1), whip pan (1), hold still (2), hold then go (1), or fly through the scenery (3). After a cut the camera usually starts fast and slows down (40% to 85% of its travel in the first quarter of the shot: Archer 2, Mydei 2, Saber 2, 3 and 5). Going into a cut it speeds up (Mydei 1 does 44% of its travel in its last quarter, Saber 1 95%).
- **Close-ups barely move, or make one short push; wide shots fly.** Archer 1 and Mydei 3 drift at 0.7 and 0.2 m/s at most. Saber 3 pushes in 1.2 m, starting at 6 m/s and slowing; Saber 1 snaps out at the end (up to 6.3° of field of view per frame). The wide hero shots peak at 14 to 30 m/s; shots without the hero fly faster (Archer's bird's-eye orbit 93 m/s, up to 180 m/s).
- **Height and tilt.** The reveal of the hero is low (Archer 2: camera 0.1 to 0.7 m above the floor, looking up 17° to 20°; Mydei 1 starts looking up 24°). The power shots from above look down 35° to 40° (Saber 1 and 2). Straight front close-ups have no roll; tilted shots lean 10° to 17°, never more than **17.2°**.
- **Whip pan.** Archer 4 holds the hero, then spins 7°, 23°, 28°, 20° in four frames (79°) to the other side of the scene.
- **Star Rail's ultimates also show the enemies and the world** (6 of 14 shots look away from the hero or hide him). Our arena lacks that scenery, which is why the battle stops or skips the tracks there and uses our own target shot (`ult_impact`).

### 2.3 What the film rules and other makers say

- **The 180° rule.** Keep the camera on one side of the line between two characters so each stays on its own side of the screen; crossing it can disorient viewers and makes them worse at remembering where things are. Accepted ways to cross: an arcing camera move that carries the viewer across inside one shot, or a "buffer" shot on the line itself [S3]. **verified** (read). Star Rail never crosses at a cut and puts shots on the line instead (T1).
- **The 30° rule.** Successive shots of the same subject should differ by at least 30° of camera angle, or by a clear change of lens (the "20 mm / 30 degree rule"); otherwise the cut reads as a jump cut [S4]. **verified** (read). Star Rail's small-angle cuts all make a big size change instead (T1).
- **Shot lengths in films.** Across 160 Hollywood films the average shot fell from about 10 s in the 1930s to below 4 s after 2000; the shortest film average was *Rocky IV* at 2.2 s; action films pair short shots with lots of motion, and cuts pull the viewer's eyes to the screen centre [S1]. In a database of 22 annotated film clips, close shots mostly last 1 to 3 s, and most shots are static [S2]. **verified** (read). Star Rail's 1.45 s median is quicker than even action films, which fits a short burst of spectacle.
- **Long lens for characters, wide lens for depth and speed.** A Japanese layout lecture: a wide lens gives the feeling of "being there" and stronger depth, so action often uses wide or wide-looking pictures; characters sit better on telephoto (flat) backgrounds; Japanese anime often uses "wide in front, telephoto behind" (手前広角、奥望遠) [S5]. **verified** (read). Ichirō Itano told a young animator to use 28 mm instead of 35 mm and lower the eye line for speed (reported in this project's B11 [P3]). Star Rail does both: long lenses for faces, about 25 mm for action.
- **A similar game's special moves (CEDEC 2025, *Madoka Magica Magia Exedra*, cel-look 3D like ours).** Each special move is a 15-second film [S7]; they mix front, face close-up, side and back angles so it never gets dull; they move the camera from near to diagonally far and back for dynamism; they use quick camera moves often for punch; they shift the camera so arms and weapons never hide the face; they keep faces inside a 4:3 frame and all motion inside 16:9 so it works on every screen; and they plan in three steps: a written shot list, drawn storyboards, then a video storyboard of posed 3D models to check timing and framing [S6, S7]. **verified** (read the reports; the talk itself is reported).
- **Fighting games move the camera only in supers.** Arc System Works (Dragon Ball FighterZ): "the camera moves only during special-move cinematics" (B08 [P3]). CyberConnect2 (Naruto Storm) circles two fighters and spins the background on purpose in fast action (B07 [P3]). **reported**.
- **Game camera practice.** A beginners' talk on game cutscenes: avoid camera moves that are impossible in reality; a showy camera kills the subject's action; keep the camera moving until the end of the cut [S8]. John Nesky's game camera talk: field of view, pitch and distance should change together "like gears", or the subject seems to change size [S9]. **verified** (read the slides and a summary).
- **Engines author cameras as shots on a timeline.** Unreal's Sequencer has a Camera Cut track: each section is one camera, cuts are hard by default, blends are optional [S10]. Unity's Cinemachine treats a cut as a zero-length blend and offers ease in, ease out, linear and custom curves [S11]. **verified** (read the docs). Our `CameraMove` already works this way (section 5).

### 2.4 Our own cameras against these rules (test T4)

I wrote a checker (`lint_camera.py`) for six measurable rules (C1 to C6, section 3) and ran it on the three Star Rail tracks (all pass, as they should, since the limits come from them) and on all 27 of our hand-made moves. **verified** (run)

| Our file | What breaks | Why it matters |
|---|---|---|
| `ult_face.tres` (Saber, Mydei) and `archer_ult_face.tres` | Face close-up (2 to 2.7 screens) at FOV 26° → 24° (C6) | The nose draws 11% to 12.5% bigger than the face; Star Rail's 10° to 17° give 4% to 7% (T2). |
| `welt_ult_face.tres` | Face close-up (3 screens) at FOV 34° (C6) | Nose 17% bigger. |
| `welt_ult_low.tres` | Roll −36° to −34° (C3) | Twice Star Rail's largest tilt (17.2°). Our rig allows 40° (`max_total_roll_degrees`), so nothing stops it. |
| `opening.tres` | A cut that changes anchor | The checker cannot judge it; look by eye. |

Two small code facts found on the way (**verified**, read):

- **There is no ease-in.** `CameraShot.Ease` has LINEAR, QUAD_IN_OUT, CUBIC_OUT, EXPO_OUT, BACK_OUT, SINE_IN_OUT and SPRING. Two of Star Rail's three openers speed up into their cut, and the best copy of each needs an ease-in the game lacks (T3). Until one is added, use a "hold" key then SINE_IN_OUT (section 5).
- `CameraKey.validate()` rejects a field of view below 10°. Archer's opener uses 9.8°. Use 10° or allow 9.

## 3. Rules table

| Rule (instruction) | Numbers (frames at 60/s, degrees, metres) | Which moves | How to check | Source | Mark |
|---|---|---|---|---|---|
| R1. Plan the ultimate camera as a short film that fills the timeline exactly | The timeline's own length (ours run 5.8 to 11.65 s; the art target says 5.5 to 6.5 s, and Welt's agreed demo is about 11.4 s); Star Rail's main camera clips run 429 to 487 frames | Ultimates | Script: total frames of the shot list = the timeline's length | T1; [P2] | verified (Star Rail); reported (our targets) |
| R2. Choose the shot count from the length | About one shot per 1.45 s: 6 s → 4 or 5 shots, 11 s → 7 or 8 | Ultimates, finishers | Script: frames ÷ (cuts + 1) between 55 and 100 | T1 | verified (Star Rail's rate); guess (scaling to longer ultimates) |
| R3. Give every shot one clear length | Never under 30 frames (Star Rail's shortest is 34; its shortest hero shot 53); aim 55 to 100 (median 87); hero face shots 53 to 160; nothing over 200 | All cinematic shots | Script: `lint_camera.py` C1 | T1; [S1], [S2] | verified |
| R4. Open on the hero's face, from the front, with a long lens that widens | Start FOV 10 to 17; camera 1.0 to 1.8 m from the face; within 0 to 45° of straight in front; roll 0 (or 13° if looking down); widen to 20 to 50 by the cut; shot 55 to 160 frames | First shot of every ultimate | Script: C6 plus the shot list's first entry; eye: face not hidden by arms or weapon | T1; [S6] (face never hidden) | verified |
| R5. Shoot every face close-up with a long lens | FOV 20 or less when the body would fill more than 2 screens; 12 to 15 for eyes | Face and eye shots | Script: C6 | T1, T2 | verified (measured and calculated) |
| R6. Shoot wide shots at about 25 mm and do not zoom them | FOV 43 to 53 (51 is the default); 68 to 78 only for a steep top-down or fly-away shot | Wide, reveal and travel shots | Script: FOV per shot | T1 | verified |
| R7. Alternate close and wide shots | Each cut: the view turns 30° or more, OR the shot size changes 1.7 times or more (FOV or distance), OR the camera jumps 5 m or more to a new subject | Every cut | Script: C4 | T1; 30° rule [S4] | verified |
| R8. Never cross the hero-to-target line at a cut | Stay on the battle camera's side (`side` above 0) or exactly on the line; cross only inside one shot by an orbit | Every cut, and the return to the battle camera | Script: C5; eye for anchor changes | T1 (0 of 11 cuts cross); 180° rule [S3] | verified (Star Rail, rule); guess (battle side) |
| R9. Give each shot one move | One of: pull back, push in, orbit, hold, hold then go | Every shot | Eye: say the move in two words | T1; [S8] | verified |
| R10. Cut on movement: fast after a cut, slowing to rest | Ease out (EXPO_OUT, SPRING or CUBIC_OUT); 40% to 85% of the travel in the first quarter | Shots after a cut | Script: `ease_fit.py` on a recorded camera | T1, T3 | verified |
| R11. Speed up into a cut | Hold 20 to 30 frames, then move (3 keys), or an ease-in once one exists | The opening shot, any shot before a big cut | Eye | T1, T3 | verified |
| R12. Shoot the hero's reveal from low, power shots from high | Low: camera 0.1 to 0.7 m above the floor, looking up 17 to 24°; high: looking down 35 to 40° | Reveal after the face; a big wind-up | Script: pitch from the key; eye | T1 | verified |
| R13. Keep tilt small and only on dynamic shots | 0 on straight-on close-ups; 10 to 17 on high or moving shots; never more than 17 | All cinematic shots | Script: C3 | T1 | verified |
| R14. Switch subject inside a shot with a whip pan | About 80° in 4 frames (20 to 28° per frame), then hold | Hero to target in one shot | Script: view turn per frame | T1 (Archer 4) | verified |
| R15. Let close-ups barely move; let wide shots travel | Close-up: drift 0.7 m/s or less, or one short push of about 1 m that starts near 6 m/s and slows, or a snap zoom out of up to 6° of FOV per frame; wide hero shots: up to 30 m/s | All cinematic shots | Script: `shots.py` peak speed | T1 | verified |
| R16. Do not copy Star Rail shots of scenery or enemies we lack | End or skip a baked track before them (`end_frame`, `skips`) and use our own target shot | Baked Star Rail tracks | Eye: no empty or dark screen | T1; [P1] | verified |
| R17. Keep the face clear and inside the safe frame | The face never hidden by an arm or weapon; faces inside the central 4:3 if the game may run on narrow screens | All hero shots | Eye: a still of each shot's first and last frame | [S6], [S7] | reported |
| R18. Change pitch, distance and FOV together | When the camera rises or drops, adjust distance and FOV in the same key so the hero keeps its size | Moving shots | Eye | [S9] | reported |
| R19. Author the camera as a shot list, then convert it | One JSON entry per shot → `shotlist_to_move.py` → a `CameraMove` at fps 60 → run `lint_camera.py` | New ultimates | Script | T5 | verified (runs); not run in Godot |

## 4. Symptoms table

| What looks wrong | Likely cause | Fix |
|---|---|---|
| The face looks bloated, nose big, ears small | Close-up with a wide lens (FOV 24 or more) close to the face | FOV 12 to 17 and move the camera back to 1.5 to 2 m (R5) |
| The viewer loses track of where the hero and target are | A cut crossed the hero-to-target line | Put the next camera on the same side, or on the line (R8) |
| A cut looks like a glitch or a stutter | Two shots too alike: under 30° apart and almost the same size | Turn 30° or more, or change size 1.7 times or more (R7) |
| The ultimate feels long and slow | Shots over 3 s, or a shot that only drifts | 55 to 100 frames per shot, one clear move each (R3, R9) |
| The ultimate feels busy and confusing | Shots under 30 frames, or two moves in one shot | Merge shots; one move per shot (R3, R9) |
| The camera feels floaty after a cut | Ease in-out on a shot that starts at a cut | Start fast and settle: EXPO_OUT, SPRING or CUBIC_OUT (R10) |
| The camera stops dead right before a cut | An ease out going into the cut | Hold, then speed up into the cut (R11) |
| The hero looks small and weak in the reveal | Camera at eye height or above | Drop it to 0.1 to 0.7 m and look up 17 to 24° (R12) |
| The picture looks drunk or sick | Roll over 17°, or roll on a close-up | Cut roll to 10 to 17 on dynamic shots, 0 on close-ups (R13) |
| The screen goes empty or dark mid-ultimate | A baked Star Rail shot of scenery our arena lacks | End or skip the track there (R16) |
| The hero seems to grow or shrink while the camera rises | Pitch changed without distance and FOV | Change them together (R18) |

## 5. Data format to author it

**Use the format the battle already plays: a `CameraMove` at 60 keys per second.** `game/content_types/camera_move.gd` and `camera_key.gd` already hold everything a shot needs: the frame, who the camera is placed from (`anchor`) and looks at (`look_at`, `look_share`), its offset (`back`, `side`, `height`, `look_height`, with negative `back` = in front of the anchor), `fov`, `roll_degrees`, a straight or orbit path, an ease, and `from_head` for face shots. **Two keys on the same frame are a cut**; a first key after frame 0 glides from wherever the camera was. **verified** (read). For Star Rail's own cameras the battle already has `CameraTrack` (frame by frame) and plays it through `SkinData.clip_cameras` [P1].

A small AI should not write raw keys: a back/side/height offset is hard to imagine. So write a **shot list** (JSON, like the recipes), one entry per shot, in words a camera person uses, and let `F02-scripts/shotlist_to_move.py` turn it into the `.tres`:

```json
{"name": "1 face, zoom out", "frames": 60, "anchor": "ACTOR", "look_at": "ACTOR", "from_head": true,
 "size_start": 4.0, "size_end": 2.6, "fov_start": 14, "fov_end": 20, "angle": 25,
 "height": 0.02, "look_height": 0.0, "roll": 0, "hold": 30, "ease": "SINE_IN_OUT"}
```

| Field | Meaning |
|---|---|
| `frames` | Shot length (R3) |
| `anchor`, `look_at`, `look_share` | Who the camera is placed from and looks at: ACTOR, TARGET, TARGETS_CENTRE, ENEMIES_CENTRE, PARTY_CENTRE |
| `size_start`, `size_end` | Screen heights a 1.7 m body would fill: 8 eyes, 4 face, 2 chest, 0.9 full body, 0.3 wide, 0.1 very wide |
| `fov_start`, `fov_end` | Field of view (a zoom when they differ) |
| `angle`, `angle_end` | Degrees around the anchor: 0 straight in front (sees the face), 90 to the side, 180 behind. Positive = the battle camera's side (R8) |
| `height`, `height_end`, `look_height` | Camera height and aim height in metres, from the feet, or from the head with `from_head` |
| `roll`, `roll_end` | Tilt (R13) |
| `ease` | How the shot moves (R10, R11) |
| `hold` | Frames to stay still before moving (a "hold then go") |
| `orbit` | True: travel round the anchor instead of straight |

The script works out the distance from size and lens (distance = 1.7 / (2 tan(FOV/2) × size)), places each shot's first key on the frame where the previous shot ends (a cut) and writes `fps = 60`, `holds_camera = true`, `heroes_only = true`. Then run `lint_camera.py` on it. **verified** (both run; the result was not played in Godot).

## 6. Worked example: a 6-second sword ultimate in five shots

Built from the Star Rail patterns for a sword hero with the blow (contact) at frame 225. File: [`F02-scripts/example_sword_ult.json`](F02-scripts/example_sword_ult.json), converted to [`example_sword_ult.tres`](F02-scripts/example_sword_ult.tres); the checker passes it (two anchor-change cuts flagged for an eye check). **verified** that it converts and passes; **guess** that it looks good, because it has not been played in Godot.

| Shot | Frames | Camera | FOV | Move and ease | Copies |
|---|---|---|---|---|---|
| 1. Face | 0-60 | From the head, 25° to the battle side, eye height, 1.7 m away | 14 → 20 | Hold 30 frames, then zoom out with a small pull back (SINE_IN_OUT), speeding into the cut | Archer 1, Saber 1 |
| 2. Low reveal | 60-140 | Whole body (0.9 screens) from 30°, camera 0.35 m above the floor, aiming at 1.1 m | 50 | Pull back to 0.35 screens, fast then settling (EXPO_OUT) | Archer 2 |
| 3. Eyes | 140-195 | Dead straight in front, eye height, 1.1 → 0.9 m | 13 → 12 | Push in (CUBIC_OUT) | Saber 3 |
| 4. Strike | 195-290 | Behind the hero's shoulder at 150°, 1.6 m high, aiming halfway to the target; roll 12 → 8 | 45 | Orbit to 120°, fast then settling (EXPO_OUT); the blow lands at 225, 30 frames into the shot | Archer 4, our `ult_impact` |
| 5. Impact | 290-360 | From the target, on the hero's side, 1.3 m high; roll 6 → 3 | 34 → 40 | Small pull back (CUBIC_OUT), then the battle camera takes over | our `ult_impact` |

Key poses as the `.tres` holds them (frame, back, side, height, FOV, roll):

| Key | Frame | back | side | height | FOV | Roll | Note |
|---|---|---|---|---|---|---|---|
| 0 | 0 | −1.57 | 0.73 | 0.02 | 14 | 0 | shot 1 start (from the head) |
| 1 | 30 | −1.57 | 0.73 | 0.02 | 14 | 0 | hold ends |
| 2 | 60 | −1.68 | 0.78 | 0.02 | 20 | 0 | shot 1 end |
| 3 | 60 | −1.63 | 0.94 | 0.35 | 50 | 0 | cut: shot 2 start (from the feet) |
| 4 | 140 | −4.46 | 2.58 | 0.35 | 50 | 0 | shot 2 end |
| 5 | 140 | −1.07 | 0.00 | 0.03 | 13 | 0 | cut: shot 3 start, on the line |
| 6 | 195 | −0.90 | 0.00 | 0.03 | 12 | 0 | shot 3 end |
| 7 | 195 | 2.92 | 1.68 | 1.60 | 45 | 12 | cut: shot 4 start, behind the hero |
| 8 | 290 | 2.26 | 3.92 | 1.60 | 45 | 8 | shot 4 end (orbit) |
| 9 | 290 | 2.89 | 1.05 | 1.30 | 34 | 6 | cut: shot 5 start, anchored on the target |
| 10 | 360 | 3.12 | 1.14 | 1.30 | 40 | 3 | shot 5 end, then `return_shot` idle |

Every cut changes the size at least 2.5 times (shot 1 → 2: 2.6 → 0.9 screens; 2 → 3: 0.35 → 7; 3 → 4: 9 → 0.6; 4 → 5: anchor change, hero to target), and every key has `side` 0 or above, so nothing crosses the line.

## 7. What is unknown or disputed

- **Why Star Rail does it.** No HoYoverse developer talk or interview on ultimate camera work turned up in English, Chinese or Japanese searches; the interviews I read talk about combat design, not cameras. Every pattern here is measured, not explained.
- **Only the main camera clip was measured.** The shots before it (the name card) and after it (effect cameras such as Archer's sword volley and Saber's water strike, then the aftermath) are not in the baked tracks; F01 and the footage timing list what they show, but not their lenses.
- **Three ultimates is a small sample**, all from five-star heroes in the same game. Other Star Rail heroes, Genshin or Zenless Zone Zero may differ. More camera files exist in the owner's exports (`inbox/...`, not in the repo); running `shots.py` on more baked tracks would widen the sample.
- **Where the hero stands in later shots.** Archer's track carries the body's offset (Star Rail hides him 38.6 m below the floor in shot 3, and moves him 17.5 m back in shot 4), so his numbers are exact. Mydei's and Saber's tracks carry none, so "camera to hero" for their later shots assumes the hero stays at the start spot. Their played shots are close-ups and the README confirms what they show, so those are safe; the unplayed shots are marked "looks away" only.
- **Lens numbers depend on a 24 mm sensor**, the bake tool's assumption for Unity's physical camera. If Star Rail used another sensor height, the focal lengths in mm change; the fields of view in degrees do not, because the bake already converted them.
- **The "safe frame" rule (R17)** is from a mobile game that runs on phones and tablets. On a PC at 16:9 only, it may not matter.
- **Not run in Godot.** The worked example, the face distortion figures and the checker all work on numbers. Before trusting the example, play it in the battle and look at stills of each shot's first and last frame.
- **Our anchor-change cuts** (hero to target) cannot be checked by script without the live positions of both; the checker marks them for an eye check.

## 8. Tests

All in [`F02-scripts/`](F02-scripts/); each script says how to run it. They only read `.tres` text and run nothing from it.

| Test | Script | What it does | Result |
|---|---|---|---|
| T1 | `shots.py`, `cuts.py` | Measures every shot (frames, FOV, distance, height, side, pitch, travel, speed, roll, screen size) and every cut (view turn, size change, side of the line) of the three Star Rail ultimate tracks. Output: `shots.json` | Section 2.2 |
| T2 | `face_lens.py` | For a face filling 60% of the screen, how much bigger the nose tip draws (0.10 m nearer than the face centre) at each FOV | 9.8°: +4.3%; 15.2°: +6.8%; 20°: +9.2%; 26°: +12.5%; 34°: +17.2%; 51.3°: +30% |
| T3 | `ease_fit.py` | Can two keys and one of our eases copy each Star Rail shot's travel? | 7 of 12 moving shots within 15% of their travel with our eases (SPRING, EXPO_OUT, CUBIC_OUT, LINEAR); Mydei 1 needs an ease-in (QUAD_IN 11% vs 36% linear); Saber 1 and Mydei 5 need a third key (a hold) |
| T4 | `lint_camera.py` | Checks rules C1 to C6 (= R3, the FOV range, R13, R7, R8, R5) on tracks and moves | Star Rail tracks pass; 4 of our 27 moves break a rule (section 2.4) |
| T5 | `shotlist_to_move.py` | Converts the worked example's shot list into a `CameraMove` | 11 keys, 360 frames; passes T4 |

## 9. Sources

| Id | Source | Used for | Mark |
|---|---|---|---|
| S1 | Cutting, Brunick, DeLong, Iricinschi, Candan, "Quicker, faster, darker: Changes in Hollywood film over 75 years", *i-Perception* 2011: https://pmc.ncbi.nlm.nih.gov/articles/PMC3485803 | Average shot length 10 s → under 4 s; *Rocky IV* 2.2 s; action pairs short shots with motion; cuts pull the eyes to the centre | verified |
| S2 | Wu, Galvane, Lino, Christie, "Analyzing Elements of Style in Annotated Film Clips", WICED 2017: https://diglib7.eg.org/bitstream/handle/10.2312/wiced20171068/029-035.pdf | Close shots mostly 1 to 3 s; most shots static | verified |
| S3 | Wikipedia, "180-degree rule": https://en.wikipedia.org/wiki/180-degree_rule | The line, what crossing does, how to cross | verified (encyclopedia) |
| S4 | Wikipedia, "30-degree rule": https://en.wikipedia.org/wiki/30-degree_rule | 30° or a clear lens change between shots of one subject | verified (encyclopedia) |
| S5 | 笹木信作, レイアウトの歴史講座 handout (JANICA, 2017): https://janica.jp/course/perspective/history04_handout.pdf | Wide lens = "being there" and depth for action; telephoto suits characters; 手前広角、奥望遠 | verified |
| S6 | 4Gamer, CEDEC 2025 report on *魔法少女まどか☆マギカ Magia Exedra* special moves: https://www.4gamer.net/games/793/G079328/20250724051/ | Varied angles; near-to-far camera moves; face never hidden; 19.5:9 to 4:3 rules; written, drawn and video storyboards | verified (report of the talk) |
| S7 | GameMakers, same talk: https://gamemakers.jp/article/2025_08_05_113664/ | 15-second special moves; faces in 4:3, motion in 16:9; quick camera moves; video storyboard for tempo and length; camera made in Maya | verified (report of the talk) |
| S8 | GameMakers Scramble 2025, "はじめてのゲームカットシーン演出" slides: https://www.docswell.com/s/gamemakers/Z2QGPG-GameMakersScramble2025_ArchivesA4 | Shot size = distance + lens; avoid impossible camera moves; a showy camera kills the action; keep moving to the end of the cut | verified |
| S9 | Summary of John Nesky, "50 Game Camera Mistakes" (GDC 2014): https://matellion.blogspot.com/2016/08/50-common-game-camera-mistakes-and-how.html ; talk page https://gdcvault.com/play/1020460/50-Camera | Change pitch, distance and FOV together | reported (a fan summary; the talk video was not watched) |
| S10 | Epic Games, "Cinematic Camera Cut Track in Unreal Engine": https://dev.epicgames.com/documentation/en-us/unreal-engine/cinematic-camera-cut-track-in-unreal-engine | Shots as sections, hard cuts by default, optional blends | verified |
| S11 | Unity, Cinemachine "Blending between Virtual Cameras": https://docs.unity3d.com/Packages/com.unity.cinemachine@2.9/manual/CinemachineBlending.html | A cut is a zero-length blend; blend curve styles | verified |
| S12 | Bordwell, "Cognitive scientists 1, screenplay gurus 0" (2011): https://www.davidbordwell.net/blog/2011/06/09/cognitive-scientists-1-screenplay-gurus-0/ | Shots get shorter in the middle of acts (Cutting's act study) | verified (read; not used for a rule) |
| P1 | This repo: `content/presentation/camera/tracks/*.tres`, `moves/*.tres`, `camera_rig.tres`; `tools/anim/hsr_camera_bake.py`; `game/content_types/camera_move.gd`, `camera_key.gd`, `camera_shot.gd`, `camera_track.gd`, `camera_rig.gd`; `game/battle/README.md`; `content/presentation/timelines/*_ultimate.tres` | Star Rail camera data, our camera format and our moves | verified |
| P2 | This repo: `docs/research/results/12-ultimate-cinematics.md`; `docs/research/animation/results/F01-ultimate-structure.md`; `docs/research/results/hsr-ult-timing/*.json`; `docs/art/target.md` | Art target 5.5 to 6.5 s; Welt's agreed 11.4 s; whole ultimates 10.4 to 14.75 s in footage; Star Rail switches from hero-only to hero-plus-enemies; F01's opener numbers agree with T1 | reported |
| P3 | This repo: `docs/research/animation/results/B07-naruto-storm.md`, `B08-arc-system-works.md`, `B11-sakuga.md` | CyberConnect2 orbit and spun background; Arc System Works camera only in supers; Itano's 28 mm | reported |

Searched without a usable result: HoYoverse developer talks or interviews on Star Rail ultimate camera work (English, Chinese, Japanese); CyberConnect2 and Unite talks on special-move lens choices (the articles found cover effects, story or tools, not camera numbers).

**Related topics:** F01 (beat structure of an ultimate, which sets where the cuts fall; it measured the same tracks for body motion and found the same long-lens opener, and that pose changes sit on cuts), F03 (camera cheats: posing for one camera), F04 (screen effects), F05 (keeping camera, effects, music and voice in step), research 12 (the ultimate template and its cut-in), B11 (lens and speed in anime).
