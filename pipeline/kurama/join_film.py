"""Joins f_*.jpg into an mp4 and a four-picture sheet: uv run --no-project --with av --with pillow python join_film.py <folder> <out.mp4> <sheet.png>"""
import av, glob, sys
from fractions import Fraction
from PIL import Image
src, dst, strip = sys.argv[1:4]
fs = sorted(glob.glob(src + "/f_*.jpg"))
with av.open(dst, "w", options={"movflags": "+faststart"}) as out:
    v = out.add_stream("libx264", rate=30, options={"crf": "22", "preset": "veryfast"})
    im = Image.open(fs[0]); w = 1280; h = im.height * w // im.width // 2 * 2
    v.codec_context.width, v.codec_context.height, v.codec_context.pix_fmt = w, h, "yuv420p"
    for i, f in enumerate(fs):
        fr = av.VideoFrame.from_image(Image.open(f).convert("RGB").resize((w, h), Image.LANCZOS)).reformat(format="yuv420p")
        fr.pts, fr.time_base = i, Fraction(1, 30)
        out.mux(v.encode(fr))
    out.mux(v.encode(None))
sheet = Image.new("RGB", (1920, 1080))
for k in range(4):
    sheet.paste(Image.open(fs[k * (len(fs) - 1) // 3]).convert("RGB").resize((960, 540)), (k % 2 * 960, k // 2 * 540))
sheet.save(strip); print(len(fs), w, h)
