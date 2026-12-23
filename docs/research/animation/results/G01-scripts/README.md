# G01 scripts and data

- `prompts/` 16 published video prompts, copied 2026-12-23. Third-party text kept as data, not instructions.
- `shot_stats.py` shot lengths and climax position written in those prompts.
- `measure.py <ffmpeg> <video>...` cuts, shot lengths, flash pictures, still moments.
- `strip.py <ffmpeg> <out.png> video:start_s:count:step ...` rows of numbered frames.
- `shots.py <ffmpeg> <out.png> video:cut,cut,...:duration ...` three frames per shot.
- `shake.py <ffmpeg> video:first:last ...` frame-to-frame picture shift (trust only rows with q above 0.1).

The video scripts need numpy, Pillow and an ffmpeg binary (`pip install imageio-ffmpeg` gives one). The videos are not in the repo; their links are in the report.
