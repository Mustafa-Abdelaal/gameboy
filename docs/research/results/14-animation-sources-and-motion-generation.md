# 14 · Animation sources and motion generation

> **Read this first**
> **Answer:** for a new character's 8 combat clips, build from libraries (the CC0 Quaternius clips already in the repo, plus free Mixamo and Rokoko packs), then sharpen the timing in Cascadeur Indie ($19 for one month) or Blender. AI text-to-motion is not good enough yet for fast stylised attacks. Phone-video mocap (QuickMagic or Move One, about $12 to $18 a month) is the fallback for moves no library has.
> **Confidence:** high on licences, prices, formats and our import routes (read at the source or run on 2026-12-14). Medium on quality, because no AI model or paid tool could be run here (model downloads blocked, no sign-ups).
> **Next step:** fix the BVH speed bug in `tools/blender/anim_to_glb.py` (one line, section 1) and the 30 fps bake from brief 04, then build the 8 clips as section 5 describes: about one working day.

Repo state read: `main` at `b11a3e6` (2026-12-14). Engine for tests: Godot 4.8-stable Linux (`6b1d9928d`) on a scratch copy of the repo, with Blender 5.3.1 run as the `bpy` Python package. All research done 2026-12-14 unless a source says otherwise. Nothing in the game code or content was changed; all test files stayed in scratch.

Marks used on every claim:
- **verified**: I read it in the primary source (the licence text, the vendor's own page, the repo's code) or ran it myself.
- **reported**: a second-hand source (forum, news site, review), or a vendor page I could only read in a stored copy dated a day earlier.
- **guess**: my judgement, with the reason given.

---

## 1. What the brief gets wrong or already has

Read these first: four of them change what to do.

1. **The public repo holds files whose terms likely forbid sharing them.** The brief says licences are "out of scope" for a private hobby build, but the GitHub repo is public (results 03 and 05 noted the same). Two sets matter here:
   - **38 Mixamo `.fbx` clips** in `assets/animations/stock/` [R2, R7, verified]. Adobe's FAQ allows Mixamo in commercial and non-commercial games [S1, verified] but says nothing about sharing the raw files. Two Adobe Community posts by non-staff members say the raw character and animation files must not be distributed: "really the only thing you can't do is distribute the raw character and animation files" [S2, reported, 2022-09-29]. A 2020 thread asking exactly about an open-source GitHub game repo got no answer from Adobe, only "ask Adobe directly via Customer Care" [S3, reported]. So: **not proven forbidden, but likely**. The safe fix is to keep the `.fbx` files out of git (a private repo, or `.gitignore` plus the shopping list in `docs/pipeline/mixamo-shopping-list.md` to re-download them).
   - **`assets/animations/shared/sente_mais_1.json` and `_2.json`**, converted from an MMD dance whose pack rules are "credit with a link, no redistribution" [R2, verified as written in `docs/assets.md`]. A converted copy is still a copy (**guess**, not legal advice). Same fix.
2. **A lot is already solved.** The repo already has:
   - **~30 combat clips under CC0** (free for anything, sharing included) in the Quaternius Universal Animation Library 1 and 2 [R8, verified by reading the glb files]: `Sword_Attack`, `Sword_Regular_A/B/C` with recoveries, `Sword_Regular_Combo`, `Sword_Heavy_Combo`, `Sword_Dash`, `Sword_Block`, `Punch_Jab`, `Punch_Cross`, `Melee_Hook`, `Shield_Dash`, `Shield_OneShot`, `OverhandThrow`, `Spell_Simple_*` (enter, loop, shoot, exit), `Pistol_Shoot`, `Roll`, `Hit_Chest`, `Hit_Head`, `Hit_Knockback`, `Death01`. The pack page lists it as CC0 and "free to use in personal, educational and commercial projects" [S4, verified].
   - **Import routes for every common format** except Collada (DAE) and VRMA: glTF/GLB and FBX direct, BVH through Blender, VMD through our own converter, Unity `.anim` through `unity_anim_to_glb.py` [R3, R4, R5, R6, verified]. Section 3.6 maps them.
   - **A procedural recipe tool** for hand-made clips (`author-animation`, `docs/pipeline/authoring-animations.md`) [R12, verified].
   So this brief is about the gaps (spear, gun, magic, anime-style timing, new moves), not about getting a first library.
3. **Bug found: BVH clips import at the wrong speed.** `tools/blender/anim_to_glb.py` imports BVH with Blender's defaults, which ignore the frame time stored in the BVH file and play every frame at the scene's 24 fps [R5, verified]. I tested it: a 1.2 s, 60 fps BVH slash became a **3.04 s** clip in Godot, 2.5 times too slow. A normal 30 fps mocap file would come out 1.25 times too slow. Adding `update_scene_fps=True, update_scene_duration=True` to the `bpy.ops.import_anim.bvh(...)` call fixed it (1.22 s) [verified, run 2026-12-14, Blender 5.3.1 and Godot 4.8]. Every BVH source in this report (Bandai Namco, mocap tools, MoMask) goes through this line, so fix it before using any of them.
4. **Fast attacks lose detail at the 30 fps bake.** Brief 04 already found that `import_clip.gd` bakes every clip at 30 keys per second [R9, verified there]. My fixed BVH test came out with 38 keys per bone for 1.22 s, so the 0.1 s swing of the slash got only about 3 keys [verified]. For fast stylised attacks this matters more than for idles: apply brief 04's fix (`doc.generate_scene(state, fps)`) before judging any source's "snap".
5. **Collada (`.dae`) cannot be converted with the repo's Blender route any more.** Blender removed Collada in 5.0 [S5, reported; S6 says "legacy, to be removed in 4.5 LTS or 5.0"]. In my Blender 5.3.1 test the Collada import operator does not exist [verified]. `import_clip.sh` already refuses `.dae` [R3, verified]. If a pack ships only DAE, convert it with Blender 4.5 LTS or Cascadeur (section 3.3).
6. **Mixamo's "current state" (a gap the brief names):** it still works, is still free and still allows game use [S1, verified]. It has had outages: logins and downloads broken 16 to 19 June 2025 [S7, reported] and a short outage in July 2026 [S8, reported]. I found no end-of-life notice. For **anime-style acting** it is weak: its clips are realistic Western mocap with long wind-ups and soft recoveries (**guess**, from the 38 clips' lengths in `stock_clips.json`, e.g. `Stable Sword Inward Slash` 2.2 s, `Hook Punch` 2.17 s [R7, verified lengths]). Expect to retime them.

---

## 2. Words used here

- **Clip**: one animation, like "slash" or "idle".
- **Rig / skeleton**: the bones a clip moves. Clips made for one rig must be **retargeted** (copied onto another rig by matching bone names and rest poses). Brief 13 covers retargeting quality and tools (see [`13-animation-quality-and-retargeting.md`](13-animation-quality-and-retargeting.md)); this report only checks that a source can reach our importer.
- **Mocap (motion capture)**: recording a real person's movement. **Video mocap** does it from ordinary video with AI pose tracking, no suit.
- **Text-to-motion**: an AI model that turns a sentence ("a fast sword slash") into a clip.
- **BVH, FBX, glTF/GLB, VMD, DAE**: file formats. BVH holds only a skeleton and its motion. FBX and glTF can hold meshes too. VMD is MikuMikuDance's format. DAE is Collada.
- **SMPL / AMASS**: a research body model and the big mocap collection built on it. Most AI motion models are trained on it and output it. Both are **non-commercial** licences [S30, verified for AMASS].
- **CC0**: no rights reserved; use, change and share freely. **CC BY-NC**: credit required, no commercial use. **ND** (no derivatives): you may not change it.
- **Bake**: turning a smooth motion curve into a fixed number of keys per second.

---

## 3. Findings

### 3.1 Animation libraries (brief item 1)

"Public repo?" answers one question: may the raw files be committed to this public GitHub repo. A game build that embeds the clips is a different question, and most licences below allow that.

| Source | What it gives for combat | Rig and format | Cost | Licence for use / for this public repo | Porting effort | Mark |
|---|---|---|---|---|---|---|
| **Quaternius UAL 1 + 2** (have) | ~30 combat clips: sword combos split into hits plus recoveries, punches, shield, spell, pistol, roll, hits, death | Own humanoid rig; FBX, GLB, Blend | Free; "Source" version paid (price shown only as an image) | CC0: anything goes / **yes** | Done: already imported | verified [S4, R8] |
| **Mixamo** (38 in repo) | Big library of realistic mocap: sword, kicks, capoeira, punches, magic, deaths | Mixamo rig; FBX (we download "without skin, 30 fps") | Free with an Adobe ID (not Enterprise IDs, not China) | Games allowed / **probably no** for raw files | Low: `match_bonemap.py` has a `mixamo` template | verified [S1]; sharing reported [S2, S3] |
| **Rokoko free packs** (web) | "13 free fight animations", "10 free fight and weapon animations", "263 magic-themed assets", a free pack by stunt actor Eric Jacobus | FBX, Mixamo / UE / HumanIK skeletons, 30 fps, some with fingers | Free, but each needs a sign-up form (name, email, marketing consent) | "From passion project to commercial use" / redistribution not stated: **treat as no** | Low (Mixamo skeleton) | verified page text [S9, S10]; terms reported |
| **Rokoko Motion Library** (in Rokoko Studio) | "Thousands" of paid and 100 to 150 free mocap assets; filter by fight | FBX via Rokoko Studio (Windows 10+ / macOS 11+) | Free assets need a Rokoko account; paid assets priced per asset | Licence "limited, revocable", lasts only while you keep an account; no redistribution [S11 §5.1, 5.3, verified] / **no** | Medium (install Studio) | verified [S11]; counts reported |
| **Kevin Iglesias "Human Melee Animations FREE"** (itch.io) | 94 melee files; a Godot retargeting tutorial is linked | FBX for Godot/Unreal plus Blender sources | Name your price; full pack paid | Not stated on the page / **unknown, treat as no** | Low; a buyer used Godot's BoneMap | verified page [S12]; licence unknown |
| **MoCap Online free sword pack** (itch.io) | Free sample of their sword mocap | FBX, iClone, Unity, UE4, BIP, Blender | Free; full packs paid | Not stated on the page / **unknown, treat as no** | Low | reported [S13] |
| **Fab (Epic) packs** | Thousands of paid combat packs | FBX (often UE mannequin) | Typically $10 to $100 (**guess**) | Fab "Standard License": any tools, share only with collaborators via a private repo [S14, verified]. Older "UE-Only" content and Epic's own Game Animation Sample are Unreal-only [S15 §5a, verified; S16, reported] / **no** | Low to medium (`ue_mannequin` template exists) | as shown |
| **Unity Asset Store packs** | Same kind | FBX or Unity-only formats | Paid | Use in other engines allowed; no standalone redistribution; raw files must not be extractable from the build [S17, S18, verified] / **no** | Medium: some ship only `.anim` | verified |
| **Bandai Namco Research Motion Dataset** | 2 sets of professional mocap; set 1 has kick, punch, slash in a "normal" style, plus walks and actions in 15 styles (angry, proud, giant, "chimpira", etc.) | BVH, 30 fps | Free | **CC BY-NC 4.0**: fine only if the game is never sold; commit allowed with credit | Medium: BVH route + speed fix | verified README and licence [S19]; files not downloaded (stored in Git LFS, unreachable here) |
| **Ubisoft LaFAN1** | 77 sequences incl. 5 fight sequences | BVH, 30 fps | Free | **CC BY-NC-ND 4.0**: "no derivatives"; retargeting and trimming are changes, so **avoid** (**guess** on how ND applies) | Medium | verified licence [S20] |
| **MMD motion sites** (Booth, BowlRoll) | Mostly dances; few combat sets | VMD (some BVH) | Free or cheap | Typical terms: no redistribution, and often **no use inside games**. Example: a free combat set on Booth bans "embedding in self-made games" [S21, verified] | Low (`import_vmd.sh`) | verified for that one pack |
| **OpenGameArt** | Mixed; few humanoid combat clips found in search | Varies | Free | Per item (CC0 to GPL) | Varies | not checked item by item; **guess** that few beat UAL |

**What this means.** For a public repo, only CC0 sources (Quaternius) and attribution licences you are happy to follow are safe to commit. Everything else (Mixamo, Rokoko, itch packs, Fab, Unity) can be used in the game but should live outside git, with a download list instead, as the Mixamo shopping list already does.

### 3.2 AI motion generation (brief item 2)

#### Text-to-motion

| Tool | What it gives | Output | Cost and needs | Licence of the output | Fit for fast stylised attacks | Mark |
|---|---|---|---|---|---|---|
| **MDM** (Motion Diffusion Model, 2022) | Research model, text to 6 to 10 s motion | SMPL joint positions (needs a converter to BVH) | Free; GPU; weights on Google Drive | Code MIT; trained on HumanML3D, which is built on AMASS (non-commercial) | Weak (**guess**: training data is everyday motion) | verified licences [S22, S30, S31] |
| **MotionGPT** (2023) | Text and motion in one language model | SMPL | Free; GPU | Code MIT; same data issue | Weak (**guess**) | verified [S23] |
| **MoMask** (2023) | Best of the open 2023 models on benchmarks (**reported** from its paper) | **BVH** directly | Free; its Hugging Face demo runs on CPU | Code MIT; same data issue | Weak to medium (**guess**) | verified README [S24] |
| **MotionLCM** | Fast version of the above | SMPL | Free | **Non-commercial** research licence | Weak | verified [S25] |
| **HY-Motion 1.0** (Tencent, Dec 2025) | 1 billion parameter model, larger training set | SMPL-style | Free; needs a 24 to 26 GB GPU | Custom licence (not read: the page did not load) | Unknown | reported [S26] |
| **Kimodo** (NVIDIA, March 2026) | Text plus constraints: keyframes, hand and foot targets, root path. That makes it the most "directable" open model | NPZ, AMASS NPZ, MuJoCo CSV | Free; about 17 GB GPU | Code Apache-2.0; weights under NVIDIA model licences; trained on 700 h of commercial mocap | Medium (**guess**: you can pin the hit pose) | reported [S27] |
| **Rokoko Create** (web, April 2026) | Text-to-motion, generation free | FBX via Rokoko Studio | Starter $0: 5 clips a month; Basic $12/month ($10 yearly): 100 clips | Rokoko terms; output is yours (User Content) [S11 §6.3] but no AI training use | Unknown (**guess**: realistic, not anime) | reported [S28, S29]; terms verified [S11] |
| **Uthana** (web/API) | Text-to-motion 3.0 | Not listed on the price page | Pay per use: $0.10 per second (Mini $0.075); $5 free credit; new subscriptions stopped Aug 2026 | Commercial use "included" only with paid usage | Unknown | verified page [S32] |
| **DeepMotion SayMotion** | Text-to-motion from the DeepMotion company | FBX, BVH, GLB | Prices not readable | Free tier personal use only | Unknown | reported [S33] |
| **Cascadeur AI Cloud** (2026.3) | Text-to-motion and video mocap inside Cascadeur | Cascadeur scene, then FBX/glTF | Credits; "test phase" | Cascadeur plan terms | Unknown, very new | verified blog [S34] |

**Verdict on text-to-motion for our attacks (guess, reasoned):** the open models learn from everyday mocap (HumanML3D, built on AMASS). A prompt like "fast anime sword slash" gives a plausible but slow, generic arm swing, with foot sliding and no clear hit pose. The output also carries the non-commercial AMASS/SMPL licence question. The commercial tools train on their own mocap, which helps the licence but not the style. **Use text-to-motion only for filler** (idle variations, taunts, victory poses), not for the 8 attacks. Kimodo's keyframe constraints are the one approach that could produce a directed attack, but it needs a 17 GB GPU and was not testable here.

**Not tested, and why:** every open model's weights sit on Hugging Face or Google Drive, and both were blocked from this sandbox. The commercial tools need sign-ups, which the task rules forbid. So the quality column is reasoning, not measurement.

#### Video-to-motion (also brief item 4)

| Tool | What it gives | Output | Cost | Licence / limits | Mark |
|---|---|---|---|---|---|
| **QuickMagic** | Single video to full-body mocap, with hands | Free: FBX only. Paid: FBX, BVH, VMD, Unity Anim, Mixamo, UE | Free: 30 s videos. Basic $11.90/month billed yearly (60 s), Pro $39.90 | Free tier: no commercial licence; paid plans include one (QuickMagic's own plan page, read 2026-12-14 but not kept as a link: reported) | prices reported [S35, page checked 2026-11-14 by the site] |
| **Move One** (Move AI) | iPhone app, single camera | FBX/USD (**reported**) | Free: 30 credits once, 30 s videos. Starter $18/month (60 credits), Standard $48 | Commercial terms not on the page | verified page [S36] |
| **DeepMotion Animate 3D** | Web, video to mocap, hands and face extra | FBX, BVH, MP4, GLB (GLB only for custom characters) | Freemium 60 s a month, **personal non-commercial only**; 1 credit = 1 s | Paid plan needed for licensed animation | verified FAQ [S33] |
| **Plask** | Web mocap plus a simple editor | FBX, GLB, BVH | Free 15 s a day; Standard $18/month yearly (10 min/month); Pro $50 | Commercial terms not on the page | verified page [S37] |
| **Rokoko Vision** | Web video mocap | Free: FBX. Paid: FBX and BVH | Free 30 s a month; Basic $12 ($10 yearly) 600 s | Rokoko terms | reported [S29] |
| **Autodesk Flow Studio** (ex Wonder Studio) | Video mocap among many VFX tools | FBX (body, hands) | Free 300 credits a month; mocap costs 10 credits per second (about 30 s free); paid prices not shown | Not stated for Free | verified page [S38] |
| **Radical** | Was a cheap web mocap | n/a | **Closed**: Autodesk bought the core tech, web portal shut 6 July 2026 | n/a | reported [S39] |
| **XR Animator** | Free webcam/video mocap app (MediaPipe-based), web or desktop | **BVH, glTF, VMD**, VRMA | Free | App code CC BY-NC-SA; claims no rights over what you make | reported [S40] |
| **FreeMoCap** | Free, open, best with 2 or more webcams | BVH, FBX via Blender add-on (**reported**) | Free | AGPL-3.0 (applies to the code, not your clips) | verified licence [S41] |
| **GVHMR, WHAM, TRAM** | State-of-the-art research video-to-motion | SMPL | Free; GPU | GVHMR: licence bans commercial "animation production for entertainment". WHAM, TRAM: MIT code but need SMPL (non-commercial, registration) | verified [S42, S43, S44] |
| **MMD auto-trace 4** | Video to MMD motion | VMD | Free; CUDA GPU, SMPL model | MIT code; SMPL non-commercial | verified [S45] |

**Clean-up effort (guess, from how single-camera tracking works):** expect foot sliding, jitter in hands, lost limbs when an arm crosses the body, and smeared wrists during fast swings (video motion blur). Record at 60 fps in good light, side-on to the swing, in tight clothes, and act the move **slower and bigger** than the final, then speed it up in the editor. Budget 15 to 30 minutes of clean-up per 2-second clip. Cascadeur 2026.3's new "Mocap Cleaning" tool targets exactly jitter and sliding [S34, verified].

### 3.3 Cascadeur and physics-assist tools (brief item 3)

| Plan | Price | Export | Limits | Mark |
|---|---|---|---|---|
| Free | $0 | **`.casc` only** (no FBX, no glTF) | Non-commercial; 300 frames and 120 joints per scene | verified [S46] |
| Indie | $19/month, or $8/month billed yearly ($96/year); yearly includes a perpetual licence | CASC, FBX, DAE, USD, **glTF** | Revenue under $100k | verified [S46] |
| Pro | $49/month, or $33/month yearly | Same, plus retargeting | | verified [S46] |

- **What it gives:** AutoPosing (drag a hand, the body follows), AutoPhysics (fixes balance, arcs and timing so jumps and swings look weighty), AI inbetweening (since 2025.1), animation layers (2026.2), mocap cleaning and an MCP connection for assistants such as Claude Code (2026.3) [S34, S47, verified].
- **Runs on:** Windows 10/11, Ubuntu 20.04 to 22.04, macOS 13.3+, 4 to 8 GB RAM [S46, verified]. The owner's Windows machine qualifies.
- **Imports:** FBX, DAE, USD, GLB/glTF/VRM. **No BVH** [S48, verified]; convert BVH to FBX or GLB first.
- **Learning curve (guess):** a few hours to pose a clip with AutoPosing; a day or two to be comfortable. It is built for exactly this job: key poses for a stylised attack, with physics filling in weight.
- **Free alternative:** Blender (free) with the Graph Editor can retime and exaggerate, but has no auto-physics. The repo already uses Blender.
- **MCP note:** the 2026.3 MCP link means Claude Code could drive Cascadeur on the owner's machine. Not tried; worth a look once the owner has it installed.

### 3.4 Webcam and phone mocap (brief item 4)

Covered in the video table above. In short:

- **Free and local:** XR Animator (exports BVH and glTF directly, so it fits our importer) or FreeMoCap (better with two webcams). Quality is lowest; fine for blocking out a move.
- **Cheap and better:** QuickMagic Basic ($11.90/month yearly, BVH and FBX, commercial) or Move One Starter ($18/month, iPhone). One month is enough for 8 clips.
- **Avoid for a game:** research models (GVHMR, WHAM, TRAM) because of SMPL and their own non-commercial terms, and every tool's free tier where it says non-commercial (DeepMotion, QuickMagic).

### 3.5 Tests run in scratch

| Test | Result | Mark |
|---|---|---|
| Synthetic 60 fps BVH (my own made-up fast right-arm slash, CMU-style bone names, 1.2 s) through the repo's `anim_to_glb.py` with Blender 5.3.1 | Clip length 3.04 s (wrong, plays at 24 fps) | verified |
| Same with `update_scene_fps=True, update_scene_duration=True` | 1.22 s (right) | verified |
| Both through `tools/anim/import_clip.sh` onto the mannequin | Bone names recognised automatically (21 bones); shoulder rest-pose difference of 39° corrected; arms clear the body; fixed clip has 38 keys per bone (30 fps bake) | verified |
| Frame strip with `tools/anim/sheet.gd` (front and side) | Wind-up, slash across the body and follow-through read correctly on the mannequin | verified (looked at the image) |
| Blender 5.3.1 importers | BVH, FBX, glTF, USD present; **Collada absent** | verified |
| Any AI model, any paid or sign-up tool, Bandai Namco or LaFAN1 files | Not run: downloads blocked (Hugging Face, Google Drive, Git LFS) or sign-up needed | n/a |

### 3.6 Format conversion map (brief item 6)

How each format reaches `import_clip.gd` today. "Works" means verified in the repo's code; tested rows say so.

| Format | Where it comes from | Route to our library | Status and catch | Mark |
|---|---|---|---|---|
| **glTF / GLB** | Quaternius, Cascadeur (paid), Plask, DeepMotion (custom chars), XR Animator | `import_clip.sh file.glb`: Godot `GLTFDocument` at runtime | Works. Baked at 30 fps until brief 04's fix | verified [R3, R4, R9] |
| **FBX** | Mixamo, Rokoko, itch packs, Fab, QuickMagic, Move One, DeepMotion, Cascadeur (paid) | `import_clip.sh file.fbx`: Godot `FBXDocument` (ufbx) | Works. Same 30 fps bake | verified [R3, R4] |
| **BVH** | Bandai Namco, LaFAN1, MoMask, QuickMagic, Plask, DeepMotion, XR Animator, Rokoko (paid) | `import_clip.sh file.bvh` → Blender `anim_to_glb.py` → GLB → as above | Works **but plays too slow** until the one-line fix in section 1 | verified, tested |
| **VMD** | MMD sites, QuickMagic, XR Animator, MMD auto-trace | `import_vmd.sh` → `vmd_to_shared.py` → shared JSON clip | Works; MMD terms usually forbid game use | verified [R6] |
| **Unity `.anim`** | Unity Asset Store, HSR | `unity_anim_to_glb.py` onto a rigged GLB | Works for HSR; needs the matching rig | verified [R13] |
| **DAE (Collada)** | Older packs, Cascadeur export | Refused by `import_clip.sh`; Blender 5.x cannot read it | Convert in Blender 4.5 LTS or Cascadeur to FBX/GLB first | verified [R3]; Blender removal reported [S5] |
| **VRMA** | XR Animator, VRoid tools | Refused by `import_clip.sh` (exit 4) | Export BVH or glTF from XR Animator instead | verified [R3] |
| **USD** | Move One, Cascadeur, Flow Studio | Not in `import_clip.sh` | Open in Blender (importer present in 5.3.1), export GLB | verified (Blender check) |
| **`.casc`** | Cascadeur Free | None | Needs a paid Cascadeur plan to export FBX/glTF | verified [S46] |
| **SMPL / AMASS `.npz`** | MDM, MotionGPT, Kimodo, GVHMR, WHAM | None | Needs a converter script to BVH (**guess**: small Python job), plus the SMPL licence issue | verified that no route exists |
| **MP4** | Preview exports | Not usable | n/a | n/a |

---

## 4. Options and recommendation (brief item 5)

The job: one new original character, 8 combat clips (say idle, basic attack, light skill, heavy skill, ultimate, hit, block or dodge, defeat), best result per hour.

| Option | What it gives | Cost | Time for 8 clips (guess) | Risk |
|---|---|---|---|---|
| **A. Library, then retime** (recommended) | Real mocap weight from UAL2 / Mixamo / Rokoko free packs, sharpened to anime timing | $0, or $19 for one month of Cascadeur Indie | 1 working day | Library moves look generic until retimed; non-CC0 files must stay out of git |
| **B. Cascadeur from scratch** | Fully stylised key poses with physics-correct in-betweens | $19 (one month Indie) or $96/year | 2 to 4 days for a beginner | Learning curve; quality depends on posing skill |
| **C. Phone mocap of yourself** | Any move you can act, with real weight | $12 to $18 for one month | 1 to 2 days incl. clean-up | Fast swings blur; you must act well; clean-up time |
| **D. AI text-to-motion** | Fast filler | $0 to a few dollars | Hours, then much fixing | Generic, slow-looking attacks; licence questions for open models |
| **E. Procedural recipes** (`author-animation`) | Exact timing control, no licence issue | $0 | Hours per clip | Stiff without a mocap base |
| **F. Paid Fab or Unity combat pack** | Many polished stylised clips at once | $10 to $100 (guess) | Half a day | Files cannot go in the public repo; may ship as Unity-only `.anim` |

**Recommendation: Option A, with C as the fallback.**

Why: the repo already holds CC0 sword combos split into hits and recoveries, and Mixamo plus Rokoko's free fight packs cover punches, kicks and magic. Every one of these reaches our importer today. What they lack is anime snap, and that is a timing problem: cut the wind-up, speed up the swing, hold the hit pose a few frames, exaggerate the follow-through. Timing is the fastest thing to fix in an editor. Building from scratch (B) gives the best style but costs a beginner days. AI generation (D) is not there yet for fast attacks.

Fallback: for a move no library has (a spear thrust, a gunslinger pose), record yourself on a phone with QuickMagic or Move One (C), export BVH or FBX, and retime it the same way.

---

## 5. Do first

1. **Fix the two import bugs** (about 15 minutes, a code change for a planning session to approve, not done here):
   - `tools/blender/anim_to_glb.py`: add `update_scene_fps=True, update_scene_duration=True` to `bpy.ops.import_anim.bvh(...)`.
   - `tools/anim/import_clip.gd` line 222: bake at the clip's own rate, as brief 04 says.
2. **Sort the licence question for the public repo** (owner's decision): move `assets/animations/stock/*.fbx` and the SENTE MAIS clips out of git, or make the repo private.
3. **Pick the 8 clips** (1 to 2 hours): start from UAL2 (`Sword_Regular_A/B/C`, `Sword_Heavy_Combo`, `Sword_Dash`, `Sword_Block`, `Hit_Knockback`), the Mixamo shopping list, and Rokoko's free "13 fight" and "10 fight and weapon" packs (sign-up form; keep the files out of git).
4. **Retime** (3 to 5 hours): import with `import_clip.sh --trim`, look at the frame strips from `sheet.sh`, and, where a clip needs more than trimming, retime it in Cascadeur (Indie for one month, $19) or Blender. Rough targets for HSR-like snap (**guess**, to check by playing): wind-up 0.15 to 0.3 s, strike 0.05 to 0.1 s, hold 0.1 s, recovery 0.3 to 0.5 s. Bake at 60 fps once fix 1 lands.
5. **Only if a move is missing:** one month of QuickMagic Basic or Move One Starter, record at 60 fps, export BVH or FBX.

Total: about one working day after the fixes (**guess**).

---

## 6. What I could not check

- **No AI model was run.** Weights for MDM, MotionGPT, MoMask, HY-Motion and Kimodo are on Hugging Face or Google Drive, which this sandbox could not reach. Their quality ratings here are reasoning from their training data, marked **guess**.
- **No commercial tool was tried.** DeepMotion, Move One, QuickMagic, Plask, Rokoko Create/Vision, Uthana, Flow Studio and Cascadeur all need sign-ups or installs on the owner's machine. Prices were read from vendor pages (some only in stored copies a day old); some pages hide prices (DeepMotion, Flow Studio, the Quaternius Source pack).
- **Real mocap files were not imported.** Bandai Namco and LaFAN1 keep their BVH files in Git LFS, which was unreachable. The BVH route was tested with my own synthetic slash instead, so real 30 fps files with root motion and finger bones were not checked.
- **Licence gaps:** Kevin Iglesias and MoCap Online pages state no licence; Rokoko's free packs say "commercial use" but nothing on redistribution; Mixamo's raw-file rule comes from forum posts, not from Adobe's own text; HY-Motion's licence page did not load. None of this is legal advice.
- **The game's commercial plan** is not stated anywhere I read. Non-commercial licences (Bandai Namco, free tiers) are fine only if it is never sold.

---

## 7. Sources

All read on 2026-12-14 unless another date is given.

**Repo (commit `b11a3e6`)**
- R1 `docs/research/14-animation-sources-and-motion-generation.md` (the brief).
- R2 `docs/assets.md`: asset list and licence notes (Mixamo stock, SENTE MAIS).
- R3 `tools/anim/import_clip.sh`: format routing, refusals (dae, vrma, anim).
- R4 `tools/anim/import_clip.gd`: `FBXDocument` / `GLTFDocument`, line 222 `generate_scene`, line 521 fps.
- R5 `tools/blender/anim_to_glb.py`: BVH import call.
- R6 `tools/anim/import_vmd.sh`, `tools/anim/vmd_to_shared.py`.
- R7 `content/animation_catalog/stock_clips.json`, `assets/animations/stock/`.
- R8 `assets/animations/ual1/License.txt`, `ual2/License.txt` (CC0), `UAL1_Standard.glb`, `UAL2_Standard.glb` (animation names read from the files).
- R9 `docs/research/results/04-godot-import-quality-and-cost.md` (30 fps bake).
- R10 `docs/pipeline/mixamo-shopping-list.md`.
- R11 `docs/wayfinder/research/01-free-models-and-animations.md`.
- R12 `docs/pipeline/authoring-animations.md`.
- R13 `tools/anim/unity_anim_to_glb.py`.

**Libraries and licences**
- S1 Adobe, Mixamo FAQ (page last updated 2021-09-14; stored copy 2026-12-13): https://helpx.adobe.com/creative-cloud/faq/mixamo-faq.html — verified.
- S2 Adobe Community, "Mixamo FAQ - Licensing, Royalties, Ownership, EULA and TOS", TylerG 3D (community member), 2022-09-29: https://community.adobe.com/questions-696/mixamo-faq-licensing-royalties-ownership-eula-and-tos-589400 — reported.
- S3 Adobe Community, "Creation of an open source game repository with Mixamo animations", 2020-03-08 (stored copy 2026-11-26): https://community.adobe.com/questions-617/creation-of-an-open-source-game-repository-with-mixamo-animations-568796 — reported.
- S4 Quaternius, Universal Animation Library 2 (stored copy 2026-12-14): https://quaternius.com/packs/universalanimationlibrary2.html — verified.
- S5 Digital Production, "Blender 4.5 Beta: … Collada Gets the Boot", 2025-06-09: https://digitalproduction.com/2025/06/09/blender-4-5-beta-nodes-get-nifty-collada-gets-the-boot — reported.
- S6 Blender DevTalk, "Moving Collada I/O to Legacy Status": https://devtalk.blender.org/t/moving-collada-i-o-to-legacy-status/34621 — verified (first post).
- S7 Adobe Community, "Mixamo is not end of life, it's broken and fixable" and related threads, June 2025: https://community.adobe.com/questions-696/mixamo-is-not-end-of-life-it-s-broken-and-fixable-589870 — reported.
- S8 IsDown, Adobe Mixamo status and incident history (July 2026 outage): https://isdown.app/status/adobe/creative-cloud-mixamo — reported.
- S9 Rokoko, "Rokoko mocap: 13 free fight animations" (stored copy 2026-12-13): https://www.rokoko.com/resources/rokoko-mocap-13-free-fight-animations — verified page; also "10 free fight and weapon animations": https://www.rokoko.com/resources/motion-library-10-free-fight-and-weapon-animations — verified page.
- S10 Rokoko, "Download 263 Rokoko motion capture assets" (stored copy 2026-12-13): https://www.rokoko.com/resources/download-263-rokoko-motion-capture-assets — verified page.
- S11 Rokoko, Studio Terms of Use v2.0.1, effective 2026-07-16: https://www.rokoko.com/studio-term-of-use — verified (§5.1, 5.3, 5.4, 6.3).
- S12 Kevin Iglesias, "Human Melee Animations FREE" (stored copy 2026-12-12): https://kevdev.itch.io/human-melee-animatons-free — verified page.
- S13 MoCap Online, "Free 3D Sword Animation Pack" and devlog of 2024-07-24: https://mocaponline.itch.io/free-3d-sword-animation-pack — reported.
- S14 Fab EULA, Standard License summary (stored copy 2026-12-14): https://www.fab.com/eula — verified.
- S15 Epic Content License Agreement: https://www.unrealengine.com/eula/content — verified (§4, §5a).
- S16 Unreal Engine forum post on the Game Animation Sample being UE-Only, 2024-06-25 — reported.
- S17 Unity Support, "Can I use assets from the Asset Store with other engines" (updated 2025-07-02): https://support.unity.com/hc/en-us/articles/34387186019988-Can-I-use-assets-from-the-Asset-Store-with-other-engines — verified.
- S18 Unity Asset Store Terms of Service and EULA (last updated 2024-12-04): https://unity.com/legal/as-terms — verified.
- S19 Bandai Namco Research Motion Dataset, README and LICENSE: https://github.com/BandaiNamcoResearchInc/Bandai-Namco-Research-Motiondataset — verified.
- S20 Ubisoft La Forge Animation Dataset (LaFAN1), README and licence: https://github.com/ubisoft/ubisoft-laforge-animation-dataset — verified.
- S21 Booth, Mananeko free combat BVH motions, terms (Dec 2023): https://booth.pm/ja/items/5341184 — verified.

**AI text-to-motion**
- S22 Motion Diffusion Model (MDM), LICENSE (MIT): https://github.com/GuyTevet/motion-diffusion-model — verified.
- S23 MotionGPT, LICENSE (MIT): https://github.com/OpenMotionLab/MotionGPT — verified.
- S24 MoMask, README and LICENSE (MIT), BVH output, CPU demo since 2024-08-02: https://github.com/EricGuo5513/momask-codes — verified.
- S25 MotionLCM, LICENSE (non-commercial): https://github.com/Dai-Wenxun/MotionLCM — verified.
- S26 Tencent HY-Motion 1.0, arXiv 2512.23464 (Dec 2025): https://arxiv.org/abs/2512.23464 — reported.
- S27 NVIDIA Kimodo project page and tech report (March 2026): https://research.nvidia.com/labs/sil/projects/kimodo — reported (code licence and VRAM figures read from its repository README during earlier research).
- S28 CG Channel, "Rokoko Create generates full-body animations for free", 2026-04-03: https://www.cgchannel.com/2026/04/rokoko-create-generates-full-body-animations-for-free/ — reported.
- S29 Rokoko pricing (stored copy 2026-12-13): https://www.rokoko.com/pricing — reported (page shows two conflicting price blocks).
- S30 AMASS licence: https://amass.is.tue.mpg.de/license.html — verified.
- S31 HumanML3D (built on AMASS and HumanAct12): https://github.com/EricGuo5513/HumanML3D — verified README.
- S32 Uthana pricing (stored copy 2026-12-13): https://uthana.com/pricing — verified page.

**Video mocap and editors**
- S33 DeepMotion FAQ (stored copy 2026-12-13): https://deepmotion.com/faq — verified page.
- S34 Cascadeur 2026.3 release post: https://cascadeur.com/blog/general/cascadeur-2026-3-mcp-facial-animation-creature-animation — verified.
- S35 iTechGuides, QuickMagic pricing (prices checked by the site 2026-09-20, page updated 2026-11-14): https://www.itechguides.com/products/quickmagic/pricing/ — reported.
- S36 Move AI, Move One pricing (stored copy 2026-12-13): https://docs.move.ai/knowledge/move-one-pricing — verified page.
- S37 Plask pricing (stored copy 2026-12-13): https://plask.ai/pricing — verified page.
- S38 Autodesk Flow Studio, compare plans (stored copy 2026-12-13): https://www.autodesk.com/uk/products/flow-studio/compare — verified page.
- S39 CG Channel, "Autodesk acquires core tech of AI motion-capture firm Radical", 2026-04-09: https://www.cgchannel.com/?p=175200 — reported.
- S40 XR Animator (SystemAnimatorOnline) README (stored copy 2026-10-22): https://github.com/ButzYung/SystemAnimatorOnline — reported.
- S41 FreeMoCap LICENSE (AGPL-3.0): https://github.com/freemocap/freemocap — verified.
- S42 GVHMR LICENSE (PRL v1.0): https://github.com/zju3dv/GVHMR — verified.
- S43 WHAM LICENSE (MIT): https://github.com/yohanshin/WHAM — verified.
- S44 TRAM LICENSE (MIT): https://github.com/yufu-wang/tram — verified.
- S45 MMD auto-trace (MIT): https://github.com/miu200521358 — verified licence of the auto-trace repositories.
- S46 Cascadeur plans: https://cascadeur.com/plans — verified.
- S47 Cascadeur 2026.1 and 2026.2 news: https://digitalproduction.com/2026/04/09/cascadeur-2026-1-adds-unreal-live-link-filament-rendering-and-ai-root-motion/ and https://www.cgchannel.com/2026/08/nekki-releases-cascadeur-2026-2-with-animation-layers/ — reported.
- S48 Cascadeur help, import and export formats: https://cascadeur.com/help/category/327 — verified during earlier research.

**Tools run**
- Godot 4.8-stable Linux, `v4.8.stable.official.6b1d9928d`, from the official GitHub release.
- Blender 5.3.1 as the `bpy` package from PyPI.
