# F06: Turning a reference video into timing data

Researched and tested on 2026-12-23 against commit `d77c3d5`. Every outside page was opened on that date (some through a stored copy; its date is in the source list). Every test ran on that date on a 4-core cloud Linux machine with no graphics card: ffmpeg 6.1.1, OpenCV 5.1.0, PySceneDetect 0.7.4, MediaPipe 1.5.0 (Pose Landmarker "heavy"). Test footage: the ten renders in `tools/motion_test/` (our own game, Star Rail models and clips, 1280x720, 30 frames a second, played 4 times slower). Scripts and every number quoted are in [`F06-scripts/`](F06-scripts/).

**Every frame number is at 60 frames per second unless the line says "video frame".** For the test clips, 1 video frame = 0.5 game frames at 60 (30 frames a second, 4 times slower: 60 ÷ 30 × 0.25).

## 1. Read this first

1. **The answer:** an agent can read beats and camera moves off a video reliably with three cheap measurements and one look: (a) take the camera out of the picture first, (b) find the contact frame as the first frame where the picture brightens (the hit flash) or the camera and body both stop after a fast burst, (c) find cuts with a detector, then **look at a 5-frame strip of every candidate** before believing it. Poses are read **by eye** from frame strips, not from a pose tracker: off-the-shelf body trackers lose the raised arm in exactly the strike frames that matter.
2. **How sure:** high for contact frames, hit-stop length and camera moves (tested against the game's own data: all 6 hits in 4 clips found within half a frame). Medium for cuts (3 of 3 found only after the look step; tested on a built test video, not on real Star Rail footage). Low for anything about real downloaded footage: no Star Rail video is in the repo, so none was tested.
3. **Try first:** on the Welt ultimate demo video the owner already has, run `cut_finder.py` and `flow_split.py` + `beats.py` from `F06-scripts/` and compare the cuts with the hand-made beat sheet in `docs/plans/welt-ultimate-demo-match.md` (cuts at 2.48, 3.20, 3.45, 6.25, 7.57, 9.55 s). That tells you in ten minutes whether the scripts hold up on real footage.

## 2. Findings

### Words used here

| Word | Meaning |
|---|---|
| Beat | One stage of a move with a start and end frame: wind-up, strike, contact, hold, recovery, return |
| Contact frame | The frame the blow lands |
| Hit-stop (hit freeze) | Both bodies stop for a few frames at the contact |
| Cut | The picture jumps to another camera shot in one frame |
| Impact frame | One to a few full-screen white, black or colour-negative frames at a big hit. Not a cut: the picture comes back |
| Dissolve | One shot fades into the next over several frames |
| Optical flow | For every pixel, how far it moved since the last frame |
| Camera move | The part of the motion that the whole background shares: shift (pan), zoom (push-in or pull-out) and turn (roll) |
| Pose tracker | A model that marks joints (shoulders, elbows, wrists, hips...) on each frame. MediaPipe Pose marks 33 points [S1] |
| Contact sheet / strip | Many frames tiled into one picture with their frame numbers printed, so an agent can look at them at once |

### 2.1 First rule: measure the data, not the video, when you have the data

Our Star Rail heroes' clips are exported as animation data, with hit marks (`content/clip_marks/*.tres`). Reading those is exact. A video is only needed for what the data does not hold: camera work, cuts, effects, screen flashes and the timing of cinematics (the Welt demo match is the example). If a move exists as data, measure the data (C01 and B01 scripts do this). **verified** (the data exists; the tests below use it as the answer key)

### 2.2 Know the frame rate and speed before counting anything

- `ffprobe` gives the frame rate and, with `-count_frames`, the true number of frames. **verified**
- A video can claim 60 frames a second while every other frame is a copy. ffmpeg's `mpdecimate` filter removes near-copies: our 30 fps clip re-saved at 60 fps went from 558 frames to 280, while the original 30 fps clip lost none. So the real rate was 30. **verified** (test run)
- Convert with: **game frame at 60 = (video frame − first frame of the move) × 60 ÷ video fps × playback speed.** Playback speed is 0.25 for our slowed exam clips, 1 for ordinary footage. **verified** (all tests below use it)

### 2.3 Take the camera out before measuring motion

- Plain "how much did the picture change" is useless during a move: in the Mydei basic clip the whole-frame change jumped to 29 (0-255 scale) when the follow camera swung, and the planted 55° spine snap in clip 01 made no visible bump in it. **verified** (`motion_curve.py`, clips 01 and 07)
- `flow_split.py` fits one camera move (shift, zoom, turn) to tracked corner points with RANSAC (a fit that ignores the minority of points that move differently, here the character), then subtracts it from the optical flow. What is left is the character's own motion. **verified**
- On a test video with known push-in, pan, roll and shake laid over real game footage, the camera estimate was off by **0.2 px shift, 0.02 % zoom and 0.01° turn per frame on average** (worst frame 3.4 px, when the hero's own motion was largest). **verified** (`make_camera_test.py`, `test-output/cam_*.tsv`)
- Limits: this models a flat 2D camera. A camera that circles the hero (orbit) shows as a pan plus parallax (near things move more than far ones), and when the hero fills most of the picture the fit locks onto the hero. Read those shots by eye. **guess** (not tested)

### 2.4 Contact frame and hit-stop: found to within half a frame

The tested rule: **contact = the first frame whose mean brightness rises by more than 4 (0-255) in one frame**, which is the hit flash; when there is no flash, the first frame where the camera move drops to about 0 and the character's motion drops under a quarter of the strike speed, right after a fast burst. **Hit-stop = the run of near-still frames that follows.**

| Clip | Move | Hit mark in the game data | Expected video frame | Measured | Error at 60 |
|---|---|---|---|---|---|
| 07 | Mydei basic | 0.65 s | 116 | 115 (flash) | 0.5 frame early |
| 08 | Welt light, hit 1 | 0.417 s | 87 | 88 | 0.5 late |
| 08 | Welt light, hit 2 | 0.967 s + 1 earlier hit-stop | 165 | 166 | 0.5 late |
| 08 | Welt light, hit 3 | 1.1 s + 2 earlier hit-stops | 193 | 194 | 0.5 late |
| 09 | Saber basic | 0.67 s | 117 | 118 (flash +5.2 and camera stops) | 0.5 late |
| 10 | Archer basic | 0.783 s | 131 | 131 | 0 |

Expected frame = first moving frame (37 or 38) + mark × 120 + 12 video frames for every earlier hit (a light hit-stop is 3 frames at 30 = 0.1 s, from `content/presentation/feedback.tres`). **verified** (`beats.py` on `test-output/flow*.tsv`)

Two things this shows:
- **Hit-stops push every later hit back.** Welt's second and third hits come 6 and 12 frames later than their clip marks, because the clip is frozen during each earlier hit-stop. When you turn a reference video into clip times, **subtract every earlier hit-stop**. **verified**
- **The hit-stop length can be read off the video.** Mydei's body is near still from video frame 116 to 125, about 5 frames at 60; the game's light hit-stop is 6. **verified**

A flash threshold of 6 missed Saber's hit (its flash only raised brightness by 5.2); 4 found all six with no extra flashes. **verified**

### 2.5 Cuts: detectors find most, a look settles the rest

Test video (`make_cut_test.py`, 336 frames): three hard cuts (video frames 111, 172, 316), one 10-frame dissolve (233-242), and four traps that are not cuts: the game's own hit flash (85), two all-white impact frames (273), two colour-negative impact frames (290) and a 6-frame whip pan (323). The cut at 172 joins two shots of the same arena (Archer, then Saber), the hard case.

| Tool, default settings | Hard cuts found | Dissolve | False alarms |
|---|---|---|---|
| ffmpeg `scdet` (threshold 10, its default [S2]) | 2 of 3 (missed 172) | no | 4 (each impact frame twice: in and out) |
| ffmpeg `select='gt(scene,0.3)'` | 1 of 3 | no | 4 |
| PySceneDetect ContentDetector (27 [S3]) | 2 of 3, plus 168 for 172 | no | 4 (71, 185, 273, 292) |
| PySceneDetect AdaptiveDetector [S3] | 2 of 3 | no | 2 (impact frames) |
| PySceneDetect HashDetector | 3 of 3 (176 for 172) | no | 2 (impact frames) |
| PySceneDetect HistogramDetector | 0 of 3 | no | 2 |
| `cut_finder.py` (this report) | 2 sure + 3 "look" (172 real; 71 and 176 fast camera) | flagged as "look" at 235, plus one wrong "look" at 93 | 0 after the look; impact frames labelled as such |

**verified** (`test-output/ffmpeg_on_cut_test.txt`, `pyscenedetect_on_cut_test.txt`, `cut_finder_on_cut_test.txt`)

What made the difference:
- **Impact frames fool every detector.** `cut_finder.py` checks whether the frame before the jump comes back within 4 frames; if it does, the jump is an impact frame or flash. Both impact frames were labelled right. **verified**
- **Fast game cameras look like cuts.** The dash in Mydei's basic (video frame 101 in the raw clip, 71 in the test) loses 85 % of tracked points for one frame, like a cut. Looking at the 5-frame strip settles it in one glance: same hero, same pose, picture shifted. Every raw exam clip also has a real cut at video frames 1 and 2 (wide shot, black frame, close shot), which the finder reported. **verified** (looked at `strip.sh` output)
- **Dissolves are weak spots.** PySceneDetect's own page says ContentDetector finds "only fast cuts" and points to ThresholdDetector for fades [S3]. My dissolve test (the middle frame is close to the average of frames 5 before and 5 after) flagged the real dissolve but also one fast move. Look at frames 10 apart around any "dissolve? look". **verified**

### 2.6 Reading poses: by eye from strips, not from a pose tracker

MediaPipe Pose (heavy model) on four clean clips (07 to 10) and one faulty clip (01):

- It finds a body in 97 to 99 % of frames of the clean clips, and the hips, legs and torso look right in standing and running frames. **verified** (eye check of overlays, `test-output/mediapipe_on_mydei_basic.jpg`)
- **It loses the raised arm during Mydei's strike**: in all 6 overlay frames checked between video frames 102 and 132, the arm held straight up was drawn hanging down. **verified** (eye)
- Without frame-to-frame tracking (image mode) the torso came out **upside down in 62 % of strike frames** (video frames 100-155) on the clean clip. With tracking (video mode) the torso stayed upright on the clean clip, but after the planted 4-game-frame snap in clip 01 it stayed **upside down for 48 video frames, about 4 times as long as the fault.** **verified** (`test-output/pose_windows.txt`)
- Left/right sides swap often: 16 to 40 swaps per 279-frame clip. Saber (long sword, coat) came out upside down in 58 of 279 frames, median wrist confidence 0.44. **verified** (`test-output/pose_quality.txt`)
- This matches published work on drawn characters: human pose models score far lower on illustrations (OpenPose 0.49 OKS@50, Mask R-CNN 0.76) than a model trained for them (0.90), because "illustrated character proportions deviate widely from the standard human form" and big hair and clothing take up more of the picture [S4]. **verified** (paper's table 1). Our characters are 3D renders, not drawings, which is why legs and torso mostly work. **guess**

So: use a pose tracker only for slow parts (idle, walk home) if at all, never for strike frames, and drop any frame where the torso flips or left and right swap. For key poses, look at frames and describe them in words, then write the recipe (E01's job).

### 2.7 Video models: not for frame timing

Gemini samples **1 frame a second** by default; a custom `fps` can be set in `videoMetadata`; moments are referred to as `MM:SS` [S5]. At 1 frame a second a 5-frame strike is invisible, and `MM:SS` cannot name a frame. E04 already reports this project's exam: 1 of 6 faults found. Use a video model at most to name the shots of a long video ("where does the cut-in card start?"), then measure frames with the scripts. **verified** (doc read; exam from E04)

### 2.8 How an agent should look

- First pass: one contact sheet of every 6th frame, 8 × 6 tiles (288 frames on one picture). On Mydei's basic it showed the flash at video frame 120; the true flash is 115. So the first pass is good to about 6 video frames, enough to choose where to look. **verified**
- Second pass: `strip.sh` (5 frames, every frame) around each candidate from the scripts. Frame numbers must be printed **before** frames are picked out, or ffmpeg renumbers them (I hit this). **verified**
- Crop away the HUD (bottom 90 and top 60 pixels at 720p in our clips) before measuring; damage numbers and bars move. **verified** (used in all `flow_split.py` runs)

## 3. Rules table

| # | Rule | Numbers | Which moves | How to check | Source | Mark |
|---|---|---|---|---|---|---|
| F06-1 | If the move exists as animation data, measure the data; use video only for camera, cuts, effects and cinematic timing | — | All | Is there a clip in `content/animation_*` or an HSR export? | 2.1 | verified |
| F06-2 | Read the real frame rate before counting | Duplicates: `mpdecimate` halves a fake 60 fps (558 → 280 frames) | All | `ffprobe -count_frames`; `ffmpeg -vf mpdecimate -f null -` | 2.2 | verified |
| F06-3 | Convert every video frame to game frames at 60 | game = (video − start) × 60 ÷ fps × playback speed | All | Write the formula in the beat sheet | 2.2 | verified |
| F06-4 | Take the camera out before measuring body motion; never use whole-frame change for beats | Camera fit error 0.2 px, 0.02 % zoom, 0.01° per frame | All | `flow_split.py` | 2.3 | verified |
| F06-5 | Contact = first frame with mean brightness up > 4 in one frame, else the frame where camera and body both stop after a fast burst | 6 of 6 hits within 0.5 frame | Every hit | `beats.py` "flashes" line, then `strip.sh` | 2.4 | verified |
| F06-6 | Hit-stop = the near-still run after contact; subtract every earlier hit-stop before comparing a hit with clip time | Light 3 frames at 30 = 6 at 60; Welt hits 2 and 3 shifted 6 and 12 frames | Multi-hit moves | `beats.py` still runs; compare with `clip_marks` | 2.4 | verified |
| F06-7 | Scale the still and fast limits with playback speed | Ours at 4x slow: still < 1.5, fast ≥ 12 px per video frame at 720p (guess at 1x: 6 and 48) | All | Check the hold after contact reads "still" | 2.4 | values for 4x verified; 1x guess |
| F06-8 | Treat every cut-detector hit as a candidate; look at a 5-frame strip before writing it down | Default detectors: 1-3 of 3 cuts, 2-4 false alarms | Cinematics | `cut_finder.py`, then `strip.sh` | 2.5 | verified |
| F06-9 | A white, black or negative frame whose previous picture returns within 4 frames is an impact frame, not a cut | 4 frames | Big hits, ultimates | `cut_finder.py` label | 2.5 | verified |
| F06-10 | A "cut" with the same hero in the same pose on both sides is a fast camera move | 85 % of points lost for 1 frame in our dash | Dashes, whip pans | Eye on the strip | 2.5 | verified |
| F06-11 | Check possible dissolves by eye on frames 10 apart | Test flags real dissolve and one false | Cinematics | `cut_finder.py` "dissolve? look" | 2.5 | verified |
| F06-12 | Read key poses by eye from strips; do not use a body tracker in strike frames | Tracker: arm lost in 6 of 6 strike frames; torso flipped 62 % (image mode) | Attacks | Overlay check if a tracker is used | 2.6 | verified |
| F06-13 | If a tracker is used for slow parts, drop frames with a flipped torso or a left/right swap | Flip: torso lean > 90°; swap: shoulder line turns > 120° in one frame | Idle, walks | `pose_quality.py` | 2.6 | thresholds: guess; failures: verified |
| F06-14 | Never take frame timing from a video model | Gemini default 1 frame a second; `MM:SS` only | All | — | S5, E04 | verified |
| F06-15 | Look in two passes: every 6th frame first, then every frame near candidates | First pass error up to 6 video frames | All | Contact sheet, `strip.sh` | 2.8 | verified |
| F06-16 | Print frame numbers before selecting frames; crop the HUD before measuring | 720p: bottom 90, top 60 px | All | Numbers on the strip match the script's | 2.8 | verified |
| F06-17 | Camera labels: moving above 1.5 px shift, 0.3 % zoom or 0.2° turn per frame | — | Cinematics | `beats.py` camera lines | 2.3 | guess (my limits) |
| F06-18 | Write the result as one beat sheet table: game frame, beat, pose in words, camera, effect, how measured | — | All | Section 5 layout | Welt demo plan | verified (layout used there) |

## 4. Symptoms table

| What looks wrong | Likely cause | Fix |
|---|---|---|
| Hits in the remake land late compared with the video's clip marks, more for each hit | Earlier hit-stops not subtracted | F06-6 |
| Every frame of a dash reads "fast", nothing reads "still" | Camera motion not taken out, or limits not scaled to playback speed | F06-4, F06-7 |
| A cut list has pairs of cuts 2 frames apart | Impact frames counted as cuts | F06-9 |
| A cut appears in the middle of one continuous move | Fast follow camera | F06-10 |
| Pose track shows the hero upside down or arms swapped | Tracker failure on anime proportions, weapons, coats | F06-12, F06-13 |
| Timings are all doubled or halved | Wrong frame rate (fake 60 fps) or slow-motion footage not converted | F06-2, F06-3 |
| The contact frame differs by up to 6 frames between two passes | Only the every-6th-frame sheet was read | F06-15 |
| Damage numbers or bars show up as motion | HUD not cropped | F06-16 |
| No flash found on a hit | Small flash (Saber: +5.2) under a high threshold | Use 4, or the stop rule (F06-5) |

## 5. Worked example: Mydei basic, read from video only

Source: `tools/motion_test/clip_07.mp4` (30 fps, 4x slow). The move starts moving at video frame 38. Game frames at 60 = (video − 38) × 0.5. Beats from `beats.py` (`test-output/beats07.txt`); poses by eye from `test-output/mydei_basic_key_frames.jpg`; check against the game data in the last column.

| Game frame | Video frame | Beat | Pose (eye) | Camera | Effect | Game data |
|---|---|---|---|---|---|---|
| 0 | 38 | Start | Standing ready, fists low | Still | — | Move fired |
| 0-26 | 38-90 | Wind-up and dash | Leans far forward, arms spread wide (11); turns away from the camera (23) | Still (follow camera) | — | — |
| 27-38 | 91-114 | Strike burst | Torso straightens, one arm straight up overhead, cape swings | Moving; one big jump at 31.5 | — | — |
| **38.5** | **115** | **Contact** | Arm still up; blow lands in front of the chest | Stops | Flash, damage number | Hit mark 0.65 s = 39 |
| 39-43 | 116-125 | Hit-stop | Frozen | Still | Flash fades | Light hit-stop 6 |
| 43.5-49.5 | 125-137 | Recoil | Small fast pull back, arm stays up | Small moves | Particles | — |
| 50-69.5 | 138-177 | Held pose | Arm overhead, held | Still | — | — |
| 70-111 | 178-260 | Return | Turns, hops home, one knee up (96) | Moving | — | — |
| 111.5 on | 261-278 | End | Back to ready stance | Still | — | — |

Measured from the video, the contact lands at 38.5 frames and the data says 39: the video alone gets the hit to within half a frame. The pose words are what a recipe writer needs; the frame numbers are what the move timeline needs.

## 6. Unknown or disputed

- **No real Star Rail footage was tested.** The Welt demo video named in `docs/plans/welt-ultimate-demo-match.md` is not in the repo, and I did not download game videos. Real footage adds compression, 60 fps capture, menus and more effects. Section 1 step 3 is the test.
- **The still and fast limits at normal speed** (F06-7, 1x) are scaled from the 4x clips, not measured.
- **Orbiting cameras and parallax** were not tested (2.3).
- **Anime-trained pose models** (for example the one in [S4]) were not run here; they were trained on drawings, not 3D renders, so whether they beat MediaPipe on our renders is unknown.
- **Dissolve detection** is weak (one real, one false).
- **A planted snap during the strike** (clip 01) was not visible in the motion numbers; the strike's own speed hides it. Finding faults is E04's topic, not timing.
- **Every test video is our own render**, so the camera, lighting and HUD are friendlier than footage from the real game.

## 7. Sources

- [S1] MediaPipe Pose Landmarker guide, Google: https://developers.google.com/edge/mediapipe/solutions/vision/pose_landmarker (stored copy 2026-12-22): 33 landmarks; VIDEO mode tracks across frames; `min_tracking_confidence` default 0.5. verified
- [S2] ffmpeg 6.1.1 filter help, `ffmpeg -h filter=scdet` and `-h filter=mpdecimate` (run here): scdet threshold 0-100, default 10; mpdecimate removes near-duplicate frames. verified
- [S3] PySceneDetect detector docs: https://www.scenedetect.com/docs/api/detectors.html (stored copy 2026-12-22): ContentDetector threshold 27, min scene 15 frames, "only fast cuts"; AdaptiveDetector "can help mitigate false detections in situations such as fast camera motions"; ThresholdDetector for fades. verified
- [S4] Chen and Zwicker, "Transfer Learning for Pose Estimation of Illustrated Characters", WACV 2022: https://arxiv.org/abs/2108.01819, full text https://ar5iv.labs.arxiv.org/html/2108.01819 (stored copies 2026-10-07 and 2026-11-20). verified
- [S5] Gemini API video understanding: https://ai.google.dev/gemini-api/docs/generate-content/video-understanding (stored copy 2026-11-02): default 1 frame a second, custom `fps`, `MM:SS` timestamps, 258 tokens a frame (66 at low resolution). verified
- Project files: `tools/motion_test/` (clips, `answer_key.json`, `render_clip.gd`), `content/clip_marks/{mydei,welt,saber,archer}.tres`, `content/skins/*_default.tres`, `content/presentation/feedback.tres`, `docs/plans/welt-ultimate-demo-match.md`, E03 and E04 results. verified (read)
