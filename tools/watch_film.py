"""Shrinks films and lets Gemini (a Google model that can watch video, free) judge them. Started by tools/watch_film.sh.

  tools/watch_film.sh shrink <film.avi> <out.mp4> [--width 960]
      A small MP4 (about a tenth of the size or less), sound included. For the morning page and for uploads.

  tools/watch_film.sh ask --ours <film> [--reference <film>] --about "<what the move is meant to be>" --out <answer.md>
      [--ours-from S --ours-to S] [--ref-from S --ref-to S]   only that part of a film, in seconds
      [--question "<extra question>"]   on top of the standard list
      [--fps 12]     pictures a second the model looks at (its own default is 1, useless for movement; 24 at most)
      [--model id]   try this model first, then the others

  tools/watch_film.sh listen --about "<what these sounds are for>" --out <answer.md> <sound or film> [more, up to 20]
      Describes each sound (what it is, clean or not, cheap beep or real game sound, which spoken words and language) and ranks them.

Every picture gets its film name and a clock in seconds, so the times in the answer can be trusted and looked up.
The free limit is about 20 questions a day PER MODEL, for everybody together: ask at the end of a run, not after every try.
Exit 0: answer saved. Exit 3: every model was busy or used up for today (go on without it and say so).
The answer is an opinion: look at the pictures at the times it names before changing anything.
"""
import argparse, base64, datetime, fcntl, io, json, os, pathlib, sys, tempfile, time, urllib.error, urllib.request
from fractions import Fraction

import av
from PIL import Image, ImageDraw, ImageFont

MODELS = ["gemini-4-hydrogen", "gemini-3.8-flash", "gemini-3.7-flash", "gemini-3.6-flash", "gemini-3.5-flash", "gemini-3-flash-preview"]
LOG = pathlib.Path.home() / ".local/state/gameboy/watch_film.jsonl"
ENDPOINT = "https://generativelanguage.googleapis.com/v1beta/models/{}:generateContent"

RUBRIC = """You are an animation director reviewing one attack from a 3D anime turn-based game (the bar is Honkai: Star Rail).
{films}
What the move is meant to be: {about}

A clock (seconds) is printed in the top left corner of every picture. Give every time from that clock, to 0.1 s.
Judge movement from picture to picture, not single stills. Report only what you can see or hear; write "not sure" where you are not sure.
Do not praise and do not guess at how it was built. Answer in plain English, in exactly these parts:

1. BEATS. A table of ours, shot by shot: from, to, what happens, camera (still / drifts / pushes / pans / cuts).{ref_beats}
2. DEAD TIME. Every stretch of 0.3 s or more where body, camera and effects all nearly stand still.
3. CUTS. For each cut: does it happen at a peak of movement or light, or on a dead or dark picture? What carries over it?
4. CAUSE AND EFFECT. Wind-up, release, travel, contact, reaction of the target, aftermath: for each, the time, or MISSING.
5. WEIGHT. Body before and after the blow, recoil, freeze at contact, camera kick, the target's reaction, dust or light on the surroundings.
6. SOUND. What is heard at the big moments, and what is missing, thin or electronic-sounding.
7. THE FIVE CHANGES that would help most, strongest first. Each: the time, what is wrong, what exactly to do instead, for how long.
8. SCORES from 0 to 10{score_ref}: flow between shots, movement inside shots, weight, readability, match with the intended move.
{extra}"""


def open_font(size):
    for p in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", "/mnt/c/Windows/Fonts/arialbd.ttf"):
        if os.path.exists(p):
            return ImageFont.truetype(p, size)
    return ImageFont.load_default(size)


def shrink(src, dst, width=960, label=None, start=0.0, end=None, crf=26):
    """Writes src (or its part from start to end) as H.264/AAC. With a label, prints it and a clock on every picture."""
    with av.open(str(src)) as inp, av.open(str(dst), "w", options={"movflags": "+faststart"}) as out:
        vin = inp.streams.video[0]
        ain = inp.streams.audio[0] if inp.streams.audio else None
        rate = Fraction(vin.average_rate or 30).limit_denominator(1001)
        w = min(width, vin.codec_context.width) // 2 * 2
        h = round(vin.codec_context.height * w / vin.codec_context.width) // 2 * 2
        vout = out.add_stream("libx264", rate=rate, options={"crf": str(crf), "preset": "veryfast"})
        cc = vout.codec_context
        cc.width, cc.height, cc.pix_fmt = w, h, "yuv420p"
        aout = out.add_stream("aac", rate=44100, layout="stereo") if ain else None
        res = av.AudioResampler(format="fltp", layout="stereo", rate=44100) if ain else None
        font = open_font(max(14, h // 22)) if label else None
        n = 0
        samples = 0
        for frame in inp.decode(*([vin, ain] if ain else [vin])):
            t = float(frame.time or 0.0)
            if t < start - 1e-6 or (end is not None and t >= end):
                continue
            if isinstance(frame, av.VideoFrame):
                if label:
                    img = frame.to_image().resize((w, h), Image.LANCZOS)
                    d = ImageDraw.Draw(img)
                    text = f"{label} {t:05.2f}"
                    box = d.textbbox((8, 6), text, font=font)
                    d.rectangle((0, 0, box[2] + 8, box[3] + 6), fill=(0, 0, 0))
                    d.text((8, 6), text, fill=(255, 255, 0), font=font)
                    new = av.VideoFrame.from_image(img)
                else:
                    new = frame.reformat(width=w, height=h, format="yuv420p")
                new.pts, new.time_base = n, 1 / rate
                n += 1
                out.mux(vout.encode(new))
            else:
                frame.pts = None
                for a in res.resample(frame):
                    a.pts, a.time_base = samples, Fraction(1, 44100)
                    samples += a.samples
                    out.mux(aout.encode(a))
        out.mux(vout.encode(None))
        if aout:
            out.mux(aout.encode(None))
    if n == 0:
        raise SystemExit(f"watch_film: no pictures between {start} and {end} in {src}")
    return n / float(rate)


def log(entry):
    LOG.parent.mkdir(parents=True, exist_ok=True)
    with open(LOG, "a") as f:
        fcntl.flock(f, fcntl.LOCK_EX)
        f.write(json.dumps({"ts": datetime.datetime.now().isoformat(timespec="seconds"), **entry}) + "\n")


LISTEN = """You are a sound designer for a 3D anime turn-based game (the bar is Honkai: Star Rail). The sounds are for: {about}
Each sound comes right after its file name. Answer with one table row per sound: file name | what you hear, in plain words | length and where the
main hit lies | sounds like a real game's sound, or a cheap electronic beep, or noise | speech: language and words, or none | music or other sounds
baked in | good for this purpose, 0 to 10. Then name the best three for the purpose and say why. Write "not sure" where you are not sure."""


def to_mp3(src):
    """The sound of a file as MP3 bytes (Gemini takes it, and it is small)."""
    buf = io.BytesIO()
    with av.open(str(src)) as inp, av.open(buf, "w", format="mp3") as out:
        s = out.add_stream("libmp3lame", rate=44100, layout="mono")
        res = av.AudioResampler(format=s.codec_context.format or "fltp", layout="mono", rate=44100)
        n = 0
        for frame in inp.decode(audio=0):
            frame.pts = None
            for a in res.resample(frame):
                a.pts, a.time_base = n, Fraction(1, 44100)
                n += a.samples
                out.mux(s.encode(a))
        out.mux(s.encode(None))
    return buf.getvalue()


def ask(models, parts, key):
    body = {"contents": [{"role": "user", "parts": parts}], "generationConfig": {"temperature": 0.2, "maxOutputTokens": 16000}}
    data = json.dumps(body).encode()
    for model in models:
        t0 = time.time()
        req = urllib.request.Request(ENDPOINT.format(model), data, {"Content-Type": "application/json", "x-goog-api-key": key})
        try:
            with urllib.request.urlopen(req, timeout=300) as r:
                d = json.load(r)
            cand = (d.get("candidates") or [{}])[0]
            text = "".join(p.get("text", "") for p in cand.get("content", {}).get("parts", []) if not p.get("thought"))
            use = d.get("usageMetadata", {})
            log({"model": model, "ok": bool(text), "secs": round(time.time() - t0), "in": use.get("promptTokenCount"), "end": cand.get("finishReason")})
            if text:
                return model, text, use
            print(f"watch_film: {model} gave an empty answer ({cand.get('finishReason')}), next model", file=sys.stderr)
        except urllib.error.HTTPError as e:
            msg = e.read().decode(errors="replace")
            log({"model": model, "ok": False, "http": e.code, "secs": round(time.time() - t0)})
            print(f"watch_film: {model}: HTTP {e.code} {' '.join(msg.split())[:300]}", file=sys.stderr)
            if e.code == 400 and "API key" in msg:
                raise SystemExit("watch_film: the key was refused")
        except (urllib.error.URLError, TimeoutError) as e:
            log({"model": model, "ok": False, "error": str(e)[:80], "secs": round(time.time() - t0)})
            print(f"watch_film: {model}: {e}", file=sys.stderr)
    return None


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = p.add_subparsers(dest="cmd", required=True)
    s = sub.add_parser("shrink")
    s.add_argument("src"); s.add_argument("dst"); s.add_argument("--width", type=int, default=960)
    a = sub.add_parser("ask")
    a.add_argument("--ours", required=True); a.add_argument("--reference"); a.add_argument("--about", required=True); a.add_argument("--out", required=True)
    for n in ("ours", "ref"):
        a.add_argument(f"--{n}-from", type=float, default=0.0); a.add_argument(f"--{n}-to", type=float)
    a.add_argument("--question", default=""); a.add_argument("--fps", type=float, default=12); a.add_argument("--model")
    l = sub.add_parser("listen")
    l.add_argument("sounds", nargs="+"); l.add_argument("--about", required=True); l.add_argument("--out", required=True); l.add_argument("--model")
    o = p.parse_args()
    if o.cmd == "shrink":
        secs = shrink(o.src, o.dst, o.width)
        print(f"{o.dst}: {secs:.1f} s, {os.path.getsize(o.dst) / 1e6:.1f} MB (was {os.path.getsize(o.src) / 1e6:.1f} MB)")
        return 0
    key = os.environ.get("GEMINI_API_KEY")
    if not key:
        raise SystemExit("watch_film: no GEMINI_API_KEY in ~/.config/offload/keys.env")
    if o.cmd == "listen":
        if len(o.sounds) > 20:
            raise SystemExit("watch_film: at most 20 sounds in one question")
        parts = []
        for f in o.sounds:
            parts += [{"text": f"Sound {pathlib.Path(f).name}:"}, {"inline_data": {"mime_type": "audio/mp3", "data": base64.b64encode(to_mp3(f)).decode()}}]
        return save(o, parts + [{"text": LISTEN.format(about=o.about)}], key, f"sounds: {', '.join(o.sounds)}")
    films = [("OURS", o.ours, o.ours_from, o.ours_to)] + ([("REFERENCE", o.reference, o.ref_from, o.ref_to)] if o.reference else [])
    parts = []
    with tempfile.TemporaryDirectory() as tmp:
        for name, path, t0, t1 in films:
            small = f"{tmp}/{name}.mp4"
            shrink(path, small, 768, name, t0, t1, crf=25)
            raw = open(small, "rb").read()
            if len(raw) > 9_000_000:
                shrink(path, small, 640, name, t0, t1, crf=32)
                raw = open(small, "rb").read()
            parts.append({"text": f"Film {name}:"})
            parts.append({"inline_data": {"mime_type": "video/mp4", "data": base64.b64encode(raw).decode()},
                          "media_processing": "STATIC", "video_metadata": {"fps": min(24, o.fps)}})
    has = bool(o.reference)
    parts.append({"text": RUBRIC.format(
        films="Film OURS is our move. Film REFERENCE is how it should look and feel; compare against it all the way." if has else "Film OURS is our move. There is no reference film.",
        about=o.about, ref_beats=" Then the same table for REFERENCE." if has else "", score_ref=", ours and REFERENCE side by side" if has else "",
        extra=f"9. ALSO ANSWER: {o.question}" if o.question else "")})
    return save(o, parts, key, f"{o.fps:g} pictures a second, ours: {o.ours}, reference: {o.reference or 'none'}")


def save(o, parts, key, what):
    order = [o.model] * bool(o.model) + [m for m in MODELS if m != o.model]
    got = ask(order, parts, key)
    if not got:  # mostly 'high demand', which passes: one more round
        time.sleep(60)
        got = ask(order, parts, key)
    if not got:
        print("watch_film: no model answered. Go on without it and say so in the report.", file=sys.stderr)
        return 3
    model, text, use = got
    out = pathlib.Path(o.out); out.parent.mkdir(parents=True, exist_ok=True)
    head = f"<!-- {model}, {datetime.date.today()}, {what} -->\n"
    out.write_text(head + text + "\n")
    print(f"{out}: answer from {model}, {use.get('promptTokenCount')} tokens in")
    return 0


if __name__ == "__main__":
    sys.exit(main())
