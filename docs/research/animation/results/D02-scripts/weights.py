"""Count vertices skinned to bones matching a pattern, per mesh. python3 -I weights.py <glb> <regex>"""
import json, struct, sys, re
from collections import Counter
p, pat = sys.argv[1], re.compile(sys.argv[2], re.I)
d = open(p,'rb').read()
clen = struct.unpack_from('<I', d, 12)[0]; j = json.loads(d[20:20+clen])
bin_off = 20+clen+8
CT = {5121:('B',1),5123:('H',2),5126:('f',4)}
def acc(i):
    a = j['accessors'][i]; bv = j['bufferViews'][a['bufferView']]
    fmt, sz = CT[a['componentType']]; n = {'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
    stride = bv.get('byteStride', sz*n); base = bin_off + bv.get('byteOffset',0) + a.get('byteOffset',0)
    return [struct.unpack_from('<%d%s'%(n,fmt), d, base+k*stride) for k in range(a['count'])]
nodes = j['nodes']
for ni, node in enumerate(nodes):
    if 'mesh' not in node or 'skin' not in node: continue
    joints = j['skins'][node['skin']]['joints']; m = j['meshes'][node['mesh']]
    c = Counter()
    for pr in m['primitives']:
        at = pr['attributes']
        if 'JOINTS_0' not in at: continue
        J = acc(at['JOINTS_0']); W = acc(at['WEIGHTS_0'])
        for jj, ww in zip(J, W):
            for k in range(4):
                if ww[k] > 0.01:
                    nm = nodes[joints[jj[k]]].get('name','')
                    if pat.search(nm): c[nm] += 1
    if c: print(m.get('name'), dict(sorted(c.items())))
