# Godot 4.8: importing 3D character models and playing animations

> **Read this first**
> What this is: how Godot 4.8 turns a .glb/.fbx character into a scene, plays its animations, and shares one animation set across many humanoid models.
> The answer: import models as glTF (.glb) when you can, give every humanoid a BoneMap built on `SkeletonProfileHumanoid`, import the shared animations once as an AnimationLibrary, and play them with a plain AnimationPlayer.
> Next step: follow the checklist in section 4 with one Mixamo or Kenney model, then re-read section 3 before adding a second character.

Researched on 2026-12-11. Sources are the official Godot docs and the Godot source code.
Where I checked the 4.8 text and where I only checked something older is marked per claim. See "Unverified" at the end for things I could not confirm.

## How I checked versions

- The official docs pages I fetched under `docs.godotengine.org/en/stable/` all showed "Godot Engine 4.8 documentation". So every docs claim below is for 4.8 unless I say otherwise.
- For the editor's real behaviour I read the source at the `4.8-stable` tag on GitHub. Its `version.py` says `major = 4, minor = 8, patch = 0, status = "stable"`: https://raw.githubusercontent.com/godotengine/godot/4.8-stable/version.py
- The 4.8 release page (https://godotengine.org/releases/4.8/) mentions two relevant new things: a `BoneSpaceAdjuster3D` node for scaling bones, and "Makima" animation interpolation. I read the first ~100k characters and the rest of that page. I found nothing there about glTF, FBX or animation import changes. This is not proof that nothing changed, only that the page does not say so.

## 1. Import: how a model file becomes a scene

### The formats

- **glTF 2.0 is the recommended format.** It comes as `.glb` (one binary file, textures packed inside) or `.gltf` (text file plus separate binary and texture files). Source: https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/available_formats.html (4.8)
- **FBX is supported through a library called ufbx.** Godot reads the FBX directly. Source: same page (4.8).
- Since **Godot 4.3**, any new FBX file uses ufbx by default. A file that was added in an older project (for example 4.2) keeps the old FBX2glTF importer until you change its importer to `ufbx` in its import settings. Source: same page (4.8).
- **FBX2glTF** is the old way: an outside program converts FBX to glTF first. It needs a separate download and the docs say it is "generally not recommended unless you have a specific reason". You can ignore it. Source: same page (4.8).
- The importer is a per-file choice. In the Import dock, under the **FBX** section, the **Importer** dropdown offers `ufbx` or `FBX2glTF`. Source: https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/import_configuration.html (4.8), and the option list in the source: https://raw.githubusercontent.com/godotengine/godot/4.8-stable/modules/fbx/editor/editor_scene_importer_ufbx.cpp
- A `.blend` file also works, but Godot calls Blender in the background, so Blender must be installed. You do not need this for Mixamo or Kenney assets. Source: available_formats page (4.8).

### How a file gets imported

1. Copy the model file (and its textures if they are separate) anywhere inside the project folder. Godot runs the import when the editor window regains focus. Source: available_formats page (4.8).
2. Godot never edits your source file. It writes a hidden result into `res://.godot/imported/` and a small text file next to the source called `<name>.import`. The `.import` file holds the import settings. Source: https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/import_process.html (4.8)
3. Commit the `.import` files to git. Do not commit `.godot/`. If `.godot/` is deleted, Godot re-imports everything. Source: import_process page (4.8). This matches the repo's own rule in `CLAUDE.md`.
4. Click a model file once in the **FileSystem** dock (bottom-left) and the **Import** dock opens (next to the Scene tab, top-left). Change a setting, then press **Reimport**. If you click another file before pressing Reimport, your change is lost. Source: import_process page (4.8).

### What `.uid` files are

- `.uid` files are tiny text files Godot 4.4 and later writes next to **scripts and shaders** (for example `player.gd.uid`). They store a stable ID so references survive moving or renaming the file. Commit them. Source: https://godotengine.org/article/uid-changes-coming-to-godot-4-4/ (written for 4.4; I did not find a 4.8 page that contradicts it).
- Imported assets such as `.glb` and `.fbx` do not get a `.uid` file. Their ID lives inside the `.import` file. Source: same article.
- So for the model itself you will see `knight.glb` plus `knight.glb.import`. For a script you will see `battle.gd` plus `battle.gd.uid`.

### Where files should live

The Godot docs do not prescribe a folder layout for models (I did not find one). For this repo, `CLAUDE.md` says third-party assets go in `assets/` and every one needs a row in `docs/assets.md`. A simple layout that fits that: `assets/characters/<name>/<name>.glb` for models, `assets/animations/<set name>/` for shared animation files. That layout is my suggestion, not a Godot rule.

### The Import dock settings that matter for a character

All from https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/import_configuration.html (4.8):

- **Root Type:** the node type at the top of the imported scene. Use a type that inherits from `Node3D`, otherwise you cannot move it in the 3D editor.
- **Root Scale / Apply Root Scale:** a size multiplier for the whole model. If **Apply Root Scale** is on, the scale is baked into the meshes and animations and the root node stays at (1, 1, 1). If off, the root node itself gets scaled. Use this to fix a model that is too big or too small.
- **Animation > Import:** must be on to get animations at all.
- **Animation > FPS:** how many samples per second Godot bakes the animation curves to. The docs say there is usually little benefit above 30.
- **Animation > Trimming** and **Remove Immutable Tracks:** shrink the file. Safe to leave as they are.
- **Skins > Use Named Skins:** leave on (default).
- **FBX / glTF > Embedded Texture Handling:** what to do with textures packed inside the file. **Extract Textures** writes them out as normal image files next to the model, which gives more control and smaller scene files. Discard All Textures drops them. The default is Extract Textures (confirmed in the source for FBX: `HANDLE_BINARY_IMAGE_MODE_EXTRACT_TEXTURES` in the ufbx importer file linked above).
- **Advanced...** button (bottom of the dock), or double-click the file: opens the Advanced Import Settings window, where you can preview animations and set per-animation options. Source: https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/advanced_import_settings.html (4.8)

## 2. Node setup of an imported character

### What you get

An imported model becomes a scene (a `PackedScene`). Its parts, as the docs describe them:

- **Skeleton3D:** the bone hierarchy. It stores each bone's name, parent, pose and rest pose (the default pose). Source: https://docs.godotengine.org/en/stable/classes/class_skeleton3d.html and the Skins section of the import_configuration page (4.8).
- **MeshInstance3D:** the visible surface. It holds a mesh (the vertices and weight paint), a skin (the link between mesh and bones) and a path to its Skeleton3D, usually `..`. One model can have several MeshInstance3D nodes (body, head, clothes). Source: import_configuration page, Skins section (4.8).
- **AnimationPlayer:** created by the importer when the file has animations. It holds the animations and plays them. Source: the importer code adds imported animations to an AnimationPlayer's default library, https://raw.githubusercontent.com/godotengine/godot/4.8-stable/editor/import/3d/resource_importer_scene.cpp (4.8-stable)

The exact node tree (for example whether there is an extra `Armature` node above the skeleton) depends on the source file. Open your scene and look.

### Do not edit the imported scene directly

Godot re-imports the whole scene when the source file changes, which wipes manual edits. To add your own nodes, use **inherited scenes**: open the model with **Scene > Open Scene...** and choose to create a new inherited scene from the dialog. You can add nodes but not delete the base nodes, and you cannot edit sub-resources (save them as external files first). Source: import_configuration page, "Scene inheritance" (4.8).

For this game a clean plan is: one small scene per character (`Node3D` root + the inherited model + your own nodes such as an HP bar anchor), so the model file stays untouched.

### AnimationPlayer or AnimationTree?

- The AnimationTree docs say it is for "advanced transitions", and that AnimationPlayer can only do "a fixed cross-fade transition time". AnimationTree adds blend trees, blend spaces, one-shots and state machines. Source: https://docs.godotengine.org/en/stable/tutorials/animation/animation_tree.html (4.8)
- **My recommendation (an opinion, not from the docs): use plain AnimationPlayer.** Your battle plays one event at a time (idle, then attack, then back to idle; hit; death; victory). The battle code already decides what happens, so you do not need a second system deciding transitions. AnimationPlayer has a default blend time (`playback_default_blend_time`) that gives you a smooth cross-fade for free. Source for that property: https://docs.godotengine.org/en/stable/classes/class_animationplayer.html (4.8)
- Reach for AnimationTree later only if you want things like blending a walk and a run by speed, or layered animations (aim while walking). Not needed for a turn-based game.

## 3. Sharing one animation set across many humanoids (retargeting)

### The problem in one paragraph

A Godot bone animation track is addressed by a path to a bone. Two models that merely use the same bone names still cannot share animations, because each bone also has a "rest" transform (its default pose and rotation), and these differ depending on which program exported the file. To share animations you must match both the **bone names** and the **bone rests**. The importer can do both. Source: https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/retargeting_3d_skeletons.html (4.8)

### The three pieces

- **SkeletonProfileHumanoid:** a built-in list of 56 standard humanoid bone names (Root, Hips, LeftUpperLeg, ...), in four groups: Body, Face, LeftHand, RightHand. It is the common vocabulary. Source: https://docs.godotengine.org/en/stable/classes/class_skeletonprofilehumanoid.html (4.8; the 56 / four groups text is from the 4.8-stable class XML: https://raw.githubusercontent.com/godotengine/godot/4.8-stable/doc/classes/SkeletonProfileHumanoid.xml)
- **BoneMap:** a table saying "this model's bone `X` is the profile's `Hips`". Source: retargeting page (4.8).
- **Import post-processing** (the Retarget options): renames the bones to the profile's names, fixes the rest poses, and removes tracks that do not matter. Source: retargeting page (4.8).

### How to set it up (per model file)

From the retargeting page (4.8), with option names and defaults checked against the 4.8-stable source:

1. Select the file in the FileSystem dock and open **Advanced...**.
2. In the left tree of the Advanced Import Settings window, click the **Skeleton3D** node. A **Retarget** section appears on the right with one property, `bone_map`.
3. Click the `bone_map` value, choose **New BoneMap**, then click the new BoneMap and set its `profile` to **New SkeletonProfileHumanoid**. When you set a humanoid profile, Godot auto-maps the bones.
4. Look at the bone list. Red or magenta buttons mean a missing, duplicate or wrongly parented mapping. This does not stop the import, but animations may not transfer correctly. Fix them by hand.
5. Set the options below, then press **Reimport**.

Auto-mapping works by matching bone names with text patterns (it lowercases the name and looks for words like `foot`, `ankle`, `root`, `finger`). The docs recommend common English bone names. The source for this: https://raw.githubusercontent.com/godotengine/godot/4.8-stable/editor/scene/3d/bone_map_editor_plugin.cpp (4.8-stable). If it cannot find a Hips bone it gives up and maps nothing (same file).

### The options, in plain words

Names are as shown in the retargeting page (4.8). Defaults come from the 4.8-stable source files `post_import_plugin_skeleton_renamer.cpp`, `post_import_plugin_skeleton_rest_fixer.cpp` and `post_import_plugin_skeleton_track_organizer.cpp` in `editor/import/3d/`.

| Option | What it does | Default in 4.8 source |
|---|---|---|
| Bone Renamer > Rename Bones | Renames mapped bones to the profile names (Hips, Spine, ...). This is what makes two different rigs look the same to an animation. | on |
| Bone Renamer > Unique Node > Make Unique / Skeleton Name | Gives the skeleton a fixed unique name so animation track paths no longer depend on how the scene tree is nested. | on, name `GeneralSkeleton` |
| Rest Fixer > Apply Node Transforms | Bakes any transform sitting on the skeleton node into the bones. Fixes glTF files exported from Blender without "Apply Transform". Docs warn it can hurt non-skeleton objects in the same file. | on |
| Rest Fixer > Normalize Position Tracks | Scales position tracks by the model's hip height so a walk shared between tall and short models does not slide. Stored as the skeleton's `motion_scale`. | on |
| Rest Fixer > Overwrite Axis (in 4.8 the source shows a dropdown "Retarget Method": None / Overwrite Axis / Use Retarget Modifier) | Forces every model's bone rests to match the profile's reference pose. The docs call it "the most important option for sharing animations in Godot 4", but say it can give "horrible results" if the original rest pose matters. | Overwrite Axis |
| Rest Fixer > Fix Silhouette | Tries to bend an A-pose model toward a T-pose. The docs say: not needed for T-pose models, should be enabled for A-pose models. Cannot fix models that differ too much. | off |
| Remove Tracks > Except Bone Transform | Deletes every track except bone transforms. | off |
| Remove Tracks > Unimportant Positions | Removes position tracks except Root and Hips, so limbs keep their own bone lengths. The docs warn that turning it off may change body shape unpredictably. | on |
| Remove Tracks > Unmapped Bones | Removes tracks of bones that are not in the map. In 4.8 the source makes this a dropdown: None / Remove / Separate Library. | None |

The retargeting page says: when you import something as a shared **AnimationLibrary**, enable the Remove Tracks options. When you import a character as a **scene**, they may need to be off in some cases (for example a character with animated accessories would stop animating those). Source: retargeting page (4.8).

The reference pose the profile expects: T-pose, facing **+Z**, no transform on the skeleton node. Source: retargeting page, Rest Fixer section (4.8).

### Importing the shared animations once, as an AnimationLibrary

Instead of copying an animation set into every character file, import the animation file as a library:

1. Select the animation `.glb`/`.fbx` in the FileSystem dock.
2. In the Import dock, change the **Import As** type at the top from Scene to **Animation Library**.
3. Click **Reimport** and restart the editor when asked.
4. The file is now an `AnimationLibrary` resource that you can add to any AnimationPlayer.

Source: import_configuration page, "Using animation libraries" (4.8). That page says this is "used in some asset pipelines to distribute animations separately from models ... use one set of animations for several characters". The same bone-map and retarget options apply (same section; confirmed by `ResourceImporterScene` handling the "AnimationLibrary" import type, https://raw.githubusercontent.com/godotengine/godot/4.8-stable/editor/import/3d/resource_importer_scene.cpp).

To use it: select the character's AnimationPlayer, then in the Inspector open **Libraries** (Animation Libraries) and add the imported library under a key such as `shared`. Animations in the unnamed (global, empty-key) library are played by their plain name. Animations in a named library are played as `"key/animation"` (for example `"shared/idle"`). The global library having an empty-string key is documented here: https://docs.godotengine.org/en/stable/classes/class_animationmixer.html (4.8). The `"library/animation"` play-name form is how Godot addresses them in the editor; I did not find that sentence on a docs page, see Unverified.

### Mixamo and non-Mixamo models together

- Mixamo is only a source of rigs and animations; Godot has no Mixamo-specific feature. The retargeting docs never mention Mixamo (checked, 4.8). I also grepped the 4.8-stable bone-map source for "mixamo": no hits.
- The principle is: put **every** model (Mixamo-rigged, Kenney, your own) through the same recipe (BoneMap on `SkeletonProfileHumanoid`, Rename Bones on, Unique Node on, Overwrite Axis on, Fix Silhouette on for A-pose models). After that they all have a skeleton called `GeneralSkeleton` with bones named Hips, Spine, and so on, and one animation library works for all of them.
- Mixamo's own FAQ confirms it only rigs and animates **bipedal humanoids**, and its auto-rigger needs: a humanoid shape with clear head/body/arms/legs, no large extra appendages or props, a neutral pose, no other objects in the file, no gaps between parts, centred at the origin, and a clean mesh. Source: https://helpx.adobe.com/creative-cloud/faq/mixamo-faq.html (page says "Last updated on Sep 14, 2021")
- The same FAQ says you may use Mixamo characters and animations royalty-free for personal, commercial and non-profit projects, including video games, and that Mixamo is free with an Adobe ID. Same source. (Check the current Adobe terms before you ship anything.)

### Animations that must loop

- Each Godot `Animation` has a **loop mode**: `LOOP_NONE` (stops at the end), `LOOP_LINEAR` (restarts at the start), `LOOP_PINGPONG` (plays forward then backward). Default is none. Source: https://docs.godotengine.org/en/stable/classes/class_animation.html (4.8)
- **Idle (and any walk or run) needs loop on. Attack, hit, death and victory need it off.** (My recommendation; the loop modes are from the doc above.)
- Imported animations come in as "none" by default. To set it in the editor: open **Advanced...**, select the animation in the left tree, set **Settings > Loop Mode** to `Linear`, and Reimport. The option `settings/loop_mode` (None / Linear / Pingpong) is in the 4.8-stable importer source linked above.
- Alternative: Godot turns on loop automatically for animations whose name in the source file contains `loop` or `cycle` (for example `idle-loop`). Docs: "will be imported as a Godot Animation with the loop flag set". Source: https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/node_type_customization.html (4.8). The code checks for `loop_mode`, `loop` and `cycle` and then removes that word from the animation name (same importer source).
- When you play a looping animation, `animation_finished` never fires (section 5).

### Root motion pitfalls

- Some animation files move the character body away from the origin during the animation (a walk that really travels, or an attack that lunges). If your battle code also moves the unit (it lunges with tweens), you get double movement, or the model snaps back to the start at the end of the clip.
- Godot's root motion feature: set the AnimationPlayer's `root_motion_track` to a bone track and Godot "cancels the transformation visually", so the animation plays in place, and you can read the movement it removed with `get_root_motion_position()`. Source: https://docs.godotengine.org/en/stable/classes/class_animationmixer.html (4.8)
- For a fixed-position turn-based game the simplest approach is to get animations that are already **in place** (Mixamo has an "In Place" checkbox; see Unverified) and keep the Remove Tracks > **Unimportant Positions** option on. That option keeps only the Root and Hips position tracks, which removes limb stretching. Hips position still moves the body up and down (needed for a crouch) and sideways, so check the result.
- The Hips position track is also the thing that carries "drift". If a clip still slides, look at it in the Advanced Import Settings preview, or set `root_motion_track` to the Hips bone so it is cancelled.

## 4. Checklist: first model on screen with an idle animation

Assumes a humanoid `.glb` with an idle animation inside it (for example a Kenney or Mixamo "with skin" export). Names of menus are from the 4.8 docs; where I could not confirm a menu name I say so.

1. Copy the file to `assets/characters/hero/hero.glb` in the project folder (Windows Explorer or WSL, both work, it is the same folder). Switch to the Godot editor window. Godot imports it (a progress bar appears). You now also have `hero.glb.import`.
2. In the **FileSystem** dock, click `hero.glb` once. The **Import** dock shows its settings.
3. Check the file is read as a scene: **Import As** at the top should say **Scene**.
4. If the model is huge or tiny later, come back here and change **Root Scale** (and tick **Apply Root Scale**). For now leave it.
5. Click **Advanced...**. In the left tree, expand the model and click the animation you want as idle. Press the play button in the preview to see it. Set **Settings > Loop Mode** to **Linear**. Click **Reimport**.
6. Create the scene that will use it: **Scene > New Scene**, choose **3D Scene** (root `Node3D`). Rename the root `Hero`.
7. Drag `hero.glb` from the FileSystem dock into the scene tree. This instances the model (a Node3D with the skeleton, meshes and an AnimationPlayer inside). Optional: use an inherited scene instead (section 2) if you want to add nodes inside the model.
8. Add a `Camera3D` and a `DirectionalLight3D` to the scene, or use a test scene that already has them. Move the camera back and up so the model is in frame. Godot's camera looks along **-Z**, and Godot expects a character's front to be **+Z**, so a default-rotated model faces the camera when the camera sits on the +Z side. Source for the front axis: https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/model_export_considerations.html (4.8).
9. Click the model's **AnimationPlayer** node in the scene tree. The animation panel opens at the bottom. In its **Animation** dropdown pick your idle clip and press Play to preview. Then press the **Autoplay on load** button next to the animation list so the clip starts on its own. Source for autoplay: https://docs.godotengine.org/en/stable/tutorials/animation/introduction.html (4.8)
10. Save the scene (`Ctrl+S`), put it in `game/` or wherever scenes of characters will live, then run it with **F6** (Run Current Scene). You should see the model breathing or swaying. If it stays in a T-pose, see pitfalls below.

For the shared-library version (section 3), repeat the retarget setup in step 5 for the model and animation files, then in step 9 add the library to the AnimationPlayer's **Libraries** list.

## 5. Playing animations from GDScript

```gdscript
@onready var anim: AnimationPlayer = $Model/AnimationPlayer

func _ready() -> void:
    anim.play("idle")               # default library; use "shared/idle" for a named library

func play_attack() -> void:
    anim.play("attack")             # attack must NOT be set to loop
    await anim.animation_finished   # waits until the attack ends
    anim.play("idle")
```

Facts behind it, all from the 4.8 class docs:

- `AnimationPlayer.play(name, custom_blend = -1, custom_speed = 1.0, from_end = false)` starts an animation. If called with the animation that is already assigned it resumes it. Source: https://docs.godotengine.org/en/stable/classes/class_animationplayer.html (4.8)
- The animation starts on the next processing frame, not instantly. Call `advance(0)` if you need it to update at once. Same source.
- The signal `animation_finished(anim_name: StringName)` "Notifies when an animation finished playing". **It is not emitted if the animation is looping.** Source: https://docs.godotengine.org/en/stable/classes/class_animationmixer.html (4.8), and the signature in https://raw.githubusercontent.com/godotengine/godot/4.8-stable/doc/classes/AnimationMixer.xml
- `queue(name)` plays a clip after the current one and everything queued before it. A looping clip blocks the queue until you stop it. Source: AnimationPlayer class page (4.8).
- `is_playing()` is true while an animation plays. `current_animation` is the playing clip's name or an empty string. Same page.

How this fits the event-by-event battle: for each event the scene plays the clip and `await`s `animation_finished`. Because only the idle loops, you will never wait on a looping clip by mistake. The signal's `anim_name` lets you check that it is the clip you expected when several things may play.

A safety tip (my suggestion, not from docs): if a clip is missing or misspelled, `play` logs an error and `animation_finished` never fires, so the `await` hangs forever. Check `anim.has_animation("attack")` first and fall back to a short timer.

## 6. Known pitfalls

| Symptom | Likely cause and what to do | Source |
|---|---|---|
| Model is a T-pose and never moves | The AnimationPlayer has no animation selected or playing. Pick one and play it. If it plays but the model still sits in T-pose, the track paths do not match this skeleton (names or Unique Node mismatch). Check the BoneMap on both the model and the animation file. | retargeting page (4.8); this causes the "paths must match" issue described in section 3 |
| Animation makes the body look squashed, stretched or twisted | Bone rests differ between the animation's rig and the model's. Use the same retarget recipe on both, with Overwrite Axis on. A-pose models: turn on Fix Silhouette. | retargeting page (4.8) |
| Model faces away from the camera | Godot treats +Z as a character's front; the camera looks along -Z. Fix by rotating the model scene root 180 degrees about Y, or move the camera, or fix it in the source. | model export considerations page (4.8) |
| Model is huge or tiny | Different tools use different units. Change **Root Scale** in the Import dock and tick **Apply Root Scale**, so the root node stays at scale 1. | import_configuration page (4.8) |
| Skeleton is rotated or scaled oddly, mesh and skeleton offset | The source exported with an un-applied transform. Keep Rest Fixer > **Apply Node Transforms** on (default). In Blender, apply transforms before export. | retargeting page; model export considerations page (4.8) |
| Textures are missing (grey or white model) | FBX or glTF with textures embedded: keep **Embedded Texture Handling** on **Extract Textures** and check the extracted images next to the model. If the file only links to external texture files, copy them into the project next to the model. If you chose **Discard All Textures** you must set materials by hand. | import_configuration page (4.8) |
| Back faces missing, see-through hair or cloth | Blender turns backface culling off by default, so Godot sets cull mode to Disabled for such materials. Turn Backface Culling on in Blender's Material tab and re-export. | available_formats page (4.8) |
| Shading wrong on a model with blend shapes | Blender export: set **Data > Armature > Export Deformation Bones Only** to on. | available_formats page (4.8) |
| Animation names are strange, or loop is not set | Names come from the source file. Check them in Advanced Import Settings, then rename or set Loop Mode there. | import_configuration and node_type_customization pages (4.8) |
| Animated accessories (a cape, a sword on a bone) stop moving after retargeting | Remove Tracks options delete tracks for non-mapped bones. Turn them off for the character scene import. | retargeting page (4.8) |
| Mesh vertices need tangents (normal maps look flat) | Leave **Ensure Tangents** on, or export tangents from the 3D tool. | import_configuration page (4.8) |
| Files from FBX look different after upgrading Godot | A file first imported in 4.2 or earlier still uses FBX2glTF until you switch its **Importer** to `ufbx`. | available_formats page (4.8) |

## Unverified

I could not confirm these from a primary source. Treat them as things to test, not facts.

- **Mixamo download settings.** Mixamo's FAQ (link above) does not cover the download dialog. I could not verify from Mixamo itself: the exact download options ("With Skin" / "Without Skin", FBX format, frames per second, keyframe reduction), the "In Place" checkbox, the requirement to rig a character in a T-pose, or the bone name prefix (commonly reported as `mixamorig:`). These come from general community knowledge only. Open Mixamo's download dialog and read the labels there before you choose.
- **Whether Godot's auto-mapping correctly handles Mixamo's bone names.** The auto-mapper uses text patterns (confirmed in source), and Mixamo's names contain the standard words (Hips, Spine, LeftFoot), so it should work, but I did not test it. Always read the BoneMap list for red buttons after setting the profile.
- **The exact behaviour of "Retarget Method: Use Retarget Modifier"** in the 4.8 Rest Fixer. The 4.8 docs page only describes Overwrite Axis. The dropdown with three values exists in the 4.8-stable source (`retarget/rest_fixer/retarget_method`), but I did not find documentation of the third value.
- **The exact node tree** of a freshly imported .glb or .fbx (for example whether there is an extra `Armature` node). Depends on the file. Check yours in the Scene dock.
- **The `"library/animation"` play-name form** for named libraries. I know the global library has an empty key (documented) and that libraries are looked up by key, but I did not find a docs sentence showing the `"key/name"` string syntax. It is the standard Godot behaviour that the editor's animation dropdown shows (for example `shared/idle`); confirm in your editor's dropdown.
- **What animation names Mixamo FBX files carry after import** (commonly reported as something like `mixamo.com`; every clip having the same name would make a multi-file library awkward). Check in the Advanced Import Settings and rename or use the slices feature if needed. Slices are documented: one timeline cut into several named animations, with a per-slice loop setting (https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/advanced_import_settings.html, 4.8).
- **The menu path to create an inherited scene** in 4.8. The docs say that opening an imported scene with **Scene > Open Scene...** shows a dialog offering it; I did not read the dialog's button labels.
- **Whether 4.8 changed anything in 3D import compared to 4.3 to 4.7.** I read the 4.8 docs and source directly, so the 4.8 statements above hold, but I did not diff them against earlier versions. The `.uid` file article is for 4.4.
- **Mixamo's current terms of use.** The FAQ page I read was last updated Sep 14, 2021. A community search snippet suggested a distribution restriction (do not resell the raw Mixamo files as packs); I did not verify that in Adobe's terms. Check before you release.

## Source list

- Godot 4.8 docs, available formats: https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/available_formats.html
- Godot 4.8 docs, import configuration: https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/import_configuration.html
- Godot 4.8 docs, advanced import settings: https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/advanced_import_settings.html
- Godot 4.8 docs, node type customization (loop/cycle suffixes): https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/node_type_customization.html
- Godot 4.8 docs, model export considerations: https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/model_export_considerations.html
- Godot 4.8 docs, retargeting 3D skeletons: https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/retargeting_3d_skeletons.html
- Godot 4.8 docs, import process: https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/import_process.html
- Godot 4.8 docs, AnimationTree: https://docs.godotengine.org/en/stable/tutorials/animation/animation_tree.html
- Godot 4.8 docs, animation introduction: https://docs.godotengine.org/en/stable/tutorials/animation/introduction.html
- Godot 4.8 class reference: https://docs.godotengine.org/en/stable/classes/class_animationplayer.html , https://docs.godotengine.org/en/stable/classes/class_animationmixer.html , https://docs.godotengine.org/en/stable/classes/class_animation.html
- Godot source at tag 4.8-stable: https://github.com/godotengine/godot/tree/4.8-stable (files named inline above)
- Godot 4.8 release page: https://godotengine.org/releases/4.8/
- Godot article on `.uid` files (4.4): https://godotengine.org/article/uid-changes-coming-to-godot-4-4/
- Mixamo FAQ (Adobe): https://helpx.adobe.com/creative-cloud/faq/mixamo-faq.html
