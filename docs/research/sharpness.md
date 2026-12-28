# Why the game looked low resolution (27 December 2026)

**Short answer:** the game was being played in a small window. It was remembered as 1280 x 720, which is
44% of the dots of the owner's 1920 x 1080 screen. The characters' pictures are not shrunk or blurred by us.
Now the window opens as big as fits, thin edges are smoother, and films are saved at higher quality.

Measured on the owner's PC (RTX 2060 graphics card, 1920 x 1080 screen, Windows scaling 100%).

## The causes, biggest first

### 1. The window was 1280 x 720 (fixed)

- The save file held "1280 x 720, picked by the player". So the game skipped its normal rule, which is
  "open as big as fits".
- It may never have been a real choice. The size list in Options showed "1280 x 720" whenever the window had a
  size that was not in the list, and closing Options saved whatever size the window had.
- `project.godot` also opened the game at 1280 x 720 when played from the editor (F5), and there the editor
  decides the size.
- The picture is always drawn at the window's real size (nothing is stretched), so fewer dots simply means less
  detail: at 1280 x 720 a fighter who is 300 dots tall in full screen is only 200 dots tall.

What changed: the game opens at 1760 x 990 and then grows to the biggest window that fits (about 1779 x 1001 on
this screen, 86% of the dots). The old remembered size is ignored once. A size picked in Options from now on is
kept. Options shows the size really in use, and a size set by the editor is no longer saved as a choice.

**Only full screen gives all the dots.** Options, "Full screen". Playing with F5 inside the editor's Game tab is
always smaller, because the picture must fit in that tab. To judge looks, use `tools/godot.sh run` and full screen.

### 2. Jagged edges inside the picture (fixed, cheap)

The game had one kind of edge smoothing (MSAA, which only smooths the outline of a 3D shape). It misses edges
that are painted inside a shape: the toon shadow lines, the bright rim light on hair, cut-out effect shapes.
A second kind, SMAA (it looks at the finished picture and softens stair steps), is now on as well.

### 3. Small things far away (fixed for weapons; bigger step is a question for the owner)

- Nine weapon pictures had no smaller copies for use at a distance (these copies are called mipmaps), so they
  could flicker and look rough when small. They have them now: Archer's bow, spiral sword, gears and field swords,
  the twin blades, Gram, Excalibur, Caliburn and Caladbolg. In a still picture the difference is hardly visible (see
  the weapons pair below); any gain is in movement, which was not measured.
- Drawing the 3D picture at 150% and shrinking it makes far fighters clearly cleaner, but it roughly doubles the
  graphics card's work. Not switched on. See the question below.

### 4. The films and picture strips we show (partly fixed)

- Films are 1920 x 1080, 30 pictures a second, but were saved at 75% quality, which smears fine lines. Now 92%.
- The strips with many moments on one sheet (`tools/move_strip.sh`, `tools/capture_clip.sh`) show each moment
  only 480 dots wide, a quarter of the real width. They are for checking timing. Never judge sharpness from them;
  use `tools/screenshot.sh` or `tools/move_frames.sh` (full size).

### 5. Some source pictures are small (cannot be fixed by a setting)

- Madara's body picture is only 256 x 256, and the original download is the same size. Welt's are 1024 x 1024 and
  Archer's up to 4096 x 2048. Close-ups of Madara stay soft until someone paints or enlarges a better picture.
- Welt's effect pictures are mostly 64 to 512 dots, the same size as in the original game's files. Importing
  shrank none of them.
- Those effect pictures have no smaller copies for distance either. Left alone on purpose: they are drawn large, where
  the copies do nothing, and pictures that repeat can show a thin seam line with them.

## What was checked and is not a cause

Windows scaling (100%), 3D drawing size (100%), camera blur (there is none), glow (bright spots only), import size
limits (none), simpler shapes at a distance (no visible difference when switched off), and sharper pictures at
flat angles (16x instead of 4x: no visible difference).

## What each setting costs

Graphics card time for one picture at 1920 x 1080, same frozen moment. At 60 pictures a second there is room for 16.7 ms.

| Setting | Welt heavy | Archer heavy | Madara heavy | Extra video memory |
|---|---|---|---|---|
| Before (MSAA 4x) | 2.43 ms | 2.38 ms | 2.66 ms | 0 |
| **+ SMAA (now on)** | 2.72 ms | 2.59 ms | 2.89 ms | 38 MB |
| MSAA 8x instead of 4x | 2.66 ms | 2.60 ms | 3.10 ms | 128 MB |
| 3D drawn at 125% | 3.51 ms | 3.40 ms | 3.60 ms | 120 MB |
| 3D drawn at 150% | 4.79 ms | 4.63 ms | 4.81 ms | 260 MB |
| 3D drawn at 200% | 8.07 ms | 7.76 ms | 7.82 ms | 610 MB |

These are single fighters in the rehearsal room; a full battle costs more.

Measured again with everything switched on (SMAA and the weapon copies): Welt 2.70 ms, Archer 2.53 ms, Madara
3.02 ms, about 57 MB more video memory than before. Archer's ultimate, at four moments: 1.8 to 1.9 ms before,
2.0 to 2.2 ms after, about 80 MB more.

**After joining this branch, every folder imports the nine weapon pictures again.** It took 12 seconds here and
about 1 GB of memory.

## The pictures

In `reports/morning/2026-12-28/`, each as `sharpness_<name>_before.png` and `_after.png` (1920 x 1080, same moment)
and `sharpness_<name>_crop.png` (a piece at 100%, before on the left, after on the right).

| Name | What it shows |
|---|---|
| `window` | Before: a real 1280 x 720 picture, stretched to 1920 x 1080 so both are the same size. After: real full screen. The new window (1779 x 1001) lies between the two |
| `edges_welt`, `edges_archer`, `edges_madara` | Without and with SMAA, both at 1920 x 1080. Look at hair, coat lines and rim light |
| `weapons` | Archer's sword field. Almost no difference in a still; the sparks and rays are random in every run |
| `question150` | For the question below: 100% and 150%, both with SMAA |

## Question for the owner

**Should the 3D picture be drawn at 150% and shrunk to the screen?** Far fighters, thin lines and grass get cleaner.
It costs about 2 to 2.5 ms more per picture and 260 MB of video memory on this PC. That fits here, but a weaker PC
would feel it. My pick: yes, as a "Sharper picture" switch in Options. Without an answer it stays off.
With SMAA also on it measured 5.4 to 5.7 ms in the heaviest moments.
The line to add in `project.godot`, under `[rendering]`: `scaling_3d/scale=1.5`.

## Madara's fire: why it looks coarse (nothing changed here)

For whoever works on the fire. Biggest first:

1. **Hard cut edges.** `madara_fire_wall`, `_jet` and `_card.gdshader` (in `game/battle/`) throw away whole dots with
   `discard`, so every flame edge is a staircase, and MSAA cannot smooth it. Fade the last dot or two instead: an
   `ALPHA` edge as wide as `fwidth()` of the cut value, or `alpha_to_coverage`. SMAA, now on, hides part of it.
2. **Few flat colours and no fine detail inside.** `fire()` in `madara_fire_common.gdshaderinc` picks one flat colour
   per petal. Add a second, finer layer of petals or small streaks inside the big ones.
3. **One picture stretched over a huge wall.** `assets/effects/madara/fire_petals.png` is 1024 x 1024 over a wall of
   44 x 20 metres (`content/presentation/madara_fire_tsunami.tres`). That is about 34 picture dots a metre where
   the screen shows about 44, so it is enlarged. Use 2048 x 2048, or repeat it more often.
4. **Coordinates snapped to a grid.** The same include rounds positions to 1024 steps and reads `petal_roots` without
   blending (`filter_nearest`). If the petals picture grows, that 1024 must grow with it.
5. `fire_smoke.png` is 1024 x 512 over 17 x 8.5 metres: soft, which is fine for smoke.
