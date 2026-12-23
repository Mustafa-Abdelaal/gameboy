"""List face blend shapes and face-like bones in every .glb under assets/characters.
Usage: python3 -I face_inventory.py <repo_root>"""
import json, struct, sys, os, re
root = sys.argv[1]
FACE_BONE = re.compile(r'eye|lid|brow|jaw|lip|mouth|cheek|tongue|teeth|tooth|pupil|mabuta|matsuge', re.I)
out = []
for dp, dn, fn in os.walk(os.path.join(root, 'assets', 'characters')):
    for f in sorted(fn):
        if not f.endswith('.glb'):
            continue
        p = os.path.join(dp, f)
        with open(p, 'rb') as h:
            magic, ver, length = struct.unpack('<III', h.read(12))
            clen, ctype = struct.unpack('<II', h.read(8))
            j = json.loads(h.read(clen))
        morphs = []
        for m in j.get('meshes', []):
            names = (m.get('extras') or {}).get('targetNames') or []
            if names:
                morphs.append((m.get('name', '?'), names))
            elif any('targets' in pr for pr in m.get('primitives', [])):
                n = max(len(pr.get('targets', [])) for pr in m['primitives'])
                morphs.append((m.get('name', '?'), ['<unnamed>'] * n))
        skin_joints = set()
        for s in j.get('skins', []):
            skin_joints.update(s.get('joints', []))
        nodes = j.get('nodes', [])
        bones = [nodes[i].get('name', '') for i in sorted(skin_joints)]
        face = [b for b in bones if FACE_BONE.search(b)]
        anims = len(j.get('animations', []))
        out.append({'file': os.path.relpath(p, root), 'bones': len(bones), 'face_bones': face,
                    'morph_meshes': [(n, len(t), t) for n, t in morphs], 'animations': anims})
json.dump(out, sys.stdout, indent=1)
