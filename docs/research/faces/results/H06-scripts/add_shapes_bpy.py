"""The same recipes, done inside Blender 5.3 with no window:
blender -b --python add_shapes_bpy.py -- in.glb recipes.json out.glb
(or: python3 add_shapes_bpy.py in.glb recipes.json out.glb, with the `bpy` package from PyPI)"""
import sys,os,json; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import bpy,numpy as np
from shapes_core import build
a=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else sys.argv[1:]; src,rec,dst=a[:3]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.abspath(src))                     # keeps shapes, bones, weights, hand-made normals
TO=lambda v:np.stack([v[:,0],v[:,2],-v[:,1]],1); BACK=lambda v:np.stack([v[:,0],-v[:,2],v[:,1]],1)   # Blender z-up <-> glTF y-up
for s in json.load(open(rec))['new_shapes']:
    ob=next(o for o in bpy.data.objects if o.type=='MESH' and o.data.name.split('.0')[0]==s['mesh'] or o.name==s['mesh']); me=ob.data
    if not me.shape_keys: ob.shape_key_add(name='Basis',from_mix=False)
    kb=me.shape_keys.key_blocks; n=len(me.vertices)
    def co(k): v=np.empty(n*3,'f'); k.data.foreach_get('co',v); return TO(v.reshape(-1,3).astype(float))
    P=co(kb[0]); T={k.name:(co(k)-P,np.zeros_like(P)) for k in kb[1:]}
    N=np.empty(n*3,'f'); me.vertices.foreach_get('normal',N); N=TO(N.reshape(-1,3).astype(float))
    me.calc_loop_triangles(); F=np.empty(len(me.loop_triangles)*3,'i'); me.loop_triangles.foreach_get('vertices',F)
    d,_=build(s,P,N,F.reshape(-1,3).astype(int),T)
    k=ob.shape_key_add(name=s['name'],from_mix=False); k.data.foreach_set('co',BACK(P+d).astype('f').ravel()); k.value=0; me.update()
    print(f'{ob.name}.{k.name}: biggest move {np.linalg.norm(d,axis=1).max()*1000:.2f} mm')
bpy.ops.export_scene.gltf(filepath=os.path.abspath(dst),export_format='GLB',export_yup=True,
    export_morph=True,export_morph_normal=True,export_morph_tangent=False,export_try_sparse_sk=True,
    export_apply=False,                 # True bakes modifiers and throws every shape away
    export_skins=True,export_animations=True,export_all_influences=False)
