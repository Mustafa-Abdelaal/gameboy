# 11 · Camera direction for a turn-based fight (and whether to use Phantom Camera)

> **Read this first**
> **Answer:** keep our own `CameraDirector` and skip Phantom Camera, as spec 07 already decided. Add one small thing it lacks: a `camera_move` cue that plays a few keyframes held in actor space, with an "orbit" path so a swoop turns around the hero instead of cutting through them. Add an automatic framing test too, because today 16 of 84 five-enemy framings put someone under the HUD or off screen.
> **Confidence:** high on the Godot 4.8 and Phantom Camera facts, which were read in the source and run in 4.8. Medium on the framing numbers, which come from approximate HUD boxes and one real screenshot. Medium on how HSR authors its cameras: brief 12 read HSR's game data and found a hand-made camera asset per hero ultimate, but nobody has described how its routine shots are made.
> **Next step (one evening, 5 to 7 h):** add `CameraKey` and `CameraMove` (Appendix B, which already compiles in 4.8) and a `camera_move` cue kind. Then key the basic attack's whip-pan into `basic_melee.tres` and judge it in rehearsal mode.

Research for brief [`11-camera-direction-turn-based.md`](../11-camera-direction-turn-based.md). Written 2026-12-14 against repo `main` at `b11a3e6`. Engine: Godot **4.8-stable** (`6b1d9928d`).

Nothing in the game, its tools or its content was changed. All tests ran in a scratch Godot 4.8 project outside the repo (`/tmp/s11` on a cloud Linux machine). Real renders used the software Vulkan driver (lavapipe), so frame times mean nothing and none are given. No extracted game files, test images or addon files were added to the repo.

Everything named here is free. Phantom Camera is MIT-licensed, and Godot, Blender and the rest cost nothing.

Every claim carries a mark and a source number from the list at the end ([R#] for this repo, [S#] for outside sources):

- **verified**: I read it in a primary source (engine behaviour run in 4.8, addon source code, official docs, release notes, this repo) or ran it myself, on the date in the source list.
- **reported**: a secondary source says so, or a developer said it in an interview that I could not check against the game.
- **guess**: my own judgement, with the reason given.

## Words used here

- **Shot:** one camera placement and the way the camera gets there. In this repo a shot is a `CameraShot` resource: distances behind, beside and above an anchor, where to look, the roll, the field of view, and a blend time.
- **Cut:** the camera jumps to the new shot in one frame. **Blend:** it moves there over time along an easing curve.
- **Field of view (FOV):** how wide the lens sees, in degrees. Godot's `Camera3D.fov` is the vertical angle by default.
- **Dutch angle (roll):** the camera tilted sideways around its viewing direction, so the horizon slants. It adds tension.
- **Whip-pan:** a very fast turn of the camera (yaw), usually 0.1 to 0.2 s, that blurs the picture between two subjects.
- **Dolly zoom:** the camera moves toward or away from the subject while the FOV changes the other way, so the subject keeps its size while the background grows or shrinks. It is the "Vertigo" effect.
- **Orbit (orbital swoop):** the camera circles around a subject at a steady distance.
- **Low-angle hero shot:** the camera sits low (around knee or hip height) and looks up at the character, which makes them look powerful.
- **Anchor space:** a position given relative to an actor and its target ("2 m behind the hero, 1 m to the right"), not in world coordinates. The same numbers then work for every party slot.
- **Layer:** in our director, an effect added on top of the base shot: sway, shake, FOV kick and the ultimate zoom.
- **HUD-safe area:** the part of the screen that no HUD panel covers.
- **Phantom Camera (PCam):** an open-source Godot addon that manages several virtual cameras and blends the real camera between them by priority. It is modelled on Unity's Cinemachine.
- **glTF and KHR_animation_pointer:** glTF is the 3D file format our pipeline imports. `KHR_animation_pointer` is a glTF extension that lets an animation key any property, such as a camera's field of view, and not just position, rotation and scale.

## 1. What the brief gets wrong or already has

1. **Phantom Camera was already decided against.** Spec 07, decision 8, reads: "**Phantom Camera is not used.** The camera needs a handful of named shots, eased blends, a sway and a shake. A small `CameraDirector` node of our own is less to learn than an addon". **verified** [R2]. The roadmap line "Phantom Camera is an option" is older text that still stands **verified** [R16]. This report re-checks that decision against the new needs (whip-pans, orbits, keyframed moves) and reaches the same answer (section 2.2).
2. **The Dutch roll already exists.** Every shot has a `roll_degrees`. The values are target_pick 7°, actor_idle 5°, attack_track 3°, contact_punch 2°, enemy_turn −4° and overview 0° **verified** [R8]. Target selection (7°) is inside the art target's 5 to 10° **verified** [R13]. The gap is the whip-pan and the ultimate sequence, not the roll.
3. **Camera cuts are already authored on the same timeline as animation and effects.** `basic_melee.tres` holds three `camera_shot` cues: attack_track at frame −6 (once per move), contact_punch at 0 (each hit), and actor_idle at +15 (last hit) **verified** [R9]. `CuePlayer` turns each cue into `CameraDirector.show_actor(...)` **verified** [R10, line 248]. What is really missing is narrower:
   - A cue can only name one of six fixed shots. The list is hard-coded (`CameraRig.SHOT_NAMES` and a `match` in `CameraRig.shot()`), so even adding a seventh shot needs a code change **verified** [R7].
   - A cue cannot hold a move with several keys (whip, then punch, then orbit).
   - Ultimates do not use the timeline camera. `EffectsPlayer.ultimate_cinematic` says "Only the field of view moves, never the camera" **verified** [R11, line 597]. Another hero's ultimate only cuts to actor_idle **verified** [R12].
4. **Decision 003's numbers are out of date.** It gives a party centre of (−1.4, 0, 0.2), camera back 4.2, height 2.5, side 1.0 and FOV 50. The content now has party_center (−3.3, 0, −0.3), enemy_center (6.6, 0, −6.2), and an actor_idle of back 4.2, height 3.4, side 3.6, look_share 0.4, look_height −0.5, FOV 44 **verified** [R3][R8]. The idea in 003 (the camera behind the acting hero, only the actor visible) still holds, and `only_actor_visible` is in the code **verified** [R5][R12].
5. **"Our Welt ultimate has one baked in" is not a camera track.** The pipeline found the cut because the hips turn 123° in one frame at 4.83 s in `Ani_Skill03`. The clip re-stages the character for a new camera angle, and no camera curve is in the exported clip **verified** [R14]. The clip is already trimmed to 3.3–4.8 s to avoid it **verified** [R14]. So our files cannot show how HSR stores camera cuts (section 2.5).
6. **The framing has been re-tuned ten times in about 26 hours.** Between 2026-12-12 21:54 and 2026-12-14 00:02 there were ten commits to camera geometry. One of them reversed the behind-actor view to a centred whole-squad view, and a later one put it back **verified** [R17]. The fix for this is a test with fixed limits and a reference to compare against, not another round of numbers by feel **guess**. Section 2.4 gives that test.

## 2. Findings

### 2.1 How HSR, Genshin, Persona and Octopath direct the battle camera (question 1)

No studio has published how its turn-based battle cameras are built. What exists is interviews, plus what our own extracted files and reference images show. So every line below is **reported** or **guess**.

| Game | What we know | Mark | Source |
|---|---|---|---|
| Honkai: Star Rail | A developer said the hardest parts included "the camera techniques when characters act in order" (角色按顺序行动时的运镜技巧) and the move from exploration into battle | reported | [S7] |
| Honkai: Star Rail | Brief 12 read HSR's ability files and found that 115 of 153 ultimate camera abilities use a `CloseupShotConfig` pointing at a per-hero Unity Timeline camera asset (`Character_<Name>_Skill03_TimeLine`), while the step logic around it (hide HUD, wait for the timeline, restore) is the same list for every hero | reported here (verified by brief 12 in a game-data dump, which I did not re-read) | [R18] |
| Honkai: Star Rail | The exported Welt ultimate re-stages the character at a cut (hips turn 123° in one frame). So the animation was made against a fixed sequence of shots, in which the camera and the body were authored together | guess, from verified clip data [R14] | [R14] |
| Honkai: Star Rail | The ultimate cut-in references show a different background from the arena, an extreme close-up of the face filling half the screen, and a centred full-body low-angle pose. That is a per-character staged sequence, not a template | guess, from the reference images [R13] | [R13] |
| Honkai: Star Rail | The idle and target view (ref-01) has the hero lower left at about 25–30% across with the feet cropped by the HUD, the enemies across the middle, and a 5° roll. It looks the same for every hero, so it is computed from slots | guess, from one image | [R13] |
| Persona 5 | Its producer said the key was "bringing the scene-switching and linking techniques of anime and manga into game combat", applied to camera framing | reported | [S7] |
| Persona 5 | Clair Obscur's director praised "the way the camera shifts dramatically with each action from the player" | reported (a third party describing it) | [S8] |
| Octopath Traveler II | The team "used Sequencer during encounters, when showing abilities in battle", and rotated the camera "nearly 90 degrees in some battle effects". Sequencer is Unreal's timeline editor for authored cinematics | reported (developer interview on the engine maker's site) | [S6] |
| Clair Obscur: Expedition 33 (the closest modern turn-based example) | "We used Unreal's Sequencer, treating all skills as small cinematics, in which we dynamically bind battle actors". For moves that depend on gameplay, they "expose some actor properties to Sequencer and control them with keyframes" | reported (developer interview on the engine maker's site) | [S5] |
| Genshin Impact | An action game with a free, player-steered camera, so it has no turn-based battle camera. Its ultimate ("burst") cameras look like short authored shots, but I found no first-party source | guess | none |
| Guilty Gear Xrd (anime look, often cited for camera) | Its supers use dynamic, cut-heavy camera angles, and the team tuned model detail and lighting per shot for the close-ups | verified (the developer's own GDC slides) | [S9] |
| Unity (HSR and Genshin are Unity games) | Unity's standard tool for authored camera sequences is Cinemachine on Timeline: "To cut between two CinemachineCameras, place the clips next to each other. To blend … overlap the clips." | verified (official docs). That HSR uses it is a guess | [S4] |

**What this adds up to (guess, from the rows above):** every example splits the work in two.
- **Routine framing** (whose turn it is, target select, a basic hit) comes from templates placed relative to the actors and computed at run time. Our `CameraShot` plus `BattleCamera.frame` already does this half.
- **Special moves** (skills, ultimates) are short authored sequences whose keys are bound to the actors when the move plays. Clair Obscur says this outright [S5], and Octopath II says it for abilities [S6].

That second half is what we lack, and a keyed `camera_move` cue is the smallest way to add it in our setup.

### 2.2 Phantom Camera (question 2)

**Facts** (all **verified**, from the source cloned at commit `83f3b1a` of 2026-12-06 [S1] and the releases page [S2]):

- Version 0.12.1.1, MIT licence, one main author (Marcus Skov), "Inspired by Cinemachine".
- Release v0.12 (17 Nov) needs Godot 4.4 or newer, and its editor dock needs 4.6 or newer. It made breaking changes to the dead-zone settings. v0.11.0.3 fixed an autoload problem in Godot 4.7.1. Minor releases do break things, so pin one version.
- Size: 10,905 lines of GDScript in the addon. The 3D virtual camera alone is 3,211 lines, the host 1,463 and the manager 190. Our whole camera system is 532 lines (`camera_director.gd` 334, `battle_camera.gd` 52, `camera_pose.gd` 27, `camera_shot.gd` 56, `camera_rig.gd` 63) [R4–R7].
- Model: you place `PhantomCamera3D` nodes. Each has a follow mode (none, glued, simple, group, path, framed, third person) and a look-at mode (none, mimic, simple, group). The one with the highest priority drives the real `Camera3D` through a `PhantomCameraHost`.
- Changing camera uses a `PhantomCameraTween` resource (duration, transition, ease). A duration of 0, or `tween_skip`, makes a cut.
- During a tween, position moves in a straight line (`Tween.interpolate_value`), rotation is interpolated as quaternions, and FOV and camera attributes are tweened. On a switch, the start is the camera's current transform, so cutting into a blend works.
- Noise (shake) is multiplied onto the transform. It has amplitude, frequency, seed, position and rotation parts and per-axis weights. Roll works by changing the `up` vector or an `up_target`.
- It runs in `_process`, so it follows `Engine.time_scale`.

**Run on Godot 4.8 (test T1, verified 2026-12-14):**
- Phantom Camera 0.12.1.1 loads and runs headless with zero errors.
- A cut set on frame 10 appears on frame 11, one frame late. A blend set on frame 20 starts moving on frame 21.
- Cutting into a half-done blend landed exactly on the next frame.
- An FOV blend from 44 to 50 worked, and roll through an `up` vector turned 8° gave −7.99°.
- Setting a priority to the value it already has prints a warning every time.

Our director applies a cut on the same frame it is called (`cut_to` and `blend_to` call `_apply()` straight away) **verified** [R4]. A cut that must land on the contact frame matters here.

**How it would fit with `camera_director.gd`:**
- The director's value is not blending. Its value is that each shot is computed from the live actors every time (`BattleCamera.frame`: behind the actor, toward the target, with a push and a focus), and that layers sit on top: sway, directional shake with a direction in camera axes, FOV kick, and the ultimate zoom share [R4][R5]. Phantom Camera would replace only the blending part.
- **Adopt** (replace the director). The framing maths would have to be expressed as PCam follow and look-at modes, which do not have "behind the actor, looking past it at the target centroid with a sideways offset". Every layer would need porting to PCam noise. That is several days, and it throws away tested code **guess** (cost).
- **Wrap** (the director computes each pose and moves PCam nodes as targets). This keeps our maths but adds the one-frame cut lag, an autoload and an editor plugin, and 10,905 lines that change between minor versions. In return it gives a tween we already have **guess** (cost).
- Neither route gives keyframed moves. PCam has a Path follow mode, but the path is a `Path3D` in world space, so it would have to be rebuilt for each party slot. And like our director, PCam blends position in a straight line, so an orbit cuts through the subject (test T2, section 2.3).

**Verdict: skip.** Keep decision 8. Look at Phantom Camera again only for an exploration or third-person camera outside battle, where its follow modes and dead zones are the actual need **guess**.

### 2.3 Dramatic shots and how to author them as data keys (question 3)

The proposal is one key format for all five shots (Appendix B, compiled and run in Godot 4.8 in test T7, **verified** that it parses and that the orbit stays on its circle):
- **`CameraKey`** holds the frame (at 30 fps from the cue, like `TimelineCue`), an anchor (actor, target, targets' centre, enemies' centre), what to look at, back/side/height in anchor space, look height, look share, roll, FOV, an ease, and a path (line or orbit).
- **`CameraMove`** is a list of keys plus the named shot to blend back to.
- A **`camera_move` cue** plays one. The director computes each key's pose from the live actors with the same maths as `BattleCamera.frame`, so the base pose comes from keys, and the existing layers (shake, sway, FOV kick) still add on top.

All the starting numbers below are **guess**. The owner tunes them by playing.

| Shot | What the camera does | How to key it |
|---|---|---|
| **Whip-pan** | It stays almost in place and turns fast from one subject to the next. The art target asks for it "on attacks" [R13] | Two keys 3–4 frames apart (0.10–0.13 s), ease EXPO_OUT. The position barely changes (side ±0.3 m), and the look share goes from about 0.1 (the actor) to about 0.85 (the target). A straight line is fine here, because the look point does the travelling. I did not check whether Godot 4.8 offers camera motion blur. The ultimate's radial-line overlay [R11] or a short streak effect can stand in for it **guess** |
| **Dolly zoom** | The subject keeps its size and the background stretches | `keep_size_at = d` on the key. The player then sets the distance to `d · tan(fov₀/2) / tan(fov/2)`. Test T5 **verified** the maths in 4.8: FOV 44→20 with the distance 3.00→6.87 m kept the hero at 757 px tall at every step, while an enemy 8 m behind grew from 231 to 391 px |
| **Orbital swoop** | The camera circles the hero, then opens onto the enemies | A key with `path = ORBIT`. Yaw and radius are interpolated around the anchor, not the straight line. Test T2 **verified** why this matters: a 160° turn at a 3 m radius blended in a straight line (which both `CameraPose.mix` [R6] and PCam do) passes 0.52 m from the hero's axis, which is inside the model. Orbit interpolation stayed at 3.00 m the whole way. T7 **verified** the same with the Appendix B code |
| **Low-angle hero shot** | Low camera looking up at the hero | height 0.5–0.8 m, look_height 1.4–1.6 m on the actor, FOV 30–38, the hero on a vertical third line. For a finisher, look past the hero at the enemies' centre (look_share 0.6) so the hit stays in frame |
| **Close-up face cut** | Cut to the face, in front of the hero | A cut (two keys on the same frame) with the anchor and look both on the actor, so "back" is measured along the hero's facing. Back −0.9 m (in front), height and look height at the head, FOV 24–30, roll 6–8°. The head height should come from the skin (a number in its `.tres`) or from the head bone. Our models have different heights and bone names, so a fixed 1.5 m will miss on some **guess** |

### 2.4 Framing rules that keep the fight readable (question 4)

The tests used `Camera3D.unproject_position` inside a 1920×1080 `SubViewport` with rendering turned off. That runs headless in about a second, so it can be a GdUnit test **verified** (tests T3 and T3b). The real render (test T6, **verified** 2026-12-14) gave the HUD boxes in pixels at 1920×1080:

| Panel | Box (x, y, width, height) |
|---|---|
| Boss panel | 24, 25, 320, 105 |
| Turn rail | 24, 140, 250, 510 |
| Hero cards and support cards | 24, 860, 1134, 196 |
| Action column | 1178, 770, 718, 286 |
| Wave text | 1640, 25, 270, 80 |

These boxes are approximate, read from one screenshot of the start of a battle.

**What the current shots do (verified, T3):** four party slots, 1, 3 and 5 enemies, every named shot, and attack and contact framings with the actor at its dash position (60% of the way, `lunge_fraction`).
- **1 enemy:** 20 of 20 framings clean. **3 enemies:** 52 of 52 clean.
- **5 enemies:** 68 of 84 clean. The failures:
  - target_pick from slot 0 onto enemy 4 puts the actor's feet under the cards.
  - Several contact_punch framings push enemy 4 off the right edge, or put enemy 0 under the turn rail.
  - attack_track from slot 2 onto enemy 4 puts enemy 0's head under the rail.
  - enemy_turn leaves 14 non-acting enemies off screen. That may be fine, because only the attacker and the hit hero must show.
- **actor_idle with 5 enemies (T3b):** the fifth enemy's head lands under the wave text (pixel 1712, 55). The real render shows the same: the enemies sit in the top third, and there is a lot of empty floor in the middle [T6].
- The camera looks down at about −21° to −23°. ref-01 looks much flatter, with the enemies' feet around the middle of the screen **guess** (read from one image).

**Rules to put in the test** (the limits are **guess**, drawn from ref-01 and the art target [R13]):
1. **Acting hero:** head between 0.20 and 0.35 of the screen width (around the left third line), with head and chest clear of every HUD box. The feet may sit behind the cards, as they do in ref-01.
2. **Enemies:** every enemy's feet and head (1.9 m above the feet) on screen and outside the HUD boxes, for 1, 3 and 5 enemies. On a contact or attack shot, this holds for the target and its neighbours. On enemy_turn, for the attacker and the hit hero only.
3. **Horizon:** the enemies' feet averaged between 0.45 and 0.70 of the screen height for idle and target shots, so the fight reads across the middle and not along the top edge.
4. **Roll:** 5–10° on target select (already true), and between −5 and 5° on everything else.
5. **Keep the HUD boxes as data.** A small resource the HUD and the test both read means moving a panel can't quietly break framing.

**A candidate idle framing (guess, a starting point for the owner's eye).** A grid search in T3b found back 5.0, height 2.0, side 2.6, look_share 0.6, look_height 1.4, FOV 38, roll 5 unchanged. It passes every hard limit for all slots and 1, 3 and 5 enemies:
- The hero's head is at 0.27–0.28 across.
- The enemies' feet are at 0.59–0.60 down.
- The camera pitch is about −3°.
- The hero's feet sit at 0.98–0.99, behind the cards, as in ref-01.

It also contradicts decision 003's numbers, so it is the owner's call and needs a look in the game.

### 2.5 Baking a camera track into the animation timeline, and how HSR's clips store cuts (question 5)

**Godot 4.8 imports an animated glTF camera correctly (test T4, verified 2026-12-14).** I wrote a glTF with a camera node, position and rotation keys, and a `KHR_animation_pointer` channel on `/cameras/0/perspective/yfov`, then imported it with `GLTFDocument`. The result:
- a `Camera3D` node;
- an `Animation` with a position track and a rotation track (resampled to 31 keys at 30 fps for 1 s);
- a value track `ShotCam:fov` with the field of view converted from radians to degrees (0.77 rad became 44.12°, 0.45 rad became 25.78°).

**Blender's side is less sure:**
- Blender 4.2's glTF exporter "Implement[s] KHR_animation_pointer" **verified** [S11], and 4.4 fixed a bug in it **verified** [S12]. The release notes do not say whether camera lens or FOV animation is included.
- A Godot forum post from July 2026 (Godot 4.5) asks why FOV keys from Blender go missing, and has no answer **reported** [S10].
- The Blender manual copy I could read does not mention the extension at all [S13], and the current manual page refused automated reading.
- So the FOV export from Blender is **not verified**. Try it with one camera before relying on it.

**Three ways to put a camera on the timeline:**
1. **An AnimationPlayer camera track in a scene.** It previews in the editor, but spec 07 decision 1 chose a `MoveTimeline` resource over AnimationPlayer tracks, so the camera would live in two places, and two systems would write to the camera **verified** [R2]. The track is also in world space unless it is parented under a node that is moved to the actor at play time **guess**.
2. **A Blender-authored camera in the glTF, played under an actor-anchored node.** It gives real curves next to the character clip, but it is a new pipeline step, the FOV export is unverified, and the owner is still learning Blender **guess**.
3. **Keys in a `CameraMove` resource, played by a cue (recommended).** It lives in `content/`, is checked by the validator, reloads with F9 and can be tuned with sliders, like every other number [R2]. It works for every party slot because it is in anchor space. A later converter could turn route 2's imported tracks into `CameraKey`s if hand-keying gets slow **guess**.

**How HSR's clips store camera cuts:**
- Our exported character clips contain no camera. The cut shows up only as the body being re-staged, which `tools/anim/hip_scan.gd` finds as a hip jump **verified** [R14].
- So HSR keeps its camera data somewhere other than the character clip. Brief 12, written the same day from a game-data dump, found where: each hero's ultimate names a separate Unity Timeline camera asset, `Character_<Name>_Skill03_TimeLine`, through a `CloseupShotConfig` **reported** here [R18]. That matches Unity's usual Timeline pattern [S4]. Whether those timelines use Cinemachine shot clips inside is not known.
- I could not read HSR's data myself: the community repository I tried (Dimbreath/StarRailData) could not be reached from here (not found or no access).
- **What follows for us:** to use a HSR ultimate's staging, we have to key our own camera to the trimmed clip, or find and extract the camera asset with brief 01's tools. That belongs with brief 12 (ultimate cinematics).

### 2.6 Where this touches briefs 10 and 12

- **Brief 10 (hit-stop, shake, impact frames):** the plan above leaves the layers alone. A `CameraMove` only replaces the base pose, and shake and FOV kick still add on top [R4]. Hit-stop freezes bodies, not the world (spec 07, decision 4) [R2], so a camera move keeps running through a hit-stop, as the art target wants.
- **Brief 12 (ultimate cinematics, result pushed the same day [R18]):** it proposes a seven-beat ultimate template on the cue player, and for the camera adds named shots `ult_face`, `ult_low` and `ult_orbit` to `CameraRig`, plus either a negative `back` or a `yaw` option for the face shot and a `yaw_sweep` or `Path3D` for the orbit (its step 4). The two results agree on the gap and on using cues. They differ only in shape:
  - Brief 12's route stretches `CameraShot`, which today rejects `back <= 0` in `validate()` [R7, line 48], and keeps the hard-coded shot list.
  - This report's `CameraMove` is a separate resource, so `CameraShot` stays as it is. One move holds the whole face → orbit → low-angle sequence as keys. A `yaw_sweep` is one `ORBIT` key.
  - Brief 12's face cut-in draws a second camera in a `SubViewport` panel. That works alongside either route, because the main camera keeps its own shot.
  - **Suggestion (guess):** build `CameraMove` once and let brief 12's `ult_face`, `ult_orbit` and `ult_low` be three `CameraMove` files, not three new hard-coded names.

## 3. Options and recommendation

| Option | What it gives us | Cost (guess) | Risk |
|---|---|---|---|
| **A. Keep `CameraDirector`, add `camera_move` keys with an orbit path, make the shot list data, add a framing test** | Whip-pan, dolly zoom, orbit, low angle and face close-up as data on the move timeline, working for every slot. Same-frame cuts kept. Layers unchanged | 8–11 h for the system and the test, then 1–3 h per shot | No editor preview (rehearsal mode and its timeline strip stand in [R2]). Hand-keying numbers is slow at first |
| B. Wrap Phantom Camera (the director drives PCam nodes) | PCam's tween and noise | 6–10 h, plus porting the layers | One-frame cut lag (T1). 10,905 lines of addon with breaking minor releases. Two systems to learn. Still no keys or orbit |
| C. Adopt Phantom Camera (replace the director) | Follow modes, dead zones, editor preview of each virtual camera | 2–4 days | Throws away the tested framing maths. Same gaps as B. Against decision 8 |
| D. AnimationPlayer camera tracks per move | Curves and editor preview | 4–6 h, plus anchoring | Against decision 1, so cues and camera live in two places. World-space tracks need re-anchoring per slot |
| E. Blender-authored camera in glTF | An artist's curves next to the clip | 6–10 h of pipeline work, plus Blender skill | Blender's FOV export unverified [S10][S11]. Anchoring per slot. A new pipeline step |

**Recommendation: A.**
- **Why:** it is the only option that fills the actual gaps (keyed moves and the orbit) without undoing two recorded decisions (1 and 8). It also matches how the closest examples work: Clair Obscur's skills are small sequences bound to the battle actors when they play [S5].
- **Try first:** the basic attack's whip-pan (shot 2). It plays on every basic attack, `basic_melee.tres` already has the cue slots, and it proves the key format before the harder ultimate.
- **How long:** one evening (5–7 h) for `CameraKey`, `CameraMove`, the cue kind, the player in the director, the validator rule and shot 2. Then 2–3 h for the framing test, and 1 h to turn `SHOT_NAMES` into a dictionary of shot resources in `camera_rig.tres`.

### The first three shots to build

Frames are at 30 fps relative to the cue. The numbers are starting points (**guess**).

**1. Target-select whip (1 h after the system).** When the player moves the target cursor, the camera whips to the new enemy and keeps the tension roll.

| frame | anchor → look | back / side / height | look share / height | roll | FOV | path, ease |
|---|---|---|---|---|---|---|
| 0 | current pose | | | | | |
| 4 | actor → target | 3.6 / 2.2 / 1.4 | 0.75 / 1.2 | 7 | 40 | line, EXPO_OUT |

**2. Basic attack whip-pan and punch-in (try first, about 2 h after the system).** It replaces the `attack_track` cue at −6 in `basic_melee.tres`, and keeps `contact_punch` at 0 and `actor_idle` at +15.

| frame | anchor → look | back / side / height | look share / height | roll | FOV | path, ease |
|---|---|---|---|---|---|---|
| −6 (wind-up) | actor → target | 2.2 / 1.0 / 1.0 | 0.10 / 1.3 | 3 | 40 | line, CUBIC_OUT, 4 frames |
| −3 (whip) | actor → target | 2.4 / 1.3 / 1.1 | 0.85 / 1.2 | 4 | 42 | line, EXPO_OUT |
| 0 (contact) | existing `contact_punch` shot, unchanged | | | | | |

**3. Ultimate opener: face close-up, then an orbit to a low-angle wide (3 to 4 h, with brief 12).** The ultimate has to fit 5.5–6.5 s and stay skippable [R13]. This uses about 2.1 s of it.

| frame | anchor → look | back / side / height | look share / height | roll | FOV | path, ease |
|---|---|---|---|---|---|---|
| 0 (cut) | actor → actor | −0.9 / 0.2 / head | 0 / head | 8 | 28 | cut |
| 18 | actor → actor | −0.8 / 0.2 / head | 0 / head | 8 | 25 | line, SINE_IN_OUT (slow push) |
| 63 | actor → enemies' centre | 3.2 / −1.2 / 0.6 | 0.6 / 1.2 | −4 | 50 | **orbit**, SINE_IN_OUT |

Then a blend back to actor_idle, or the next cue of the ultimate.

## 4. What I could not verify or test

- **How HSR, Persona, Octopath and Genshin actually build their cameras.** No first-party technical source exists that I could find. The rows in 2.1 are interviews and inferences, plus brief 12's reading of HSR's ultimate data.
  - The HSR data repository I tried could not be reached, and there are no HSR game files in this environment, so I could not re-check brief 12's numbers or look at HSR's routine (non-ultimate) cameras.
  - I did not step through game footage frame by frame. Videos count only as pointers under the brief's rules.
  - The Octopath Unreal Fest 2019 talk, a 2017 Famitsu Persona interview and a Unity Japan talk by miHoYo were found but not read.
  - One Chinese news page I had noted earlier, describing HSR's battle animation storyboarding, could not be found again, so it is left out.
- **Whether Blender exports camera FOV animation into glTF.** Blender was not run. The Godot import side was tested (T4).
- **Phantom Camera on Windows `Godot.exe` and in the editor.** It was only run headless on Linux. Its dock needs 4.6+ and was not opened.
- **The HUD boxes are approximate.** They come from one 1920×1080 screenshot at the start of a battle. Other screen sizes, the ultimate's hidden HUD and the target-select panel were not measured. A real render in the middle of an attack was not captured.
- **Feel.** Every shot number in section 3 is a starting point. The owner judges feel by playing [R1].
- **Godot 4.8 camera motion blur.** I did not check whether 4.8 has a built-in option for it.

## Appendix A · Scratch tests (Godot 4.8-stable `6b1d9928d`, Linux, 2026-12-14)

All of these ran in `/tmp/s11`, outside the repo. Nothing from them was committed.

| Test | What was done | Result |
|---|---|---|
| T1 | Phantom Camera 0.12.1.1 in a 4.8 project. Two `PhantomCamera3D` nodes switched by priority, run with `--fixed-fps 60`. Cut, blend, cut into a blend, FOV blend, roll through `up` | No errors. Cut one frame late (frame 10 → 11). Blend starts the next frame. Cut into a blend exact. FOV 44→50 fine. Roll −7.99° for 8°. A warning each time a priority is set to its current value |
| T2 | A 160° turn at 3 m radius around a hero: straight-line blend versus angle interpolation | The straight line passes 0.52 m from the hero's axis (through the model). The orbit stays at 3.00 m |
| T3 | Copies of `battle_camera.gd`, `camera_pose.gd`, `camera_shot.gd` and the shot `.tres` files. Every named shot × 4 slots × 1, 3 and 5 enemies, projected in a 1920×1080 `SubViewport` | 1 enemy: 20/20 clean. 3 enemies: 52/52. 5 enemies: 68/84. Failures listed in 2.4 |
| T3b | actor_idle checked against the HUD boxes measured in T6, then a grid search for a flatter framing | The current shot fails with 5 enemies (enemy 4's head under the wave text). The candidate in 2.4 passes everything |
| T4 | A hand-written glTF with an animated camera and a `KHR_animation_pointer` yfov channel, imported with `GLTFDocument` | `Camera3D` plus position, rotation and `fov` tracks. FOV converted to degrees |
| T5 | Dolly zoom: FOV 44→20 with the distance set from `d·tan(fov/2)` held constant | Hero 757 px tall throughout. An enemy 8 m behind grows from 231 to 391 px |
| T6 | The repo copied and imported headless, then `battle.tscn` rendered at 1920×1080 with lavapipe and `xvfb-run` (60 frames, screenshot) | Matches T3b: actor lower centre-left with the feet near the cards, five enemies across the top third, empty floor in the middle. HUD boxes measured from it |
| T7 | Appendix B's `CameraKey` and `CameraMove` compiled in 4.8, and a 70° orbit sampled 31 times | Parses with no warnings. Closest approach 3.00 m. End FOV 50 |

## Appendix B · Key format sketch (not in the repo, compiled in 4.8 as test T7)

Two parts are not written here:
- The director's part, which computes each key's `[position, look, roll, fov]` from the live actors with `BattleCamera.frame`.
- The `camera_move` cue kind in `CuePlayer`.

When anchor and look are the same actor (the face close-up), "back" is measured along the actor's facing.

```gdscript
class_name CameraKey
extends Resource
## One key of a CameraMove. Positions are in "anchor space": metres behind, beside and above the
## anchor, measured along the line from the anchor to the look target, so one key works for any slot.

enum Anchor { ACTOR, TARGET, TARGETS_CENTRE, ENEMIES_CENTRE }
enum Path { LINE, ORBIT }            ## How the camera travels from the previous key to this one.

@export var frame := 0               ## 30 fps frames from the cue, like TimelineCue.
@export var anchor := Anchor.ACTOR
@export var look_at := Anchor.TARGET
@export var back := 4.0              ## Metres behind the anchor (away from the look target).
@export var side := 1.5              ## Metres to the right of that line.
@export var height := 1.6
@export var look_height := 1.2       ## Height of the point looked at, above the look target's feet.
@export_range(0.0, 1.0) var look_share := 0.5  ## 0 looks at the anchor, 1 at the look target.
@export_range(-30.0, 30.0) var roll_degrees := 0.0
@export_range(10.0, 90.0) var fov := 44.0
@export var keep_size_at := 0.0      ## Dolly zoom: if > 0, the distance is set so a subject this many metres away keeps its size while fov changes.
@export var path := Path.LINE
@export var ease := Tween.EASE_OUT
@export var trans := Tween.TRANS_CUBIC
```

```gdscript
class_name CameraMove
extends Resource
## A short camera move played by a `camera_move` cue. Keys are read in order; frame 0 is the cue.
@export var keys: Array[CameraKey] = []
@export var return_shot := &"actor_idle"   ## Named shot to blend back to after the last key.
@export var return_blend := 0.35

## Pose at time t (seconds). `poses[i]` is key i's [position, look, roll, fov], computed by the
## director from the live actors; `pivot` is what an ORBIT key turns around.
func sample(t: float, poses: Array, pivot: Vector3) -> Array:
	if keys.is_empty(): return []
	var f := t * 30.0
	var i := 0
	while i < keys.size() - 1 and keys[i + 1].frame <= f: i += 1
	if i >= keys.size() - 1: return poses[keys.size() - 1]
	var a: Array = poses[i]; var b: Array = poses[i + 1]; var k: CameraKey = keys[i + 1]
	var w := float(f - keys[i].frame) / float(maxi(1, k.frame - keys[i].frame))
	w = Tween.interpolate_value(0.0, 1.0, w, 1.0, k.trans, k.ease)
	var pos: Vector3
	if k.path == CameraKey.Path.ORBIT:
		# Turn around the pivot instead of cutting the chord, so the camera never passes through it.
		var ra: Vector3 = a[0] - pivot; var rb: Vector3 = b[0] - pivot
		var yaw := lerp_angle(atan2(ra.x, ra.z), atan2(rb.x, rb.z), w)
		var r := lerpf(Vector2(ra.x, ra.z).length(), Vector2(rb.x, rb.z).length(), w)
		pos = pivot + Vector3(sin(yaw) * r, lerpf(ra.y, rb.y, w), cos(yaw) * r)
	else:
		pos = (a[0] as Vector3).lerp(b[0], w)
	return [pos, (a[1] as Vector3).lerp(b[1], w), lerpf(a[2], b[2], w), lerpf(a[3], b[3], w)]
```

## Sources

All read or run on 2026-12-14 unless a different date is given.

**This repo** (`main` at `b11a3e6`):
- [R1] `docs/research/11-camera-direction-turn-based.md` (the brief)
- [R2] `docs/specs/07-golden-stage.md`: decisions 1, 4 and 8, and job 4
- [R3] `docs/decisions/003-hsr-battle-camera.md`
- [R4] `game/battle/camera_director.gd`: `cut_to` and `blend_to` at lines 85–112, `_apply` at 268, `show_actor` at 289, `shake` at 153, `fov_kick` at 197
- [R5] `game/battle/battle_camera.gd`: `frame`, `transform_for`, `party_visible`
- [R6] `game/battle/camera_pose.gd`: `mix` at line 26
- [R7] `game/content_types/camera_shot.gd` and `game/content_types/camera_rig.gd`: `SHOT_NAMES` at line 7, `shot()` at line 33
- [R8] `content/presentation/camera/*.tres`: the six shots and the rig
- [R9] `content/presentation/timelines/basic_melee.tres`
- [R10] `game/battle/cue_player.gd`: the `camera_shot` case at line 248
- [R11] `game/battle/effects_player.gd`: `ultimate_cinematic` at lines 597–599. Also `content/presentation/vfx.tres` (`ult_fov_zoom`, `ult_in_time`, `ult_hold_time`)
- [R12] `game/battle/battle.gd`: `_stage_action`, ultimate handling, `only_actor_visible`
- [R13] `docs/art/target.md`: section 1 (camera style), section 2 (pace budget), the beat sheet. Reference images `docs/art/reference/ref-01-hsr-idle-cam.png`, `ref-02-hsr-ult-cutin*.png` and `ref-16-camera-move.png`
- [R14] `docs/pipeline/welt-journey.md` (lines 13 and 65), `tools/anim/hip_scan.gd`, `docs/research/results/01-extract-models-and-animations.md`
- [R15] `docs/pipeline/README.md`: camera `.vmd` files are refused, "we use our own camera"
- [R16] `docs/roadmap.md` (line 21) and `docs/STATE.md`
- [R17] `git log` of the camera files: commits `df2d728`, `35b1688`, `002bcc1`, `ee01acb`, `ab317d6`, `af57526`, `405b596`, `5a31956`, `83e6b73`, `ac8bf4f`, `2b25782`
- [R18] `docs/research/results/12-ultimate-cinematics.md` (brief 12's result, read after it was pushed on 2026-12-14): section 1.1 and section 6.2 step 4

**Outside sources:**
- [S1] Phantom Camera source, https://github.com/ramokz/phantom-camera at commit `83f3b1a` (2026-12-06): `plugin.cfg`, `phantom_camera_3d.gd`, `phantom_camera_host.gd`, `phantom_camera_tween.gd`, the noise resource. Cloned and read 2026-12-14
- [S2] Phantom Camera releases, https://github.com/ramokz/phantom-camera/releases
- [S3] Godot 4.8-stable, https://github.com/godotengine/godot/releases/tag/4.8-stable (the Linux binary was used for every test)
- [S4] Unity Cinemachine 3.1, "Cinemachine and Timeline", https://docs.unity3d.com/Packages/com.unity.cinemachine@3.1/manual/concept-timeline.html
- [S5] Epic Games developer interview, "Inside the development journey of Clair Obscur: Expedition 33", https://www.unrealengine.com/en-US/developer-interviews/inside-the-development-journey-of-clair-obscur-expedition-33 (stored copy, publication date not shown)
- [S6] Epic Games developer interview, "Octopath Traveler II builds a bigger, bolder world in its stunning HD-2D style", https://www.unrealengine.com/developer-interviews/octopath-traveler-ii-builds-a-bigger-bolder-world-in-its-stunning-hd-2d-style (stored copy of 2026-12-13)
- [S7] TapTap repost of the conversation between the HSR team and Persona 5's producer, https://www.taptap.cn/moment/399955715017410932 (a repost, so **reported**)
- [S8] Automaton, "Clair Obscur: Expedition 33 lead says Persona 5 is the 'best game in the world' when it comes to UI and combat visuals", https://automaton-media.com/en/news/clair-obscur-expedition-33-lead-says-persona-5-is-the-best-game-in-the-world-when-it-comes-to-ui-and-combat-visuals/
- [S9] Junya C. Motomura (Arc System Works), "GuiltyGearXrd's Art Style: The X Factor Between 2D and 3D", GDC 2015 slides, https://www.ggxrd.com/Motomura_Junya_GuiltyGearXrd.pdf. Session page: https://gdcvault.com/play/1022031/GuiltyGearXrd-s-Art-Style-The
- [S10] Godot Forum, "Import FOV camera keyframes from Blender" (Godot 4.5, posted 2026-07-02, no replies), https://forum.godotengine.org/t/import-fov-camera-keyframes-from-blender/141102
- [S11] Blender 4.2 LTS release notes, Import & Export, https://developer.blender.org/docs/release_notes/4.2/pipeline_assets_io/ (stored copy, date not shown)
- [S12] Blender 4.4 release notes, Pipeline & I/O, https://developer.blender.org/docs/release_notes/4.4/pipeline_assets_io/ (stored copy, date not shown)
- [S13] Blender manual, glTF 2.0, https://www.blender.org/manual/en/addons/import_export/scene_gltf2.html (stored copy, date and version not shown). The 5.1 page refused automated reading
- [S14] Tencent News, GDC 2025 coverage, https://news.qq.com/rain/a/20250326A00BHM00 (stored copy of 2026-11-08). It only says miHoYo presented HSR's battle design, with no camera detail

**Found but not read** (pointers only): Unreal Fest Europe 2019 talk on Octopath Traveler, a Famitsu 2017/11 Persona 5 interview, and a Unity Japan talk by miHoYo on Genshin.
