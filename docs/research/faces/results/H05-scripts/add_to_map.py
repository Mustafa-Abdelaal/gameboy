"""Adds the baked clips to a copy of a character's face_shapes.json, for a build script that knows "tracks" (see the report, section 2.8).
python3 add_to_map.py pipeline/alice/face_shapes.json baked_alice.json out.json
Prints the names to add to eyes_shut in face_expressions.tres (clips that must not get a chance blink)."""
import json, sys
m=json.load(open(sys.argv[1])); b=json.load(open(sys.argv[2])); stop=[]
params=[p for v in m.get('params',{}).values() for p in v]
for n,c in b.items():
    for mesh,t in c['tracks'].items():
        if mesh not in m['meshes']: sys.exit(f'{n}: mesh {mesh} is not in the map')
        for s in t:
            if s.startswith('eye_shut') and s not in params: sys.exit(f'{n}: the map has no setting {s}')
    m['expressions'][n]={'length':c['length'],'tracks':c['tracks']}
    if not c['blink']: stop.append(n)
json.dump(m,open(sys.argv[3],'w'),indent=1); print(len(b),'clips added. eyes_shut:',json.dumps(stop))
