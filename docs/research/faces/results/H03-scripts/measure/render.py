"""Render Alice's eyes in Blender (bpy, Cycles CPU, flat emission). render.py <jobs.json> <outdir>
job: {name, shapes:{Face_Eye:{..},Brow:{..},Face:{..}}, L:[yaw,pitch], R:[yaw,pitch], scale:[star,pupil], shut:0/1, cam:'eyes'|'face'|'leftEye'}"""
import bpy,sys,json,math
from mathutils import Matrix,Vector,Quaternion
jobs=json.load(open(sys.argv[1])); out=sys.argv[2]
A='/root/w/repo/assets/characters/alice/'
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=A+'alice.glb')
sc=bpy.context.scene; arm=[o for o in sc.objects if o.type=='ARMATURE'][0]
arm.animation_data_clear()
keep={'Face','Face_Eye','Brow','Pupil','EyeStar','Bang'}
ob={o.name:o for o in sc.objects if o.type=='MESH'}
for n,o in ob.items():
    if n not in keep: o.hide_render=True
def mat(name,img,clip=False):
    m=bpy.data.materials.new(name); m.use_nodes=True; t=m.node_tree; t.nodes.clear()
    i=t.nodes.new('ShaderNodeTexImage'); i.image=bpy.data.images.load(A+img); i.image.alpha_mode='CHANNEL_PACKED'
    e=t.nodes.new('ShaderNodeEmission'); o=t.nodes.new('ShaderNodeOutputMaterial'); t.links.new(i.outputs[0],e.inputs[0])
    if clip:
        tr=t.nodes.new('ShaderNodeBsdfTransparent'); mx=t.nodes.new('ShaderNodeMixShader'); g=t.nodes.new('ShaderNodeMath'); g.operation='GREATER_THAN'; g.inputs[1].default_value=.5
        s=t.nodes.new('ShaderNodeMath'); s.operation='MAXIMUM'; s.name='shut'; s.inputs[1].default_value=0
        t.links.new(i.outputs[1],g.inputs[0]); t.links.new(g.outputs[0],s.inputs[0]); t.links.new(s.outputs[0],mx.inputs[0]); t.links.new(tr.outputs[0],mx.inputs[1]); t.links.new(e.outputs[0],mx.inputs[2]); t.links.new(mx.outputs[0],o.inputs[0])
    else: t.links.new(e.outputs[0],o.inputs[0])
    return m
P='alice_Avatar_Lady_Undefined_Alice_Tex_'
M={'Face':mat('f',P+'Face_Diffuse.png'),'Face_Eye':mat('fe','alice_eyes_Diffuse.png',True),'Pupil':mat('p',P+'Body_Diffuse.png'),'Bang':mat('b',P+'Hair_Diffuse.png')}
M['Brow']=M['EyeStar']=M['Face']
for n in keep: ob[n].data.materials.clear(); ob[n].data.materials.append(M[n])
if len(sys.argv)>3: ob['Bang'].hide_render=True
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.5,.55,.6,1)
sc.render.engine='CYCLES'; sc.cycles.device='CPU'; sc.cycles.samples=8; sc.cycles.use_denoising=False; sc.view_settings.view_transform='Standard'; sc.cycles.transparent_max_bounces=16; sc.cycles.max_bounces=2
cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera=cam; cam.data.type='ORTHO'
# blender space: glTF (x,y,z)->(x,-z,y); she looks along -Y
views={'eyes':((0,-2,1.600),.15,(480,200)),'face':((0,-2,1.585),.2,(480,420)),'leftEye':((.0385,-2,1.594),.062,(420,260))}
cam.rotation_euler=(math.pi/2,0,0)
def pose(side,yaw,pitch,scale):
    a1=arm.pose.bones[f'+EyeBone {side} A01']; a2=arm.pose.bones[f'+EyeBone {side} A02']
    for b in (a1,a2): b.matrix_basis=Matrix.Identity(4)
    bpy.context.view_layer.update()
    # yaw + = her own left (+x), pitch + = up, about the pivot in armature space
    W=arm.matrix_world; piv=(W@a1.matrix).translation
    R=Matrix.Rotation(math.radians(yaw),4,'Z')@Matrix.Rotation(math.radians(-pitch),4,'X')
    a1.matrix=W.inverted()@Matrix.Translation(piv)@R@Matrix.Translation(-piv)@W@a1.matrix
    a2.scale=(scale,)*3
    bpy.context.view_layer.update()
SV={n:[v.co.copy() for v in ob[n].data.vertices] for n in ('EyeStar',)}
def star(k):
    vs=ob['EyeStar'].data.vertices; S0=SV['EyeStar']
    for sg in (1,-1):
        ix=[i for i,c in enumerate(S0) if c.x*sg>0]; m=sum((S0[i] for i in ix),Vector())/len(ix)
        for i in ix: vs[i].co=m+(S0[i]-m)*k
    ob['EyeStar'].data.update(); ob['EyeStar'].hide_render=(k==0)
for j in jobs:
    star(j.get('star',1))
    for n in ('Face','Face_Eye','Brow'):
        for k in ob[n].data.shape_keys.key_blocks: k.slider_min=-3; k.slider_max=3; k.value=0 if k.name!='Basis' else k.value
        for s,v in j.get('shapes',{}).get(n,{}).items(): ob[n].data.shape_keys.key_blocks[s].value=v
    M['Face_Eye'].node_tree.nodes['shut'].inputs[1].default_value=j.get('shut',0)
    pose('L',*j.get('L',[0,0]),j.get('scale',1)); pose('R',*j.get('R',[0,0]),j.get('scale',1))
    loc,ow,(rx,ry)=views[j.get('cam','eyes')]; cam.location=loc; cam.data.ortho_scale=ow; sc.render.resolution_x=rx; sc.render.resolution_y=ry; sc.render.filepath=f"{out}/{j['name']}.png"
    bpy.ops.render.render(write_still=True)
