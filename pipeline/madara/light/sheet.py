"""Pictures out of films on one sheet, with the second written on each.
  uv run --quiet --no-project --with av --with pillow python pipeline/madara/light/sheet.py times <film> <out.png> <from> <to> <step> [columns] [width]
  ... sheet.py pair <our film> <their film> <out.png> "<title>,<our second>,<their second>" ..."""
import sys
import av
from PIL import Image, ImageDraw


def at(film, seconds, width):
    want, out = sorted(set(seconds)), {}
    with av.open(film) as f:
        n = 0
        for frame in f.decode(video=0):
            t = float(frame.time or 0.0)
            while n < len(want) and t >= want[n] - 0.004:
                img = frame.to_image()
                out[want[n]] = img.resize((width, width * img.height // img.width))
                n += 1
            if n == len(want):
                break
    return out


def note(img, text):
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, 8 + 7 * len(text), 14], fill="black")
    d.text((4, 2), text, fill="white")
    return img


if sys.argv[1] == "times":
    film, out = sys.argv[2:4]
    a, b, step = map(float, sys.argv[4:7])
    cols = int(sys.argv[7]) if len(sys.argv) > 7 else 6
    width = int(sys.argv[8]) if len(sys.argv) > 8 else 320
    times = [round(a + i * step, 4) for i in range(int(round((b - a) / step)) + 1)]
    pics = [note(p, "%.2f" % t) for t, p in at(film, times, width).items()]
    w, h = pics[0].size
    sheet = Image.new("RGB", (w * cols, h * -(-len(pics) // cols)))
    for i, p in enumerate(pics):
        sheet.paste(p, (i % cols * w, i // cols * h))
else:
    ours, theirs, out = sys.argv[2:5]
    rows = [r.rsplit(",", 2) for r in sys.argv[5:]]
    left, right = at(ours, [float(r[1]) for r in rows], 800), at(theirs, [float(r[2]) for r in rows], 800)
    sheet = Image.new("RGB", (1604, 454 * len(rows)))
    for i, (title, a, b) in enumerate(rows):
        sheet.paste(note(left[float(a)].resize((800, 450)), "OURS %s, %s s" % (title, a)), (0, i * 454))
        sheet.paste(note(right[float(b)].resize((800, 450)), "ANIME, %s s" % b), (804, i * 454))
sheet.save(out)
