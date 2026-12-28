# Sound and silence

For filling `N` rows: `N | -142 | sound name | what it is`. Frames are 60 a second; 0 = the hit.

| Sound | Start | On the card |
|---|---|---|
| world goes quiet as the stage darkens | first frame | nothing to write: it comes with `stage dark` |
| short hum or shimmer | with the light change | N row |
| shout or line | first 3 frames of the big body move, never after the hit | N row |
| finger snap, stamp, click | on that exact frame | N row |
| rising sound | ends 8 before 0 | N row |
| **silence** | -8 to 0: nothing new starts | - |
| swing or fall | its loudest point lands at the fastest moment: start 5 to 7 before it (light), 14 to 16 (heavy) | N row |
| **impact** | 0; loudest in the first frame, no quiet lead-in | N row |
| rubble, glass, paper | 6 to 10 | N row |
| long tail | from the impact file, 60 or more | - |
| world comes back | with the light | by itself |

- Allowed error: 2 frames early, 7 frames late. The player hears early sound sooner than late sound.
- One impact sound at 0, not three that start together. Layers belong inside one mixed file.
- Slow motion never slows sound.

## Find the frame and the file

1. Names the game knows are in `content/audio/audio.tres` and `content/audio/sounds/<hero>.tres`. Only those work in `name`:
   `grep -ho '&"[a-z0-9_]*"' content/audio/audio.tres content/audio/sounds/*.tres | sed 's/.*://' | sort -u`
2. The name is not in that list: `card` says FAIL. Report the wish; never put in another sound.
   A hero with no sounds of his own: the general names in [form-lists](../../animate-moves/references/form-lists.md), under `N`.
3. How long is the quiet start of a file? From the repo root:
   `python3 -I docs/research/animation/results/D06-scripts/sound_shape.py <file.wav>`. Start the N row that much earlier.

The N row at frame 0 is the hit sound. Without one the words in the C row's sound field choose it.
Two N rows for the same moment sound like an echo, unless they are meant as layers (a stamp, and glass 6 frames later).
