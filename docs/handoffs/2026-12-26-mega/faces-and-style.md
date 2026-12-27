# Handoff: faces, the style step, the waiting line (2026-12-25 evening)

> **Read this first:** hero faces move and the Star Rail heroes can open their mouths. What is left is below, in order. Nothing here has had a full check (`tools/verify.sh`).

## Done
- Faces move part by part (eyelids, brows, mouth, eyes): Alice, Welt, Saber, Phainon, Mydei, Gintoki, Mash.
- Mouth shapes for Welt, Saber, Phainon, Mydei. Mash has 15 faces (her session saves them).
- Alice's brows show through her fringe; Welt's pink nose patch is faded to 35%.
- Importing a new model runs a `style` step that makes it look like our heroes (Gintoki, Kenshiro, Madara, Mash).
- Heavy programs take turns through `tools/heavy.sh`.
- Archer and Gilgamesh: moving faces and mouth shapes (Gilgamesh borrows Archer's clips). Pictures in `reports/faces/`. Weak: Gilgamesh's surprise and hurt read as grins; Archer's half smile barely shows.

## Left, in order
1. **Look at faces in a real fight.** Done when: the owner has played and every odd face is listed. Open mouths are plain from the side; closed mouths barely show on Mash and Archer.
2. **Mash's dark mark on the back of the hair.** Done when a close shot from behind shows none. Unproven guess: the ink outline of the inner head meshes.
3. **Kenshiro in a fight.** Done when he has a character entry and can be picked. His face bones were lost on import; the original is the `.dae` in `inbox/` (`docs/research/faces/hero-face-inventory.md`).
4. **Faces for Madara and Raiden Mei** (no shapes or bones; make by hand). Done when `face_sheet.sh` shows a blink, a shout and a hurt face.
5. **Living faces leftovers** (`docs/plans/living-faces.md`): compare its close-up list (slice 3) and the extra mouth mixes for speech (end of slice 4) with the code. Not checked.
6. Raiden Shogun, La Signora, Sonic have no playable character yet.

## The style step for a new import
- It is the `style` step of `tools/pipeline/pipeline.py` (tool: `tools/pipeline/style_fit.py <id>`), skipped for Star Rail models.
- Out: `pipeline/<id>/work/<id>_styled.glb`, textures, `content/presentation/toon/<id>_toon.tres`, a report and a before/after picture. The original is never changed.
- Turn off or tune in the manifest's `style` block; defaults in `tools/pipeline/style_defaults.json`. Plan: `docs/plans/style-fit.md`.

## How a new hero gets a face
Full steps: `docs/pipeline/face-expressions.md`. Which way depends on what the model has:
- **Star Rail hero:** `tools/pipeline/mouth_shapes.sh <id>`, then import; write `pipeline/<id>/face_clips.json`; `tools/anim/face_import.sh res://pipeline/<id>/face_clips.json`.
- **Stored face shapes (Alice, Mash):** `pipeline/<id>/face_shapes.json`, `tools/anim/face_shapes.sh <id>`.
- **Face bones only (Gintoki):** `pipeline/gintoki/face_bones.json`, built by `tools/anim/face_bones.gd`.
- Then add a face set for the skin in `content/presentation/face_expressions.tres` and check with `tools/anim/face_sheet.sh`.
- Spoken lines move the mouth through `FaceSet.mouth` and `content/audio/mouth/<hero>.tres` (skill `voice-lines`).

## tools/heavy.sh
- Run every Godot or Blender job through it. `--who` lists what runs, `--plan` says what a job would need. Exit 75 = busy, retry; `export HEAVY_SINCE=$(date +%s)` keeps your place.
- Don't set `HEAVY_MB` for films (a film counts 4200 MB). The header lists sizes and settings.
- Its waiting line is in `/dev/shm/gameboy-queue`, emptied by a restart on purpose. Replace the script with `mv`, never edit it while others run it.

## Traps and what fixed them
- **The mouth stops opening** after a new export or import of a model: run `mouth_shapes.sh <id>` again.
- **A reference to a face file not written yet** makes all of `face_expressions.tres` fail to load for every session. Write the `.res` first.
- **Several sessions edit `face_expressions.tres`:** re-read it before writing, and save only your own lines.
- **`pipeline/<id>/work/` is git-ignored:** force-add `face_all.glb` and `<id>_before_mouths.glb`.
- **Too many films at once froze WSL twice:** the queue now counts what running films still grow.
- **A Star Rail face clip export fails** (game data blocks missing): borrow another hero's clips with `onto_rest` in `face_clips.json`. For a sheet that cuts off the mouth, use zoom 1.4, look 0.04.
- **Some face tests expected Welt's old face:** use a made-up name such as `no_such_face` for "unknown expression".

## Open questions for the owner
- Welt's nose patch: gone completely, stronger, or keep?
