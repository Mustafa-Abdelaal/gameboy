# Face expressions (P09)

Welt's face moves: a blink that runs by itself, and expressions that follow battle moments
(hurt on a hit, shout on an ultimate, focused at rest, smile on victory).

## What the game ships

- The Star Rail face clips (`Emo_Welt_00_*`, container `assets/asbres/characters/emotionclip/avatar/welt_00/`)
  drive 73 face **bones** (brows, lids, lips, jaw). Welt's model has no blend shapes.
  Their rest poses equal Welt's, so keys are copied as they are.
- `assets/characters/welt/welt_face.res`: the face library (clips `neutral`, `focused`, `shout`, `hurt`, `smile`,
  `blink`). Rebuild: `tools/anim/face_import.sh` (reads `pipeline/welt/face_clips.json`).
- `content/presentation/face_expressions.tres` (`FaceExpressions`, one `FaceSet` per skin id): which expression plays on
  which moment, hold times, blink range. Classes in `game/content_types/`, checks in `FaceSet.validate()`.
- `game/battle/face_player.gd` (`FacePlayer`): two manual AnimationPlayers beside the body one (expression layer, and
  a blink layer on the eyelid bones). The body clips also key face bones and rewrite them every frame, so the view
  must tick the face right after the body clip advanced.

## Rebuilding the library from the game files

1. Export the clips (`hsr_export.run(block, out, ['AnimationClip'], 'characters/emotion.*/avatar/welt_00')`).
2. `python3 -I tools/anim/unity_anim_to_glb.py <welt_rigged.glb> pipeline/welt/work/face_all.glb <the .anim files> --fps 60 --strip-prefix '^Emo_[A-Za-z0-9]+_\d+_'`
3. `tools/anim/face_import.sh`.

## Limits

- The game has no open-mouth clip. `shout`, `hurt` and `smile` add a lower-lip drop (metres, in the json `add` lists)
  on top of the closest clip (Angry, Battle_Hit, Gentle). The mouth interior and teeth are in the model.
- The clips also carry 17 face-shader float curves (`material.<hash>`); they are ignored.

## Proof tools (invisible capture)

- `tools/anim/face_sheet.sh`: close-up strip of any expressions of a face library.
- `tools/anim/face_live.sh`: FacePlayer next to a playing body clip, one picture per moment, plus a blink count.
