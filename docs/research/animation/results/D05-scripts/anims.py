import sys; sys.path.insert(0, __import__('os').path.dirname(__file__))
import gdres
def library(path):
    d=gdres.load(path); byidx={}
    anims={}
    for i,(pth,t,props) in enumerate(d['res']):
        byidx[i]=(pth,t,props)
    lib=[x for x in d['res'] if x[1]=='AnimationLibrary'][-1][2]['_data']
    for name,ref in lib.items():
        props=byidx[ref.path][2] if isinstance(ref,gdres.SubRef) else None
        if props is None: continue
        tracks=[]; i=0
        while 'tracks/%d/type'%i in props:
            g=lambda k: props.get('tracks/%d/%s'%(i,k))
            tracks.append(dict(type=g('type'),path=g('path'),keys=g('keys'),interp=g('interp')))
            i+=1
        anims[name]=dict(length=props.get('length',1.0),loop=props.get('loop_mode',0),tracks=tracks,props=props)
    return anims
if __name__=='__main__':
    a=library(sys.argv[1])
    for n,v in list(a.items())[:40]:
        types={}
        for t in v['tracks']: types[t['type']]=types.get(t['type'],0)+1
        print(n, round(v['length'],3), types)
    n=list(a)[0]; t=a[n]['tracks'][0]
    print(t['type'],t['path'],t['interp'],type(t['keys']), (t['keys'][:14] if not isinstance(t['keys'],dict) else list(t['keys'])))
