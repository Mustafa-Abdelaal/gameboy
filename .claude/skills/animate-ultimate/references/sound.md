# Sound and silence

Opened by step 10. Frames are 60 a second; 0 = the hit.

| Sound | Start | Cue |
|---|---|---|
| world goes quiet as the stage darkens | first frame | nothing to write: the `takeover` cue lowers the music. No takeover: `duck`, `name = &"on"` |
| short hum or shimmer | with the light change | `sfx` |
| shout or line | first 3 frames of the big body move, never after the hit | `sfx` |
| finger snap, stamp, click | on that exact frame | `sfx` |
| rising sound | ends 8 before 0 | `sfx` |
| **silence** | -8 to 0: nothing new starts | - |
| swing or fall | its loudest point lands at the fastest moment: start 5 to 7 before it (light), 14 to 16 (heavy) | `sfx` |
| **impact** | 0; loudest in the first frame, no quiet lead-in | `sfx` |
| rubble, glass, paper | 6 to 10 | `sfx` |
| long tail | from the impact file, 60 or more | - |
| world comes back | with the light | by itself after a takeover; else `duck`, `name = &"off"` |

- Allowed error: 2 frames early, 7 frames late. The player hears early sound sooner than late sound.
- Every `duck` `on` has an `off`.
- One impact sound at 0, not three that start together. Layers belong inside one mixed file.
- Slow motion never slows sound.

## Find the frame and the file

1. Names the game knows are in `content/audio/audio.tres`. Only those work in `name`:
   `grep -o '&"[a-z0-9_]*"' content/audio/audio.tres | sort -u`
2. The sound on the card has a B row with the name. The name is not in that list: stop, report the wish.
3. How long is the lead-in of a file? From the repo root:
   `python3 -I docs/research/animation/results/D06-scripts/sound_shape.py <file.wav>`
4. After wiring: `python3 -I docs/research/animation/results/F05-scripts/sync_check.py <id>_ultimate`

A cue looks like this (see [wiring](wiring.md) for the rest):

```
kind = &"sfx"
frame = 0
scope = 1
name = &"ult_hit"
```

Without a `name`, `sfx` plays the skin's `move_hit_sounds` line, and a `swing` cue plays `move_swing_sounds`.
Write only one of the two for the same moment: two copies sound like an echo.
