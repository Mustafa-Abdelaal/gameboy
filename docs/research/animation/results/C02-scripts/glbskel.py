import json,struct,numpy as np
def qmat(q):
    x,y,z,w=q
    return np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
def load(path):
    with open(path,'rb') as fh:
        h=fh.read(20); L=struct.unpack('<I',h[12:16])[0]; j=json.loads(fh.read(L))
    nodes=j['nodes']; parent={}
    for i,n in enumerate(nodes):
        for c in n.get('children',[]): parent[c]=i
    def local(i):
        n=nodes[i]; M=np.eye(4)
        if 'matrix' in n: return np.array(n['matrix']).reshape(4,4).T
        R=qmat(n.get('rotation',[0,0,0,1])); S=np.diag(n.get('scale',[1,1,1]))
        M[:3,:3]=R@S; M[:3,3]=n.get('translation',[0,0,0]); return M
    cache={}
    def world(i):
        if i in cache: return cache[i]
        M=local(i)
        if i in parent: M=world(parent[i])@M
        cache[i]=M; return M
    joints=j['skins'][0]['joints']
    out={}
    for i in joints:
        out[nodes[i]['name']]=dict(world=world(i),parent=nodes[parent[i]]['name'] if i in parent else None,local=local(i))
    chain=[]; i=joints[0]
    while i in parent: i=parent[i]; chain.append((nodes[i]['name'],local(i)[:3,:3].round(3).tolist(),local(i)[:3,3].round(3).tolist()))
    return out,chain
if __name__=='__main__':
    import sys
    out,chain=load(sys.argv[1])
    print('ancestors of first joint', chain)
    for k in ['Main','Root_M','Spine1_M','Chest_M','Neck_M','Head_M','Shoulder_R','Elbow_R','Wrist_R','prop_JNT']:
        if k in out: print(k, out[k]['parent'], out[k]['world'][:3,3].round(4))
