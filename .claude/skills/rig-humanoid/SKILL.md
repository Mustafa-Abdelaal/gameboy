---
name: rig-humanoid
description: Turn a static humanoid 3D model (no skeleton) into one that can play animations in this Godot project. Use when the owner hands over a .glb/.fbx character that has no skeleton, or asks how to rig, skin or animate a model.
---

# Rigging a static humanoid model

**Automated now:** `tools/pipeline.sh all <id>` runs everything below except the Mixamo clicks; see `.claude/skills/character-pipeline/SKILL.md` and `docs/pipeline/README.md`.

**Rigging** = adding a skeleton (bones) to a mesh and telling each vertex which bones move it (skin weights). Without it nothing can animate. A model is already rigged if it has a skin or skeleton; open it in Godot and look for a `Skeleton3D` node, or read the .glb's JSON header and count its `skins` (a rigged model has at least one) and `animations`.

**Without Mixamo's website:** `tools/blender/rig_humanoid.py <id>` builds the skeleton, the skin weights and the hair and cloth bones
in Blender from a small recipe, `pipeline/<id>/rig.json`. An agent can do all of it. Steps: "Without the website" in
`.claude/skills/character-pipeline/SKILL.md`. Use it when nobody can log in, or when the model has hair or cloth that must swing.

The older route, where a person places a few joints on the website:

## The route
Scripts (run from the repo root, relative paths, Blender found by `tools/blender/run_blender.sh`; regression test: `tools/pipeline/blender_pipeline_test.sh`):
- `tools/blender/run_blender.sh tools/blender/inspect_model.py in.{glb,fbx,blend} report.json [--render-dir DIR]` checks a model first (verdict, warnings, far pieces, front/side renders).
- `... prep_for_mixamo.py in out.fbx [--body-only [auto]]` also writes `out.prep.json`; `... attach_extras_to_rig.py original rigged.fbx out.glb [--prep P] [--overrides O.json] [--floating hips|drop] [--report R.json]` reads it.
1. **Prepare the file.** The model must be one mesh in a T-pose or A-pose (arms out), facing the camera, standing at the origin, in FBX or OBJ. Run, with Blender installed:
   `blender -b --python tools/blender/prep_for_mixamo.py -- assets/characters/<name>.glb /tmp/<name>.fbx`
   (joins the many mesh pieces, scales to 1.8 m, puts the feet at the floor, embeds textures). Tested on 2026-12-12 with Blender 5.3.1 (portable, `F:\DevTools\Blender\blender.exe`). Run it from the repo root with relative paths: long absolute Windows paths get split when pasted into the terminal.
   **If the model has wings, a cloak, long hair or floating bits, add `--body-only`** at the end. It drops every piece that reaches far behind the body. Mixamo's auto-rigger failed three times on the full model (it took the wings for arms) and worked on the body-only file.
2. **Auto-rig at Mixamo** (https://www.mixamo.com, free Adobe login). Upload the FBX. It asks you to click chin, wrists, elbows, knees and groin on the model; then it builds the skeleton and skin weights in about a minute. Check the preview: arms and legs should bend without stretching the body.
3. **Download** the rigged character as FBX, "With Skin", T-pose. (Mixamo's terms were not verified by the research; the owner treats this as a private learning project.)
3b. **Put the dropped pieces back:** `blender -b --python tools/blender/attach_extras_to_rig.py -- original.glb rigged.fbx out.glb`. It binds each dropped piece rigidly to one trunk bone (hair to the head, cloak and wings to the hips) and exports one rigged .glb. Tested on 2026-12-12 on the Kiana model. Pieces do not bend or swing, they just follow their bone.
4. **Import into Godot** under `assets/characters/<name>/`. In the Import dock choose **Advanced**, then the **Skeleton3D** node, set **Retarget → Bone Map** to a new BoneMap with the profile `SkeletonProfileHumanoid` (Mixamo bone names map automatically), turn on **Rest Fixer**, reimport. Details: `docs/wayfinder/research/02-godot-model-and-animation-import.md` section 3.
5. **Play animations.** The Universal Animation Library clips (`assets/animations/ual1/`, `ual2/`) are retargeted through the same humanoid BoneMap. Use one shared AnimationLibrary and a plain `AnimationPlayer`.

## Things that go wrong
- Stylized or chibi models (big head, short legs) rig badly: limbs crumple. Pick the joints carefully or choose a model with normal proportions.
- Loose pieces (hair, skirts, weapons) may not follow the body. Rig the body first; attach weapons to a hand bone as separate nodes later.
- Clothing meshes under the body mesh get weighted wrongly. Join only what should move together.

## When this skill is used
Read it and do the steps. Step 2 (Mixamo's website) needs the owner's browser login, so give the owner the prepared file and the exact clicks; an agent does steps 1, 3b, 4 and 5.
