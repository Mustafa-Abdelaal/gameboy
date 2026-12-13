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
