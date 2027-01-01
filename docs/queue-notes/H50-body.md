# H50: can Caelus's body play Train's moves? (proof, 2027-01-01)

**Yes.** Caelus (Star Rail's male main character, plain base look, `avatar_00`) plays Boothill's battle animations
with the same poses, and holds Train's gun Hades in his left hand. It is a new skin,
`content/skins/train_base.tres`. Boothill is still the skin the game uses. Caelus is not re-dressed as Train yet.

Pictures (Boothill = `before`, Caelus = `after`; top row from the front, bottom row from his right side):
`reports/morning/2026-12-31-day/train_heartnet/body/train_{idle,basic,light,heavy,ultimate}_{before,after}.png`

## Skeletons

A skeleton is the set of hidden "bones" inside a model that animations move.
- Boothill has 284 bones, Caelus 202, and 132 names are the same. All 52 body bones the game uses have identical
  names, so the animations work as they are: no renaming, no retargeting (a tool that converts an animation from one
  skeleton to another).
- The rest are each one's own hair, clothes and gun bones.
- Caelus is smaller: height (to the head bone) 9% less, hips 9% lower, arm 12% shorter, forearm 16% shorter,
  leg 10% shorter. Shoulders and spine are within 2%.

## What works

- Idle, basic, light, heavy and ultimate play with the same poses as Boothill. No T-pose (arms straight out, the sign
  of an animation not playing), no twisted limbs, feet on the floor where Boothill's are.
- The face, after a fix: Boothill's animations also move face bones, which pulled Caelus's face 22 cm out of place.
  `tools/anim/hold_gun.gd` removes those face movements, so the face stays still (no expressions).
- Hades sits in the left hand and points where Boothill's gun arm points (clearest in light and heavy).

## What is broken or missing

- **No gun tricks.** Boothill's guns are partly built into his left arm, and his revolver rides in a holster. Hades has
  no moving parts or bones, so it is simply fixed in the left palm: it never spins, unfolds or goes into a holster.
- **Gun through the waist.** In the ultimate (and a little in idle) the left hand rests on the hip, so Hades pokes
  across his waist.
- **Fingers do not close round the grip** properly in every pose; they follow Boothill's hand shapes.
- **Thin straight yellow line** in some frames (basic, light): one of Caelus's own ribbons, stretched straight.
- **Hades is a plain dark shape.** The download has no colours painted on it.
- The automatic animation check says 9 clips pass, 14 warn and 4 fail on Caelus (11, 9 and 7 on Boothill's own body).
- Not checked: in a real battle, and with the moving camera.

## Re-dressing Caelus as Train

Reference pictures: `reports/morning/2026-12-31-day/train_heartnet/refs/` (see `refs.md` there).
"Texture recolour" = repaint the flat pictures wrapped on the model. "Small model edit" = cut, move or hide parts of
the shape he already has. "Needs new model parts" = someone has to build a new shape.

| Item | Caelus now | Work |
|---|---|---|
| Brown hair | silver | texture recolour |
| Big spiky hair shape | short, smooth | needs new model parts |
| Gold eyes | already gold-brown | none |
| Short blue jacket | long dark coat with a hood | small model edit (cut at the waist, remove the hood), then texture recolour |
| Four round bronze pads on the jacket front | none | needs new model parts |
| Plain blue jacket back | emblem and straps | small model edit and texture recolour |
| Rolled sleeves with white cuffs | long sleeves with bands | texture recolour |
| Long white shirt, past the hips | white shirt to the waist | needs new model parts |
| Black trousers, leg holster straps | dark grey trousers with a strap | texture recolour |
| Red choker with a bell | none | needs new model parts |
| XIII tattoo on the chest | none | texture recolour (painted on the skin) |
| Yellow ribbons, medal, belt chain | present | small model edit (remove) |
| Boots | sneaker-like boots | texture recolour |
| Hades' colours | plain dark | texture recolour (first check the download can be painted) |

## Building it again

The gun and the face fix are lost if the model or animation steps are rerun. Order:
1. `tools/pipeline.sh hsr playerboy --id train_base --only <step>`: model, bonemap, textures.
2. `python3 -I tools/pipeline/graft_gun.py <rigged.glb> assets/characters/train/train.glb <hades.glb>` (the rigged
   model is `pipeline/train_base/work/train_base_rigged.glb`).
3. Steps scale, cloth, clips.
4. `tools/godot.sh headless --script res://tools/anim/hold_gun.gd -- --model=res://assets/characters/train_base/train_base_model.tscn --lib=res://assets/characters/train_base/train_base_imported.res`
5. `tools/pipeline/toon_setup.py` for the cartoon shading. Set `GODOT_BIN` first, or it starts the Windows Godot.

The export is in `inbox/hsr_exports/playerboy/`. The pipeline reads a local folder, `inbox/train_base/hsr_export/`, in
the work folder (not committed): Caelus's model and textures, with the animation folder linked to Boothill's export.
