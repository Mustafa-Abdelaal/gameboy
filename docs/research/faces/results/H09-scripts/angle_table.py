"""prints the table of angle_sweep.py results:  angle_table.py out/ang*.json"""
import json, sys
d = [r for p in sys.argv[1:] for r in json.load(open(p))]
f = next(r for r in d if r["yaw"] == 0 and r["pitch"] == 0)
K = ["eye_L", "eye_R", "mouth_L", "mouth_R"]
print("size = pixels drawn next to straight on without hair; hid = % covered by hair or hat; signal = pixels an expression changes next to straight on, mean of 8")
print("yaw pit | size eyeL eyeR mouL mouR | hid% eyeL eyeR brwL brwR mouL mouR | signal mouth eyes brows all")
def row(r):
    s, b = r["shown"], r["bare"]
    size = [s[k] / f["bare"][k] for k in K]
    hid = [100 * (1 - s[k] / b[k]) if b[k] > 5 else 999 for k in ("eye_L", "eye_R", "brow_L", "brow_R", "mouth_L", "mouth_R")]
    m = []
    for part in ("mouth", "eyes", "brows"):
        e = [e for e in f["signal"] if f["signal"][e][part] > 30]
        m.append(sum(r["signal"][x][part] / f["signal"][x][part] for x in e) / len(e))
    al = sum(sum(r["signal"][e].values()) / sum(f["signal"][e].values()) for e in f["signal"]) / len(f["signal"])
    print("%4d %3d | " % (r["yaw"], r["pitch"]) + " ".join("%.2f" % x for x in size) + " | " + " ".join("%4.0f" % x for x in hid) + " | " + " ".join("%.2f" % x for x in m + [al]))
for r in sorted((r for r in d if r["pitch"] == 0), key=lambda r: r["yaw"]): row(r)
for y in (0, -30, 30):
    print()
    for r in sorted((r for r in d if r["yaw"] == y), key=lambda r: r["pitch"]): row(r)
