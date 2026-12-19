"""Print the sound event names a hero's ultimate effect prefabs play.
  python3 -I tools/hsr/ult_audio_names.py <hero> <empty out dir>
The names are the strings inside each prefab's MonoEffectPluginAudio (Raw export). Feed them to
tools/hsr_audio/resolve_event.py to get the .wem files."""
import collections, glob, os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import export_effects as x

def main():
    hero, out = sys.argv[1], os.path.abspath(sys.argv[2])
    blocks = collections.defaultdict(set)
    for e in x.move_entries(hero, ["skill03"]):
        c = e["container"]
        if "eff_prefab/" in c and c.endswith(".prefab") and "_lod" not in c:
            blocks[e["block"]].add(c)
    names = set()
    for i, (block, containers) in enumerate(sorted(blocks.items())):
        o = os.path.join(out, str(i))
        os.makedirs(o)
        with x.allow_duplicates():  # several prefabs each have an object with this one name
            x.cli(block, o, ["MonoBehaviour"], x.exact(sorted(containers)), "Raw", "ByType")
        for f in glob.glob(os.path.join(o, "MonoBehaviour", "MonoEffectPluginAudio*.dat")):
            with open(f, "rb") as fh:
                names |= {m.group().decode() for m in re.finditer(rb"[A-Za-z][A-Za-z0-9_]{5,}", fh.read())}
    print(*sorted(names), sep="\n")

if __name__ == "__main__":
    main()
