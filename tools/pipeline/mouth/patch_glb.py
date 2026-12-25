"""Add face shapes to a .glb without opening Blender. Everything already in the file stays byte for byte the same.
python3 patch_glb.py in.glb recipes.json out.glb [Face]      needs: numpy
The optional last word is a mesh whose ink-width mask (second vertex colour) should become readable in Godot"""
import sys,json,struct,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import numpy as np; from glb import G; from shapes_core import build
def patch(src,recipes,dst,mask=None,ink=None):
    g=G(src); j=g.j; b=bytearray(g.b[:j['buffers'][0]['byteLength']]); b+=b'\0'*(-len(b)%4)
    def view(a): 
        o=len(b); b.extend(a.tobytes()); b.extend(b'\0'*(-len(b)%4)); j['bufferViews'].append({'buffer':0,'byteOffset':o,'byteLength':a.nbytes}); return len(j['bufferViews'])-1
    def acc(d,bounds):
        d=d.astype('<f4'); i=np.flatnonzero(np.abs(d).max(1)>1e-7).astype('<u2' if len(d)<65536 else '<u4'); a={'componentType':5126,'count':len(d),'type':'VEC3'}
        if bounds: a['min'],a['max']=d.min(0).tolist(),d.max(0).tolist()
        if len(i)*(12+i.itemsize)<d.nbytes and len(i): a['sparse']={'count':len(i),'indices':{'bufferView':view(i),'componentType':5123 if i.itemsize==2 else 5125},'values':{'bufferView':view(d[i])}}
        elif len(i): a['bufferView']=view(d)
        j['accessors'].append(a); return len(j['accessors'])-1
    def ink_mask(mesh):
        """Godot reads only the first vertex colour. These models keep the artist's ink width in the ALPHA of the second one
        (0 = no ink: teeth, tongue, inside of the mouth; 0.5 = full ink). Make the first colour point at the second."""
        at=next(m for m in j['meshes'] if m['name']==mesh)['primitives'][0]['attributes']; c0,c1=(g.acc(at[k]) if k in at else None for k in('COLOR_0','COLOR_1'))
        if c1 is None: raise SystemExit(f'{mesh} has no second vertex colour; paint a mask instead')
        if c0 is not None and (c0!=c0[0]).any(): raise SystemExit(f'{mesh}: the first vertex colour holds something. Not replacing it.')
        at['COLOR_0']=at['COLOR_1']; print(f'{mesh}: ink width now comes from the alpha of COLOR_0; {(c1[:,3]==0).sum()} of {len(c1)} vertices get none')
    if mask: ink_mask(mask)
    for s in recipes:
        m=next((m for m in j['meshes'] if m['name']==s['mesh']),None)
        if m is None: raise SystemExit(f'no mesh {s["mesh"]}. File has: {[m["name"] for m in j["meshes"]]}')
        pr=s.get('surfaces',[0]); 
        if len(m['primitives'])>1 and 'surfaces' not in s: raise SystemExit(f'{s["mesh"]} has {len(m["primitives"])} surfaces; say which ones the shape moves with "surfaces":[..]')
        names=m.setdefault('extras',{}).setdefault('targetNames',[])
        if s['name'] in names: raise SystemExit(f'{s["name"]} is already in {s["mesh"]}')
        o=G.mesh(g,s['mesh'],pr) if s['mesh'] not in done else done[s['mesh']]; done[s['mesh']]=o
        T={k:(d.astype(float),n.astype(float) if n is not None else np.zeros_like(d,float)) for k,(d,n) in o['T'].items()}
        d,n=build(s,o['POSITION'].astype(float),o['NORMAL'].astype(float),o['F'].astype(int),T)
        
        for k,p in enumerate(m['primitives']):       # every surface of a mesh must list the same shapes; untouched ones get all zeros
            c=g.j['accessors'][p['attributes']['POSITION']]['count']; q=o['AT'].get(k); z=np.zeros((c,3)); p.setdefault('targets',[]).append({'POSITION':acc(d[q] if q else z,True),'NORMAL':acc(n[q] if q else z,False)})
        names.append(s['name']); o['T'][s['name']]=(d,n)
        if 'weights' in m: m['weights'].append(0.0)
        for nd in j['nodes']:
            if nd.get('mesh') is not None and j['meshes'][nd['mesh']] is m and 'weights' in nd: nd['weights'].append(0.0)
        # animation channels on "weights" would need one extra value per key; refuse instead of writing a broken file
        ids={k for k,nd in enumerate(j['nodes']) if nd.get('mesh') is not None and j['meshes'][nd['mesh']] is m}
        if any(c['target'].get('node') in ids and c['target']['path']=='weights' for a in j.get('animations',[]) for c in a['channels']): raise SystemExit('this file animates shapes itself; use add_shapes_bpy.py')
        print(f'{s["mesh"]}.{s["name"]}: biggest move {np.linalg.norm(d,axis=1).max()*1000:.2f} mm')
    if ink:                                       # write a new first vertex colour: white, ink width in the alpha
        at=next(m for m in j['meshes'] if m['name']==ink[0])['primitives'][0]['attributes']
        if 'COLOR_0' in at and (lambda c:(c!=c[0]).any())(g.acc(at['COLOR_0'])): raise SystemExit(f'{ink[0]}: the first vertex colour holds something. Not replacing it.')
        c=np.full((len(ink[1]),4),255,'u1'); c[:,3]=np.round(ink[1]*255); j['accessors'].append({'bufferView':view(c),'componentType':5121,'normalized':True,'count':len(c),'type':'VEC4'}); at['COLOR_0']=len(j['accessors'])-1
    j['buffers'][0]['byteLength']=len(b); t=json.dumps(j,separators=(',',':'),ensure_ascii=False).encode(); t+=b' '*(-len(t)%4)
    with open(dst,'wb') as f: f.write(struct.pack('<III',0x46546C67,2,28+len(t)+len(b))+struct.pack('<II',len(t),0x4E4F534A)+t+struct.pack('<II',len(b),0x004E4942)+b)
done={}
if __name__=='__main__': patch(sys.argv[1],json.load(open(sys.argv[2]))['new_shapes'],sys.argv[3],*sys.argv[4:5])
