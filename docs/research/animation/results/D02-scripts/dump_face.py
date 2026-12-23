"""Dump key times and values of chosen bones in a face library. python3 -I dump_face.py <res> <clip> <bone-substring>..."""
import sys, math
sys.path.insert(0, __file__.rsplit('/',1)[0])
import godot_res as g
a = g.animations(sys.argv[1]); clip = a[sys.argv[2]]
for typ, path, keys in g.tracks(clip):
    if not any(s in path for s in sys.argv[3:]): continue
    k = keys if isinstance(keys,(list,tuple)) else keys
    stride = 5 if typ=='position_3d' else (6 if typ=='rotation_3d' else 5)
    try: arr = list(k)
    except TypeError: arr = []
    if isinstance(k, dict): arr=list(k.get('values') or [])
    rows=[]
    for i in range(0, len(arr), stride):
        rows.append(tuple(round(v,4) for v in arr[i:i+stride]))
    print(typ, path, len(rows), 'keys')
    for r in rows[:30]: print('   ', r)
