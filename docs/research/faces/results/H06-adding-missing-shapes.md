# H06: Adding missing face shapes without an artist

Researched on 2026-12-24 against commit `f97733f6`. Every outside page in section 7 was opened on that date. Every measurement was made on that date on the project's own models, with **Godot 4.8-stable** and **Blender 5.3.1**, using the scripts in [`H06-scripts/`](H06-scripts/).

**Marks.** **verified** = measured or rendered here, or read on the original page or file. **reported** = someone else says so. **guess** = my own judgement, test it. Codes such as M3 (a test) and S2 (a source) are listed in section 7.

## 1. Read this first

1. **The answer:** a script can do nearly all of it. I, U, E and O need **no new shape at all**, they are fixed mixes of shapes Alice already has (section 2.2). The four Star Rail models tested, which have no shapes, can get **17 mouth shapes copied from Raiden Shogun** in a few seconds each.
2. **How sure:** sure that the shapes work, because each was measured and drawn in Godot 4.8. Less sure how they feel in motion: only still pictures were judged, not moving faces in the running game.
3. **Try first:** put the O mix, `Mouth_A01` 0.8 + `Mouth_Line02` 0.8, in Alice's face file and look at a close-up. Before giving any shape face an outline, fix `smoothed_mesh()` in `game/battle/toon_look.gd`: today it deletes every shape, so the mouth would freeze (section 2.8).

## 2. Findings in plain words

### 2.1 Words used here

| Word | Plain meaning |
|---|---|
| **Vertex** | One corner point of a 3D surface |
| **Mesh** | A surface built of triangles between vertices |
| **Blend shape** (morph target, shape key) | A stored move of the vertices, such as "mouth open", mixed in from 0 to 1 |
| **Normal** | The direction a spot of the surface faces. It decides how light falls |
| **Falloff** | Full move in the middle of a spot, fading to none at its edge |
| **Weight** | How much one bone pulls one vertex, from 0 to 1 |
| **Crack** | Two vertices that sat on the same spot come apart, so a hole opens |
| **Flip** | A triangle turns inside out. It shows as a dark speck or a hole |
| **Rim** | The open edge of the face skin, where the neck or eye mesh starts. If it moves, a gap can show |
| **Poke** | Teeth or tongue coming through the lips |
| **Ink mask** | A number per vertex that says how thick the outline may be there. 0 means no line |

Places are in metres in the `.glb` file: +x is the **character's left** (the right side of the picture), +y up, +z out of the face.

### 2.2 I, U, E and O without new shapes

**verified** [M1] on Alice, Raiden Shogun and La Signora, whose shape names match. Picture: [`vowels.jpg`](H06-scripts/vowels.jpg).

| Mouth | Exact mix | Opening / width on Alice, mm |
|---|---|---|
| rest | nothing | 0.1 / 27.6 |
| **A** | `Mouth_A01` 1 | 18.1 / 31.1 |
| **I** | `Mouth_Open01` 1.5 + `Mouth_Line01` 1.0 | 4.7 / 34.9 |
| **U** | `Mouth_A01` 0.3 + `Mouth_Line02` 1.0 | 5.4 / 15.8 |
| **E** | `Mouth_A01` 0.5 + `Mouth_Line01` 1.0 | 9.0 / 36.6 |
| **O** | `Mouth_A01` 0.8 + `Mouth_Line02` 0.8 | 14.5 / 20.1 |

- All five gave 0 cracks, 0 flips and no teeth through the lips on Alice.
- The O in the brief's example (`A01` 0.55, `Line01` −0.3) measured 9.9 / 27.4 mm. It is as wide as the mouth at rest, so it reads as **a small A, not an O**. An O has to get narrower, and `Mouth_Line02` is the shape that does it.
- Do not go up to 1.0 + 1.0 for O: 2 triangles flip.
- A free Blender add-on, CATS, uses the same idea. It builds 15 speech mouths from three input shapes (A, O and "CH") with fixed numbers such as E = 0.7 CH + 0.3 O. **verified** in its code [S2].
- VRM, a common file format for anime avatars, also has exactly five mouths: `aa ih ou ee oh`. It warns that "aa" played on top of a happy face opens the mouth too far. **verified** [S1]. So **turn the smile's mouth down while a vowel plays**.

### 2.3 New shapes made by script

Two routes give the same shape. **verified** [M2]: positions differ by at most 0.0002 mm, and 0.0035 % of the pixels differ in Godot.

| Route | Command | Use it when |
|---|---|---|
| **Without Blender** | `python3 patch_glb.py in.glb recipes.json out.glb` | Always try this first. It takes about 0.2 s, needs only `numpy`, and leaves the rest of the file untouched |
| **Inside Blender 5.3.1** | `blender -b --python add_shapes_bpy.py -- in.glb recipes.json out.glb` | You are already changing the model in Blender |

A small self-contained Blender example that mixes, halves, mirrors and moves one spot. **Tested with Blender 5.3.1**; its four shapes match the other route within 0.0003 mm, with 0 cracks and 0 flips [M2]. Saved as [`quick_bpy.py`](H06-scripts/quick_bpy.py).

```python
# Tested with Blender 5.3.1.  blender -b --python quick_bpy.py -- in.glb out.glb
import bpy, sys
src, dst = sys.argv[sys.argv.index('--')+1:][:2]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
face = bpy.data.objects['Face']                      # Blender axes: x = character's left, z = up, -y = out of the face
keys = face.data.shape_keys.key_blocks
rest = [p.co.copy() for p in keys[0].data]           # keys[0] is the face at rest

def add(name, move):                                 # move(i) gives how far vertex i travels, in metres
    k = face.shape_key_add(name=name, from_mix=False)
    for i, r in enumerate(rest): k.data[i].co = r + move(i)
    k.value = 0
def of(name, i): return keys[name].data[i].co - rest[i]
def soft(t): t = max(0, min(1, t)); return t*t*(3-2*t)     # smooth falloff: 1 in the middle, 0 at the edge

add('Mouth_O', lambda i: of('Mouth_A01', i)*0.8 + of('Mouth_Line02', i)*0.8)             # mix
add('Mouth_Smile01_L', lambda i: of('Mouth_Smile01', i) * soft(.5 + rest[i].x/.016))     # left half, 8 mm fade each side
from mathutils import Vector, kdtree
tree = kdtree.KDTree(len(rest)); [tree.insert(p, i) for i, p in enumerate(rest)]; tree.balance()
def twin(i):                                         # the same spot on the other side of the face
    q = rest[i].copy(); q.x *= -1; return tree.find(q)[1]
def flipped(i): d = of('Mouth_Doya01', twin(i)); d.x *= -1; return d
add('Mouth_Doya01_M', flipped)                                                           # mirror
mid, size, go = Vector((.0137, -.1227, 1.5405)), Vector((.014, .020, .010)), Vector((.002, .0005, .004))
def push(i):
    d = rest[i] - mid; return go * soft(1 - Vector((d.x/size.x, d.y/size.y, d.z/size.z)).length)
add('Mouth_Corner_L', push)                                                              # move one spot, soft edge

bpy.ops.export_scene.gltf(filepath=dst, export_format='GLB', export_apply=False,         # True would delete every shape
    export_morph=True, export_morph_normal=True, export_morph_tangent=False)
```

What each method gave on Alice. **verified** [M3]. Picture: [`new-shapes.jpg`](H06-scripts/new-shapes.jpg).

- **Mix:** safest. It can only do what the old shapes do together.
- **Half (`side`):** keep one side and fade across the middle over 8 mm. On `Mouth_Smile01` the soft fade and a hard cut looked alike. For the eye mesh use a hard cut, because no skin joins the two eyes.
- **Mirror:** read each vertex's move from its twin on the other side. Alice's face is exactly symmetric (0.00 mm off), so it is exact. The script stops if a twin is more than 1 mm away.
- **Move one spot (`move_region`):** give a middle, a size and a distance. Good for small moves such as one lip corner. It cannot open a closed mouth, because the two lips sit on the same spot and would move together (**guess**, from how it works).
- **Pupils (`scale_eyes`):** 0.7 for shock and 1.15 for delight both read well. **Shrink the `EyeStar` mesh too**, or the star stays big on a small pupil.
- **Cheek puff:** built it, not worth it. From the front it is almost invisible in this flat shading. At a 20 mm radius it also pulled the skin's rim 0.75 mm.

**Blender's own buttons, tested in 5.3.1. verified** [M4]:

- *Mirror Shape Key*, normal mode: 22 of 994 vertices ended up wrong, the worst by 2.79 mm. *Topology* mode reported "176 failed", yet no vertex was more than 0.05 mm off. Prefer the script's mirror.
- There is no "split into left and right" command. Use the fade in the code above.

### 2.4 Copying shapes to a model with a different mesh

**This is the biggest gain.** Raiden's 17 mouth shapes were copied by script onto **Welt, Saber, Phainon and Mydei**, which had none. **verified** [M5]. Picture: [`copied-to-star-rail.jpg`](H06-scripts/copied-to-star-rail.jpg).

```
python3 transfer_shapes.py raiden_shogun.glb welt.glb welt_new.glb --ink
```

- A opens 21.6 mm on Welt, Phainon and Mydei and 17.4 mm on Saber. The shout (`Mouth_Fury01`) opens 29.1 and 23.7 mm.
- 0 cracks on all four. Flips are 0 to 6 per shape, and 10 on Saber's clenched `Mouth_Angry03`.
- Of the 17, `Mouth_Default` and `Mouth_BigTongue01` move nothing you can see, so 15 are useful.
- A, I, U, E, O, smile, smirk, shout and grit all read clearly. The vowel mixes from 2.2 work unchanged.
- The two tongue shapes (`Pero01`, `Pero02`) are the weak ones. Look at them before use.

**How it works, and the one trick that matters.** For each vertex of the new face, the script finds the nearest spot on the old face and copies its move. With mouths **closed** the lips touch, the search jumps from one lip to the other, and the mouth stays shut. So the script matches the two faces **while both say A**. If the new face has no A, it first makes a rough one by keeping the upper and lower lip apart by height. Each row of teeth moves as one hard piece.

**The proof.** Raiden's shapes were copied onto Alice, who has the same shapes made by the game's artists, and compared. **verified** [M6]:

| Way to copy | Alice's A should open 18.1 mm. It opened | Result |
|---|---|---|
| Nearest spot, mouths closed | 1.0 mm | **Fails** |
| Blender's Surface Deform, joined at rest | 1.0 mm | **Fails** |
| Same picture position (UV) | not measured | **Fails**, cracks of 6 to 13 mm |
| **Nearest spot, both mouths open** | **18.3 mm** | Works. Average error 0.7 to 1.5 mm, 0 cracks, at most 4 flips |
| Surface Deform, joined while both are open | about the same | Works, but 2 to 38 flips, and the resting face shifts by up to 5.8 mm unless you subtract that shift |
| Rough open mouth first (target has no shapes) | 18.3 mm | Works. Average error 1.0 to 1.8 mm, up to 14 flips |

**Tools and licences.** All are free. A licence on a tool covers the tool, not the models you make with it (**guess**, the usual reading).

| Tool | Works for this? | Licence |
|---|---|---|
| Scripts in `H06-scripts/` | Yes | Written for this project |
| Blender 5.3.1 Surface Deform | Only when joined with both mouths open. **verified** [M6] | GPL-3.0. **verified** in the package |
| Blender Data Transfer | No. It has no shape option at all. **verified** [M4] | same |
| Blender *Transfer Shape Key* | No. It says "finished" but makes nothing when vertex counts differ. **verified** [M4] | same |
| Blender *Join as Shapes* | No. It refuses different vertex counts. **verified** [M4] | same |
| [ShapeKeyWrap](https://github.com/MykytaPetrenko/ShapeKeyWrap) add-on | Built on Surface Deform, so expect the shut-mouth problem at rest (**guess**, not run). Its page lists meshes it cannot join | GPL-3.0. **verified** [S3] |
| CATS add-on | For making speech mouths, not for copying | MIT. **verified** [S2] |
| glTF exporter in Blender / numpy / scipy / pillow | Used by the scripts | Apache-2.0 / BSD-3 / BSD / MIT-CMU. **verified** in the packages |

**Where it breaks:** `raiden_mei`, whose face is cut into 10 surfaces. Closed mouths came out well, open ones were rough at the corners (12 flips on A). Use stickers for her open mouths, or check each by eye. **verified** [M5]

### 2.5 Small face bones by script

It works. `LipCorner_L` was added under the head bone and moves 304 vertices. All 30 shapes stayed, and the picture matches the `move_region` shape. **verified** [M7]

```
blender -b --python add_bone_bpy.py -- in.glb bones_example.json out.glb
```

**A shape is the better default. Use a bone only when** (**guess**, except where marked):

- the part must **turn**, such as an eyeball or jaw. A shape moves points in straight lines, a bone turns them in an arc;
- one spot must move freely in **any** direction. That takes one bone, or several shapes;
- the character's face already plays bone clips (Star Rail models).

Alice already has four eye bones and two tooth bones. **verified** [M8]. Drive those before adding any.

For scale: Guilty Gear Xrd's makers said a head there has about 170 bones, about 70 of them for expression. **verified** [S4]. That is hand work by artists and not a target for a script.

### 2.6 Texture swaps for symbol eyes and cartoon mouths

**How games do it:**

- **Zelda: Ocarina of Time.** Link's face is 8 eye pictures and 4 mouth pictures, joined into 16 named pairs. "Surprised" is wide eyes plus a grimace, "hurt" is wincing eyes plus an open mouth. **verified** in the fan-rebuilt source code, not Nintendo's own file [S5]. Lesson: a few pictures, well paired, give many faces.
- **Guilty Gear Xrd.** Its makers said the face rig cannot do round comic eyes or anger marks, so they swap parts, add parts or use textures. **verified** [S6]

**How to do it in Godot 4.8.** Do not replace the face picture, because the drawn mouth line and the 3D mouth would still be there. Put a **sticker** over it: a thin copy of the same bit of skin, 0.6 mm in front, with its own picture sheet. It keeps the bones and shapes, so it bends with the face. **verified** [M9]. Picture: [`stickers.jpg`](H06-scripts/stickers.jpg).

```gdscript
var mat := ShaderMaterial.new()
mat.shader = load("res://.../face_sticker.gdshader")
mat.set_shader_parameter("atlas", load("res://.../eye_atlas.png"))      # one sheet with several pictures
mat.set_shader_parameter("grid", Vector2i(4, 1))                         # 4 across, 1 down
mat.set_shader_parameter("cover_color", Color(1, 1, 1, 0))               # no skin patch for eyes
var s := FaceSticker.make(pupil_mesh, 0, Vector3(0.0381, 1.5926, 0.108), Vector2(0.014, 0.014), mat)
s.set_instance_shader_parameter("cell", 0.0)                             # 0 = heart, 1 = star, 2 = swirl, 3 = cross, -1 = off
```

- `cell` is set per character, so every character can share one material.
- For **symbol eyes**, make one sticker for each eye and hide `EyeStar`.
- For a **cartoon mouth**, set `cover_color` to the skin colour. It hides the drawn lip line. The sticker has no shading, so the colour must match the lit skin, or the patch shows.
- **Snap** the picture on one frame. A fade between two drawings shows both at once (**guess**).
- `draw_atlas.py` draws 8 plain mouths and 4 eye symbols as a start.

### 2.7 Keeping normals, teeth and mouth inside through export and import

- **In Blender, never turn on "Apply Modifiers" (`export_apply=True`).** The exporter's own text says it prevents exporting shape keys. Keep `export_morph_normal=True`. **verified** [M4]
- A load and save in Blender with no change kept every position, but changed the face from 994 to 1082 vertices. A few normals inside shapes also came out wrong. The no-Blender route avoids this. **verified** [M2]
- **Godot 4.8 kept all 30 shapes** on import, and its automatic low-detail copies did not hurt the mouth from 1.5 to 8 m away. **verified** [M2]
- **Vertex colour:** Godot reads only the first colour set of the file (`COLOR_0`). Alice's, Raiden's and La Signora's ink masks sit in the second (`COLOR_1`), so Godot never sees them. **verified** [M10]
- **Teeth:** treat each row as one hard piece. When every tooth vertex followed the nearest lip, the corners stretched and looked like fangs. **verified** [M5]
- Hand-made normals can be lost in an engine too. Guilty Gear's makers found that their engine worked the normals out again on import. **verified** [S4]. The scripts keep the model's own normals and add only the change.

### 2.8 The outline bug to fix first

The game draws the outline as a slightly larger dark copy of the mesh behind the real one. **verified** [M10]. Picture: [`outline-ink-mask.jpg`](H06-scripts/outline-ink-mask.jpg).

1. **The mouth freezes.** `smoothed_mesh()` rebuilds the mesh with an empty shape list (`add_surface_from_arrays(..., arrays, [], {}, flags)`), so 0 of 30 shapes are left. Alice escapes only because she has no outline settings. Welt, Saber, Phainon and Mydei have them, so copied shapes would do nothing in the game. **Fix:** [`outline_copy.gd`](H06-scripts/outline_copy.gd) keeps every shape and takes 13.7 ms once per face.
2. **Then ink appears inside the mouth.** With shapes kept, black lines show round the lips and under the nose. **Fix:** use the artist's ink mask, and add one line to `toon_outline.gdshader` in `vertex()`, after `w` is worked out:

```glsl
w *= min(COLOR.a * 2.0, 1.0);   // 0 = no line, 0.5 = normal line. A mesh with no colours reads 1, so it does not change
```

| Model | How to give Godot the mask |
|---|---|
| Alice, Raiden Shogun, La Signora | add the word `Face` at the end: `python3 patch_glb.py in.glb recipes.json out.glb Face` |
| Welt, Saber, Phainon, Mydei (no vertex colours at all) | `--ink` in `transfer_shapes.py` copies the mask along with the shapes |

That line is safe for the other meshes: every colour the project's `.glb` files hold today has alpha 1, or there is none.

With the mask, A, O, shout and smile were clean on Welt and Mydei from the front and from 30 degrees.

The makers of Guilty Gear describe the same trick: line width in the vertex colour's alpha, 0.5 standard and 0 no line. **verified** [S7]. miHoYo's 2018 slides on Honkai Impact 3rd also say that vertex colour controls outline width, and that the outline needs smooth normals. **verified** [S8]

### 2.9 What the makers say about sets of face shapes

- miHoYo split the face into **separate sets for eye, brow and mouth**, made with blend shapes, plus a helper tool for named looks (normal, calm, smile, laugh, astonished, sad). **verified** [S8]
- Wuthering Waves' cutscene lead says their early face library was made **for the front view**, and that top, side and low angles then gave broken-looking faces. For close-ups they check frame by frame and repair. From below, the face looks too round, so they narrow it. **verified** in a Chinese write-up of the studio's own talk [S9]. So **draw every new shape from the front and from 30 degrees** before you accept it.

### 2.10 Ranking: most gain for least work

D02 found that at battle distance only shut eyes, an open mouth and a smile can be seen. The rest is for close-ups. The order is a **guess** built on the measured results.

| # | Add | Gain | Work | Needs |
|---|---|---|---|---|
| 1 | I, U, E, O as mixes | High: speech, gasps, shouts | Almost none, data only | nothing |
| 2 | 17 mouth shapes on Welt, Saber, Phainon, Mydei | Highest for these four | One command each | outline fix (2.8) |
| 3 | Small and big pupils, with the star | High in close-ups | One recipe | drive `Pupil` and `EyeStar` |
| 4 | Left and right halves of `Jito`, `Lowereyelid`, `Ha`, `Tired`, `Hostility` | High: uneven faces look alive | One recipe | nothing |
| 5 | Mirrored smirk, half smiles | Medium to high | One recipe | nothing |
| 6 | Gasp and pout | Medium | Mix, or data only | nothing |
| 7 | Symbol eyes | High but rare, comic only | One script, one sheet | hide `EyeStar` |
| 8 | Cartoon mouths on models with no face rig | Medium: better than nothing | Pick a spot and colour for each model | matching skin colour |
| 9 | One lip corner, as shape or bone | Low, fine detail | One recipe | nothing |
| 10 | Cheek puff | Very low | One recipe | skip it |

### 2.11 The list of shapes to add, with a check for each

Ready to run: [`alice_new_shapes.json`](H06-scripts/alice_new_shapes.json) holds all of these for Alice (24 shapes). All passed. **verified** [M3]

```
python3 patch_glb.py alice.glb alice_new_shapes.json alice_new.glb
python3 facecheck.py alice_new.glb Face alice_new_shapes.json        # then again for Face_Eye, Pupil and EyeStar
```

`facecheck.py` prints `ok` or `FAIL` for each shape, and ends with an error code if one fails. A shape fails if it moves less than 0.5 mm, or if its cracks, rim move, flips or poke are worse than the **worst of the model's own shapes** (or above 0.05 mm, 0.05 mm, 0 and 0 when the model's own are clean). Eyes need that rule: the artists' own eye shapes already open seams up to 11.5 mm.

| Shape | Mesh | Method | Biggest move, mm | Extra check |
|---|---|---|---|---|
| `Mouth_I` | Face | mix | 3.9 | opens 4 to 6, wider than rest |
| `Mouth_U` | Face | mix | 7.5 | opens 4 to 7, width under 60 % of rest |
| `Mouth_E` | Face | mix | 8.0 | opens 8 to 10, wider than rest |
| `Mouth_O` | Face | mix | 12.8 | opens 13 to 16, width under 75 % of rest |
| `Mouth_Gasp` | Face | mix: `A01` 0.5 + `Line02` 0.6 | 8.0 | opens 9.0, width 21.6 |
| `Mouth_Pout` | Face | mix: `Line02` 1 + `Angry01` 0.5 | 6.2 | stays shut: opens under 0.5 |
| `Mouth_Doya01_M` | Face | mirror | 4.4 | same biggest move as `Mouth_Doya01` |
| `Mouth_Smile01_L`, `_R` | Face | half, 8 mm fade | 6.2 | left + right = the old shape |
| `Mouth_Corner_L` | Face | move one spot | 4.5 | opens under 1.5 |
| `Eye_Jito_L`, `_R` | Face_Eye | half, hard cut | 7.4 | left + right = the old shape |
| `Eye_Hostility_L`, `_R` | Face_Eye | half, hard cut | 12.5 | same |
| `Eye_Tired_L`, `_R` | Face_Eye | half, hard cut | 10.9 | same |
| `Eye_Lowereyelid_L`, `_R` | Face_Eye | half, hard cut | 2.5 | same |
| `Eye_Ha_L`, `_R` | Face_Eye | half, hard cut | 5.6 | same. Use at 0.35 or less, or pale skin shows under the lash (H03). `facecheck.py` does not catch this |
| `Pupil_Small`, `Pupil_Big` | Pupil | scale 0.7, 1.15 | 3.9, 1.9 | rim not checked: the eyeball joins nothing |
| `Star_Small`, `Star_Big` | EyeStar | scale 0.7, 1.15 | 3.0, 1.5 | always the same amount as the pupil |
| 17 mouth shapes | Star Rail `Face` | copy from Raiden | A: 16.3 (Saber 13.2) | A opens 15 to 25, 0 cracks, flips 10 or fewer |

The "opens" and "width" limits are a **guess**: a band round the values measured on Alice. `facecheck.py` prints those two numbers but does not judge them.

## 3. Rules table

| rule | numbers | which moments | how to check it | source | mark |
|---|---|---|---|---|---|
| Make I, U, E, O by mixing, not by new shapes | table in 2.2 | speech, gasps, shouts | `open_mm` and `wide_mm` in `facecheck.py` | M1 | verified |
| An O must be narrower than the mouth at rest | 20.1 mm against 27.6 on Alice | O, "oh", surprise | `wide_mm` under 75 % of rest | M1 | verified numbers, limit is a guess |
| Turn the smile's mouth down while a vowel plays | vowel + smile mouth together at most 1.0 | talking while happy | add the two amounts on each key | S1 | warning verified, number is a guess |
| Match two faces only while both mouths are open | A opens 18.3 mm, not 1.0 | copying shapes | `open_mm` of the copied A above 15 | M6 | verified |
| Keep the outline copy's shapes | 0 of 30 today, 30 of 30 fixed | every outlined shape face | `get_blend_shape_count()` equal before and after | M10 | verified |
| No ink inside the mouth | mask 0 inside, 0.5 outside | open mouths with an outline | draw A from the front and at 30 degrees | M10, S7, S8 | verified |
| Shrink pupil and star together | 0.7 small, 1.15 big | shock, delight | both amounts equal on every key | M3 | verified |
| Teeth move as one hard piece | same move for the whole row | copied mouths | look at the tooth corners in A and shout | M5 | verified |
| Cracks and rim: no worse than the artist's own | 0.05 mm on a clean mesh | every new shape | `facecheck.py` says `ok` | M3 | limit is a guess |
| Look from the front and from 30 degrees | 2 pictures for each shape | every new shape | save two pictures | S9 | advice verified, angle is a guess |
| Never export with modifiers applied | `export_apply=False` | Blender export | shape count is the same after export | M4 | verified |
| Snap stickers, do not fade | 1 frame | symbol eyes, cartoon mouths | no frame shows two pictures | none | guess |

## 4. Symptoms table

| what looks wrong | likely cause | fix |
|---|---|---|
| The mouth never moves once the outline is on | `smoothed_mesh()` dropped the shapes | `outline_copy.gd` (2.8) |
| Black scribbles in the mouth or under the nose | no ink mask | mask in `COLOR_0` plus the shader line (2.8) |
| The O looks like a small A | mouth is not narrower | add `Mouth_Line02`, not a minus on `Mouth_Line01` |
| The copied mouth stays shut | faces were matched with lips closed | `transfer_shapes.py`, or name the open shape with `--open` |
| Teeth look like fangs | tooth vertices moved one by one | move each row as one piece (built into the script) |
| Dark specks at the mouth corner | flipped triangles | lower the amount, then look at `flips` |
| A gap at the jaw or the eye hole | the rim moved | make `radius` smaller |
| Small pupil with a huge star on it | `EyeStar` was not scaled | use `Star_Small` with `Pupil_Small` |
| The mouth opens far too wide | vowel on top of a smile, or a shape on top of the old 15 mm lip-bone drop | turn one of them down |
| All shapes are gone after Blender | modifiers were applied on export | `export_apply=False` |
| Smirk or half smile is on the wrong side | +x is the character's left, the picture's right | swap `left` and `right` |
| A strip of pale skin between lash and eye | `Eye_Ha` is too high, today's `surprised` uses 1.5 | keep it at 0.35 or less, and use `Pupil_Small` for more shock |
| White or orange shows through a shut eye | the hole in the skin is still open | set `eye_shut_l` and `eye_shut_r` (D02) |
| A pale patch round a cartoon mouth | `cover_color` is not the lit skin colour | pick the colour from a screenshot |
| No outline in a test picture | the Compatibility renderer | test outlines in Forward+, which the game uses |

## 5. Worked example: "Oh!", then a smirk

Alice sees the enemy move, is startled, then decides it is funny. 60 frames a second. The shapes and pictures are **verified** [M11]; the frame numbers are a **guess**, so use H01 and H05 for timing. Picture: [`worked-example.jpg`](H06-scripts/worked-example.jpg).

| Frame | What happens | Mouth (Face) | Eyes (Face_Eye) | Brows | Pupil and star |
|---|---|---|---|---|---|
| 0 | rest | `Default` 0.5 | none | none | 0 |
| 3 | **eyes and brows go first** | `Default` 0.5 | `Eye_Ha` 0.2 | `Up_L`, `Up_R` 0.7 | small 0.5 |
| 7 | the mouth arrives, biggest moment | **`Gasp` 1.0** | `Eye_Ha` 0.35 | `Up_L`, `Up_R` 1.4 | small 1.0 |
| 12 | settles a little | `Gasp` 0.8 | `Eye_Ha` 0.35 | `Up_L`, `Up_R` 1.1 | small 1.0 |
| 34 | the hold sinks slowly, it is never frozen | `Gasp` 0.65 | `Eye_Ha` 0.3 | `Up_L`, `Up_R` 1.0 | small 1.0 |
| 40 | **a blink hides the pupil change** | `Gasp` 0.2 | `WinkA_L`, `WinkA_R` 1 | `Up_L`, `Up_R` 0.3 | 0 |
| 46 | one corner lifts | `Doya01_M` 0.45 | `Lowereyelid_R` 0.4 | `Up_L` 0.6 | 0 |
| 54 | smirk, uneven on purpose | `Doya01_M` 1.0 | `Lowereyelid_R` 0.8, `Jito_R` 0.35 | `Up_L` 1.1, `Down_R` 0.3 | 0 |

`Eye_Ha` stays at 0.35 or less. The first version used 1.5, as today's `surprised` does, and a strip of pale skin opened between the lash and the eye. **verified** here in a picture, and in more detail in H03. The small pupil carries the shock instead.

On frame 40 the game must also set `eye_shut_l` and `eye_shut_r`. The test picture did not, so the eyes show through there.

It uses 6 of the new shapes: `Gasp`, `Pupil_Small`, `Star_Small`, `Doya01_M`, `Lowereyelid_R` and `Jito_R`.

### Machine-readable example

This keeps the brief's form. The changes:

- The O mix has new numbers, because the old ones do not make an O.
- `radius` may be one number or three (x, y, z). A lip corner needs a flat, wide spot, or the lower lip moves too.
- There are four more methods: `side` (one half), `mirror`, `scale_eyes` and `scale_region`. `move_region` cannot do those jobs.

`patch_glb.py` and `add_shapes_bpy.py` both read this file as it is.

```json
{ "new_shapes": [
  { "name": "Mouth_O",         "mesh": "Face",     "method": "mix",         "from": { "Mouth_A01": 0.8, "Mouth_Line02": 0.8 } },
  { "name": "Mouth_Corner_L",  "mesh": "Face",     "method": "move_region", "around": [0.0137, 1.5405, 0.1227], "radius": [0.014, 0.010, 0.020], "offset": [0.002, 0.004, -0.0005] },
  { "name": "Mouth_Doya01_M",  "mesh": "Face",     "method": "mirror",      "from": { "Mouth_Doya01": 1 } },
  { "name": "Mouth_Smile01_L", "mesh": "Face",     "method": "side",        "keep": "left", "fade": 0.008, "from": { "Mouth_Smile01": 1 } },
  { "name": "Eye_Jito_R",      "mesh": "Face_Eye", "method": "side",        "keep": "right", "fade": 0, "from": { "Eye_Jito": 1 } },
  { "name": "Pupil_Small",     "mesh": "Pupil",    "method": "scale_eyes",  "scale": [0.7, 0.7, 1] },
  { "name": "Star_Small",      "mesh": "EyeStar",  "method": "scale_eyes",  "scale": [0.7, 0.7, 1] }
] }
```

All places and sizes are metres in the `.glb` file: +x the character's left, +y up, +z out of the face.

### Steps for the small AI

1. Copy the model file first. Never overwrite the only copy.
2. Try a mix as data in the face file. Make a new shape only if no mix gives the look.
3. Write the recipe, run `patch_glb.py`, then run `facecheck.py` once for every mesh you changed. Stop on `FAIL`.
4. Open the project in Godot once, so it imports the file again.
5. Take two pictures of each new shape, front and 30 degrees, and look at them.
6. Add the shapes to `pipeline/<name>/face_shapes.json`, add `Pupil` and `EyeStar` to its `meshes`, and run `tools/anim/face_shapes.sh <name>`.

## 6. Unknown or disputed

- **Not judged in motion.** Every shape was checked as a still. No fade between shapes was watched.
- **Not run inside the game's battle.** The tests used the game's own models, face materials and outline shader in a small separate project. Step 6 above was read in the code and not run.
- **Star Rail faces use bones and now also shapes.** The game's tools build a face from one kind or the other. Playing both on one character should work, because Godot adds shapes first and bones after (**guess**). Remove the old 15 mm lip-bone drop when the shape opens the mouth, or it will count twice.
- **Archer and Gilgamesh** have the same kind of face bones, and no shapes. The copy was not tried on them.
- **Copying eye and brow shapes** to Star Rail models was not tried. Their lids already move by bones.
- **Which free add-on copies best** is open. Only ShapeKeyWrap's own page was read. It was not run.
- **How Star Rail itself makes face shapes:** no statement by its makers was found. The miHoYo source is about Honkai Impact 3rd, from 2018.
- **Could not open:** the Blender manual (docs.blender.org refused the visit). Blender's built-in descriptions and real tests were used instead.
- **No web search** was available. Sources came from known addresses and from links in this repo, so good Japanese or Chinese pages may be missing. One Japanese and one Chinese developer source were read.
- **Paid tools:** none was needed, and none was compared.

## 7. Sources

### Outside pages, all opened 2026-12-24

| Code | Source |
|---|---|
| S1 | [VRM 1.0 expressions specification](https://github.com/vrm-c/vrm-specification/blob/master/specification/VRMC_vrm-1.0/expressions.md), VRM Consortium |
| S2 | [CATS Blender plugin, `tools/viseme.py`](https://raw.githubusercontent.com/absolute-quantum/cats-blender-plugin/master/tools/viseme.py), MIT licence in the file |
| S3 | [ShapeKeyWrap, README](https://raw.githubusercontent.com/MykytaPetrenko/ShapeKeyWrap/main/README.md) and its LICENSE file |
| S4 | [4Gamer, Guilty Gear Xrd part 1](https://www.4gamer.net/games/216/G021678/20140703095/), 12 Jul 2014, interview with Arc System Works, Japanese |
| S5 | Zelda: Ocarina of Time decompilation: [`player.h`](https://raw.githubusercontent.com/zeldaret/oot/main/include/player.h) and [`z_en_du.c`](https://raw.githubusercontent.com/zeldaret/oot/main/src/overlays/actors/ovl_En_Du/z_en_du.c) |
| S6 | [4Gamer, Guilty Gear Xrd part 2](https://www.4gamer.net/games/216/G021678/20140714079/), 26 Jul 2014, Japanese |
| S7 | [4Gamer, Guilty Gear Xrd part 1, page 2](https://www.4gamer.net/games/216/G021678/20140703095/index_2.html), Japanese |
| S8 | [miHoYo, Honkai Impact 3rd slides, Unite Tokyo 2018](https://www.docswell.com/s/UnityJapan/KWLQP5-unite-tokyo-20183rd), slides 40 and 55 |
| S9 | [Wuthering Waves development talks, written up by Youxi Putao](https://www.taptap.cn/moment/813736610259534358), 4 Jun 2026, Chinese |

### Tests made here, 2026-12-24

| Code | Test |
|---|---|
| M1 | Vowel mixes measured with `facecheck.py` and drawn in Godot on Alice, Raiden Shogun and La Signora |
| M2 | Both routes compared: vertex by vertex, and picture by picture in Godot. Untouched Blender load and save. Godot import |
| M3 | 24 new shapes for Alice, `facecheck.py`, and drawings in Godot |
| M4 | Blender 5.3.1's own shape commands, and the glTF exporter's built-in descriptions |
| M5 | Raiden's 17 shapes copied to Welt, Saber, Phainon, Mydei and Raiden Mei |
| M6 | Raiden's shapes copied to Alice by each way, compared with Alice's own |
| M7 | `LipCorner_L` bone: weights add up to 1, at most 4 bones per vertex |
| M8 | List of shapes and bones in the character files |
| M9 | 8 mouth stickers on Raiden Mei, 4 eye stickers on Alice |
| M10 | Outline tests in Forward+, before and after the fix, with and without the mask. Colour data compared between file and Godot |
| M11 | The eight keys of section 5 drawn in Godot |

### Files in `H06-scripts/`

| File | What it does |
|---|---|
| `patch_glb.py` | Adds shapes to a `.glb` without Blender. Needs `shapes_core.py` and `glb.py` beside it |
| `add_shapes_bpy.py`, `quick_bpy.py` | The same inside Blender 5.3.1, and the short example from 2.3 |
| `facecheck.py` | Measures and judges shapes. Needs `numpy` and `scipy` |
| `transfer_shapes.py` | Copies shapes to another model |
| `add_bone_bpy.py`, `bones_example.json` | Adds a small face bone |
| `outline_copy.gd` | Outline copy that keeps the shapes |
| `face_sticker.gd`, `face_sticker.gdshader`, `draw_atlas.py` | Stickers and their picture sheets |
| `alice_new_shapes.json` | The 24 recipes from 2.11 |
| `*.jpg` | Pictures from the tests |
