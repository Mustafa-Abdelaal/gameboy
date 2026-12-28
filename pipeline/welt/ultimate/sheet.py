"""Contact sheets of a film, and two films side by side. Needs av and pillow:
uv run --quiet --no-project --with av --with pillow python sheet.py film <film> <out.png> <from> <to> <step> [columns] [width]
uv run ... sheet.py pair <ours> <theirs> <out.png> <ours_s:theirs_s> ...
Prints how much changes from picture to picture with `sheet.py motion <film> <step>`."""
import sys
import av
from PIL import Image, ImageChops, ImageDraw, ImageStat


def grab(path, times, width):
    out, want = [], list(times)
    with av.open(path) as box:
        stream = box.streams.video[0]
        for frame in box.decode(stream):
            t = float(frame.pts * stream.time_base)
            while want and t >= want[0] - 1e-4:
                img = frame.to_image()
                img = img.resize((width, round(img.height * width / img.width)))
                ImageDraw.Draw(img).text((4, 3), "%.2f" % want[0], fill=(255, 255, 0), stroke_width=2, stroke_fill=(0, 0, 0), font_size=max(14, width // 20))
                out.append(img)
                want.pop(0)
            if not want:
                break
    return out


def tile(images, columns):
    w, h = images[0].size
    page = Image.new("RGB", (w * columns, h * ((len(images) + columns - 1) // columns)))
    for i, img in enumerate(images):
        page.paste(img, (i % columns * w, i // columns * h))
    return page


kind = sys.argv[1]
if kind == "film":
    path, out, a, b, step = sys.argv[2], sys.argv[3], *map(float, sys.argv[4:7])
    columns = int(sys.argv[7]) if len(sys.argv) > 7 else 6
    width = int(sys.argv[8]) if len(sys.argv) > 8 else 320
    n = int((b - a) / step + 1e-6) + 1
    tile(grab(path, [a + i * step for i in range(n)], width), columns).save(out)
elif kind == "pair":
    ours, theirs, out = sys.argv[2:5]
    pairs = sorted(tuple(map(float, p.split(":"))) for p in sys.argv[5:])
    left = grab(ours, [p[0] for p in pairs], 480)
    order = sorted(range(len(pairs)), key=lambda i: pairs[i][1])
    got = grab(theirs, [pairs[i][1] for i in order], 480)
    right = {i: g for i, g in zip(order, got)}
    both = []
    for i, img in enumerate(left):
        other = right[i].resize(img.size)
        both += [img, other]
    tile(both, 4).save(out)
elif kind == "motion":
    path, step = sys.argv[2], float(sys.argv[3])
    last, t0 = None, -1.0
    with av.open(path) as box:
        stream = box.streams.video[0]
        for frame in box.decode(stream):
            t = float(frame.pts * stream.time_base)
            if t < t0 + step - 1e-4:
                continue
            t0 = t
            img = frame.to_image().resize((160, 90)).convert("L")
            light = ImageStat.Stat(img).mean[0]
            change = ImageStat.Stat(ImageChops.difference(img, last)).mean[0] if last else 0.0
            last = img
            print("%.2f light %5.1f change %5.1f %s" % (t, light, change, "#" * int(change)))
