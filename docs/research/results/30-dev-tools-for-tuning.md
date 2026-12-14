# 30. Dev tools for tuning: what to add so the owner can tune feel alone

> **Read this first. Answer:** don't adopt an addon; widen the F10 panel you already have (colours, dropdowns, tick boxes, vectors, an effects, lighting, audio and UI section), then add undo with compare-with-last, auto-replay on change, and a file watch so the Godot editor can edit what the panel can't.
> **Confidence:** high for the first three tools (built pieces tested in a scratch copy on Godot 4.8), medium for effort numbers (guesses).
> **Next step:** widen `TuningFields` to colours, enums, bools and vectors as the first part of build item `B24` (about 1 day).

Brief: [`docs/research/30-dev-tools-for-tuning.md`][R1]. Written 2026-12-14. All tests ran in a scratch copy of the repo outside git (`/home/claude/scratch/game`, Godot 4.8-stable Linux, official build checked against Godot's SHA-512 list). **No game code or content in the repo was changed.** The only file this research adds to the repo is this report.

## Terms used here

- **Tuning:** changing numbers (timing, size, colour, volume) until a move feels right, without changing what the code does.
- **F10 panel:** the game's own tuning window in rehearsal mode ([`tuning_panel.gd`][R2]). It shows sliders for the move that just played and has Save and Reset.
- **Rehearsal mode:** `--rehearse=welt`. Keys 1 to 4 play one move, R replays the last one on a fresh battle with the same random seed ([`battle.gd`][R5]).
- **`.tres` file:** a Godot text resource. All game numbers live in these files under `content/`.
- **Walker:** the code that looks at a resource's fields and decides which ones get a slider (`TuningFields.numeric_fields`, [R3]).
- **Timeline / cue:** a move's `MoveTimeline` resource: beats (named stretches of frames) and cues (things that fire on a frame, like a shake or a sound) ([spec 07][R8]).
- **Playhead:** the line that shows "now" on a timeline.
- **Scrubbing:** dragging the playhead to see any moment of a move without playing it from the start.
- **A/B compare:** switching back and forth between two sets of values to feel the difference.
- **Preset:** a named, saved set of values you can load again.
- **Live reload / file watch:** the game notices that a file on disk changed and loads it again without a restart.
- **Immediate-mode UI (ImGui):** a way to write debug windows in a few lines of code that are redrawn every frame.
- **Addon:** a plugin folder you copy into a Godot project (`addons/`).
- **verified / reported / guess:** verified = I read it in the primary source or ran it myself; reported = a source says it but I could not check it; guess = my judgment.

## What is already solved, and what the brief has slightly wrong

Read this before the findings, because most of the hard parts exist.

1. **A live tuning panel already exists.** F10 in rehearsal opens sliders grouped into foldable sections for the last move's timeline, its camera shots, the feedback library and the camera rig, with a tier dropdown, Save and Reset [R2][R3] (verified, read 2026-12-14).
2. **Save already copies values to `.tres` safely in the sense the brief means.** `TuningFields.save_all` refuses outside developer mode, runs a copy of each resource through `ContentValidator` first, and writes nothing for a file that fails [R3, lines 61 to 86] (verified). Reset reloads the file into the live resource [R3] (verified).
3. **"Replay with changed parameters quickly" is mostly solved.** R rebuilds the battle with the same seed. In my scratch test the rebuild took **19 to 27 ms**, and the move's first event (`ACTION_USED`) was presented **about 18 ms after the key press** (6 replays, headless, verified 2026-12-14, test T6). The battle start does not slow it down. Edits are picked up because `_start_wave` reads `Content.registry.presentation()` again on every restart [R5] (verified). What is missing is the next step: replay **without pressing R** after each slider change, and a way to loop.
4. **Slow motion and pause already exist** (F6, F7, F8 through `BattleClock`, the only writer of `Engine.time_scale`) and the timeline strip already shows beats, cue ticks and a playhead that follows game time [R7][R15] (verified).
5. **What the brief does have right:** there is no undo, no compare-with-last and no presets in the panel (verified by reading [R2] and [R3]).
6. **The real gap is coverage, and it is getting worse.** The walker only shows `int` and `float` fields that are not enums [R3] (verified). I counted every field in the presentation, audio, UI and stage content: about **1,496 numbers, 455 colours, 848 vectors, 298 enums and 12 tick boxes** exist, and the F10 sections reach **141 numbers (about 9%) and no colours** (verified, census in T1). Welt's new hit effect, added to `main` today (`SceneFxLook`, commit `646fa4f`) has 8 layers; F10's filter would show 112 of their numbers but hide all 8 colours, the 8 shape choices, 16 tick boxes (`billboard`, `additive`) and 16 vectors (`offset`, `rotation_degrees`) (verified, T7). So the colour of every layer of Welt's real hit can't be tuned live today.
7. **Build order already plans part of this.** `B24` is "Effects section in the F10 tuning panel" (size 8) and owner checkpoints `O1` and `O3` are F10 tuning sessions [R13] (verified). This report's first tool is meant to be done inside `B24`, not next to it.

## Findings

### 1. What professional tools give people who tune

No public survey with numbers says which tuning features artists use most. I looked and found none (guess that none exists publicly; the vendors' docs are the best evidence). What vendors put first in their docs is consistent, so I use that as the signal:

| Tool | What it gives the person tuning | Source |
|---|---|---|
| Unity Timeline | A preview mode, a playhead you click to jump to any time, a **play range** that loops a slice, and previous and next frame buttons (`,` and `.`). The doc says preview "is only a simulation of Play Mode". | [S1] verified, read 2026-12-14 (Unity 2019.2 manual page; the feature set is older than that version) |
| Unreal Sequencer, Curve Editor | Curves to "modify and fine-tune your keyframes", "edit tangents" (tangent = the slope handle that shapes the ease in and out of a key). | [S2] verified, read 2026-12-14 (UE 5.9 docs) |
| Unreal Console Variables Editor | A list of live tweak values with **presets**, a **"show only modified"** filter ("shows any console variables whose current values differ from their preset value"), three values on hover (current, preset, startup) and per-value reset to startup. | [S3] verified, read 2026-12-14 (UE 5.9 docs) |
| Feel (MoreMountains MMF Player, Unity) | Runtime test buttons (Initialize, Play, Stop, Reset), **Keep Playmode Changes** so runtime edits survive, Copy All, an intensity value, a timescale multiplier, random duration, a chance slider, cooldown, timing options, an experimental preview. | [S4] verified, read 2026-12-14 (Feel 6.4 docs) |
| Cinemachine (Unity) | **Save During Play**: "normally, Unity does not save your changes to the Scene when you exit Play Mode"; this keeps them. Fields marked `[NoSaveDuringPlay]` are left out. | [S5] verified, read 2026-12-14 (Cinemachine 3.1) |
| Dear ImGui | A C++ UI library "designed to enable fast iterations" for "content creation tools and visualization / debug tools"; first used at Media Molecule on Tearaway; "used by many major actors in the game industry". | [S6] verified, read 2026-12-14 |
| Juicy Breakout (the 2012 "juice it or lose it" demo) | A panel built automatically from a settings class: every bool becomes a check box, every number a slider from half to double its value; Enter turns every effect on, 2 turns all off. This is the classic per-effect A/B switch. | [S7] verified by reading `Toggler.as` and `Main.as`, 2026-12-14 |

**What this says, in plain words** (guess, drawn from the table): every serious tool lets you (a) change a value **while the thing plays**, (b) **keep** the change without retyping it, (c) see **what you changed** compared with a saved state and go back, and (d) look at **one moment again and again** (loop range, frame step). Curve and keyframe editors matter for long cinematics; for a 1 to 2 second attack the first four matter more. The game already has (a) and (b) for 9% of its numbers, and has none of (c), and only part of (d).

### 2. Godot addons and built-ins

Licence and dates come from the repository or the asset library page. "4.8" means: did anyone show it working on Godot 4.8? I only ran code where noted.

| Name | What it is | Licence | Last activity | Godot version shown | Fit for us |
|---|---|---|---|---|---|
| **Godot editor: Remote scene dock** | While the game runs from the editor, the Scene dock's Remote tab lets you "inspect or change" nodes in the running game | Godot (MIT) | ships with 4.8 | 4.8 | Works today but edits nodes, not the `.tres` data, and changes made that way "are not preserved when the game is stopped" [S8][S9] verified |
| **Godot editor: Game embedding bar** | Runs the game inside the editor with Pause (**F9**), Frame advance (**F10**) and a Game speed that multiplies `Engine.time_scale` | Godot (MIT) | 4.4 and later | 4.8 | Useful frame stepping. Its default keys are the same as the game's F9 reload and F10 panel; I did not test which one wins when the game is embedded (**guess:** the editor only takes them while it has focus) [S8] verified for the keys |
| **GDTuner** (Jojogurt) | F12 window of sliders for node fields marked `@export_group("tunable")`; float, int, bool, Color, Vector2, Vector3, dropdowns; "Bake to Source" rewrites the script's default values; "Copy All Values" for pasting to an AI | MIT, v1.2.0 | 2026-03-31 | 4.3 on the asset page | Closest idea to what we need, but it tunes **node script defaults**, and our numbers live in **`.tres` resources**. Baking into GDScript breaks the project rule that numbers live in `content/`. Not run on 4.8 [S12] verified by reading the code |
| **Panku Console** (Ark2000) | Console, expression monitor, and a "Data Controller" that turns an object into rows of int, float, colour, string and bool controls | MIT, v1.7.9 | 2025-01-25 | 4.x | No save to `.tres`, no undo, no compare; not run on 4.8 [S13] verified by reading |
| **Limbo Console** (limbonaut) | A console only | MIT | 2026-12-12 | 4.3 badge | Not a tuning panel [S20] verified |
| **imgui-godot** (pkdawson) | Dear ImGui bound to Godot through a GDExtension (a native library), usable from C#, C++ and GDScript | MIT, 6.3.2 | 2025-04-23 | 4.2 to 4.4 badges | Fast to write debug windows, but a native binary that must match the engine; I could not download a release from here, so **not tested on 4.8** [S14] verified for facts |
| **Dear ImGui Godot** (shatadev) | Another ImGui binding, GDScript and C# | MIT, 1.20.0 | asset page | 4.3 | Same trade as above; not tested [S15] reported |
| **DsInspector** (xlljc) | Runtime node inspector and editor | MIT, 1.3 | asset page | 4.2 | 2D only per its page [S16] reported |
| **Runtime Debug Tools** (bbbscarter) | Debug camera and node picker in the running game | MIT, 1.2.0 | 2024-10-14 | 4.2 | Picking, not tuning [S17] reported |
| **Scene Exported Properties Dashboard** | Editor plugin listing exported properties of a scene | MIT, 1.0.1 | asset page | 4.6 | Editor only, not in the running game [S18] reported |
| **Debug API** | Monitors and debug widgets | MIT | asset page | 4.x | Watching, not tuning [S19] reported |
| **godot-event-sequencer** (Amethyst-szs) | Event sequencing addon | MIT | 2023-12-24 | 4.x | Old; we already have our own timeline resource [S21] verified for dates |
| **Juicee** (Kelpekk) | Game feel effects addon | MIT | 2026-11-13 | 4.x | Effects, not tuning tools [S22] verified for dates |

Not checked (names found, pages not read): Sparkle Lite, Game Feel Flow, Tween Orchestrator, Cutscener, and NetherRealm's "Mission Kontrol" GDC 2025 talk.

**Godot pieces we can build on, all in the engine already:**

- `UndoRedo` is a core class, so it works in a running game, not only in the editor; `MERGE_ENDS` merges a run of actions with the same name into one [S10] (verified in the 4.8 class XML, and verified by test T3: 30 slider steps became one undo step that restored the start value).
- `FileAccess.get_modified_time` returns the file's last change time as whole seconds [S11] (verified; 1 second resolution confirmed in T5).
- `ColorPickerButton`, `OptionButton`, `CheckBox` and `SpinBox` are ordinary controls usable at runtime (guess that they suffice; I did not build the widgets).
- Godot has no runtime curve editing control; its curve editor lives in the editor (guess, not checked in the class list). This is one reason file watch (tool 4) is worth having: the editor's own inspector already edits `Curve`, `Gradient` and colours.

### 3. Design for the extended panel

The panel keeps its current shape ([R2]: foldable sections, sliders, Save, Reset). Changes:

**a. One walker for more field types.** Extend `TuningFields` from "int or float, not enum" to five kinds, decided from the property list. I ran this rule in scratch (T2):

```gdscript
# Scratch only, brief 30. Which widget a field gets; "" means not shown.
static func kind_of(prop: Dictionary) -> String:
	if not (prop["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE) or not (prop["usage"] & PROPERTY_USAGE_EDITOR):
		return ""
	match int(prop["type"]):
		TYPE_INT, TYPE_FLOAT:
			return "enum" if prop["hint"] == PROPERTY_HINT_ENUM else "number"
		TYPE_BOOL: return "bool"
		TYPE_COLOR: return "color"
		TYPE_VECTOR2, TYPE_VECTOR3: return "vector"
	return ""
```

On ten sample files this took the visible fields from 795 to 1,309 (**+65%**: 171 colours, 89 enums, 247 vectors, 7 bools) (verified, T2). Enum names come from the hint string, so the camera shot `ease` field showed "Linear, Quad In Out, Cubic Out, Expo Out, Back Out" (verified). Widgets: colour button, dropdown, check box, two or three small number boxes. Text, arrays, textures and curves stay out.

**b. Sections that follow the last move.** The panel already builds sections from the move that just played [R2]. Add:

| Section | What it lists | Where the data is |
|---|---|---|
| Effects | Each `SceneFxLayer` of the `SceneFxLook` the move's style played, plus the `EffectStyle` numbers | `content/presentation/styles/*.tres`, `welt_basic_hit_look.tres` [R14] |
| Lighting | The current stage's light and colour fields | `content/stages/*.tres` (66 numbers, 54 colours across 6 stages, T1) |
| Audio | Only the `AudioEntry` rows the move's sound cues used: `volume_db`, `pitch_random`, `cooldown`, `duck_seconds` | `content/audio/audio.tres` |
| UI | HUD timings and colours used in a fight | `battle_hud.tres` (81 numbers, 31 colours, T1) |

**c. Compare with last.** Take a snapshot of every shown field when the panel opens and after each Save. One key swaps live values with the snapshot (A/B), a filter shows only changed fields (the Unreal "show only modified" idea [S3]), and each changed row gets a small reset to snapshot. In scratch, 1,000 swaps took 3.65 ms in total and the changed-field list worked (verified, T4).

**d. Undo.** Every slider drag becomes one `UndoRedo` action with `MERGE_ENDS`; Ctrl+Z and Ctrl+Y in the panel (verified as a mechanism, T3).

**e. Presets.** "Save preset" writes the changed fields (field path and value) to `user://tuning_presets/<name>.tres`; "Load preset" applies them as one undo step. Presets never touch `content/` until the owner presses Save. (Design, guess at effort.)

**f. Saving safely: one thing to know.** Save uses Godot's `ResourceSaver`. I saved Welt's hit look back unchanged (T8): values and the colour round trip were correct, but the saver **renamed every resource id, reordered lines and dropped every field equal to its script default** (137 lines became 109). Two effects: (1) a Save makes a noisy git diff even for a one-value change; (2) a field whose value equals today's default is no longer written, so if someone later changes that default in code, the file silently follows the new default (verified that defaults are dropped; the second effect is a guess drawn from how Godot loads missing fields). This is how the existing Save already behaves for timelines. Two cheap guards: after Save, print the list of changed fields from the snapshot (c), and keep the `# tune-ok` habit of not changing script defaults that content relies on.

### 4. Replaying with changed parameters quickly

What I measured (T6, headless, real time, `--rehearse=welt`, basic attack, 6 runs):

- `_rehearsal_run("basic")` (what R calls): 19 to 27 ms.
- R press to the move's first event: about 18 ms.
- R press to the playhead reaching frame 0: about 650 ms; frame 0 to contact: about 405 to 418 ms, which matches the timeline's `contact_frame` 12 at 30 fps (0.4 s). The cue player lines frame 0 up so that `contact_frame` lands on the clip's own contact mark [R6], so the first 650 ms are Welt's animation winding up before the strip's frame 0. It is not waiting. Setting `after_action_pause` and the idle camera blend to 0 did not change it (verified).

So the replay is already fast. Three additions make it feel instant:

1. **Auto-replay on change:** when a slider is released (or after 0.3 s without movement), call the same `_rehearsal_run(last)`. Effort about half a day (guess).
2. **Loop:** a toggle that replays the last move when it ends, so the owner can watch while dragging. This is Unity's play range idea [S1] without a range.
3. **Solo and mute per cue kind:** check boxes that switch shake, flash, hit stop, effects, sound and camera cues on or off for the next replay, like Juicy Breakout's per-effect switches [S7]. This is how a person finds which part makes a hit feel wrong. Effort about half a day (guess); it only needs a filter in the cue player's run of cues.

Scrubbing (jump to frame 9 and hold) is harder because the battle has state (damage, energy). The cheap version is: restart, play at high time scale to the chosen frame, then pause. Not built or measured here (guess at 1 to 2 days).

**File watch for everything the panel does not cover.** The Godot editor's inspector already edits curves, gradients, textures and arrays. If the game polls the modified time of the files the current move uses and reloads plus replays when one changes, the owner can keep the editor and the game side by side and press Ctrl+S in the editor. Measured in scratch: polling 10 files took 0.03 ms each time (100 rounds in 3.18 ms) and loading `vfx.tres` fresh took about 0.7 ms (T5). Caveats: time resolution is 1 second; a reload must be skipped while the panel has unsaved edits, or they are lost (guess at the rule, it is what `Content.reload()` would do to live values).

### 5. Where I agree and disagree with other reports

- **Report 05** [R9] designs its effect layers as flat numbers so that F10 can show them, and keeps colours in a palette file with an `int` slot because "F10 does not edit `Color`". I agree that layers should be data and that a palette is good. I **disagree** that the schema should bend around the panel: today's `SceneFxLayer` already has a `color`, a `shape` enum and vectors [R14], so it is cheaper to widen the walker once (about a day) than to keep every future type colour-free. With the wider walker a palette slot can show as a dropdown of palette names instead of a bare number.
- **Report 08** [R10] and the build order [R13] park godot-mcp-runtime because it can't judge feel. I agree; this report's tools are for the owner's hands, not an agent's.
- **Report 10** [R11] gives new feedback numbers and says "Tune with F10". Those fit the existing feedback section; the new solo and mute switches would help compare hit stop with and without the flash.
- **Reports 11 and 12** add camera moves and an ultimate template with colours and timing. They will need the wider walker too (colour of the cut-in panel, letterbox, camera key vectors).

## Options

| Option | What it gives | Cost | Risk |
|---|---|---|---|
| A. Use Godot's Remote dock and Game bar only | Live node edits, frame stepping, now | 0 days | Edits are lost on stop; touches nodes, not `.tres`; possible F9 and F10 key clash when embedded (untested) |
| **B. Widen our own F10 panel (five tools below)** | Colours, enums, vectors, effects, lighting, audio and UI sections, undo, compare, presets, auto-replay, solo and mute | about 6 days for tools 1 to 4, plus 3 for tool 5 (guess) | Low: GDScript only, same Save path with validation; noisy diffs on Save (known today) |
| C. Adopt GDTuner | A ready window with colours and vectors | half a day to install | Built for node exports and bakes into GDScript, against our "numbers in `content/`" rule; v1.2.0 on 4.3, not tried on 4.8 |
| D. Adopt Panku Console's Data Controller | Generic property rows plus a console | half to one day | No save to `.tres`, no undo or compare; last update 2025-01-25; not tried on 4.8 |
| E. Dear ImGui (imgui-godot) | Very fast to write any debug window | 1 to 2 days plus learning a second UI style | Native binary must match the engine; badges stop at 4.4; not tested on 4.8 |
| F. File watch plus the Godot editor's inspector | Every field type, including curves and gradients, with no new widgets | half a day | Needs the editor open; 1 second time resolution; must not clobber unsaved panel edits |
| G. A full in-game timeline editor with keys and curves | Unreal or Unity style editing | 2 to 3 weeks (guess) | Large, and a 1 to 2 second attack does not need curves yet |

## Recommendation

**Option B, with F added as tool 4.** Reason: the game already has the hard parts (a live panel, validated Save, a same-seed replay that restarts in about 20 ms), and the measured gap is coverage: about 9% of the numbers and none of the colours, including every colour of Welt's new hit. Widening our own panel keeps the data in `.tres`, reuses the validator and needs no native binary. The addons either tune a different thing (node script defaults) or lack save, undo and compare.

**What to try first, and how long:** widen `TuningFields` to the five kinds and add the effects section, as the first part of `B24` (about 1 day for the walker and widgets, guess). Check it by opening F10 after Welt's basic attack and changing the first layer's colour; it should change on the next R and survive Save.

### Five tools, in order

| # | Tool | Gives the owner | Effort (guess) | Depends on |
|---|---|---|---|---|
| 1 | Wider panel: colour, dropdown, check box and vector widgets; Effects, Lighting, Audio and UI sections for the last move | Tune Welt's hit colours, blend modes, offsets, the stage light and the move's sound volume live | 2 days (1 walker and widgets, 1 sections); overlaps `B24` | nothing |
| 2 | Compare with last, undo, show only changed, presets | Feel A against B, step back, keep a version you liked | 1.5 days | 1 |
| 3 | Auto-replay on change, loop, solo and mute per cue kind | Drag and watch without pressing R; find which cue spoils a hit | 1 day | none |
| 4 | File watch reload while rehearsing | Edit anything else (curves, gradients, arrays) in the Godot editor and see it in the game on Ctrl+S | half a day | none |
| 5 | Timeline strip editing: drag a cue tick to another frame, click to scrub (restart, fast forward, pause) | Move a shake or a flash by a frame by hand | 3 days | 2 for undo; best after `B18` camera keys |

## What was tested and what was not

Tested in the scratch copy on Godot 4.8 (Linux, headless unless noted):

- T1 field census across presentation, audio, UI and stage content, and which of them F10 reaches.
- T2 the wider walker on ten files, with enum names.
- T3 runtime `UndoRedo` on a resource field, and `MERGE_ENDS` merging 30 drag steps into one.
- T4 snapshot swap speed and changed-field listing.
- T5 file modified-time polling cost and fresh load time.
- T6 replay latency, with an event trace (temporary trace prints in the scratch copy only, removed afterwards).
- T7 Welt's new `SceneFxLook`: which fields today's filter hides.
- T8 Save round trip of a colour, and what `ResourceSaver` rewrites.

Not tested: any addon running inside the game on 4.8 (I read GDTuner's, Panku's and imgui-godot's code and pages; imgui release binaries could not be downloaded from here); the widgets themselves; the panel on Windows (`Godot.exe` under WSL2); frame timing with real rendering (my machine has software rendering only, where frames take 300 to 500 ms, so all timings above are from headless runs); the editor Game bar key clash; scrubbing.

## Sources

Repository files (read 2026-12-14 at `main` commit `8188cbd`, verified):

- [R1] `docs/research/30-dev-tools-for-tuning.md` (the brief)
- [R2] `game/battle/tuning_panel.gd`
- [R3] `game/battle/tuning_fields.gd`
- [R4] `content/presentation/tuning_ranges.tres`, `game/content_types/tuning_ranges.gd`
- [R5] `game/battle/battle.gd` (rehearsal keys, `_rehearsal_run`, `restart`, `_start_wave`, `_play`, `_present`)
- [R6] `game/battle/cue_player.gd` (`begin`, `playhead_frame`)
- [R7] `game/battle/battle_clock.gd`
- [R8] `docs/specs/07-golden-stage.md`
- [R9] `docs/research/results/05-rebuild-effects-in-godot.md`
- [R10] `docs/research/results/08-godot-mcp-and-tooling.md`
- [R11] `docs/research/results/10-impact-frames-hit-stop-and-game-feel.md`
- [R12] `docs/research/results/11-camera-direction-turn-based.md`, `docs/research/results/12-ultimate-cinematics.md`
- [R13] `docs/research/BUILD-ORDER.md`
- [R14] `content/presentation/welt_basic_hit_look.tres`, `game/content_types/scene_fx_layer.gd`, `game/content_types/scene_fx_look.gd` (commit `646fa4f`)
- [R15] `game/battle/timeline_strip.gd`
- [R16] `docs/research/digest/tooling-design.md`

External (all read 2026-12-14):

- [S1] Unity Manual 2019.2, Timeline playback controls: https://docs.unity3d.com/2019.2/Documentation/Manual/TimelinePlaybackControls.html (verified)
- [S2] Unreal Engine 5.9, Animation Curve Editor: https://dev.epicgames.com/documentation/en-us/unreal-engine/animation-curve-editor-in-unreal-engine (verified)
- [S3] Unreal Engine 5.9, Console Variables Editor: https://dev.epicgames.com/documentation/en-us/unreal-engine/console-variables-editor (verified)
- [S4] Feel 6.4 docs, MMF Player: https://feel-docs.moremountains.com/mmf-player.html (verified)
- [S5] Cinemachine 3.1, Saving in Play Mode: https://docs.unity3d.com/Packages/com.unity.cinemachine@3.1/manual/CinemachineSavingDuringPlay.html (verified)
- [S6] Dear ImGui README: https://github.com/ocornut/imgui/blob/master/docs/README.md (verified)
- [S7] Juicy Breakout source, `Toggler.as` and `Main.as`: https://github.com/grapefrukt/juicy-breakout (commit `e8f2710`, 2017-03-24, verified)
- [S8] Godot docs (branch 4.8), Game embedding: https://github.com/godotengine/godot-docs/blob/4.8/tutorials/editor/game_embedding.rst (verified)
- [S9] Godot docs (branch 4.8), Overview of debugging tools: https://github.com/godotengine/godot-docs/blob/4.8/tutorials/scripting/debug/overview_of_debugging_tools.rst (verified)
- [S10] Godot 4.8-stable class reference, UndoRedo: https://github.com/godotengine/godot/blob/4.8-stable/doc/classes/UndoRedo.xml (verified)
- [S11] Godot 4.8-stable class reference, FileAccess: https://github.com/godotengine/godot/blob/4.8-stable/doc/classes/FileAccess.xml (verified)
- [S12] GDTuner: https://github.com/Jojogurt/gdtuner (commit `557ab3f`, 2026-03-31) and https://godotengine.org/asset-library/asset/4969 (verified by reading code)
- [S13] Panku Console: https://github.com/Ark2000/PankuConsole (commit `863324d`, 2025-01-25, verified by reading)
- [S14] imgui-godot: https://github.com/pkdawson/imgui-godot (commit `8a9f0c4`, 2025-04-23) and https://godotengine.org/asset-library/asset/2985 (verified for facts, not run)
- [S15] Dear ImGui Godot (shatadev): https://godotengine.org/asset-library/asset/5309 (reported)
- [S16] DsInspector: https://godotengine.org/asset-library/asset/4605 (reported)
- [S17] Runtime Debug Tools: https://godotengine.org/asset-library/asset/3211 (reported)
- [S18] Scene Exported Properties Dashboard: https://godotengine.org/asset-library/asset/5120 (reported)
- [S19] Debug API: https://godotengine.org/asset-library/asset/5131 (reported)
- [S20] Limbo Console: https://github.com/limbonaut/limbo_console (commit `40c6d35`, 2026-12-12, verified)
- [S21] godot-event-sequencer: https://github.com/Amethyst-szs/godot-event-sequencer (commit `12c7c3e`, 2023-12-24, verified)
- [S22] Juicee: https://github.com/Kelpekk/Juicee (commit `22f576b`, 2026-11-13, verified)

## Appendix: scratch test details

All in a copy of the repo outside git, never committed. Godot 4.8-stable Linux, run with `--headless` unless noted.

- **T1 census** (`census.gd`): walked every resource under `content/presentation`, `content/audio`, `content/ui`, `content/stages`, clip marks, motion smoothing and hit tiers. Totals: numbers 1,496; colours 455; vectors 848; enums 298; text 289; arrays 160; bools 12; dictionaries 13. Classes F10 reaches (`MoveTimeline`, `TimelineBeat`, `TimelineCue`, `CameraShot`, `CameraRig`, `FeedbackLibrary`): 141 numbers, no colours. Largest unreached: `EffectStyle` (11 files) 319 numbers and 22 colours; `AudioEntry` (59 rows) 295 numbers; `VfxConfig` 152 numbers and 21 colours; `HudConfig` 81 numbers and 31 colours; `StageData` (6) 66 numbers and 54 colours.
- **T2 wider walker** (`fields_plus.gd`) on `vfx.tres`, `styles/slash_steel.tres`, `battle_hud.tres`, `stages/marsh.tres`, `audio.tres`, `battle_presentation.tres`, `feedback.tres`, `camera/contact_punch.tres`, `timelines/basic_melee.tres`, `motion_smoothing.tres`: 795 to 1,309 fields.
- **T3 undo:** `ur.create_action("drag", UndoRedo.MERGE_ENDS); ur.add_do_property(res, field, v); ur.add_undo_property(res, field, old); ur.commit_action()` 30 times on `heavy_min_hit_tier`: history size 1, one undo restored 3. A colour field did, undid and redid correctly.
- **T4 A/B:** 1,000 snapshot swaps 3.65 ms in total.
- **T5 file watch:** 10 files polled 100 times 3.18 ms; 20 fresh loads of `vfx.tres` 14.1 ms.
- **T6 replay** (`harness2.gd`, adds the battle scene, calls `_rehearsal_run("basic")` six times, polls `playhead_frame()`): restart call 18.9 to 27.2 ms; first `ACTION_USED` about 18 ms after the call; playhead frame 0 at 647 to 660 ms; contact 404 to 430 ms later. Same with `after_action_pause` and the idle shot blend set to 0.
- **T7 Welt's hit look:** 8 layers; 112 numbers shown by today's rule; hidden: `color` (8), `shape` (8), `billboard` and `additive` (16), `offset` and `rotation_degrees` (16).
- **T8 save:** Welt's look saved unchanged to `user://`: 137 lines became 109, all ids renamed, default-valued fields dropped; a changed colour loaded back as `(1.0, 0.5, 0.25, 1.0)`.
