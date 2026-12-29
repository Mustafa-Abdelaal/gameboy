# Face expressions (P09)

Welt's face moves (Alice's too, by face shapes, see below): a blink that runs by itself, and expressions that follow battle moments
(hurt on a hit, shout on an ultimate, focused at rest, smile on victory).

## What the game ships

- The Star Rail face clips (`Emo_Welt_00_*`, container `assets/asbres/characters/emotionclip/avatar/welt_00/`)
  drive 73 face **bones** (brows, lids, lips, jaw). Welt's own export has no face shapes;
  his 17 mouth shapes were added later ("Giving a Star Rail hero a mouth" below).
  Their rest poses equal Welt's, so keys are copied as they are.
- `assets/characters/welt/welt_face.res`: the face library (clips `neutral`, `focused`, `shout`, `hurt`, `smile`,
  `blink`). Rebuild: `tools/anim/face_import.sh` (reads `pipeline/welt/face_clips.json`).
- `content/presentation/face_expressions.tres` (`FaceExpressions`, one `FaceSet` per skin id): which expression plays on
  which moment, hold times, blink range. Classes in `game/content_types/`, checks in `FaceSet.validate()`.
- A move can set a face itself with the `face` cue (how: `docs/animation/cinematic-build-list.md`). `words` in the same
  file maps a word of the move forms to an expression of that character; `eyes_shut` lists the expressions during which
  the blink rests, because the eyes are already closed.
- `game/battle/face_player.gd` (`FacePlayer`): reads the face clips itself and writes every face shape and bone each
  tick. The body clips also key face bones and rewrite them every frame, so the view must tick the face right after
  the body clip advanced.

## How the face moves

A **channel** is one thing on a face that can change: one face shape, one face bone or one shader setting.

- **Part by part.** Every channel belongs to the lids, brows, mouth or gaze (`FaceSet.parts`: beginnings of names;
  `part_of_shape`: single exceptions; the validator names any channel left over). On a new expression each channel
  goes from what it shows **now** to the new face on an S curve (slow start, slow end), after its part's delay and
  in its part's travel time. There is no stop at neutral.
- **Pace** (`FacePace`, numbers in frames at 60 a second): `pace` is the normal one, `paces` one per expression,
  `back_pace` the way back to the idle face, `leave_paces` the way back from one expression (pain lets go lids first).
- **Pain snaps.** A pace of all zeros is written on the frame it is asked for, also when the fighter's clock stops
  right after. Asking again restarts it. Alice's `hurt` clip also relaxes on its own while it is held.
- **Blink.** Close, shut, open (`blink_*_frames`). It moves only the lids; other lid shapes fade out as the eye
  shuts and come back. `eye_shut_l/r` switch on from `eye_shut_from`. None while an attack swings or around a
  blow (`blink_frames_before_contact`, `..._after_contact`). Each fighter starts at its own random point.
- **The `face` cue** may also say `cut` (there at once, for a camera cut), `strength` (`min_strength` to 1) and
  `look` (where the eyes go; kept for the gaze layer, nothing uses it yet).
- For the layers to come: `since_change()`, `is_held()` and `look_wanted()`.

## Rebuilding the library from the game files

1. Export the clips (`hsr_export.run(block, out, ['AnimationClip'], 'characters/emotion.*/avatar/welt_00')`).
2. `python3 -I tools/anim/unity_anim_to_glb.py <welt_rigged.glb> pipeline/welt/work/face_all.glb <the .anim files> --fps 60 --strip-prefix '^Emo_[A-Za-z0-9]+_\d+_'`
3. `tools/anim/face_import.sh`.

## Characters whose face moves by shapes (Alice)

A face shape (blend shape) is a stored change of the mesh, such as "left eye shut", mixed in from 0 to 1.
- `pipeline/alice/face_shapes.json` says which shapes make each named expression: `neutral`, `blink`, `half_smile`,
  `big_grin`, `innocent_smile` (big smile, eyes shut), `delighted`, `smug`, `surprised`, `eyes_shut_happy`, `angry`, `hurt`. Edit it, then rebuild
  `assets/characters/alice/alice_face.res` with `tools/anim/face_shapes.sh alice`.
- An expression may give single shapes keys of their own: `tracks` (`{mesh: {shape: [[seconds, weight], ...]}}`) and
  `length`, as `hurt` does.
- Every expression also sets the shapes it does not use to 0, so nothing of the last one stays. `blink` moves only the eyes.
- Her real eyes sit behind a hole in the face skin. A shut eye must close that hole: list `eye_shut_l` / `eye_shut_r`
  (1 = shut) under `Face_Eye` next to the lid shapes, or the eyeball shows through the lid.

### Kenshiro: faces posed on his own bones

His face bones came back with the original file. The faces are lists of small turns and moves per bone, in
`pipeline/kenshiro/face_bones.json`. To rebuild him, in this order (each step uses what the one before wrote):

1. `python3 -I pipeline/kenshiro/convert_source_model.py <Kenshiro.dae> pipeline/kenshiro/source/kenshiro.glb` (only for a new source file)
2. `tools/pipeline.sh character pipeline/kenshiro/source/kenshiro.glb --id kenshiro` (model, drawing style, borrowed moves)
3. `uv run --no-project --with numpy,pillow python -s pipeline/kenshiro/fix_lip_paint.py`, then import (step 2 paints a thick
   black band over his upper lip; this turns it back into lips with a dark line between them)
4. `tools/godot.sh headless --script res://tools/anim/relax_hands.gd -- --model=res://assets/characters/kenshiro/kenshiro_model.tscn --lib=res://assets/characters/kenshiro/kenshiro_imported.res --fist=basic,light,heavy,ultimate,idle,victory`
   (the borrowed moves have no finger movement; without this step his hands stay flat)
5. `tools/anim/measure_soles.sh --skins=kenshiro_default --write=1` (puts his soles on the floor)
6. `tools/godot.sh headless --script res://tools/anim/face_bones.gd -- --character=kenshiro` (the faces, `kenshiro_face.res`; steps 2 to 5 don't touch that file)

What each face should look like, and which picture it was made from: `pipeline/kenshiro/face_table.md`. Look at them from the
front, three-quarter and side with `pipeline/kenshiro/face_views.gd` (the run line is at its top).

Godot multiplies saved bone positions by the skeleton's `motion_scale` (a size number Godot gives each skeleton, 1.15 for
him). `face_bones.gd` divides by it. Without that, all face bones stand too far out and the mouth becomes a snout.

### Madara: shapes made by a script

His model came without face shapes, so `pipeline/madara/make_face.sh` works them out from the model itself and writes them
into `madara.glb` (no Blender). His bones, clips and materials stay as they were. The untouched model is kept as
`pipeline/madara/work/madara_before_face.glb`.

- **Run it again after `tools/pipeline.sh style`, `import` or `build` for madara**: those write the model without shapes.
  Then import, and run `tools/anim/face_shapes.sh madara` (the faces are listed in `pipeline/madara/face_shapes.json`).
- `Lips_Shut` is on in every face with a closed mouth: the model itself rests with its lips slightly apart, teeth showing.

## Giving a Star Rail hero a mouth

The game's Star Rail models move brows and eyelids with face bones (a bone is a hidden handle inside the model
that drags the skin near it), but their mouths hardly open. So the mouth comes from face shapes (a face shape is a
saved second position of the face, mixed in from 0 to 1). Welt, Saber, Phainon, Mydei, Archer and Gilgamesh have
this.

1. `tools/pipeline/mouth_shapes.sh <id>` copies 17 mouth shapes from Raiden Shogun's face
   (`pipeline/mouth_source/raiden_face.glb`) into `assets/characters/<id>/<id>.glb` (the model file), then run
   `tools/godot.sh headless --import`. It needs `uv` (a tool that fetches the two Python libraries it uses).
   **Run it again after anything rewrites that model file** (a new export, import or character build), or the
   mouth stops opening. The untouched original is kept as `pipeline/<id>/work/<id>_before_mouths.glb`.
2. It also marks where the outline must not be drawn (teeth and the inside of the mouth), as a colour stored on
   each point of the face. `game/battle/toon_outline.gdshader` reads it (a shader is a small program that tells
   the graphics card how to draw).
   The copied teeth would show as a square white block, so `pipeline/mouth_source/teeth.json` pushes the lower
   row out of sight and makes the upper row narrower. Change the numbers there and run the command again.
3. `pipeline/<id>/face_clips.json` says, per expression, which of the hero's own Star Rail face clips to use (a
   clip is a short saved movement), how strongly (`weight`), and which mouth shapes (`shapes`). The lips' bones
   stay at rest. Build the library with `tools/anim/face_import.sh res://pipeline/<id>/face_clips.json`.
4. Check the look with `tools/anim/face_sheet.sh` (now drawn with the battle's light and outline; a shut blink
   is at `blink@0.067`).
5. Add a face set for the skin in `content/presentation/face_expressions.tres` (copy one of theirs).

Phainon's own face clips could not be exported (our list of where the game keeps its files is out of date), so
his file borrows Mydei's: `onto_rest` takes how far each bone moves in Mydei's clip and applies that move to
Phainon's own resting face. Gilgamesh borrows Archer's clips the same way, because his own could not be exported either.
For Archer and Gilgamesh, frame the face sheet with zoom 1.4 and look 0.04, or the mouth is cut off.

Body clips of these heroes also move the face bones. They do not fight the expressions: every library keys those
bones, and `FacePlayer` writes the face after the body clip on every frame. Their eyes only move when a cue says
where to look (`cue_only`). A hero's mouth moves along with a spoken line only once their voice timings exist (see
"Speaking" below).

## Speaking (since 2026-12-24)

While one of the hero's own voice files plays, `FacePlayer` lays the mouth opening over the expression of the moment. Data: `FaceSet.mouth` (`FaceMouth`: which shape opens and how far, how much of the smile stays) and `content/audio/mouth/<hero>.tres` (`MouthTimings`: how open, 30 numbers a second per sound file, made from the loudness of the voice). It follows the position of the sound that is playing, so it slows down, stops and is cut off with it. Without that data the mouth stays as before. How to make it: skill `voice-lines`.

## Limits

- The game has no open-mouth clip, so open mouths come from the face shapes (see "Giving a Star Rail hero a mouth").
- The clips also carry 17 face-shader float curves (`material.<hash>`); they are ignored.

## Proof tools (invisible capture)

- `tools/anim/face_sheet.sh`: close-up strip of any expressions of a face library.
- `tools/anim/face_live.sh`: FacePlayer next to a playing body clip, one picture per moment, plus a blink count.
  With `--changes=big_grin,surprised` as the steps: a strip of each change, one picture every 3 frames
  (`ZOOM=2 tools/anim/face_live.sh ...` for a close-up).

## Where the eyes look (gaze)

Each face set in `content/presentation/face_expressions.tres` may have a `gaze` entry (class `FaceGaze`): the eye bones,
how far they may turn, which lids follow, and the small glance during a long hold. `looks`, `iris_sizes` and `stare` on
the set give an expression its own default look, iris size, or no glances. `game/battle/eye_gaze.gd` turns the eyes.
Picture strip: `tools/anim/face_live.sh <model> <skin> --gaze=neutral:left,... out.png custom/Idle` (the last value is a
body clip the model really has).
