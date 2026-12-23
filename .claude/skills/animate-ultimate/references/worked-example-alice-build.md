# Alice's Ultimate: camera file and build list

## 1. `pipeline/alice/work/ult_shots.json`

Made from the S rows of [the card](worked-example-alice.md) with step 5. Tried with the two camera scripts: it
gives 344 frames, three allowed C4 lines at the `runs on` rows and one `eye` line. Not seen in the game (untested).

```
{"fps":60,"hero_height":1.7,"return_shot":"idle","shots":[
{"name":"1 face","frames":72,"anchor":"ACTOR","from_head":true,"size_start":2.83,"size_end":2.83,"fov_start":14,"fov_end":14,"angle":20,"height":0,"look_height":0},
{"name":"2 crane","frames":98,"anchor":"ACTOR","from_head":true,"size_start":2.83,"size_end":0.12,"fov_start":14,"fov_end":51,"angle":20,"angle_end":30,"height":0,"height_end":8.4,"look_height":0,"ease":"EXPO_OUT","orbit":true},
{"name":"3 sink","frames":40,"anchor":"ACTOR","from_head":true,"size_start":0.12,"size_end":0.34,"fov_start":51,"fov_end":35,"angle":30,"angle_end":10,"height":8.4,"height_end":-3.7,"look_height":0,"ease":"SINE_IN_OUT","orbit":true},
{"name":"4 press","frames":66,"anchor":"ACTOR","from_head":true,"size_start":0.34,"size_end":0.34,"fov_start":35,"fov_end":35,"angle":10,"height":-3.7,"look_height":0},
{"name":"5 shatter","frames":38,"anchor":"ENEMIES_CENTRE","size_start":0.12,"size_end":0.12,"fov_start":51,"fov_end":51,"angle":90,"height":4.8,"look_height":1.0},
{"name":"6 after","frames":30,"anchor":"ENEMIES_CENTRE","size_start":0.34,"size_end":0.34,"fov_start":51,"fov_end":51,"angle":120,"height":1.7,"look_height":1.2}]}
```

## 2. What must be built, and a free way for each

Small = one file or a few lines. Medium = one new scene or script with its test. Large = several scenes that must
work together. A **mesh** is the 3D shape of a thing. A **shader** is a small program that colours a surface.

| Thing | Free way | Size |
|---|---|---|
| **Storybook arena** | One Godot scene. 8 to 12 thin flat panels stand in a ring, each hinged at its bottom edge, and turn from lying to standing, 4 frames apart, slightly past upright and back. Gold and silver edges are thin boxes. Seals: reuse the drawing in `alice_sigil_look.tres`, or draw rings and stars with a script like `tools/fx/make_textures.py`. The floor is one large page | large |
| **Book sky with stars and gold cracks** | A half ball around the arena, seen from inside, with a shader: dark slate, dots joined by thin lines. Cracks are a second line picture, uncovered outward from one point by a single number that the scene moves from 0 to 1 | medium |
| **Shattering** | Cut every panel and the sky into 3 sizes of flat pieces beforehand with Blender's free Cell Fracture add-on. At frame 2 swap whole for broken; pieces fly outward, spin and drop. No physics needed: each piece moves by a formula | medium |
| **Grimoire and halo** | `content/presentation/alice_grimoire_look.tres` is the start: bigger, gold rim, behind her head. The halo is 3 flat rings with marks, turning at different speeds. Or a Star Rail book prop | medium |
| **Wax seal star** | A star with soft rounded edges and a raised pattern, made in Blender by a short script; glossy dark red; stretched while falling | small |
| **Paper pages, petals** | A particle set (many small copies of one flat shape) with 3 page pictures, slightly bent, turning as they fall | small |
| **White-gold flash, speed lines** | The flash is one coloured full-screen layer that goes through the flash limiter. The game's speed lines exist but have no cue for a chosen frame | small |
| **Body clip** | Recipe steps in animate-moves, starting from `tools/anim/recipes/AliceCastGrand.json`. Floating legs: search with `tools/anim/find_clip.py`. The lift itself is game code, not clip | medium |
| **Her smile and narrowed eyes** | The face is in her model as sliders ("blend shapes"); the game's face player cannot move those yet | medium |
| **Four sounds** (snap, paper unfolding, stamp with glass, falling shards) | Star Rail sounds already in the project first, then free public-domain (CC0) sounds; one row each in `docs/assets.md` | small |

## 3. If the storybook arena is not ready

The coordinator may order "grey only". Then the shots, the body and the timing are built in the normal
arena without book, seal or walls. That already answers the owner's first question: are the pictures and the
rhythm right? Nothing else may be replaced by something similar without asking him.
