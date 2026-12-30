# Hair that swings, for a model whose hair has no bones

Some models have stiff hair: every hair corner hangs on the head bone, so nothing sways. This page is how Kenshiro's hair
got its own small bones (30 December 2026) and how to do the next hero.

Words used here:
- **Chain**: two small bones and an end point in a row, like a short rope. The game's **springs** (Godot's
  `SpringBoneSimulator3D`) make a chain lag behind when the head moves.
- **Weights**: numbers that say how much each bone pulls a corner of the model.
- **Strips**: hair built from many loose flat pieces (Kenshiro has 354). **Lump**: hair that is one closed shape (Shirou, Jotaro).
- **Stiffness** pulls a chain back to its styled shape. **Drag** takes speed out of the swing.

## The steps

1. **Look at the model first.** Decide what is really loose. Tight clothes, armour and stiff collars get nothing.
2. Write `pipeline/<id>/hair_bones.json` (copy Kenshiro's). It names the hair piece, the head bone and the groups of hair.
3. Try it without changing the model, and look at the picture (chains in colours, then the hair bent three ways):
   `HEAVY_POOL=wsl tools/heavy.sh tools/blender/run_blender.sh tools/pipeline/hair_bones.py <id> --dry --look /tmp/x/look.png`
4. Film the "before" now, while the model is still the old one (the command is at the top of `tools/pipeline/hair_film.gd`).
5. Run step 3 without `--dry`. It changes `assets/characters/<id>/<id>.glb`.
6. Write `pipeline/<id>/cloth.json` (copy Kenshiro's), then
   `python3 -I tools/pipeline/cloth_setup.py <id> --bones pipeline/<id>/work/bones.json`. It writes the springs and links the skin.
7. Try spring numbers without pictures, many in one run (`--try`, see the top of `hair_film.gd`), then film the "after" with `--before=`.
   That run also prints how far the body's own bones moved between the two films: it should be nothing.

To undo: the script with `--undo` gives the original model's data back. Importing the hero again
(`tools/pipeline.sh import` or `style`) adds the hair bones again by itself.

## Why the body cannot change

The script does not save the model through Blender, because Blender rewrites every bone. It only adds new bones and weights at the
end of the file and checks that taking them away gives the original back to the byte. Old clips find their bones by name.

## What we learned

- **Short hair needs very stiff springs.** The usual advice (stiffness 60 for each metre of bone, so about 2 here) turned locks
  inside out in every attack: tips swung 15 cm and bones jumped 170 degrees in one step. About 400 for each metre (12 to 14) with drag 0.2 holds.
- **In the idle the head hardly moves, so springs alone show nothing.** A weak swinging `wind` in `cloth.json` does it.
- **Longer bones swing calmer.** `reach_back` starts the first bone a little under the skin, `shortest` sets the least length.
- **`strength` 0.8** lets the hair follow only 80% of its chain. It hides the wildest moment without killing the sway.
- **A ball inside the head** keeps hair out of the skull, but it must be smaller than the size the script prints. A larger ball
  pushes hair that should hang still.
- Eyelids differ between two films because heroes blink at random times. The film script leaves them out and says so.
- The first film after a change can answer "busy" (exit 75). Then the old picture is still in the folder: look at the exit code first.
- The shared cloth code has no limit on how fast a bone may turn. A very sudden dash can still throw the hair for one or two frames.

