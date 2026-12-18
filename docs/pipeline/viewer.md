# The character viewer

A small window for looking at a 3D model and its animations, before and after the pipeline.
It is a tool, not part of the game.

Start it:

```
tools/viewer.sh                 # opens with the character list
tools/viewer.sh gintoki         # a character that finished the pipeline
tools/viewer.sh kiana           # an older character that has a model scene
tools/viewer.sh path/to/model.glb   # any .glb or .gltf file, even before the pipeline
```

You can also use the **Open file...** button, or drag a file onto the window. Other formats (.fbx and so on) cannot
be opened: in Blender use File > Export > glTF 2.0 and open that file.

Mouse in the 3D view: drag with the left button to turn around the model, wheel to zoom, right or middle button
drag to slide the view. Double-click (or **Reset view**) to fit the model again. The buttons on top give
Front, Side, Back and 3/4 views. **Turn 180°** spins the model in this window only; nothing is saved.
The yellow ruler is 1.8 m tall; the floor grid has a line every half metre.

## Several looks (skins)

When a character has more than one look (see "Adding another look" in [README.md](README.md)), a **Look (skin)** list
appears under the character list. Pick a look and the model is swapped; the animation that was playing keeps playing.
If the new look has a different skeleton, nothing plays and a yellow message says so. With one look there is no list.
Start on a look: `tools/viewer.sh sonic --skin=super` (`--skin=default` is the base look).

## How to look at a model (Model tab)

1. Open it (list, **Open file...**, or the command above).
2. Read the facts at the top: height, width, pieces, triangles, bones, and which way it faces. If it says it faces
   away from the camera, press **Turn 180°** to see the front. (The pipeline manifest has `turn_y_degrees` to fix it for real.)
3. Compare the model with the yellow ruler. A model far from 1.8 m is scaled wrongly; "Feet are x m below the floor" is a hint too.
4. Open the **Pieces** list. Click a piece: it lights up pink in the 3D view. Untick a piece to hide it.
5. Find junk (a scooter, a cup, a stand): click it, then **Copy name**. The grey text under the list shows the line for the
   pipeline manifest (`"drop_nodes": [...]`). **Hide all but selected** shows one piece alone; **Show all** brings everything back.
6. Tick **Show skeleton** to see the bones (green lines) and joints (white dots). Open the **Skeleton** tab and click
   a bone to mark it pink and see its name and parent. Bones in grey "(extra)" are ones the humanoid bone map leaves out.
7. Tick **Wireframe** to see the triangles, and untick **Show textures** to judge the shape in plain grey.
8. The **Pipeline** tab (only for characters from `pipeline/<id>`) shows each step as done, todo or skip and the warnings
   from the animation check. It is read only.

## How to look at animations (Animations tab)

1. Click the **Animations** tab. Every animation the model has is listed with its length and whether it loops.
2. Click one to play it. **Play/Pause** and **Stop** are under the 3D view; the **Speed** slider goes from 0.1x to 2x.
3. Drag the long bar to scrub. **< Frame** and **Frame >** step one frame (30 frames a second); the line below shows
   the time and frame number.
4. Keys: Space = play/pause, Left/Right = one frame, Up/Down = previous/next animation.
5. **Play all in a row** plays every animation one after another.
6. Tick **Show skeleton** (Model tab) to watch the bones move. The grey line at the bottom shows the hips height and the
   lowest foot bone: if the feet go far below 0 the character sinks into the floor, far above 0 it floats.
7. **Rest pose** (Model tab) stops the animation and shows the model standing in its basic pose.
8. The **Loop** box only changes the loop in the viewer, never the saved file.

## For testing the viewer itself

`tools/viewer.sh gintoki --shot=/tmp/a.png --tab=animations --clip=Slash --time=0.4 --skeleton=1`
saves one picture and quits. Other options: `--sub=pieces|skeleton|pipeline`, `--select=<piece>`, `--bone=<bone>`,
`--view=side|back|three`, `--wire=1`, `--flat=1`, `--turn=1`. (It is `--shot`, not `--screenshot`, because the game
has its own `--screenshot` option.) Needs a display.

## The workshop (every character, every battle moment)

```
tools/workshop.sh                                  # opens the workshop window
tools/workshop.sh --select=welt_default:heavy_hit  # opens with that character and moment playing
```

Left: every character and enemy from `pipeline/board.json` with "n of m" (battle moments that have a clip, out of
all the moments it lists) and a colour square: green = every moment its own clip, amber = some borrowed, shared or not
checked, red = some missing. Right: the moments in fight order (entrance, ready pose, idle, basic, light, heavy,
ultimate, signature and assist where the character has them, hit light, hit heavy, stagger start, loop, recover,
revive, defeat, victory), each with its mark (own, borrowed, same clip as another moment, missing, not checked) and
the clip name. Hover a row for where the clip comes from. Middle: the model. Click a moment: the model goes from its
idle into that clip and back, through the same clip switch the battle uses (`CombatantView.play_callback`).
**Play again** or a second click on the same row replays it; **Repeat** replays it by itself; **Speed** goes from 0.1x to 2x.
Drag in the 3D view to turn the model, wheel to zoom. The stagger loop moment loops while it is selected.

**Refresh from files** runs `tools/pipeline.sh board` (through `wsl.exe` when Godot is the Windows build) and reloads
the list; if that cannot run, run the command in a terminal and press the button again. The workshop never writes the board.
Entrance, stagger loop, stagger recover, revive and victory are not in `board.json`; they come from the skin's `moments`
table (`SkinData.moments`), and assist and signature from the board's `other_moves`.

The order, the labels, the mark colours and every size are data: `content/presentation/workshop_look.tres`
(`game/content_types/workshop_look.gd`, checked by the validator). Code: `tools/viewer/workshop.gd` (screen),
`tools/viewer/workshop_board.gd` (reads the board, no nodes).

### Changing a clip and leaving notes

- **Swap a clip.** Under the moment list, "Clips for: <moment>" lists this character's own clips first, then other
  characters' clips of the same body type (`content/body_profiles/`), each labelled with its owner. Click a clip to
  preview it, then **Use this clip**. The workshop edits that one line in `content/skins/<id>.tres` (`moments`
  table, `move_anims` entry or the plain `anim_*` property) with a text patcher; nothing else in the file changes.
  Other characters' clips are listed greyed: they are not on this model until imported
  (`tools/anim/import_clip.sh`, `docs/pipeline/fit-body.md`). The game needs F9 or a restart to see the change.
- **Good / Something's wrong.** Two buttons under the model, with a text box for what is wrong (what and when).
  Both append to `pipeline/<character>/review.json` (moment, clip, verdict, note, time, status). A moment marked good
  gets a tick in the list, and changing its clip asks for a confirmation first.
- **Read the notes.** `tools/pipeline.sh notes` prints every open "wrong" entry across all characters in plain words
  (this is what `/route pipeline notes` works from). After fixing one, set its `status` to `done` in the file.
- **Capture options (agents).** `--swap=<clip>`, `--good=1`, `--note=<text>`, `--wrong=1` act as if clicked. They
  write only to a scratch copy under `user://workshop_scratch/` unless `--write` is also given.
- Wording, colours and sizes are in `workshop_look.tres`. Code: `tools/viewer/workshop_swap.gd` (the patcher, no
  nodes), `tools/viewer/workshop_review.gd` (review file rules), `tools/pipeline/notes.py` (the notes command).

For a picture without a window (agents): `CAPTURE_MIRROR=off tools/screenshot.sh out.png res://tools/viewer/workshop.tscn 100 --select=mydei_default:ultimate --speed=0.5`.
`CAPTURE_MIRROR=off` is needed because the capture mirror leaves out the `pipeline/` folder, so the board file would be missing.
At 30 frames a second, 100 frames is 3.3 seconds into the move; `--speed=0.5` stretches a move so the picture lands mid-move.
