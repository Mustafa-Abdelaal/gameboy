"""Size of each blend shape (morph target) in a .glb: how many vertices move, and how far up or down.
python3 -I morphs.py <glb> [mesh-name-substring]"""
import json, struct, sys, math
p = sys.argv[1]; want = sys.argv[2] if len(sys.argv) > 2 else ''
d = open(p,'rb').read(); clen = struct.unpack_from('<I', d, 12)[0]; j = json.loads(d[20:20+clen]); off = 20+clen+8
def acc(i):
    a = j['accessors'][i]
    if 'bufferView' in a:
        bv = j['bufferViews'][a['bufferView']]
        base = off + bv.get('byteOffset',0) + a.get('byteOffset',0); st = bv.get('byteStride', 12)
        out = [struct.unpack_from('<3f', d, base+k*st) for k in range(a['count'])]
    else:
        out = [(0.0,0.0,0.0)] * a['count']
    sp = a.get('sparse')
    if sp:  # sparse values replace the listed vertices (glTF 2.0, 3.6.2.3)
        ib = j['bufferViews'][sp['indices']['bufferView']]; vb = j['bufferViews'][sp['values']['bufferView']]
        ct = {5121:('B',1),5123:('H',2),5125:('I',4)}[sp['indices']['componentType']]
        ibase = off + ib.get('byteOffset',0) + sp['indices'].get('byteOffset',0)
        vbase = off + vb.get('byteOffset',0) + sp['values'].get('byteOffset',0)
        out = list(out)
        for k in range(sp['count']):
            idx = struct.unpack_from('<'+ct[0], d, ibase+k*ct[1])[0]
            out[idx] = struct.unpack_from('<3f', d, vbase+k*12)
    return out
for m in j['meshes']:
    if want and want not in m.get('name',''): continue
    names = (m.get('extras') or {}).get('targetNames', [])
    if not names: continue
    print('== mesh', m.get('name'))
    for ti, nm in enumerate(names):
        moved = 0; dys = []; mx = 0
        for pr in m['primitives']:
            if 'targets' not in pr or ti >= len(pr['targets']): continue
            for v in acc(pr['targets'][ti]['POSITION']):
                L = math.sqrt(v[0]**2+v[1]**2+v[2]**2)
                if L > 0.0005: moved += 1; dys.append(v[1]); mx = max(mx, L)
        if dys: print(f'  {nm:22} moved {moved:5}  max {1000*mx:6.1f} mm  dy min {1000*min(dys):6.1f} max {1000*max(dys):6.1f} mean {1000*sum(dys)/len(dys):6.1f}')
        else: print(f'  {nm:22} moved 0')
