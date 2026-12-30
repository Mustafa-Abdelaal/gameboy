"""Contact sheet and before/after film of a move. Started by tools/move_sheet.sh (read its head)."""
import json, pathlib, sys
from fractions import Fraction

import av
from PIL import Image, ImageDraw, ImageFont

CELL = (640, 360)
HALF = (960, 540)
COLUMNS = 4
# Beats of a timeline (content/presentation/timelines) that are the blow itself: the wind-up's peak is where the first one starts.
STRIKES = ("release", "strike", "swoop", "toss", "cut", "slash", "slashes", "cross", "wave", "swing", "quake", "excalibur", "lunge", "dash")


def font(size):
    for p in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", "/mnt/c/Windows/Fonts/arialbd.ttf"):
        if pathlib.Path(p).exists():
            return ImageFont.truetype(p, size)
    return ImageFont.load_default(size)


def moments(film):
    path = pathlib.Path(film).with_suffix(".moments.json")
    if not path.exists():
        sys.exit(f"move_sheet: {path} is missing (film with tools/move_video.sh --moments)")
    data = json.loads(path.read_text())
    if data["start"] < 0:
        sys.exit(f"move_sheet: the move never started in {film} (or it has no timeline)")
    return data


def frames(film):
    """Every picture of the film as (number, frame)."""
    with av.open(str(film)) as inp:
        for n, frame in enumerate(inp.decode(video=0)):
            yield n, frame


def key_moments(data):
    """(name, picture number) in order. Hit and end times were seen while filming; wind-up and peak come from the beats."""
    fps, start, hits = data["fps"], data["start"], data["hits"]
    end = data["end"] if data["end"] >= 0 else (hits[-1] if hits else start) + fps * 2
    first = hits[0] if hits else (start + end) // 2
    last = hits[-1] if hits else first
    per = fps / data["timeline_fps"]
    before = [round(first - (data["contact_frame"] - b) * per) for name, b, _ in data["beats"]
              if name in STRIKES and b <= data["contact_frame"]]
    peak = before[0] if before else first - round(0.2 * fps)
    peak = max(start + 1, min(peak, first - 1))
    out = [("wind-up", (start + peak) // 2), ("peak", peak)]
    out += [(f"hit {i + 1}" if len(hits) > 1 else "hit", n) for i, n in enumerate(hits[:4])]
    out += [("follow-through", min(last + round(0.3 * fps), end - 1)), ("last pose", end)]
    return out


def sheet(out, films):
    blocks = []
    for film in films:
        data = moments(film)
        keys = key_moments(data)
        wanted = {n for _, n in keys}
        got, newest = {}, None
        for n, frame in frames(film):
            if n in wanted:
                got[n] = frame.to_image().resize(CELL, Image.LANCZOS)
            newest = frame
            if n >= max(wanted):
                break
        newest = newest.to_image().resize(CELL, Image.LANCZOS)
        rows = (len(keys) + COLUMNS - 1) // COLUMNS
        block = Image.new("RGB", (CELL[0] * COLUMNS, CELL[1] * rows + 28), (18, 18, 22))
        d = ImageDraw.Draw(block)
        d.text((8, 6), pathlib.Path(film).stem, font=font(16), fill=(255, 255, 255))
        for i, (name, n) in enumerate(keys):
            x, y = CELL[0] * (i % COLUMNS), CELL[1] * (i // COLUMNS) + 28
            block.paste(got.get(n, newest), (x, y))
            text = f"{name}  {(n - data['start']) / data['fps']:.2f} s"
            d.rectangle((x, y, x + d.textlength(text, font=font(15)) + 12, y + 22), fill=(0, 0, 0))
            d.text((x + 6, y + 3), text, font=font(15), fill=(255, 230, 120))
            d.rectangle((x, y, x + CELL[0] - 1, y + CELL[1] - 1), outline=(18, 18, 22))
        blocks.append(block)
    page = Image.new("RGB", (blocks[0].width, sum(b.height for b in blocks)))
    y = 0
    for block in blocks:
        page.paste(block, (0, y))
        y += block.height
    page.save(out)
    print(f"move_sheet: saved {out}")


def timed(film, data):
    """The film from the move's start, as (seconds, picture at half size)."""
    for n, frame in frames(film):
        if n >= data["start"]:
            yield (n - data["start"]) / data["fps"], frame.to_image().resize(HALF, Image.LANCZOS)


def compare(before, after, out):
    da, db = moments(before), moments(after)
    fps = max(da["fps"], db["fps"])
    sides = [{"it": timed(f, d), "now": None, "next": None, "done": False} for f, d in ((before, da), (after, db))]
    for s in sides:
        s["next"] = next(s["it"], None)
        if s["next"] is None:
            sys.exit("move_sheet: a film ends before its move starts")
    with av.open(str(after)) as inp, av.open(str(out), "w", options={"movflags": "+faststart"}) as dst:
        video = dst.add_stream("libx264", rate=Fraction(fps), options={"crf": "22", "preset": "veryfast"})
        cc = video.codec_context
        cc.width, cc.height, cc.pix_fmt = HALF[0] * 2, HALF[1], "yuv420p"
        ain = inp.streams.audio[0] if inp.streams.audio else None
        audio = dst.add_stream("aac", rate=44100, layout="stereo") if ain else None
        n = 0
        while True:
            t = n / fps
            for s in sides:
                while s["next"] is not None and s["next"][0] <= t + 1e-6:
                    s["now"], s["next"] = s["next"][1], next(s["it"], None)
            if all(s["next"] is None for s in sides):
                break
            page = Image.new("RGB", (HALF[0] * 2, HALF[1]))
            d = ImageDraw.Draw(page)
            for i, (s, word) in enumerate(zip(sides, ("before", "after"))):
                page.paste(s["now"], (HALF[0] * i, 0))
                d.text((HALF[0] * i + 10, HALF[1] - 30), word, font=font(20), fill=(255, 230, 120), stroke_width=2, stroke_fill=(0, 0, 0))
            d.line((HALF[0], 0, HALF[0], HALF[1]), fill=(0, 0, 0), width=4)
            for packet in video.encode(av.VideoFrame.from_image(page)):
                dst.mux(packet)
            n += 1
        for packet in video.encode():
            dst.mux(packet)
        if audio:  # the sound of the film after, from the move's start
            resample = av.AudioResampler(format="fltp", layout="stereo", rate=44100)
            start, samples = db["start"] / db["fps"], 0
            for frame in inp.decode(ain):
                if float(frame.time or 0.0) < start:
                    continue
                for part in resample.resample(frame):
                    part.pts, part.time_base = samples, Fraction(1, 44100)
                    samples += part.samples
                    for packet in audio.encode(part):
                        dst.mux(packet)
            for packet in audio.encode():
                dst.mux(packet)
    print(f"move_sheet: saved {out} ({n} pictures at {fps} a second)")


if __name__ == "__main__":
    if len(sys.argv) >= 4 and sys.argv[1] == "sheet":
        sheet(sys.argv[2], sys.argv[3:])
    elif len(sys.argv) == 5 and sys.argv[1] == "compare":
        compare(*sys.argv[2:])
    else:
        sys.exit("usage: move_sheet.sh sheet <out.png> <film>... | compare <before> <after> <out.mp4>")
