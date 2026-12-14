# 29 · Godot 4.4 to 4.8: what changes the best way to build this game

> **Read this first**
> **Answer:** no big rewrite is due. The engine moves that matter are already owned by other briefs (Trail3D → 05, spring bones and IK → 07/13, AgX → 09, stencil → 10). What is left for us is a small 4.8 tidy-up: two missing project settings, centre pivots and "visual only" offsets in the UI, and real button presses in tests.
> **Confidence:** high on what exists and in which version (read in the 4.8-stable source, class reference, changelog and migration guides, and seven tests run in Godot 4.8). Medium on the ranking, which is my judgement of value for this project.
> **Next step (about 15 min):** add `gui/common/auto_focus_strategy=1` (Balloon) and `input_devices/joypads/ignore_joypad_on_unfocused_application=true` to `project.godot`, then run `tools/test.sh` and walk the menus with the arrow keys.

Research for brief [`29-godot-4-8-whats-new-for-us.md`](../29-godot-4-8-whats-new-for-us.md). Written 2026-12-14 against repo `main` at `5069d6d`, line numbers rechecked at `8188cbd` (2026-12-14 21:45). Engine: Godot **4.8-stable** (tag `4.8-stable`, commit `6b1d9928d`, released 2026-12-10). Godot docs branch `4.8` at `c82889b` (2026-12-10).

Nothing in the game, its tools or its content was changed. All tests ran in Godot 4.8-stable for Linux (official build; its SHA-512 matched the published `SHA512-SUMS.txt`) in headless mode, in a scratch folder outside the repo (`/home/claude/scratch29` on a cloud Linux machine): a tiny empty project for the engine tests, and a `git archive` copy of the repo for the import check. The test scripts are in Appendix A. No game files, extracted assets or test output were added to the repo. Nothing here costs money.

Marks used on every claim, with a source number from the list at the end ([S#] outside sources, [R#] our repo, [T#] my scratch tests). All sources were read on 2026-12-14.

- **verified**: I read it in the primary source (Godot source, class reference or docs at the 4.8 tag, our repo) or ran it myself.
- **reported**: a secondary source, an issue report or a release page says so, and I did not run it.
- **guess**: my own judgement, with the reason.

---

## 1. What the brief gets wrong or already has

Read this first: the project never ran on Godot 4.3 to 4.7, so most "upgrade" advice does not apply.

1. **There is nothing to migrate.** The first commit (`dc5bc4d`, 2026-12-11) already says `config/features=PackedStringArray("4.8", "Forward Plus")` [R1] (**verified**). Every behaviour change from 4.4 to 4.7 (the brighter Screen glow default in 4.6, the `.tscn` unique node IDs in 4.6, the `StringName` animation names in 4.6, the Naming Version switch for glTF in 4.5) is simply how our files were born. All 22 of our `.glb.import` files already use `gltf/naming_version=2`, the newest [R1] (**verified**). So this report looks for features we are not using yet, not for breakage.
2. **But the project file missed the "new project" defaults.** When the Godot editor creates a project, it writes seven settings on top of the engine defaults (`EditorNode::get_initial_settings()`, `editor/editor_node.cpp` lines 8552 to 8561) [S6] (**verified**). Our `project.godot` was written by hand and has only the two stretch ones [R1] (**verified**). The ones that matter to us are the focus strategy and the joypad setting (section 3.5). The others (Jolt physics, Direct3D 12 on Windows, multi-bounce ambient occlusion) do nothing for us today: we have no physics bodies and no ambient occlusion, and the Windows driver is a separate choice that needs testing on the owner's PC (**verified** for the settings, **guess** for "do nothing").
3. **Several items the brief lists are already researched elsewhere.** Trail3D and particle changes are in result 05, spring bones in 07, tonemap/AgX/glow/SSR in 09, stencil and compositor in 10, IK, look-at and blending in 13, and the glTF bake rate in 04. I checked their engine claims against the 4.8 sources (section 5) instead of researching them again.
4. **Two earlier findings are still true in 4.8 and nothing in 4.8 fixes them.** `AnimationPlayer.stop()` still throws away the blend (result 13) and `GLTFDocument.generate_scene()` still bakes at 30 frames per second unless told otherwise (result 04). Section 5 has the proof.

## Words used here

- **Pivot:** the point a control scales and rotates around. Godot's default is the top-left corner.
- **Container:** a UI node (VBox, HBox, Grid) that places its children itself. It overwrites any position or size you set on a child.
- **Offset transform:** a 4.7 feature that moves, scales or turns a control *on screen only*, on top of where its container put it.
- **Focus strategy:** the rule Godot uses to pick the next button when the player presses an arrow key or the gamepad stick and no neighbour was set by hand. "Legacy" is the old rule, "Balloon" the new one from 4.8.
- **Theme sound:** a 4.8 theme item that holds a sound (for example "pressed_sound" on buttons), played by the engine itself.
- **Regression:** something that worked in an older version and is broken in a newer one.
- **Blend (cross-fade):** easing from one animation into the next over a short time instead of jumping.
- **Makima:** "modified Akima", a 4.8 animation curve type that goes smoothly through keys with less overshoot than cubic in some cases.

## 2. How I read the releases

I read the full changelog for 4.4, 4.5, 4.6, 4.7 and 4.8 (`CHANGELOG.md` at the 4.8-stable tag) [S2], the release pages for 4.4 to 4.8 [S1][S3], and all five migration guides ("Upgrading from 4.x to 4.y") [S4]. I kept only lines about 3D animation, skeletons and IK, import, rendering and compositor, particles, shaders, UI and theme, audio, GDScript, editor and command line, and testing, then mapped each to our files with `grep` over `game/`, `tools/`, `tests/` and `content/` [R1–R12]. I then checked every item I kept against the 4.8-stable class reference or engine source [S5][S6], and looked for open bugs filed against 4.8 [S8][S9].

No 4.8.1 has been released yet; 43 fixes are merged and labelled for it (section 4.3) [S9] (**verified**, read 2026-12-14).

## 3. Findings: the items that touch our files

Each row: the version it arrived, what it does in two lines, what of ours it could replace or improve, the mark and the source. Rows inside each area are in rough order of value to us.

### 3.1 UI and theme

| Item (version) | What it does | Our files it touches | Mark |
|---|---|---|---|
| **`Control.pivot_offset_ratio`** (4.6, GH-70646) | Pivot as a fraction of the size: `Vector2(0.5, 0.5)` is the centre, and it follows every resize by itself. | Seven `pivot_offset = size / 2.0` lines: `game/ui/ui_fx.gd:31-32`, `game/ui/ui_theme.gd:74`, `game/battle/action_button.gd:67`, `game/battle/turn_entry.gd:25`, `game/battle/boss_hud.gd:163`, `game/battle/effects_player.gd:652` and `:943` [R2]. Two of them hook `resized` just to keep the pivot centred. | **verified** [S5 Control.xml line 1249][T1]: after a resize from 100×40 to 300×60 the ratio pivot was (150, 30), the old value stayed (50, 20) without the signal. |
| **Offset transform** (`offset_transform_*`, 4.7, GH-87081) | Moves, scales or turns a control on screen only, after its container placed it. The container never undoes it, and by default clicks still land on the real place. | `UiFx.pop_in` and `panel_in` (`game/ui/ui_fx.gd`) animate `scale` and `position.y` directly; the code itself warns that only `pop_in` is "safe for children of containers" [R2]. The offset transform makes both safe anywhere. | **verified** [S5 Control.xml 1209-1244][S6 control.cpp 812-838][T1]: in a `VBoxContainer`, a hand move of +50 px was undone by the next sort; the offset transform stayed. |
| **Label and RichTextLabel `resize_font_to_fit`** (4.8, GH-116791) | Picks the largest font size between `minimum_font_size` and `maximum_font_size` that fits the box. `get_rendered_font_size()` tells which one it used. | Names and texts we clip today: `hero_card.gd:72` (`_name.clip_text`), `hud_kit.gd:21-22` (ellipsis), `action_button.gd:57` [R2]. Shrinking reads better than "Welt…" for long names. | **verified** [S5 Label.xml][T1]: "Ultimate ready!" asked at 40 px in a 120×30 box rendered at 16 px. |
| **`BaseButton.press()`** (4.8, GH-113074) | Presses a button from code: plays its theme sound, calls `_pressed`, emits `pressed`. Does nothing if the button is disabled. | Tests call private handlers instead: `battle._on_action_button(...)` and `battle._on_swap_button()` in `tests/integration/test_battle_scene.gd:170,241` [R9]. `press()` tests the real wiring and the disabled state too. | **verified** [S5 BaseButton.xml 37-43][T1]: one press counted; the press while disabled did not. |
| **Theme sound items** (4.8, GH-111455, GH-123867, GH-124246) | Buttons get `hover_sound`, `pressed_sound`, `pressed_disabled_sound` and `focus_sound` theme items; the engine plays them on the bus named in `audio/buses/gui_theme_bus`. `AudioStreamRandomizer` works there (variants). | `AudioHub._wire_tree/_wire_button` (`game/audio/audio_hub.gd:259-281`) walks the whole tree and connects every button's `pressed` and `mouse_entered` by hand [R5]. Theme sounds could replace that, and add the disabled-press and keyboard-focus sounds we lack. | **verified** that the items exist and reach a themed button [S5 BaseButton.xml 143-154][S6 base_button.cpp 216-222][T1]. Not verified: that it sounds the same, because headless audio is silent. |
| **New focus strategy "Balloon"** (4.8, GH-120631) | Picks the closest and best-aligned control in the pressed direction. New projects get it; ours, made by hand, is on Legacy (`0`). | Every menu and the battle HUD when played with keys or a gamepad. We set no focus neighbours by hand (0 hits for `focus_neighbor`) [R2], so the automatic rule decides every move. | **verified** [S5 ProjectSettings.xml 1240][S6 editor_node.cpp 8556][T2]: see 3.5. |
| Ignore gamepad when the window is not focused (4.7 setting; new-project default in 4.8, GH-120399) | Stops stray stick moves from driving the game while you work in another window. | `project.godot` [R1]. | **verified** [S4 4.8 guide][S5 ProjectSettings.xml 1701]. |
| FoldableContainer (4.5), SpinBox format (4.8), BoxContainer reverse (4.8), SIZE_MAXIMIZE (4.8) | Smaller layout helpers. | `FoldableContainer` already used in `tuning_panel.gd:130` [R2]. The rest: nothing of ours needs them now. | **verified** [S2] |

### 3.2 Animation, skeleton and IK

| Item (version) | What it does | Ours | Mark |
|---|---|---|---|
| IK nodes: `TwoBoneIK3D`, `FABRIK3D`, `CCDIK3D`, `JacobianIK3D`, `SplineIK3D` (4.6, GH-110120) | Bend a limb so a hand or foot reaches a target, as a skeleton modifier. | Not used [R2]. Result 13 already recommends them for feet and hands. | **verified** classes exist in 4.8 [S5]; **reported** for 4.6 arrival [S2][S3]. |
| `LookAtModifier3D` (4.4, GH-98446), `relative` default changed to `false` in 4.7 | Turns a head or chest toward a target, with limits and easing. | Not used; result 13 covers it. If copied from a 4.6 tutorial, note the 4.7 default change. | **verified** [S2][S4 4.7 guide] |
| `SpringBoneSimulator3D` (4.4, GH-101409); collision "center" space fix (4.8, GH-125136) | Wobbly chains (coat tails, hair) with capsule colliders. | Used for skirts in `combatant_view.gd:159-197` [R6]. Result 07's advice (colliders plus simulating relative to the character) relies on the 4.8 centre fix, so 4.8 is the right floor. | **verified** [S2] |
| `AnimationPlayer.clear_cache_on_stop` (4.8, GH-118922) | Keeps the track cache when an animation stops, to save work when clips start and stop often. | `combatant_view.gd:352` stops before every attack and hit [R6]. Small CPU win. It does **not** keep the blend: `stop()` still clears it (section 5). | **verified** [S5 AnimationPlayer.xml 301][S6 animation_player.cpp 819-837][T3] |
| Makima curves (4.8, GH-123835) | A smooth curve type that stays flat over three or more equal keys. | Our clips come from glTF as baked linear keys, so it only helps hand-made tracks. | **verified** [S5 Animation.xml 748-751][T3]: flat with three equal keys (0.000 to 1.000), but with only **two** equal keys it overshot more than cubic (−0.110 vs −0.074). Not a free "less overshoot" switch. |
| `BoneSpaceAdjuster3D` and per-bone skin scale (4.8, GH-120609) | Scale a bone's skin and move its children to match, for bulky or thin variants. | No current need. | **verified** [S5] |
| `animation_finished` emitted for every animation (4.6, GH-110508); `AnimationNodeObserver*` (4.8, GH-118789) | Signals for clip ends and for AnimationTree node events. | We use `AnimationPlayer` with a queue, no `AnimationTree` (0 hits) [R2]. Only relevant if a later brief moves to AnimationTree. | **verified** [S2][S5] |
| Animation markers (4.4, GH-91765) | Named times inside a clip, and play between two markers. | Not used. Our beat timings live in the timeline/cue data, which is better for the sim/presentation split. | **verified** [S2]; value **guess** |

### 3.3 Import

| Item (version) | What it does | Ours | Mark |
|---|---|---|---|
| glTF core parse errors now fail the import (4.8, GH-125275) | A broken file stops the import instead of half-importing. | Our importer scripts `tools/anim/import_clip.gd` use `GLTFDocument` [R10]. Good: a bad export fails loudly. | **verified** [S2] |
| Import flags exposed in `GLTFDocument` (4.7, GH-115788) and import as Mesh or MeshLibrary (4.7) | Script imports get the same flags as the editor's. | `import_clip.gd` could set flags instead of post-processing. Low value now. | **verified** [S2][S4 4.7 guide] |
| ufbx updated to 0.23.1 (4.8, GH-124649); FBX TGA and material alpha fixes (4.8, GH-121222, GH-121223) | Better FBX reading. | Matters only if result 01/04's "FBX straight into Godot" route is taken. | **verified** [S2] |
| Tangent generation improved (4.8, GH-119161); preserve alpha-test coverage on mipmaps (4.8, GH-104289) | Better normal-map shading; alpha-cut hair and lace stay thick at a distance. | Character models with alpha-cut parts. Worth a look after the next re-import. | **verified** [S2]; value **guess** |
| `generate_scene(bake_fps = 30)` unchanged | Script-driven glTF import still bakes 30 keys per second by default. | `tools/anim/import_clip.gd:222` still calls it without a rate [R10]: result 04's bug stands. | **verified** [S5 GLTFDocument.xml 65-70][R10] |

### 3.4 Rendering, particles, shaders, audio, GDScript, editor

| Item (version) | What it does | Ours | Mark |
|---|---|---|---|
| `Trail3D` (4.8, GH-117107) plus seven trail fixes before release | A built-in ribbon that follows a moving node (sword, projectile), by lifetime or length, billboard or local. | `effects_player.gd:342` builds ribbons by hand with `vfx_trail.gdshader` [R8]. Result 05 already plans Trail3D for weapon trails. | **verified** class and members [S5 Trail3D.xml]. Note: a planned `Line3D` did **not** ship; only `Trail3D` inherits `LineBase3D` in 4.8 [S5] (**verified**). |
| Particles: `finished` respects `speed_scale` (4.8, GH-119720); flipbook split from billboard (4.8, GH-120786); billboard scale fix (4.8, GH-123561) | Fixes for timing and sprite-sheet particles. | We use `CPUParticles3D` only (`effects_player.gd:281, 512, 1096, 1198`) [R8]; these are GPU-particle fixes. Relevant once result 05's GPU sparks land. | **verified** [S2] |
| AgX tonemap (4.4), glow before tonemap with Screen default (4.6) | Film-like roll-off of bright colours; brighter glow. | We set no tonemap (Linear) in `stage_builder.gd:45-58` [R8]. Result 09 recommends AgX; I agree and add nothing. | **verified** [S2][S4 4.6 guide] |
| Directional contact shadows (4.8, GH-118045); multi-bounce AO (4.8) | Sharper contact under feet; AO that keeps colour. | Belongs with result 09's lighting work. | **verified** [S2] |
| Stencil (4.5, experimental) and `CompositorEffect` (experimental) | Per-pixel masks; custom post passes. | Result 10's impact frame. Still marked experimental in 4.8 (section 5). | **verified** [S5][S7] |
| VisualShader groups and subgraphs (4.8, GH-99404) | Reuse node groups in visual shaders. | Our three shaders are text `.gdshader` files [R8]. Not relevant. | **verified** [S2] |
| Audio pauses with the scene tree (4.6, GH-104420) | Sound players obey `process_mode` when `get_tree().paused`. | `battle.gd:301` pauses the tree for the pause menu [R12], but `AudioHub` runs with `PROCESS_MODE_ALWAYS` [R5], so all battle sounds keep playing under the pause menu. If they should freeze, give the SFX pool players `PROCESS_MODE_PAUSABLE` and keep music and UI on Always. | **verified** for the engine and our code [S2][S5][R5][R12]; the "should freeze" is a **guess** about taste. |
| GDScript warning `missing_await` (4.6, GH-107936, off by default) | Warns when a coroutine is called without `await`. | 87 `await` lines in `game/` [R2]: a forgotten `await` is an easy bug in our tween and cue code. | **verified** setting and default [S5 ProjectSettings.xml 607]. Not tested: headless loads do not print GDScript warnings, so this needs one editor open [T5]. |
| Editor: "Find in Files" replace preview, symbol rename (experimental), Game view embedded by default (4.8) | Quality of life. | Editor use only. | **verified** [S2] |
| ObjectDB snapshots (4.6, GH-97210) and Step Out in the debugger (4.6, GH-97758) | Find leaks; step out of a function. | Useful for the leak in section 4.1. | **verified** [S2] |

### 3.5 The focus test (why the first step is a settings change)

I built a 3×3 grid of buttons of uneven size inside a panel moved to (400, 300), like a shop list beside a side menu, and asked Godot for the neighbour of each button in each of the four directions [T2]:

- **Legacy** (our setting today) and **Balloon** disagreed on 12 of 36 moves. In all 12 the Balloon pick was the button a player would expect (for example "right" from the top-left button: Legacy jumped to the button **below**, Balloon to the button on the right) (**verified**).
- With the same grid at (0, 0), Legacy changed 4 of its answers. That matches open issue #126346: in 4.8, Legacy's tie-break compares a local and a global position, so its answers depend on where the menu sits on screen [S8] (**verified** by my test; the cause is **reported** in the issue).

Our test `tests/integration/test_menu_screens.gd` checks that each screen has a focusable button, not where the arrow keys go [R9]. So the change cannot break a test, but someone should walk the menus with arrow keys once after it.

## 4. Known 4.8 bugs that could hurt us

### 4.1 Open issues (searched 2026-12-14: open, labelled regression or about animation, import, shaders, GUI, created since May 2026)

| Issue | What goes wrong | Does it hit us? | Mark |
|---|---|---|---|
| [#126346](https://github.com/godotengine/godot/issues/126346) Legacy focus tie-break mixes local and global positions (new in 4.8) | Arrow keys pick the wrong button in some layouts. | Yes, we are on Legacy. Avoided by switching to Balloon. | **verified** by [T2]; **reported** cause |
| [#126403](https://github.com/godotengine/godot/issues/126403) A button pressed while disabled emits `pressed` if released after it is enabled (new in 4.8) | A held click "goes through" when a button re-enables. | Small. Our action buttons are disabled outside the player's turn, but `_on_action_button` checks `_choosing` first (`battle.gd:1781-1783`) [R12], so the worst case is a skill being selected, not used. | **verified**: reproduced in 4.8 headless with simulated mouse events [T4] |
| [#125673](https://github.com/godotengine/godot/issues/125673) `TwoBoneIK3D` and `SpringBoneSimulator3D` leak about 180 to 300 bytes each when freed | Memory grows a little each time a character is freed. | Yes, but tiny: one simulator per skirted fighter per battle [R6]. A few KB per run. Watch it if result 13 adds IK per fighter. | **reported** (4.7.2; reporter says master has the same code) |
| [#126418](https://github.com/godotengine/godot/issues/126418) A function typed to return `Array[T]` can return an untyped array and crash later without an error | Silent crash far from the bug. | Possible anywhere we return typed arrays. Keep returning arrays built as typed. | **reported** (since 4.7.dev3) |
| [#126387](https://github.com/godotengine/godot/issues/126387) Shader editor shows a compile error for a shader that works | Confusing red text when saving a scene. | Could show for our `vfx_*.gdshader` in the editor; harmless. | **reported** |
| [#126214](https://github.com/godotengine/godot/issues/126214) A glTF with an animation named `RESET` gets duplicated in post-import | An extra RESET clip and a second player. | Only if a clip export is named `RESET`. | **reported** |
| [#125940](https://github.com/godotengine/godot/issues/125940) AnimationTree blends rotations wrongly on plain `Node3D` value tracks | Jumping rotations mid-blend. | Not today (no AnimationTree). Matters if result 13 or a later brief adds one. | **reported** (4.6.3 to 4.8-rc1) |
| [#125401](https://github.com/godotengine/godot/issues/125401) `AnimationPlayer` stays "active" after a clip ends naturally | A check on "still playing" can be wrong. | Low; we drive clips by queue, not by polling. | **reported** |

### 4.2 Seen in our own repo with 4.8

- Importing a fresh copy logs 12 `ERROR: Unable to find node …` lines for `assets/characters/gintoki/gintoki.glb` and one for `assets/characters/sonic/sonic.glb`, from `GLTFDocument::_process_mesh_instances` (`gltf_document.cpp` line 6080), and the import still finishes [T5][S6] (**verified**). Result 08 saw the same [R13]. The message means a skinned mesh node was never built for those glTF nodes; why is a **guess** (most likely the files' own node layout, not an engine regression, since nothing in the 4.8 changelog touches that function).

### 4.3 Fixes already merged for 4.8.1 that touch us

From the 43 merged pull requests labelled `cherrypick:4.8` [S9] (**reported**: merged, not yet released):

- #124735 "Fix mouse motion overrides controller input in menus" (menu play with a gamepad).
- #125806 "Fix wrong shadow mesh LOD when 3D scaling is used".
- #122894 "Fix trail not updating visually when changing max length if the trail isn't moving" (Trail3D).
- #112741 "Fix control `set_position` modifying anchor rect size as a side effect".
- #126471 "Fix false positive `UNUSED_LOCAL_CONSTANT` for constants used as types".

Nothing here is urgent enough to wait for; take 4.8.1 when it ships.

## 5. Checking earlier results' Godot claims

The coordinator asked me to check results 04, 05, 07 and 10 against primary sources. I also checked 13, because 4.8 has a related change.

| Result | Claim | My check | Verdict |
|---|---|---|---|
| 05 | `Trail3D` is new and built in in 4.8. | Class at the 4.8 tag, added by GH-117107, with seven trail fixes before release [S2][S5]. | **Agree.** One addition: the `Line3D` that appeared in 4.8 dev changelog lines did not ship; only `Trail3D` inherits `LineBase3D` [S5] (**verified**). I could not see the trail in a headless test (its bounding box reads zero without a renderer) [T3], so result 05's rendered test stays the evidence. |
| 07 | The spring-bone node arrived in 4.4 (PR #101409). | 4.4 changelog: "Implement SpringBoneSimulator3D to wiggle chained bones (GH-101409)" [S2]. | **Agree.** Plus: its colliders were in the wrong space when a "center" was set until 4.8 (GH-125136), so 07's "simulate relative to the character" advice needs 4.8 (**verified**). |
| 10 | Stencil is still experimental in 4.8 and the docs say the API "may change in the next minor version"; `CompositorEffect` is experimental too. | `BaseMaterial3D.xml` marks every `stencil_*` member `experimental="May be affected by future rendering pipeline changes."`; the "next minor version" wording is in the spatial shader page (`spatial_shader.rst` line 111); `CompositorEffect.xml` is marked experimental [S5][S7]. | **Agree.** |
| 04 | Built-in FBX via ufbx since 4.3; script glTF import bakes at 30 fps unless given a rate. | ufbx 0.23.1 in 4.8 [S2]; `generate_scene(state, bake_fps = 30, …)` at the 4.8 tag [S5]; `import_clip.gd:222` still passes no rate [R10]. | **Agree**, and the bake bug is still open on `main`. |
| 13 | `_anim.stop()` before `play()` switches the blend off; `play()` then `seek(0)` keeps it. | 4.8 `_stop_internal` still runs `c.blend.clear()` (`animation_player.cpp` line 824) [S6]. In my test a 0.2 s blend gave x = 0 → 3.33 → 6.67 → 10 with `play()` and with `play()`+`seek(0)`, but jumped straight to 10 after `stop()` [T3]. The new 4.8 `clear_cache_on_stop` does not change this. | **Agree** (**verified**). |

## 6. Options and recommendation

| Option | What it gives | Cost | Risk |
|---|---|---|---|
| **A. Change nothing now**; pick up features only when another brief's work touches them | Zero churn | 0 | Arrow-key focus stays on Legacy with a known 4.8 bug; tests keep calling private handlers |
| **B. Small 4.8 tidy-up** (recommended): two settings; `pivot_offset_ratio` for the seven centre pivots; offset transform in `UiFx`; `press()` in the two integration tests; turn on the `missing_await` warning | Correct menu navigation, simpler UI code that containers cannot break, tests that go through real buttons | About 3 h, no money | Low. The focus change moves where arrow keys go (wanted). Pivot and offset changes must look the same: check with `tools/screenshot.sh` before and after |
| **C. B plus theme sounds** instead of `AudioHub._wire_button` | Disabled-press and focus sounds for free; less tree walking | B + 2 to 3 h | Medium. Our hub has cooldowns, a "back" sound by button name and a UI bus made in code [R5]; the theme needs a type variation for back buttons, `gui_theme_bus` set to `UI`, and has no cooldown for hover spam |
| **D. Big adoption** (AnimationTree, IK, Trail3D, compositor, AgX) | The large visual gains | Days | Already planned and costed by results 05, 07, 09, 10 and 13; doing it here would duplicate them |

**Recommendation: B.** It is the only work that no other brief owns, it fixes one real 4.8 bug in our menus (tested), and each piece is a few lines. C is worth doing later, when the audio pass touches `AudioHub` anyway. D stays with its owners; nothing in 4.8 changes their advice (section 5).

**What to try first, and how long:**

1. **15 min.** In `project.godot` add:
   ```ini
   [gui]
   common/auto_focus_strategy=1

   [input_devices]
   joypads/ignore_joypad_on_unfocused_application=true
   ```
   Run `tools/test.sh`, then open the main menu, team select and the hub and move with the arrow keys.
2. **1 h.** Replace each `pivot_offset = size / 2.0` with `pivot_offset_ratio = Vector2(0.5, 0.5)` once, at creation, and drop the two `resized.connect` lines. `ui_theme.gd:74` (menu buttons pivot on the left edge) becomes `Vector2(0.0, 0.5)`. In `UiFx.pop_in` and `panel_in`, animate `offset_transform_scale` and `offset_transform_position` with `offset_transform_enabled = true` instead of `scale` and `position.y`. Compare screenshots before and after.
3. **1 h.** In `tests/integration/test_battle_scene.gd`, press the real buttons with `press()` instead of calling `_on_action_button` and `_on_swap_button`, and add one check that a disabled action button does nothing.
4. **10 min plus one editor open.** Set `debug/gdscript/warnings/missing_await=1`, open the project in the editor, and read the warnings list.

## 7. "Adopt now" list, ranked by value

1. **Balloon focus and ignore unfocused gamepad** (two settings). Fixes wrong arrow-key moves, including a 4.8 bug. 15 min. Tested [T2].
2. **Result 13's blend fix** (drop `_anim.stop()`, use `play()` then `seek(0)`). Still needed in 4.8; the biggest visible gain per minute. 1 h, already planned as item B03 in `docs/research/BUILD-ORDER.md`. Tested [T3].
3. **Result 04's bake rate fix** (pass the clip's rate to `generate_scene`). Still needed in 4.8. 1 h, already planned as item B04 in `docs/research/BUILD-ORDER.md`.
4. **`press()` in tests.** Tests go through the same path as a click. 1 h. Tested [T1].
5. **`pivot_offset_ratio` and offset transform in the UI.** Less code, safe inside containers. 1 to 2 h. Tested [T1].
6. **`missing_await` warning.** Catches a whole class of timing bugs. 10 min plus a read.
7. **`resize_font_to_fit`** on hero names and skill names that clip today. 30 min per screen. Tested [T1].
8. **`Trail3D`** for weapon trails, when result 05's effect library is built. Owned by 05.
9. **Theme sounds**, when the audio pass touches `AudioHub` (option C).

## 8. What I did not test, and limits

- Nothing was rendered: all tests were headless, so `Trail3D`, glow, contact shadows and particle fixes were checked in the source and docs only (results 05 and 09 rendered their parts).
- Theme sounds were checked to exist and reach a button, not heard.
- The focus test used a made-up grid, not our real menus.
- GDScript warnings (`missing_await`) do not print in headless loads, so I could not count how many our code would raise.
- Open issues are as of 2026-12-14; 4.8 is four days old, so more will come.
- I did not test on Windows or WSL2 with `Godot.exe`; nothing above depends on the operating system except the Direct3D 12 default, which I recommend leaving alone until it is tried on the owner's PC.

## Appendix A. Scratch test scripts (run with `godot --headless --path . -s res://t/<name>.gd`)

- [T1] `ui_tests.gd`: pivot ratio after resize; offset transform inside a `VBoxContainer` after a re-sort; `press()` on an enabled, a disabled and a toggle button; `resize_font_to_fit` with `get_rendered_font_size()`; a `Theme` with `pressed_sound` read by a button; the default `auto_focus_strategy`. Output: pivot (150, 30) vs (50, 20); hand move undone, offset kept; 1 press counted; toggle pressed; 16 px; sound present; strategy 0.
- [T2] `focus.gd`: 3×3 uneven button grid in a panel at (400, 300); `find_valid_focus_neighbor()` for all 4 sides; run once with the default (Legacy) and once with `[gui] common/auto_focus_strategy=1`, then Legacy again with the panel at (0, 0). Output: 12 of 36 differ Legacy vs Balloon; 4 of 36 differ Legacy at (400, 300) vs at (0, 0).
- [T3] `anim_tests.gd` and `anim2.gd`: two looping clips (x = 0, x = 10) on value and position tracks; `play(b, 0.2)`, `stop(); play(b, 0.2)` and `play(b, 0.2); seek(0)` with manual `advance(0.05)` steps; Makima vs cubic on keys 0,0,0,1,1,1 and 0,0,1,1; a `Trail3D` moved over 20 frames; class checks. Output in section 5 and 3.2.
- [T4] `button_regress.gd`: a `Button` made disabled, mouse down through `Viewport.push_input`, enabled, mouse up. Output: `pressed` emitted once (issue #126403 reproduced in 4.8-stable).
- [T5] Import of a `git archive` copy of `main` at `5069d6d` with `--import`, then `tools/check_scripts.gd` with `missing_await` set to warn. Output: import exit 0 with the 13 glTF error lines of 4.2; script check exit 0, no warnings printed.

## Sources

Outside sources (all read 2026-12-14):

- [S1] Godot 4.8 release page: https://godotengine.org/releases/4.8/
- [S2] Godot `CHANGELOG.md` at tag `4.8-stable` (sections for 4.4, 4.5, 4.6, 4.7 and 4.8): https://github.com/godotengine/godot/blob/4.8-stable/CHANGELOG.md
- [S3] Release pages 4.4 to 4.7 (read as the site's own data files in the `godotengine/godot-website` repo at `4a90bb0`, 2026-12-13): https://godotengine.org/releases/4.4/ , https://godotengine.org/releases/4.5/ , https://godotengine.org/releases/4.6/ , https://godotengine.org/releases/4.7/
- [S4] Migration guides, docs branch `4.8` at `c82889b`: https://docs.godotengine.org/en/4.8/tutorials/migrating/upgrading_to_godot_4.4.html (and `_4.5`, `_4.6`, `_4.7`, `_4.8`)
- [S5] Class reference at tag `4.8-stable`, `doc/classes/`: `Control.xml` (pivot_offset_ratio line 1249, offset_transform lines 1209-1244), `Label.xml`, `RichTextLabel.xml`, `BaseButton.xml` (press lines 37-43, sound items 143-154), `Trail3D.xml`, `AnimationPlayer.xml` (clear_cache_on_stop line 301), `Animation.xml` (Makima lines 748-751), `BaseMaterial3D.xml` (stencil line 397), `CompositorEffect.xml`, `ProjectSettings.xml` (lines 445, 607, 1240, 1701, 3207), `BoneSpaceAdjuster3D.xml`, `AnimationNodeObserver.xml`, and `modules/gltf/doc_classes/GLTFDocument.xml` (generate_scene lines 65-70): https://github.com/godotengine/godot/tree/4.8-stable/doc/classes
- [S6] Engine source at tag `4.8-stable`: `scene/animation/animation_player.cpp` (`_stop_internal`, lines 819-837), `scene/gui/control.cpp` (lines 812-838, `play_theme_sound` line 3136), `scene/gui/base_button.cpp` (lines 216-222), `scene/gui/label.cpp`, `editor/editor_node.cpp` (`get_initial_settings`, lines 8552-8561), `modules/gltf/gltf_document.cpp` (line 6080): https://github.com/godotengine/godot/tree/4.8-stable
- [S7] Spatial shader reference, stencil note (`spatial_shader.rst` line 111): https://docs.godotengine.org/en/4.8/tutorials/shaders/shader_reference/spatial_shader.html
- [S8] Godot issues #126346, #126403, #125673, #126418, #126387, #126214, #125940, #125401: https://github.com/godotengine/godot/issues/126346 (same pattern for each number), found with the GitHub search query `repo:godotengine/godot is:issue is:open label:regression created:>2026-05-01` and topic searches.
- [S9] Merged pull requests labelled for 4.8.1: https://github.com/godotengine/godot/pulls?q=is%3Apr+is%3Amerged+label%3Acherrypick%3A4.8
- [S10] Godot 4.8-stable builds and checksums: https://github.com/godotengine/godot-builds/releases/tag/4.8-stable

Our repo (at `5069d6d`, line numbers rechecked at `8188cbd`):

- [R1] `project.godot`; `assets/**/*.glb.import` (naming version); first commit `dc5bc4d`.
- [R2] `game/ui/ui_fx.gd`, `game/ui/ui_theme.gd`, `game/battle/action_button.gd`, `game/battle/turn_entry.gd`, `game/battle/boss_hud.gd`, `game/battle/hero_card.gd`, `game/battle/hud_kit.gd`, `game/battle/tuning_panel.gd`; `grep` counts over `game/ tools/ tests/ content/`.
- [R5] `game/audio/audio_hub.gd` (lines 38-47, 259-281).
- [R6] `game/battle/combatant_view.gd` (lines 159-197, 351-357).
- [R8] `game/battle/effects_player.gd` (lines 281, 342-373, 512, 652, 909, 943, 1096, 1198), `game/battle/stage_builder.gd` (lines 45-58), `game/battle/vfx_trail.gdshader`.
- [R9] `tests/integration/test_battle_scene.gd` (lines 170, 241), `tests/integration/test_menu_screens.gd`.
- [R10] `tools/anim/import_clip.gd` (line 222).
- [R12] `game/battle/battle.gd` (lines 212, 301, 1781-1783, 1964), `game/battle/battle_clock.gd`.
- [R13] Earlier results in `docs/research/results/`: 04, 05, 07, 08, 09, 10, 13.
