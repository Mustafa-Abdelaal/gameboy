# G02 scripts

Need numpy, opencv-python-headless and imageio-ffmpeg in a venv. Run with `python -I` from a work folder holding
`scripts/` (these files) and `dl/` (videos). Videos are not stored; the report lists their store pages.

- `steam.py <game name>...` lists a game's official trailers on Steam. `dl.py name:appid:movieid...` downloads them at 720p.
- `metrics.py dl/x.mp4` writes per-frame brightness and change numbers (needed by `overview.py`).
- `overview.py video out.jpg step` contact sheet; `strip.py video out.jpg start end [step]` frame strip; both use `sheet.py`.
- `patch.py name:first:last:x,y;x,y` camera shake as % of picture height, from fixed background patches.
