# D06 scripts and data

Research scripts for `../D06-sound-and-voice-sync.md`. They only read files and print numbers; none of them changes the game. Run Python with `-I`. They need numpy.

## The tool to use: `sound_cues.py`

From the repo root:

```
python3 -I docs/research/animation/results/D06-scripts/sound_cues.py saber Ani_Skill01
python3 -I docs/research/animation/results/D06-scripts/sound_cues.py saber Ani_Skill02 --heavy
python3 -I docs/research/animation/results/D06-scripts/sound_cues.py <char> <clip> --mark 0.67 --whoosh assets/audio/sfx/swoosh/swing_light_a.wav
```

It reads the clip with D05's reader (`../D05-scripts/fk.py`), the hit mark from `content/clip_marks/<char>.tres` (or `--mark`), and the whoosh files (default `assets/audio/sfx/swoosh/swing_light_*`, or `swing_heavy_*` with `--heavy`). It prints the clip frame (60 a second) and timeline frame (30 a second, 0 = contact) to start the shout, the whoosh (so its loudest point lands on the weapon hand's top speed), the impact, the light and heavy grunts and each step. A whoosh file longer than 40 frames to its loudest point is treated as a baked whole-move sound that must start on clip frame 0.

## Other scripts

- `sound_shape.py file.wav ...`: length, start, loudest 10 ms and strong onsets of sound files, in 60-a-second frames.
- `tbgd_d06.py <tbgd_root> <D05 tbgd_d05_compact.json> <out.json>`: joins Star Rail's animation sound events with the damage steps of the same move and prints the tables quoted in the report. Get the data with a sparse clone, as in `../D05-scripts/README.md`, adding `/Config/AudioConfig.json`. Read at commit `9e0b4bdad9cb742669d712f1b89569db39614746`.
- `repo_chars.py <audio.json> <D05 compact json>`: Star Rail's sound events for the heroes and the Horned Legion Fighter whose clips are in the repo, in clip frames from the repo's clip lengths.

## Data

- `data/tbgd_d06_audio_compact.json`: per Star Rail avatar and monster file, the sound and voice events (normalized time, event name) of attack, ready, hit, death, stagger, revive and appear states.
- `data/tbgd_d06_out.txt`, `data/repo_chars_out.txt`, `data/sound_shape_out.txt`, `data/sound_cues_out.txt`: the outputs quoted in the report.
