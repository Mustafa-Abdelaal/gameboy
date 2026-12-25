# Style fit: make an imported model look like ours

> **Read this first**
> 1. A model from another game gets a new pipeline step, `style`, that changes the model itself a little so it sits beside the Star Rail heroes: smooth surfaces, calm textures, our cartoon shading and an ink line.
> 2. It must keep who the character is: same outfit, same colours, same proportions, same bones, so no animation breaks.
> 3. Test cases: Gintoki, Kenshiro, then Madara and Mash. All slices are done (2026-12-24): Gintoki, Kenshiro and Madara are restyled. Mash is the first new model to go through the step during her import.

## What is wrong today (measured 2026-12-24)

| Model | What you see | Why |
|---|---|---|
| Gintoki | Faceted body, spiky hair, very dark skin | Every triangle has its own three corners (8,888 corners for 2,966 triangles), so each is lit as a flat tile. No cartoon shading, no ink line |
| Kenshiro | Looks like a realistic game | Dark textures with shadows and shine painted in. About 100 separate hair pieces. No cartoon shading, no ink line |
| Madara | (new) | Also every triangle on its own: 157,755 corners for 52,585 triangles |

A Star Rail hero has shared corners, flat calm colour, a shadow that is a colour from a strip (a **ramp**), a thin ink outline and a bright rim.

## The step

`tools/pipeline/style_fit.py <id>` (plain Python) calls a Blender script (Blender has `numpy`; the system Python does not). In: `pipeline/<id>/work/<id>_rigged.glb`. Out: `pipeline/<id>/work/<id>_styled.glb`, new textures and `content/presentation/toon/<id>_toon.tres`. The original file is never changed, and `"style": {"enabled": false}` in the manifest turns the step off. Every strength is a value in the manifest's `style` block, with defaults in `tools/pipeline/style_defaults.json`. Running it twice gives the same result.

1. **Sort the pieces** into skin, face, eyes, brows and lashes, hair, cloth, metal, by material name, texture colour and place on the skeleton. Print the guess; the manifest can correct it.
2. **Smooth the surface.** Join corners at the same place with the same bone weights, keep the texture seams, average the normals (the direction a surface faces) up to a crease angle (default 60 degrees; hair and skin 180). Optional one round of subdivision with a small smoothing for models under about 20,000 triangles, held so that no point moves more than 4 mm (hair 8 mm).
3. **Hair.** Take the shading direction mostly from a simple ball around the head (default 0.7), so the hair is lit as one mass and not as 200 cones.
4. **Face.** The same trick with a softer shape (default 0.6), so no dirty shadow falls beside the nose. Eyes and brows get no shadow at all.
5. **Calm the textures.** Edge-keeping blur to remove noise and painted light, lift the darkest tones, keep the hue. Skin is moved part of the way to the lightness range of our heroes, never to another skin colour. Faces, eyes, printed patterns (Gintoki's swirls) keep sharp edges.
6. **Shading data.** A light map per texture (neutral shadow, a little shine on metal and hair) and warm and cool ramps worked out from each material's own colour, in the layout `toon_body.gdshader` reads.
7. **Toon preset** with ink outline, and `toon_preset` set on the skin.
8. **Report** `pipeline/<id>/work/style_report.json` with the numbers before and after beside Welt's and Saber's: share of split corners, texture noise, darkest and lightest tones, skin lightness, largest move of any point. And one picture: before, after and Welt, same light and camera.

Bones, bone weights, names of the pieces and the height must be the same before and after: the tool checks this itself and stops if not.

`ToonLook.smoothed_mesh()` also has to keep face shapes (today it throws them away, so a face with an outline freezes): `docs/research/faces/results/H06-scripts/outline_copy.gd`. `ToonLook.apply()` handles only the first surface of a mesh; some imported pieces have two.

## Slices

1. The tool, run on Gintoki and Kenshiro in the project copy, with the pictures. The main session judges them against Welt and changes the defaults.
2. The step in `pipeline.py` and `character.py` (between the skeleton and the Godot import), the skill `character-pipeline` and `docs/pipeline/README.md`, tests.
3. Gintoki and Kenshiro in the real project, filmed in battle; then Madara and Mash with the other sessions.
