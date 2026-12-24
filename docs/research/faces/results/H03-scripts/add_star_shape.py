"""Give the separate eye-light mesh a shape (blend shape) that shrinks it to its own centre.
  python add_star_shape.py <in.glb> <out.glb> [--mesh EyeStar] [--name Star_Small]
After it: eye-light size = 1 - weight. Weight 1 = gone, 0.4 = 60 %, 0 = as drawn, -0.25 = 125 %.
Writes a NEW file; never overwrites the input. Needs numpy only. One mesh may hold both eyes (split at x = 0)."""
import sys,json,struct,numpy as np
from glb import Glb
def main(a):
    src,dst=a[0],a[1]; opt=dict(zip(a[2::2],a[3::2])); mesh=opt.get('--mesh','EyeStar'); name=opt.get('--name','Star_Small')
    assert src!=dst,'write to a new file'
    g=Glb(src); j=g.j; nd=j['nodes'][g.name.index(mesh)]; m=j['meshes'][nd['mesh']]; n=struct.unpack_from('<I',g.d,12)[0]
    blob=bytearray(g.d[28+n:28+n+j['buffers'][0]['byteLength']])
    for pr in m['primitives']:
        p=g.acc(pr['attributes']['POSITION']).astype('f4'); d=np.zeros_like(p)
        for side in (p[:,0]>0,p[:,0]<=0):
            if side.any(): c=(p[side].min(0)+p[side].max(0))/2; d[side]=c-p[side]
        blob+=b'\0'*(-len(blob)%4); j['bufferViews'].append(dict(buffer=0,byteOffset=len(blob),byteLength=d.nbytes)); blob+=d.astype('<f4').tobytes()
        j['accessors'].append(dict(bufferView=len(j['bufferViews'])-1,componentType=5126,count=len(d),type='VEC3',min=d.min(0).tolist(),max=d.max(0).tolist()))
        pr.setdefault('targets',[]).append(dict(POSITION=len(j['accessors'])-1))
    m.setdefault('extras',{}).setdefault('targetNames',[]).append(name); m['weights']=m.get('weights',[])+[0]; nd.pop('weights',None)
    blob+=b'\0'*(-len(blob)%4); j['buffers'][0]['byteLength']=len(blob); js=json.dumps(j,separators=(',',':')).encode(); js+=b' '*(-len(js)%4)
    open(dst,'wb').write(struct.pack('<4sII',b'glTF',2,28+len(js)+len(blob))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(blob),b'BIN\0')+bytes(blob))
    print('OK',dst,'shape',name,'on',mesh)
if __name__=='__main__': main(sys.argv[1:])
