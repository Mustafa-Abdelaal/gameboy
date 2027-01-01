# H50: can Caelus's body play Train's moves? (proof, 2027-01-01)

**Yes.** Caelus (Star Rail's male main character, plain base look, `avatar_00`) plays Boothill's battle animations
with the same poses, and holds Train's gun Hades in his left hand. It is a new skin,
`content/skins/train_base.tres`. It is now the default skin; Boothill's body is the second one. Caelus has had a first re-dress pass (repaint and cuts, no new shapes): brown
hair, short blue jacket, black trousers. The skin is shown as "Train (short blue jacket, first pass)".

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
- **Gun through the waist: fixed.** While his left hand is on or near his hip, Hades sits in a holster place on the
  outside of his left thigh (barrel down); it is in his hand otherwise. The switch is a jump in one picture, with no
  drawing movement. Stills tool: `tools/anim/gun_hands_stills.sh`.
- **Fingers do not close round the grip** properly in every pose; they follow Boothill's hand shapes.
- The automatic animation check says 9 clips pass, 14 warn and 4 fail on Caelus (11, 9 and 7 on Boothill's own body).
- Not checked: in a real battle, and with the moving camera.

## Re-dressing Caelus as Train

Reference pictures: `reports/morning/2026-12-31-day/train_heartnet/refs/` (see `refs.md` there).
Before and after sheets of the first pass: `reports/morning/2026-12-31-day/train_heartnet/redress/`.

| Item | State after the first pass |
|---|---|
| Brown hair | done (repaint) |
| Big spiky hair shape | not done: needs new model parts |
| Gold eyes | already gold-brown |
| Short blue jacket | done (long skirt and hood cut, repainted); its front edge over the shirt is jagged |
| Four round bronze pads on the jacket front | not done: needs new model parts |
| Plain blue jacket back | partly: blue, emblem straps gone; some drawn lines, two small diamonds and two orange sleeve patches remain |
| Rolled sleeves with white cuffs | done (repaint) |
| Long white shirt, past the hips | not done: needs new model parts |
| Black trousers, leg holster straps | done (repaint); straps are dark grey and brown |
| Red choker with a bell | not done: needs new model parts |
| XIII tattoo on the chest | partly: painted on the top of the shirt, not bare skin; very small, and unreadable with the game's cartoon shading |
| Yellow ribbons, medal, belt chain | removed |
| Boots | partly: repainted dark brown, still the sneaker-like shape |
| Hades' colours | done: black grip, steel and gold/orange trim (looks mostly gold under the warm cartoon lighting) |

The former gloves and bare arms now use the skin material in `..._Body_LightMap_train.png` (written by
`redress_train.py`), so they are shaded with the same colours as the face. Still wrong besides the table: they keep their
seams and wrist straps, so they can still read as thin gloves.

## Building it again

The gun and the face fix are lost if the model or animation steps are rerun. Order:
1. `tools/pipeline.sh hsr playerboy --id train_base --only <step>`: model, bonemap, textures.
2. `python3 -I tools/pipeline/graft_gun.py <rigged.glb> assets/characters/train/train.glb <hades.glb>` (the rigged
   model is `pipeline/train_base/work/train_base_rigged.glb`).
3. Steps scale, cloth, clips.
4. `tools/godot.sh headless --script res://tools/anim/hold_gun.gd -- --model=res://assets/characters/train_base/train_base_model.tscn --lib=res://assets/characters/train_base/train_base_imported.res --holster-near=0.26`
5. `python3 -I tools/pipeline/redress_train.py` (cuts, repaint, gun colours; it edits
   `assets/characters/train_base/train_base.glb`), then `tools/godot.sh headless --import`. The two `*_train.png`
   textures must keep the import settings of the originals (`compress/mode=2`, `process/fix_alpha_border=false`).
6. `tools/pipeline/toon_setup.py` for the cartoon shading. Set `GODOT_BIN` first, or it starts the Windows Godot.
   If it rewrites `content/presentation/toon/train_base_toon.tres`, point the body and hair textures back at
   the `*_train.png` files.

The export is in `inbox/hsr_exports/playerboy/`. The pipeline reads a local folder, `inbox/train_base/hsr_export/`, in
the work folder (not committed): Caelus's model and textures, with the animation folder linked to Boothill's export.
