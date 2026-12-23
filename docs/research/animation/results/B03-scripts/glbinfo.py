import json,struct,sys
for p in sys.argv[1:]:
    d=open(p,'rb').read()
    assert d[:4]==b'glTF'
    l=struct.unpack('<I',d[12:16])[0]
    j=json.loads(d[20:20+l])
    nodes=j.get('nodes',[])
    skins=j.get('skins',[])
    print('==',p,'nodes',len(nodes),'skins',len(skins),'meshes',len(j.get('meshes',[])),'anims',len(j.get('animations',[])))
    for s in skins:
        names=[nodes[i].get('name','') for i in s['joints']]
        print(' joints',len(names))
        print('  ',names)
    for m in j.get('meshes',[]):
        t=m.get('extras',{}).get('targetNames')
        print(' mesh',m.get('name'),'prims',len(m['primitives']),'targets',len(m['primitives'][0].get('targets',[])), (t[:80] if t else ''))
    print(' asset',j.get('asset'))
    for a in j.get('animations',[])[:40]: print(' anim',a.get('name'),len(a['channels']))
