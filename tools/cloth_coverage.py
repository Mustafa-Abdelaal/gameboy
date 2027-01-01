#!/usr/bin/env python3
"""Which heroes have cloth, hair or accessory bones that nothing moves? Reads the model files only, no Godot.

Usage: python3 -I tools/cloth_coverage.py [hero ...] [--md FILE]
For every hero (content/characters/) it takes the default skin, its model (.glb) and its cloth settings (skirt_physics), and lists
the chains of bones that look like cloth, hair or a strap and have no physics. "sticks out" means the model itself holds the
part up or sideways, so without physics it looks frozen in the air (Joseph's scarf). Setting physics up: pipeline/<hero>/cloth.json
and tools/pipeline/cloth_setup.py.
"""
import glob, json, math, os, re, struct, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WORDS = re.compile(r"skirt|belt|pendant|ribbon|hair|cloak|cape|cloth|coat|sleeve|scarf|muffler|mantle|headband|hachimaki|haori|hakama|tail|sash"
                   r"|armer|strap|collar|dress|feather|wing|chain|tassel|braid|pony|jacket|rope|wear|^option_\d+$", re.I)
NOT_CLOTH = re.compile(r"sholdarmer|eye|brow|finger|ear_|^OPTION_(0\d|[5-9]\d|\d{3})$", re.I)  # plates fixed to the shoulder, faces, Gintoki's scooter and hair tufts
MIN_LENGTH = 0.1  # metres; shorter ends are not worth springs


class Model:
    def __init__(self, path):
        with open(path, "rb") as f:
            f.read(12)
            size, _ = struct.unpack("<II", f.read(8))
            self.data = json.loads(f.read(size))
        self.nodes = self.data["nodes"]
        self.parent = {c: i for i, n in enumerate(self.nodes) for c in n.get("children", [])}
        self.joints = {j for s in self.data.get("skins", []) for j in s["joints"]}

    def matrix(self, i):
        n = self.nodes[i]
        if "matrix" in n:
            m = [[n["matrix"][c * 4 + r] for c in range(4)] for r in range(4)]
        else:
            x, y, z, w = n.get("rotation", [0, 0, 0, 1])
            s, t = n.get("scale", [1, 1, 1]), n.get("translation", [0, 0, 0])
            r = [[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                 [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                 [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]
            m = [[r[a][b] * s[b] for b in range(3)] + [t[a]] for a in range(3)] + [[0, 0, 0, 1]]
        if i in self.parent:
            p = self.matrix(self.parent[i])
            m = [[sum(p[a][k] * m[k][b] for k in range(4)) for b in range(4)] for a in range(4)]
        return m

    def place(self, i):
        m = self.matrix(i)
        return [m[0][3], m[1][3], m[2][3]]

    def kids(self, i):
        return [k for k in self.nodes[i].get("children", []) if k in self.joints]


def read(path):
    return open(path, encoding="utf-8").read() if os.path.exists(path) else ""


def external(text, pattern):
    """The path of the ext_resource that the line matching `pattern` points to."""
    m = re.search(pattern + r' = ExtResource\("([^"]+)"\)', text)
    line = m and re.search(r'\[ext_resource [^\n]*id="%s"\]' % re.escape(m.group(1)), text)
    found = line and re.search(r'path="res://([^"]+)"', line.group(0))
    return found.group(1) if found else ""


def look(hero):
    skin_file = external(read(os.path.join(ROOT, "content/characters/%s.tres" % hero)), "default_skin")
    skin = read(os.path.join(ROOT, skin_file)) if skin_file else ""
    scene, cloth = external(skin, "model_scene"), external(skin, "skirt_physics")
    model_file = scene if scene.endswith(".glb") else next(iter(re.findall(r'path="res://([^"]+\.glb)"', read(os.path.join(ROOT, scene)))), "") if scene else ""
    if not model_file:
        return {"hero": hero, "note": "no .glb model found (%s)" % (scene or "no skin"), "set": 0, "missing": []}
    g = Model(os.path.join(ROOT, model_file))
    roots = set(re.findall(r'"root": &"([^"]+)"', read(os.path.join(ROOT, cloth)) if cloth else ""))
    missing = []

    def walk(i, done):
        name = g.nodes[i].get("name", "")
        if name in roots:
            return
        if not done and WORDS.search(name) and not NOT_CLOTH.search(name):
            chain = [i]
            while len(g.kids(chain[-1])) == 1 and g.nodes[g.kids(chain[-1])[0]].get("name") not in roots:
                chain.append(g.kids(chain[-1])[0])
            a, b = g.place(chain[0]), g.place(chain[-1])
            size = math.dist(a, b)
            if len(chain) > 1 and size >= MIN_LENGTH:
                missing.append((name, len(chain), size, b[1] - a[1] > -0.5 * size))
                done = True
        for k in g.kids(i):
            walk(k, done)

    for i in sorted(g.joints):
        if g.parent.get(i) not in g.joints:
            walk(i, False)
    return {"hero": hero, "note": "" if cloth else "no cloth settings", "set": len(roots), "missing": missing, "bones": len(g.joints)}


def main():
    args = sys.argv[1:]
    out = args[args.index("--md") + 1] if "--md" in args else ""
    heroes = [a for a in args if not a.startswith("--") and a != out]
    heroes = heroes or sorted(os.path.basename(f)[:-5] for f in glob.glob(os.path.join(ROOT, "content/characters/*.tres")))
    lines = ["| Hero | Chains with physics | Chains without (bones, length) |", "|---|---|---|"]
    for hero in heroes:
        r = look(hero)
        parts = ["`%s` (%d, %.2f m%s)" % (n, k, s, ", sticks out" if up else "") for n, k, s, up in r["missing"]]
        lines.append("| %s | %s | %s |" % (hero, r["set"] or "none", "; ".join(parts) or (r["note"] if "glb" in r["note"] else "nothing found")))
    table = "\n".join(lines)
    print(table)
    if out:
        text = read(out)
        begin, end = "<!-- table: tools/cloth_coverage.py -->", "<!-- end of table -->"
        block = "%s\n%s\n%s" % (begin, table, end)
        text = re.sub(re.escape(begin) + ".*?" + re.escape(end), lambda _: block, text, flags=re.S) if begin in text else text + block + "\n"
        open(out, "w", encoding="utf-8").write(text)


if __name__ == "__main__":
    main()
