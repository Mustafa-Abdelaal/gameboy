# E03: text-to-motion and video-to-motion, what works now

Research date: 2026-12-23. Every web page in the source list was opened on that date (some through a stored copy; the copy's date is given). Every test was run on that date: repo files from `main` at commit `d1637f9`, the official Godot 4.8-stable Linux build (`4.8.stable.official.6b1d9928d`, headless, in a throwaway copy of the project), Blender 5.3.1 as the `bpy` Python package, PyTorch 2.16.0 and ONNX Runtime 1.32.0 on the CPU. This machine has no graphics card and cannot reach Hugging Face or Google Drive, so no model that keeps its weights there could be run. All frame counts are at 60 frames per second unless a line says "at 30" (1 frame at 60 = 1/60 s; 1 frame at 30 = 2 frames at 60).

This report builds on [`../../results/14-animation-sources-and-motion-generation.md`](../../results/14-animation-sources-and-motion-generation.md) (called **brief 14** below, researched 2026-12-14). As the topic asks, it covers only what is new since mid-December 2026 or was never tested there. What brief 14 already settled (libraries, Mixamo, prices of the main video tools, the BVH speed bug, Cascadeur plans) is not repeated.

## 1. Read this first

1. **The answer:** nothing on a 6 GB graphics card or a free web service turns text or video into a finished anime attack today. The best new option is **NVIDIA Kimodo** (model `Kimodo-SOMA-RP-v1.2`, 15 October 2026): it may be used in a game that is sold, its training covers "videogame combat", it writes BVH files, it can be pinned to your own key poses, and since April 2026 a setting moves its big text part to the processor so it needs **under 3 GB of graphics memory**. Treat what it makes as raw motion capture: it moves at real-human speed, so keep its body motion and speed up only the strike with `--segments`, as C01 says. The new free **ML Motion Inbetweener** (6 December 2026) runs on any processor, but in my test it skipped the loaded pause of a slash and landed the hit 1 to 2 frames at 30 early, and its weights are for non-commercial use only.
2. **How sure:** high on licences, memory needs, export formats and the import route into this repo (read in the makers' own files, or run here). Medium on the in-betweener's behaviour (one test, my own key poses). **Low on Kimodo's attack quality**: its weights could not be downloaded here, and its sample outputs are walks, dances and pick-ups, not attacks.
3. **Try this first:** on the owner's PC, install Kimodo (in WSL2 or its Docker image), set `TEXT_ENCODER_DEVICE=cpu`, generate four 3-second samples of one attack prompt with `--bvh --bvh_standard_tpose`, and import the best one with this report's bone map: `tools/anim/import_clip.sh <id> <file>.bvh --bonemap docs/research/animation/results/E03-scripts/bonemaps/soma_kimodo.json`. Section 5.2 has every command.

**How to read the marks**

- **verified**: I read the original source (the maker's own page, licence, code or model card) or ran it myself. My tests are called T1 to T4 (section 2.2).
- **reported**: someone else says so (news sites, reviews, other reports in this folder when I did not redo their work).
- **guess**: my judgement. Test it before you trust it.

## 2. Findings

### 2.1 Words you need

| Word | Meaning |
|---|---|
| Clip | One saved movement, like a slash or an idle. |
| Key pose, key | A pose set at one moment. The computer fills in the frames between keys. |
| Recipe | The project's small JSON file of key poses that the build turns into a clip. |
| Text-to-motion | An AI model that turns a sentence ("a person swings a sword") into a clip. |
| Video-to-motion, video mocap | An AI tool that watches an ordinary video of a person and copies their movement into a clip. Mocap is short for motion capture: recording a real person's movement. |
| In-betweening | Filling the frames between key poses. An **AI in-betweener** does it with a trained model instead of a smooth curve. |
| Skeleton, rig | The bones a clip moves. Each tool has its own skeleton and bone names. |
| Retargeting | Copying a clip from one skeleton to another by matching bones. In this repo `tools/anim/import_clip.sh` does it. |
| Bone map | A small JSON file that says which bone of a file is the hip, the knee, the hand and so on (`tools/anim/bonemaps/`). |
| BVH | A plain-text motion file: a skeleton plus one line of numbers per frame. The repo turns it into GLB through Blender. |
| Rest pose | The pose a skeleton has with no animation, often a T-pose (arms straight out). |
| Weights | The trained numbers inside an AI model. They are downloaded separately from the code and often have their own licence. |
| Graphics memory (VRAM) | The memory on the graphics card. The owner's card has 6 GB. |
| Text encoder | The part of a text-to-motion model that turns the sentence into numbers. In Kimodo it is a large language model (Llama 3, 8 billion numbers). |
| Constraint | In Kimodo, a pose, a hand or foot position, or a floor path that the generated motion must pass through at a given frame. |
| Foot skating | Feet sliding over the floor while they should be planted. |
| Strike | The fast part of an attack, from the end of the wind-up to contact. **Loaded wait**: the short, almost still moment just before it (C01). |
| Non-commercial (NC) | A licence that forbids use in anything sold. CC BY-NC 4.0 is one. |

### 2.2 What I tested, and how far to trust it

| Test | What it is | Files (in `E03-scripts/`) | Mark |
|---|---|---|---|
| T1 | Kimodo's own sample outputs. The Kimodo code repository ships 8 motions that its model made (`kimodo/assets/demo/examples/kimodo-soma-rp/`). I rebuilt them into BVH with Kimodo's own export code and measured hand speed and foot sliding. | `kimodo_sample_to_bvh.py`, `data/kimodo_samples.json` | verified |
| T2 | The ML Motion Inbetweener v1.0.0 Windows package's model (`model.onnx`, 34 MB) run on Linux with ONNX Runtime on the processor. I gave it six key poses of a right-hand slash (idle, wind-up, loaded wait, contact, hold, idle) and compared what came back with a plain smooth blend between the same keys. | `mlib_attack.py`, `data/inbetweener_slash.json` | verified (one move, my own keys) |
| T3 | The repo's import route: both tools' BVH files through `tools/anim/import_clip.sh` onto Saber, then `tools/anim/sheet.sh` picture strips. | `bonemaps/soma_kimodo.json`, `bonemaps/mlib_100style.json`, `fix_bvh_hips_rest.py`, `auto_table_sim.py`, `images/` | verified |
| T4 | Reading only: licences, model cards, memory needs and code of HY-Motion 1.0, FlowHMR, Kimodo, ML Motion Inbetweener, SAM 3D Body, Rokoko Vision 3.0, XR Animator and new research papers. | (sources) | as marked |

Limits: no model whose weights live on Hugging Face (Kimodo, HY-Motion, FlowHMR, SAM 3D Body, MoMask) could be run, and no paid or sign-up service was tried, so no **new attack** was generated by any AI here. T2 used my own key poses on the tool's own skeleton; a recipe from this repo would first have to be turned into that skeleton's rotations.

### 2.3 What changed since brief 14 (14 December)

1. **Kimodo fits a 6 GB card after all.** Brief 14 wrote "needs a 17 GB GPU, not testable". Kimodo's changelog of 2026-04-24 added `TEXT_ENCODER_DEVICE=cpu`, which "reduces VRAM usage to <3 GB with a fairly small speed hit" [S1, S2, verified]. The text part then runs on the processor and must sit in ordinary memory: it is LLM2Vec on Llama-3-8B-Instruct in bfloat16 [S3, verified in code], which is about 16 GB (8 billion numbers × 2 bytes, **guess** by arithmetic). So the owner's PC needs about 16 GB of free system memory for it, or must run the text encoder on another machine (`kimodo_textencoder` is a separate service [S2, verified]).
2. **Kimodo has newer models and a clear commercial licence.** `Kimodo-SOMA-RP-v1.2` came out on 2026-10-15; it was retrained because some test data leaked into v1.1's training, and it slides the feet less than v1.1 [S1, S4, verified]. Its model card says it is "ready for commercial use" under the NVIDIA Open Model License, lists combat among what it is "best at", has 282 million numbers, and outputs 30 frames a second [S4, verified page, copy of 2026-12-18]. The code is Apache-2.0 [S5, verified].
3. **A free AI in-betweener appeared: ML Motion Inbetweener** by Mauro Lopez (a principal character technical director at Naughty Dog), version 1.0.0 released 6 December 2026, add-on for Blender 3.6 to 5.0 and Maya 2022 to 2026 [S6, S7, S8, verified repo and release; CG Channel 2026-12-07 and Digital Production 2026-12-15 reported]. You set at least a start and an end pose; it fills in the motion, with optional poses in between, hand and foot targets, a floor path and 100+ named styles. Code GPL-3.0, weights **CC BY-NC 4.0 (non-commercial only)**, because they were trained on the 100STYLE and LAFAN1 data [S8, verified `MODEL_LICENSE.txt`]. Its training data is **walking and other locomotion**, not attacks [S7, S8].
4. **HY-Motion 1.0 (Tencent) needs far more than 6 GB.** Brief 14 marked it "24 to 26 GB, reported". Its own README confirms: HY-Motion-1.0 (1.0 billion numbers) needs at least 26 GB, the Lite version (0.46 billion) 24 GB [S9, verified]. It outputs a body model (SMPL-H) at 30 frames a second and can write FBX onto a bundled wooden mannequin through Autodesk's FBX SDK [S9, verified in code]. Its licence lets you sell what you make in Egypt with under 1 million monthly users, says Tencent "claims no rights in Outputs", but does **not** apply in the European Union, the United Kingdom or South Korea [S10, verified].
5. **A video-to-motion model built on HY-Motion, FlowHMR (30 October 2026),** writes `.npz` and FBX, but "runs on a single consumer GPU with 12+ GB of VRAM" [S9, verified README news line; S11 reported]. Too big for 6 GB.
6. **Rokoko rebuilt its video mocap as Vision 3.0 inside "Rokoko Create".** The free Starter plan gives 30 seconds of video processing a month, unlimited text-to-motion generation with 5 clips a month moved to Rokoko Studio, FBX only; Basic is $12 a month ($10 a month yearly) for 600 seconds and BVH export. Webcam recording was removed, and there is no finger tracking at launch [S12, verified page, copy of 2026-12-22]. No release date is printed on the page.
7. **Meta's SAM 3D Body** builds a 3D body from **one picture**, not a video, outputs Meta's own body rig (MHR) as Python data, and uses the "SAM License" [S13, verified model card]. It is not a ready video-to-clip tool.
8. **New research since mid-December gives nothing to download yet.** Example: MotionEVA (arXiv 2612.07664, 7 December 2026), streaming text-to-motion; its page names no code or weights [S14, verified]. I found no new text-to-motion model with released weights between 14 and 23 December 2026 (**reported** absence: searched news sites and arXiv listings, see section 6).
9. **XR Animator** (free, local, video and webcam mocap) is at version 0.36.0 (17 October); its last three release notes do not mention motion export or video mocap changes [S15, verified release page, copy of 2026-10-21].

### 2.4 Candidate table: what a 6 GB card or a free service can do now

"Sellable" means the licence allows use in a game that is sold. The game's commercial plan is not stated anywhere I read, so both columns matter.

| Tool | Text or video | Runs where | Fits 6 GB? | Output | Price | Licence of what you make | Fit for anime attacks | Mark |
|---|---|---|---|---|---|---|---|---|
| **Kimodo SOMA-RP v1.2** (NVIDIA) | Text, plus key poses, hand and foot targets, floor path | Own PC, Linux (Windows through WSL2 or Docker) | **Yes** with `TEXT_ENCODER_DEVICE=cpu` (<3 GB), plus ~16 GB system memory (**guess**) | BVH (SOMA 77 bones, 30 fps), NPZ | Free; Llama 3 access must be granted on Hugging Face | Sellable (NVIDIA Open Model License) | Medium (**guess**): combat is in its training, and key-pose constraints can pin the hit pose; real-human speed | verified [S1 to S5] |
| **ML Motion Inbetweener 1.0.0** | Key poses (no text) | Own PC: Windows package; the model also ran on Linux CPU here | Yes (wiki suggests 4 GB; processor works) | Keys in Blender or Maya, BVH (23 bones, 30 fps) | Free | **Not sellable** (CC BY-NC 4.0 weights) | Low for strikes (T2); possible for dash-in and walk-back (**guess**) | verified [S6 to S8], T2 |
| **HY-Motion 1.0 / Lite** (Tencent) | Text | Own PC; Hugging Face Space; official site | **No** (24 to 26 GB) | SMPL-H, FBX on a wooden mannequin, 30 fps | Free | Sellable in Egypt under 1 M monthly users; not in EU, UK, South Korea | Unknown | verified [S9, S10] |
| **FlowHMR** | Video | Own PC | **No** (12+ GB) | NPZ, FBX | Free | Not checked (licence file not read) | Unknown | reported [S9, S11] |
| **Rokoko Create: Vision 3.0 and text-to-motion** | Video and text | Browser | n/a | FBX (free), BVH (paid) | Free: 30 s video a month, 5 text clips a month to Studio. $12 a month for 600 s | Rokoko terms (brief 14: output is yours) | Unknown (**guess**: realistic, not anime) | verified page [S12] |
| **QuickMagic, DeepMotion, Plask, Move One, Autodesk Flow Studio** | Video (DeepMotion also text) | Browser or phone | n/a | FBX, BVH, GLB | Free tiers of 15 to 60 s; free tiers of QuickMagic and DeepMotion are non-commercial | Varies | Unknown | brief 14 (not re-checked) |
| **XR Animator** | Video, webcam | Own PC or browser | Yes | BVH, glTF, VMD | Free | App CC BY-NC-SA; claims no rights over output (brief 14) | Low (**guess**: one camera, MediaPipe tracking) | reported [S15] |
| **MoMask, MDM, MotionGPT, T2M-GPT** | Text | Own PC (MoMask even on processor) | Yes | BVH (MoMask) or SMPL | Free | Code MIT, but trained on AMASS data, which is non-commercial | Low (brief 14) | brief 14 |
| **SAM 3D Body** (Meta) | One picture | Own PC | Not stated | MHR body as Python data | Free | SAM License (not read in full) | Not a clip tool | verified card [S13] |

### 2.5 T1: Kimodo's own outputs, measured

The 8 shipped samples are what the model made for the prompts in their `meta.json` files [S5, verified]. All are 30 frames a second, 4 to 10 seconds long.

| Sample | Prompt (shortened) | Peak hand speed (m/s, scaled to a 1.7 m person) | Foot sliding while a foot is marked planted (cm/s) |
|---|---|---|---|
| 01 | runs forward and leaps over an obstacle | 6.4 | 2.2 |
| 02 | walks, then sneaks to the right | 1.3 | 2.6 |
| 03 | walks and picks something up (with key-pose constraints) | 1.9 | 3.0 |
| 04 | picks up an object with two hands, places it left (hand targets) | 2.6 | 1.6 |
| 05 | walks slowly along a floor path | 1.3 | 8.9 |
| 06 | hip hop dance around waypoints | 2.0 | 3.2 |
| 07 | walks backward and points right | 3.1 | 2.9 |
| 08 | zombie walk | 3.4 | 4.1 |

What this shows (verified): the format and the export work, and the motion is real-human everyday motion. There is no attack among the samples, so its attack speed is **unknown**. For scale, C01 measured motion-capture sword slashes at 10.5 to 15.1 m/s and Star Rail's hand-polished basics at 32 to 63 m/s. A text-to-motion model trained on motion capture of real people will most likely produce strikes in the motion-capture range, not Star Rail's (**guess** from that comparison).

Kimodo's own advice for prompts (verified [S16]): start with "A person…"; one or two actions per prompt; medium detail; at most 10 seconds per prompt; fewer than 20 constrained frames per kind of constraint; "the model by itself can generate foot skating and will not exactly hit constraints", so keep its clean-up step on. Actions outside its training "will likely give bad results"; its example of that is a baseball swing.

### 2.6 T2: the AI in-betweener on a slash

I set six key poses on the in-betweener's own skeleton (frames at 30): idle 0, wind-up 12, end of loaded wait 15, contact 18, end of hold 28, idle 50. Then I ran it with no style, with its "KarateChop" style and with its "Punch" style, each with and without its edge smoothing. A plain smooth blend between the same keys is the yardstick (what a recipe gives).

| Run | Peak wrist speed (m/s, at 30) | Wrist off the key at the end of the wait (frame 15) | Wrist off the key at contact (frame 18) | Feet slid | Time |
|---|---|---|---|---|---|
| Plain blend | 19.9, in steps 15 to 18 | 0 cm | 0 cm | 0 | — |
| No style | 26.7 to 29.5, in steps 14 to 16 | 74 to 99 cm | 9 to 17 cm | 0.5 cm | 0.5 s |
| KarateChop | 25.3 to 31.4 | 80 to 105 cm | 8 to 18 cm | 2 cm | 0.7 s |
| Punch | 25.3 to 30.5 | 77 to 102 cm | 9 to 19 cm | 5 cm | 0.8 s |

What it did (verified, one move):

- It **did not hold the loaded wait**: instead of staying still between frames 12 and 15 (24 to 30 at 60), the hand was already mid-swing at frame 15, almost a metre from where the key put it.
- It **squeezed the strike into 2 steps and moved it 1 to 2 frames at 30 earlier** (2 to 4 frames at 60), so the fastest moment came before the contact key, and it missed the contact pose by 8 to 19 cm.
- The swing itself was faster than the plain blend and the wind-up started softly, which looks more natural. The start, end and hold poses were kept within about 1 to 13 cm.
- The "Punch" style made the feet slide 5 cm. It ran in under a second on the processor.

So it smooths away exactly the beats that make an anime attack read: the pause and the exact hit frame. That fits its training (walking styles), and the maker himself says it gives "a working animation that artists can direct, then refine manually" [S7, reported quote]. It may suit the dash to the target and the walk home (C04), which are locomotion, but that was not tested, and its weights cannot go into a game that is sold.

### 2.7 T3: getting the files into the game

Both tools' BVH files reached Saber's library through `tools/anim/import_clip.sh` once two problems were fixed (verified, run here):

1. **Kimodo's bone names look like Mixamo's but mean something else.** In Kimodo's SOMA skeleton, `LeftLeg` is the **thigh** and `LeftShin` is the knee; in Mixamo, `LeftLeg` is the shin. Without a bone map the importer stops with "I could not tell which bones of the file are: Spine, LeftUpperLeg, RightUpperLeg", and the first-guess bone map it writes leaves the thighs and neck empty [verified]. With `E03-scripts/bonemaps/soma_kimodo.json` the import reports "22 bones mapped", corrects a 46° arm rest-pose difference, and saves the clip. The picture strip (`images/kimodo_sample_on_saber.jpg`) shows the pick-up-and-place sample on Saber with straight, planted legs.
2. **The in-betweener's BVH puts the hips' rest at the floor.** Its skeleton names also differ (`RightShoulder` is the upper arm, `RightCollar` the shoulder, `RightWrist` the hand), so it needs `bonemaps/mlib_100style.json`. Even then, the first import floated Saber about one hip height (about 1 m) above the floor, because the file's hips rest at height 0. `fix_bvh_hips_rest.py` writes the first frame's hip height into the hips' rest offset; after that the feet stand on the floor (`images/inbetweener_slash_on_saber.jpg`). Moving the height out of the motion as well sank the character into the floor, because Blender reads the hips' position channels as absolute; the script therefore leaves the motion as it is.

Both clips were baked at 30 keys a second (152 keys for 5.03 s; 53 keys for 1.7 s), because both tools only output 30 frames a second [verified]. A strike of 3 to 5 frames at 60 (C01) is 1.5 to 2.5 frames at 30, so these files cannot hold the exact strike timing the C01 templates use (**guess** from the arithmetic: re-time or re-key the strike after import).

One compatibility bug: Kimodo's code uses `torch.jit.script`, which PyTorch 2.16.0 no longer has; importing Kimodo fails with `AttributeError: module 'torch.jit' has no attribute 'script'` [verified here]. Kimodo's Docker image is built on NVIDIA's PyTorch 24.10 container [S5, verified Dockerfile], which predates that change, so use the Docker route or an older PyTorch.

### 2.8 Video-to-motion on 6 GB: what is left

- The two new local models (FlowHMR, and the HY-Motion family behind it) need 12 GB or more [S9]. The research models that do fit (GVHMR, WHAM, TRAM) carry non-commercial terms (brief 14). XR Animator is the free local option that fits.
- The free cloud allowances are small: Rokoko Vision 30 s a month (FBX only), QuickMagic 30 s per video (non-commercial), Plask 15 s a day, DeepMotion 60 s a month (personal use only) [S12; others brief 14].
- A strike is 3 to 5 frames at 60 (C01); a phone camera at 30 frames a second sees it in only 1.5 to 2.5 pictures, each smeared by motion blur, so any single-camera tracker will lose the hand at its fastest (**guess** from arithmetic and how trackers work). Brief 14's advice stays: record at 60 fps in good light, side-on, and act the move slower and bigger, then speed up only the strike after import.

### 2.9 What is already solved in the repo

- The BVH speed bug from brief 14 is fixed: `tools/blender/anim_to_glb.py` now passes `update_scene_fps=True, update_scene_duration=True` [verified in the file at `d1637f9`]. My imports came out at the right lengths (5.03 s and 1.70 s).
- The importer already pushes arms out of the body after retargeting: the in-betweener slash needed arms turned up to 31° on 27 of 52 frames, the Kimodo sample up to 6° [verified, import log].
- `--segments` (speed up one part of a clip and hold another) and `--fit-body` (keep planted feet still) already exist in `import_clip.sh` [verified, usage text]. They are the tools to clean AI output.

## 3. Rules table

Frames at 60 per second unless "at 30" is written. "Script" checks use `E03-scripts/` or the repo's tools.

| # | Rule | Numbers | Which moves | How to check it | Source | Mark |
|---|---|---|---|---|---|---|
| R1 | Never ship a text-to-motion or video-mocap attack as it comes out. Keep its body motion and speed up only the strike with `import_clip.sh --segments` | Motion-capture strikes 10.5 to 15.1 m/s hand speed; Star Rail basics 32 to 63 m/s; aim for the C01 template range | All attacks | Hand speed with C01's `phases2.py`; eye on the picture strip | C01 M1, T1 | verified numbers; that AI strikes will be in the mocap range: guess |
| R2 | Use text-to-motion only where real-human speed is right: idles, entrances, victory poses, stagger, defeat, walking in and out | Kimodo: at most 10 s per prompt, one or two actions per prompt, start with "A person…" | Idle, entrance, victory, defeat, hit reactions | Read the prompt before running | S16, T1 | verified (Kimodo's advice); the split of moves: guess |
| R3 | Run Kimodo on the 6 GB card with the text part on the processor | `TEXT_ENCODER_DEVICE=cpu`: under 3 GB graphics memory; about 16 GB system memory for the bfloat16 Llama-3-8B text part | Any Kimodo use | `nvidia-smi` while generating; no "out of memory" | S1, S3 | verified (<3 GB); 16 GB: guess |
| R4 | Import a Kimodo BVH only with the SOMA bone map. SOMA's `LeftLeg` is the thigh, `LeftShin` the knee | 22 bones mapped; arm rest-pose correction about 46° | Every Kimodo clip | Import log says "your bone map … (22 bones mapped)"; `auto_table_sim.py` shows what happens without it | T3 | verified |
| R5 | Import an ML Inbetweener BVH only with its bone map, after `fix_bvh_hips_rest.py` | Without the fix the character floats about 1 m (one hip height) | Every in-betweener clip | Feet on the floor in the `sheet.sh` strip | T3 | verified |
| R6 | Put the loaded wait and the contact pose in the recipe as hard keys. Do not let an AI in-betweener fill the strike | The in-betweener skipped a 6-frame wait (frames 24 to 30) and moved the strike 2 to 4 frames early; contact off by 8 to 19 cm | Attacks, skills | Compare the contact frame with the recipe's key (C01 `curve.py`) | T2 | verified (one move) |
| R7 | Re-key or re-time the strike after importing any 30 fps AI clip | A 3 to 5 frame strike is 1.5 to 2.5 frames at 30 | Attacks | Count strike frames in the imported clip | T3, C01 | verified sample rate; consequence: guess |
| R8 | Keep Kimodo's clean-up step on, and use `--fit-body` on import when feet must stay planted | Its samples slid 1.6 to 8.9 cm/s while a foot was marked planted | Idles, hit reactions, anything standing | Foot travel in the strip; T1 script | S16, T1 | verified (sliding); the fix working: guess |
| R9 | Pin Kimodo with your own key poses for the moments that must be exact (wind-up, contact) | Fewer than 20 constrained frames per kind; keys in metres, Y up, hips about 0.9 m high | Attacks, skills | Kimodo's constraint follow (it "will not exactly hit constraints") | S16, S17 | verified (rules); quality: guess |
| R10 | Check the licence before a clip goes into anything sold | Sellable: Kimodo SOMA models, HY-Motion (Egypt, under 1 M users, not EU/UK/KR). Not sellable: ML Inbetweener weights, AMASS-trained models (MoMask, MDM), free tiers of QuickMagic and DeepMotion | All AI clips | Write the tool and licence next to the clip in `pipeline/<id>/clips.json` notes | S4, S8, S10, brief 14 | verified |
| R11 | Do not plan on HY-Motion or FlowHMR on this PC | HY-Motion 24 to 26 GB; FlowHMR 12+ GB | — | — | S9 | verified |
| R12 | For video mocap, film at 60 fps, side-on, and act slower and bigger | Free allowance: Rokoko 30 s a month, QuickMagic 30 s a video | Moves no library has | Look for a lost hand in the fastest frames | brief 14, S12 | advice: guess; allowances: verified |
| R13 | Use Kimodo through Docker or an older PyTorch | PyTorch 2.16.0 fails (`torch.jit.script` missing); Docker uses PyTorch 24.10 | Kimodo install | `python -c "import torch; print(hasattr(torch.jit, 'script'))"` prints True | T1, S5 | verified |

## 4. Symptoms table

| What looks wrong | Likely cause | Fix |
|---|---|---|
| Import stops: "could not tell which bones … Spine, LeftUpperLeg, RightUpperLeg" | A Kimodo (SOMA) file without a bone map | `--bonemap docs/research/animation/results/E03-scripts/bonemaps/soma_kimodo.json` |
| Knees bend from the hip, or the legs twist, on a Kimodo clip | A hand-made bone map that followed Mixamo names (`LeftLeg` = shin) | Map `LeftUpperLeg` → `LeftLeg` and `LeftLowerLeg` → `LeftShin`, as in `soma_kimodo.json` |
| The character floats about a metre above the floor | ML Inbetweener BVH with the hips' rest at height 0 | Run `fix_bvh_hips_rest.py in.bvh out.bvh`, import `out.bvh` |
| The character is sunk to the waist | The hip height was also taken out of the motion | Keep the motion lines as they are; only the hips' OFFSET changes |
| The pause before the hit is gone and the hit lands early | An AI in-betweener smoothed the strike | Make the wait and contact hard recipe keys; let the AI fill only slow parts |
| The attack looks slow and floaty | Real-human (motion-capture) speed | `--segments` to speed up only the strike, keep hold and return (C01) |
| The strike blurs over 1 or 2 frames | A 30 fps source | Re-key the strike at 60 in a recipe, or retime it |
| Feet slide while standing | Foot skating in AI output | Kimodo clean-up on; `--fit-body` on import |
| `AttributeError: module 'torch.jit' has no attribute 'script'` | PyTorch 2.16 | Kimodo's Docker image, or an older PyTorch |
| "Out of memory" on the 6 GB card | Kimodo's text part on the graphics card | `TEXT_ENCODER_DEVICE=cpu` |
| The PC runs out of system memory when Kimodo starts | The 8-billion-number text part in memory | Close other programs, or run `kimodo_textencoder` on another machine (guess) |
| Arms inside the body after import | Different body shape | Already fixed by the importer's clearance step (up to 31° in T3); check the strip |
| A video-mocap hand vanishes mid-swing | Motion blur and too few frames | Film at 60 fps, act slower, speed up after |

## 5. Worked examples

### 5.1 The slash given to the AI in-betweener (T2, measured)

Right-hand horizontal slash, facing forward, on the in-betweener's skeleton. Frames at 60 (the tool works at 30; I doubled its frame numbers).

| Frame | Key pose (what I set) | What the in-betweener gave |
|---|---|---|
| 0 | Idle: arms down, knees soft | Same |
| 24 | Wind-up: chest turned 45° right, right hand up and back, knees bent more | Within 4.5 to 9.6 cm |
| 30 | End of loaded wait: same pose, 5° more | **Already swinging**: hand 74 to 105 cm away |
| 36 | Contact: chest 40° left, arm straight forward-left, lean 10° | Hand 8 to 19 cm off; the fastest moment was at frames 28 to 32 |
| 56 | End of hold: 5° further | Within 1 to 13 cm |
| 100 | Idle | Same |

Lesson: keep frames 24 to 36 in the recipe (or in Kimodo constraints); an in-betweener may fill 0 to 24 and 56 to 100.

### 5.2 Kimodo for a basic sword attack (the try-first, not run here)

Every step below is from Kimodo's documentation [S2, S16, S17, verified]; whether the result is good is a **guess** until the owner runs it.

1. In WSL2 or Kimodo's Docker image: `pip install git+https://github.com/nv-tlabs/kimodo.git`. Get access to `meta-llama/Meta-Llama-3-8B-Instruct` on Hugging Face and run `hf auth login`.
2. Generate four tries of one move, 3 seconds each:

   ```
   TEXT_ENCODER_DEVICE=cpu kimodo_gen "A person swings a sword in a fast horizontal slash from right to left, then returns to a ready stance." \
     --duration 3.0 --num_samples 4 --seed 1 --bvh --bvh_standard_tpose --output out/slash
   ```

3. Optional: pin the contact pose with a `fullbody` constraint at the contact frame (frame 18 at 30 = 0.6 s), written as Kimodo's constraint JSON (`local_joints_rot` in axis-angle radians, `root_positions` in metres) and passed with `--constraints`. Keep it under 20 constrained frames.
4. Import the best try: `tools/anim/import_clip.sh <id> out/slash_00.bvh --name KimodoSlash --bonemap docs/research/animation/results/E03-scripts/bonemaps/soma_kimodo.json --fit-body` (the exact output file name depends on `--output`).
5. Look at it with `tools/anim/sheet.sh`. Find the strike with C01's `curve.py`, then re-import with `--segments` so only the strike is sped up (for example 2 times) and the contact pose is held about 10 frames, as the C01 templates do.

Expected result (**guess**): a believable body and footwork at motion-capture speed, which step 5 turns into a usable basic. If the swing is vague or wrong, pin the wind-up and the contact with constraints (step 3) or drop back to the recipe templates.

## 6. What is unknown or disputed

- **Kimodo's attack quality is untested.** Its weights are on Hugging Face, which this machine could not reach, and its shipped samples contain no attacks. The model card lists combat as a strength, but what "videogame combat" covers in its private 700-hour training set is not published.
- **System memory for Kimodo's text part on the processor**: about 16 GB is my arithmetic, not a published figure. Kimodo is "developed and primarily tested on Linux"; native Windows is not stated [S18].
- **HY-Motion's free web demo**: the official site is a script-only page that could not be read, and Hugging Face was blocked. Its quality and export from the web are unknown.
- **FlowHMR's licence** and **SAM 3D Body's licence terms** were not read in full.
- **Rokoko Vision 3.0's release date** is not printed on Rokoko's page; a review dated 2026-12-06 says only "rebuilt in 2026" [S19, reported].
- **New releases between 14 and 23 December 2026**: I searched news sites (CG Channel, Digital Production) and arXiv listings and found only ML Motion Inbetweener and research papers without weights. A tool announced only on social media could have been missed.
- **The in-betweener on locomotion** (dash in, walk home) was not tested; only one attack was.
- None of this is legal advice.

## 7. Sources

All opened on 2026-12-23. "Copy of" gives the date of the stored copy the reading tool returned.

**Kimodo (NVIDIA)**

- **S1** Kimodo `CHANGELOG.md` (entries 2026-04-10, 2026-04-13, 2026-04-24, 2026-05-03, 2026-10-15), repository commit `e1c219c99b4b94ba48be1fb6a1cbc64ecee4c954` (2026-10-15). Read in a git clone. https://github.com/nv-tlabs/kimodo — verified
- **S2** Kimodo documentation, Quick Start (copy of 2026-12-22) and Command-Line Interface (copy of 2026-12-22). https://research.nvidia.com/labs/sil/projects/kimodo/docs/getting_started/quick_start.html and https://research.nvidia.com/labs/sil/projects/kimodo/docs/user_guide/cli.html — verified
- **S3** Kimodo code, `kimodo/model/load_model.py` (text encoder LLM2Vec Meta-Llama-3-8B-Instruct, bfloat16) and `kimodo/model/llm2vec/llm2vec_wrapper.py` (`TEXT_ENCODER_DEVICE`). Same clone. — verified
- **S4** Hugging Face model card, `nvidia/Kimodo-SOMA-RP-v1.2` (copy of 2026-12-18). https://huggingface.co/nvidia/Kimodo-SOMA-RP-v1.2 — verified
- **S5** Kimodo repository files: `LICENSE` (Apache-2.0, per the Project Information page), `Dockerfile` (`FROM nvcr.io/nvidia/pytorch:24.10-py3`), `pyproject.toml`, `kimodo/assets/demo/examples/`. Same clone; licence statement at https://research.nvidia.com/labs/sil/projects/kimodo/docs/project_info.html — verified
- **S16** Kimodo documentation, Best Practices / limitations (copy of 2026-12-22). https://research.nvidia.com/labs/sil/projects/kimodo/docs/key_concepts/limitations.html — verified
- **S17** Kimodo documentation, Constraints JSON Format (copy of 2026-12-23) and Output Formats (copy of 2026-12-22). https://research.nvidia.com/labs/sil/projects/kimodo/docs/user_guide/constraints.html and https://research.nvidia.com/labs/sil/projects/kimodo/docs/user_guide/output_formats.html — verified
- **S18** Kimodo documentation, Installation (copy of 2026-12-22). https://research.nvidia.com/labs/sil/projects/kimodo/docs/getting_started/installation.html — verified

**ML Motion Inbetweener**

- **S6** GitHub release v1.0.0, `ml-inbetweener-blender-win64-v1.0.0.zip` (87,002,297 bytes; files dated 2026-12-06), downloaded and unpacked. https://github.com/lopezmauro/ml-Inbetweener/releases — verified
- **S7** CG Channel, "ML Motion Inbetweener is a free AI inbetweener for Maya and Blender", Jim Thacker, 2026-12-07. https://www.cgchannel.com/2026/12/ml-motion-inbetweener-is-a-free-ai-inbetweener-for-maya-and-blender/ — reported; and Digital Production, Bela Beier, 2026-12-15 (copy of 2026-12-23). https://digitalproduction.com/2026/12/15/ml-motion-inbetweener-maya-blender/ — reported
- **S8** ML Motion Inbetweener repository, commit `20f5a80a5ef7ed11284203706184d8a0ab2a3375` (2026-12-17): README, `LICENSE` (GPL-3.0), and `MODEL_LICENSE.txt`, `model/model_meta.json`, `inference/pipeline.py` from the release package. https://github.com/lopezmauro/ml-Inbetweener — verified

**HY-Motion and FlowHMR (Tencent)**

- **S9** HY-Motion 1.0 repository, commit `c71ea6c694d8f221c742ff435d9447fa88f91707` (2026-11-13): README (model table, VRAM, news of 2026-10-30 about FlowHMR), `hymotion/utils/t2m_runtime.py`, `hymotion/utils/smplh2woodfbx.py`, `hymotion/pipeline/motion_diffusion.py`. Read in a git clone. https://github.com/Tencent-Hunyuan/HY-Motion-1.0 — verified
- **S10** HY-Motion 1.0 `License.txt` (Tencent HY-Motion 1.0 Community License: Territory, section 4 commercial terms, 5c, 6d). Same clone. — verified
- **S11** FlowHMR repository README (copy of 2026-10-05). https://github.com/flowhmr/flowhmr — reported

**Video and other tools**

- **S12** Rokoko, "Rokoko Vision" product page, Vision 3.0 and Create plans (copy of 2026-12-22). https://www.rokoko.com/products/vision — verified page
- **S13** Hugging Face model card, `facebook/sam-3d-body-dinov3` README (copy of 2026-12-17). https://huggingface.co/facebook/sam-3d-body-dinov3/blob/main/README.md — verified
- **S14** arXiv 2612.07664, "MotionEVA: Real-Time Streaming Text-to-Motion Synthesis with Empirical Variational Autoencoders", submitted 2026-12-07 (copy of 2026-12-15). https://arxiv.org/abs/2612.07664 — verified page
- **S15** XR Animator (SystemAnimatorOnline) releases page (copy of 2026-10-21). https://github.com/ButzYung/SystemAnimatorOnline/releases — verified page
- **S19** aimocapfree.com, "Rokoko Vision Review (2026): Free AI Mocap After 3.0", 2026-12-06 (copy of 2026-12-22). https://aimocapfree.com/rokoko-vision-review/ — reported

**Repo and earlier reports (commit `d1637f9`)**

- Brief 14: `docs/research/results/14-animation-sources-and-motion-generation.md`.
- C01: `docs/research/animation/results/C01-basic-attacks.md` (hand speeds, strike length, `--segments` advice) and `C01-scripts/`.
- `tools/anim/import_clip.sh`, `tools/anim/import_clip.gd` (`_map_source`, `_auto_table`, `SIDE_ALIASES`), `tools/anim/pose_lib.gd` (required bones), `tools/anim/bonemaps/mixamo.json`, `tools/blender/anim_to_glb.py`, `tools/anim/sheet.sh`.

**Tools run**

- Godot 4.8-stable Linux, `v4.8.stable.official.6b1d9928d`, from the official GitHub release.
- Blender 5.3.1 as the `bpy` package from PyPI; PyTorch 2.16.0, ONNX Runtime 1.32.0, NumPy, SciPy from PyPI.
