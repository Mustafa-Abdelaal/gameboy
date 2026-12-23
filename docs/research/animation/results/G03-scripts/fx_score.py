"""Score captured stills of ONE effect. Standard library only. Run: python3 -I fx_score.py FRAMES --bg PLATE

FRAMES  folder of PNGs of the effect, sampled every 2 frames at 60 fps, names sort in time order.
--bg    the same view WITHOUT the effect: one PNG, or a folder with one PNG per frame.
--mask  optional PNG, white where a fighter's body is (to measure how much the effect hides it).
--down  keep every Nth pixel (default 3).
--selftest OUTDIR  make one good and one bad fake effect and score both.
Every pass/fail limit below is a starting guess, not a measured standard.
"""
import argparse, os, struct, sys, zlib

LIMITS = {
    "near_white_max": 0.25,   # share of effect pixels that are blown to white (from peak frame on)
    "pale_max": 0.55,         # share that is bright but colourless
    "hard_edge_min": 0.35,    # share of outline pixels with a crisp step (peak frame)
    "steps_min": 2,           # separate brightness bands at the peak
    "peak_by": 0.35,          # peak must come in the first 35% of the effect's life
    "straight_edge_max": 0.5, # longest dead-straight hard edge / effect width (square quad)
    "body_washed_max": 0.30,  # share of body pixels changed strongly
}


def read_png(path):
    data = open(path, "rb").read()
    assert data[:8] == b"\x89PNG\r\n\x1a\n", path + " is not a PNG"
    pos, idat = 8, b""
    while pos < len(data):
        n, kind = struct.unpack(">I4s", data[pos:pos + 8])
        body = data[pos + 8:pos + 8 + n]
        if kind == b"IHDR":
            w, h, depth, ctype, _, _, inter = struct.unpack(">IIBBBBB", body)
            assert depth == 8 and ctype in (2, 6) and inter == 0, "need 8-bit RGB or RGBA, not interlaced"
            ch = 3 if ctype == 2 else 4
        elif kind == b"IDAT":
            idat += body
        pos += 12 + n
    raw, stride = zlib.decompress(idat), w * ch
    rows, prev = [], bytearray(stride)
    for y in range(h):
        f = raw[y * (stride + 1)]
        line = bytearray(raw[y * (stride + 1) + 1:(y + 1) * (stride + 1)])
        if f == 1:
            for i in range(ch, stride):
                line[i] = (line[i] + line[i - ch]) & 255
        elif f == 2:
            line = bytearray((a + b) & 255 for a, b in zip(line, prev))
        elif f == 3:
            for i in range(stride):
                line[i] = (line[i] + (((line[i - ch] if i >= ch else 0) + prev[i]) >> 1)) & 255
        elif f == 4:
            for i in range(stride):
                a = line[i - ch] if i >= ch else 0
                b, c = prev[i], prev[i - ch] if i >= ch else 0
                p = a + b - c
                pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
                line[i] = (line[i] + (a if pa <= pb and pa <= pc else b if pb <= pc else c)) & 255
        rows.append(line)
        prev = line
    return w, h, ch, rows


def load(path, down):
    w, h, ch, rows = read_png(path)
    return [[tuple(rows[y][x * ch:x * ch + 3]) for x in range(0, w, down)] for y in range(0, h, down)]


def lum(p):
    return (0.2126 * p[0] + 0.7152 * p[1] + 0.0722 * p[2]) / 255.0


def measure(img, bg, body):
    H, W = len(img), len(img[0])
    diff = [[max(abs(a - b) for a, b in zip(img[y][x], bg[y][x])) / 255.0 for x in range(W)] for y in range(H)]
    pts = [(x, y) for y in range(H) for x in range(W) if diff[y][x] > 0.05]
    m = {"cover": len(pts) / (W * H), "energy": sum(diff[y][x] for x, y in pts), "pts": set(pts)}
    if body:
        b = [(x, y) for y in range(H) for x in range(W) if body[y][x][0] > 127]
        m["body_washed"] = sum(diff[y][x] > 0.35 for x, y in b) / max(1, len(b))
    if len(pts) < 20:
        return m
    n = len(pts)
    white = pale = sat = 0
    hist = [0] * 32
    for x, y in pts:
        p = img[y][x]
        hi, lo = max(p), min(p)
        s = (hi - lo) / hi if hi else 0
        white += lo >= 240
        pale += hi >= 217 and s < 0.12
        sat += s >= 0.35
        hist[min(31, int(lum(p) * 32))] += 1
    m.update(near_white=white / n, pale=pale / n, saturated=sat / n)
    sm = [(hist[max(0, i - 1)] + 2 * hist[i] + hist[min(31, i + 1)]) / 4 / n for i in range(32)]
    m["steps"] = sum(1 for i in range(32) if sm[i] >= 0.02 and sm[i] > (sm[i - 1] if i else -1)
                     and sm[i] >= (sm[i + 1] if i < 31 else -1))
    edge = [(x, y) for x, y in pts if any(not (0 <= a < W and 0 <= b < H) or diff[b][a] <= 0.05
            for a, b in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)))]
    hard = {(x, y) for x, y in edge if max(diff[b][a] for b in range(max(0, y - 2), min(H, y + 3))
                                           for a in range(max(0, x - 2), min(W, x + 3))) >= 0.25}
    m["hard_edge"] = len(hard) / max(1, len(edge))
    xs, ys = [p[0] for p in pts], [p[1] for p in pts]
    x0, x1, y0, y1 = min(xs), max(xs), min(ys), max(ys)
    bw, bh = x1 - x0 + 1, y1 - y0 + 1
    longest = 0.0
    for swap, size in ((False, bw), (True, bh)):
        pset = {(y, x) for x, y in hard} if swap else hard
        for x, y in pset:
            if (x - 1, y) not in pset:
                k = 1
                while (x + k, y) in pset:
                    k += 1
                if k >= 20:
                    longest = max(longest, k / size)
    m["straight_edge"] = longest
    m["shape"] = {(i, j) for i in range(24) for j in range(24) if (x0 + i * bw // 24, y0 + j * bh // 24) in m["pts"]}
    return m


def score(frames, bg, mask, down):
    names = sorted(f for f in os.listdir(frames) if f.lower().endswith(".png"))
    plates = sorted(f for f in os.listdir(bg) if f.lower().endswith(".png")) if os.path.isdir(bg) else None
    body = load(mask, down) if mask else None
    one = None if plates else load(bg, down)
    ms = [measure(load(os.path.join(frames, f), down),
                  load(os.path.join(bg, plates[i]), down) if plates else one, body) for i, f in enumerate(names)]
    print("frame cover energy change white pale  sat steps hard straight" + (" body" if body else ""))
    prev = None
    for i, m in enumerate(ms):
        union = m["pts"] | (prev["pts"] if prev else set())
        m["change"] = len(m["pts"] ^ prev["pts"]) / len(union) if prev and union else 0.0
        row = f"{i:5d} {m['cover']:5.3f} {m['energy']:6.0f} {m['change']:6.2f}"
        for k in ("near_white", "pale", "saturated"):
            row += f" {m.get(k, 0):4.2f}"
        row += f" {m.get('steps', 0):5d} {m.get('hard_edge', 0):4.2f} {m.get('straight_edge', 0):8.2f}"
        if body:
            row += f" {m['body_washed']:4.2f}"
        print(row)
        prev = m
    live = [i for i, m in enumerate(ms) if m["cover"] > 0.001]
    if not live:
        print("FAIL nothing visible")
        return
    peak = max(range(len(ms)), key=lambda i: ms[i]["energy"])
    first, last = live[0], live[-1]
    share = (peak - first) / max(1, last - first)
    pk, fails = ms[peak], []
    print(f"first {first} peak {peak} last {last}: rise {peak - first} samples, fall {last - peak} samples")
    after = [ms[i] for i in live if i >= peak]
    if share > LIMITS["peak_by"]:
        fails.append(f"slow peak (at {share:.0%} of life; aim for the first {LIMITS['peak_by']:.0%})")
    if last == len(ms) - 1:
        fails.append("still visible on the last frame: capture longer")
    if pk.get("near_white", 0) > LIMITS["near_white_max"]:
        fails.append(f"blown to white ({pk['near_white']:.0%} of the effect)")
    if pk.get("pale", 0) > LIMITS["pale_max"]:
        fails.append(f"washed out, no colour ({pk['pale']:.0%})")
    if pk.get("hard_edge", 0) < LIMITS["hard_edge_min"]:
        fails.append(f"soft blob (only {pk.get('hard_edge', 0):.0%} of the outline is crisp)")
    if pk.get("steps", 0) < LIMITS["steps_min"]:
        fails.append("one flat brightness: needs a core and a darker edge")
    if max(m.get("straight_edge", 0) for m in ms) > LIMITS["straight_edge_max"]:
        fails.append("long straight hard edge: a square quad is showing")
    dim = [m for m in after if m["energy"] < 0.4 * pk["energy"]]
    if dim and dim[0]["cover"] > 0.8 * pk["cover"]:
        fails.append("dies by fading only: the shape never shrinks or breaks up")
    grow = [(a, b) for a, b in zip(ms, ms[1:]) if "shape" in a and "shape" in b and b["cover"] > a["cover"] * 1.08]
    if len(grow) >= 2:
        same = sum(len(a["shape"] & b["shape"]) / max(1, len(a["shape"] | b["shape"])) > 0.92 for a, b in grow)
        if same / len(grow) >= 0.7:
            fails.append("grows by scaling only: the outline never changes shape")
    if body and max(m["body_washed"] for m in ms[peak + 3:] or [pk]) > LIMITS["body_washed_max"]:
        fails.append("still hiding the body 3 samples after the peak")
    print("\n".join("FAIL " + f for f in fails) if fails else "PASS all checks")


def write_png(path, px):
    h, w = len(px), len(px[0])
    raw = b"".join(b"\x00" + bytes(c for p in row for c in p) for row in px)
    chunk = lambda k, d: struct.pack(">I", len(d)) + k + d + struct.pack(">I", zlib.crc32(k + d))
    open(path, "wb").write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
                           + chunk(b"IDAT", zlib.compress(raw)) + chunk(b"IEND", b""))


def selftest(out):
    import math, random
    random.seed(3)
    W, H, BG = 240, 160, (30, 34, 44)
    noise = [[random.random() for _ in range(W // 6 + 1)] for _ in range(H // 6 + 1)]
    for name in ("good", "bad"):
        os.makedirs(os.path.join(out, name), exist_ok=True)
        for t in range(10):
            img = [[BG] * W for _ in range(H)]
            for y in range(H):
                for x in range(W):
                    dx, dy = x - 120, y - 80
                    d, ang = math.hypot(dx, dy), math.atan2(dy, dx)
                    if name == "good" and t < 8:
                        r = [30, 55, 66, 70, 72, 73, 74, 75][t]
                        sweep = min(1.0, (t + 1) / 3)
                        a = (ang + 2.4) / 3.6
                        if 0 <= a <= sweep:
                            thick = r * 0.45 * math.sin(math.pi * a / max(sweep, 1e-6)) ** 0.7
                            k = (r - d) / thick if thick > 0 else -1
                            eaten = max(0, t - 2) / 5.5
                            if 0 <= k <= 1 and noise[y // 6][x // 6] >= eaten:
                                img[y][x] = (255, 250, 235) if k < 0.2 else (90, 200, 235) if k < 0.6 else (20, 90, 160)
                    if name == "bad":
                        r = 10 + t * 9
                        a = math.exp(-(d / r) ** 2 * 2.5) * (1 - t / 10) * 1.6
                        img[y][x] = tuple(min(255, int(c + 255 * a)) for c in BG)
            write_png(os.path.join(out, name, f"f{t:02d}.png"), img)
    write_png(os.path.join(out, "bg.png"), [[BG] * W for _ in range(H)])
    for name in ("good", "bad"):
        print("=====", name)
        score(os.path.join(out, name), os.path.join(out, "bg.png"), None, 1)


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("frames", nargs="?")
    ap.add_argument("--bg")
    ap.add_argument("--mask")
    ap.add_argument("--down", type=int, default=3)
    ap.add_argument("--selftest")
    a = ap.parse_args()
    if a.selftest:
        selftest(a.selftest)
    elif a.frames and a.bg:
        score(a.frames, a.bg, a.mask, a.down)
    else:
        ap.print_help()
        sys.exit(2)
