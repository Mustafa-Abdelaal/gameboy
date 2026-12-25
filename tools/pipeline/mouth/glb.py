import json,struct,numpy as np
CT={5120:'i1',5121:'u1',5122:'<i2',5123:'<u2',5125:'<u4',5126:'<f4'}; NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
class G:
    def __init__(s,p):
        d=open(p,'rb').read(); n=struct.unpack_from('<I',d,12)[0]; s.j=json.loads(d[20:20+n]); s.b=d[28+n:]
    def acc(s,i):
        a=s.j['accessors'][i]; t=np.dtype(CT[a['componentType']]); c=NC[a['type']]; n=a['count']
        if 'bufferView' in a:
            v=s.j['bufferViews'][a['bufferView']]; o=v.get('byteOffset',0)+a.get('byteOffset',0); st=v.get('byteStride',t.itemsize*c)
            r=np.ndarray((n,c),t,s.b,o,(st,t.itemsize)).copy()
        else: r=np.zeros((n,c),t)
        if 'sparse' in a:
            sp=a['sparse']; k=sp['count']
            def rd(e,t,c):
                v=s.j['bufferViews'][e['bufferView']]; return np.frombuffer(s.b,t,k*c,v.get('byteOffset',0)+e.get('byteOffset',0)).reshape(k,c)
            r[rd(sp['indices'],np.dtype(CT[sp['indices']['componentType']]),1)[:,0]]=rd(sp['values'],t,c)
        return r
    def mesh(s,name,surfaces=(0,)):
        """one mesh as plain arrays; several surfaces are glued one after another, AT says where each begins and ends"""
        m=next((m for m in s.j['meshes'] if m['name']==name),None)
        if m is None: raise SystemExit(f'no mesh {name}. File has: {[x["name"] for x in s.j["meshes"]]}')
        names=m.get('extras',{}).get('targetNames',[]); L=[]; at={}; n=0
        for k in surfaces:
            p=m['primitives'][k]; o={a:s.acc(v) for a,v in p['attributes'].items()}; c=len(o['POSITION']); o['F']=s.acc(p['indices']).reshape(-1,3).astype(int)+n
            for q,t in zip(names,p.get('targets',[])): o['P/'+q]=s.acc(t['POSITION']); o['N/'+q]=s.acc(t['NORMAL']) if 'NORMAL' in t else np.zeros((c,3),'f4')
            at[k]=slice(n,n+c); n+=c; L.append(o)
        o={k:np.concatenate([x[k] for x in L]) for k in L[0] if all(k in x for x in L)}; o['T']={q:(o.pop('P/'+q),o.pop('N/'+q)) for q in names if 'P/'+q in o}; o['AT']=at; return o
