"""Add small face bones with soft weights by script (Blender 5.3, no window).
blender -b --python add_bone_bpy.py -- in.glb bones.json out.glb
bones.json: {"new_bones":[{"name":"LipCorner_L","mesh":"Face","parent":"Bip001 Head","at":[0.0137,1.5405,0.1227],"radius":[0.014,0.010,0.02],"strength":1.0}]}
Places are in the .glb's own metres: +y up, +z out of the face, +x the character's left."""
import sys,os,json; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import bpy,numpy as np; from mathutils import Vector
from shapes_core import smooth
a=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else sys.argv[1:]
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=os.path.abspath(a[0]))
arm=next(o for o in bpy.data.objects if o.type=='ARMATURE')
for b in json.load(open(a[1]))['new_bones']:
    x,y,z=b['at']; w=Vector((x,-z,y)); ob=next(o for o in bpy.data.objects if o.type=='MESH' and (o.name==b['mesh'] or o.data.name==b['mesh']))
    bpy.context.view_layer.objects.active=arm; bpy.ops.object.mode_set(mode='EDIT'); e=arm.data.edit_bones
    if b['parent'] not in e: raise SystemExit(f'no bone {b["parent"]}')
    n=e.new(b['name']); n.head=arm.matrix_world.inverted()@w; n.tail=n.head+Vector((0,0,.01)); n.parent=e[b['parent']]; n.use_deform=True; bpy.ops.object.mode_set(mode='OBJECT')
    g=ob.vertex_groups.new(name=b['name']); M=ob.matrix_world; r=np.array(b['radius'],float); done=0
    for v in ob.data.vertices:
        p=M@v.co; q=np.array([p.x-x,p.z-y,-p.y-z])/r; k=float(smooth(1-np.linalg.norm(q)))*b.get('strength',1)
        if k<=.001: continue
        old=sorted(((e.group,e.weight) for e in v.groups),key=lambda t:-t[1]); 
        for i,(gi,wt) in enumerate(old): ob.vertex_groups[gi].add([v.index],wt*(1-k) if i<3 else 0,'REPLACE')       # keep at most 4 bones per vertex
        s=sum(wt for _,wt in old[:3])*(1-k); t=s+k
        for gi,wt in old[:3]: ob.vertex_groups[gi].add([v.index],wt*(1-k)/t,'REPLACE')
        g.add([v.index],k/t,'REPLACE'); done+=1
    print(b['name'],'moves',done,'vertices')
bpy.ops.export_scene.gltf(filepath=os.path.abspath(a[2]),export_format='GLB',export_morph=True,export_morph_normal=True,export_apply=False,export_skins=True)
