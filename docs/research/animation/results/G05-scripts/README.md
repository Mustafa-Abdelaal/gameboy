Files behind `../G05-anime-fight-direction.md`.

- `templates.py`: the ten one-hit templates as data and the rule checker. `python3 templates.py [--tables]`.
- `sheet.py`: tiles a video's frames with time stamps, for reading shots by eye.
- `shots.py`: the hand-read shot boundaries and sizes of the 15 sequences. `measure.py <folder of shots.py>` (needs `clips/`, OpenCV, numpy) snaps cuts to frames and measures camera motion; its output is `measured.txt`.
