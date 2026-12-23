import sys, json, struct
def load(p):
    d=open(p,'rb').read()
    assert d[:4]==b'glTF'
    o=12; js=None; binc=None
    while o<len(d):
        ln,ty=struct.unpack_from('<II',d,o); o+=8
        c=d[o:o+ln]; o+=ln
        if ty==0x4E4F534A: js=json.loads(c)
        elif ty==0x004E4942: binc=c
    return js,binc
if __name__=='__main__':
    js,b=load(sys.argv[1])
    acc=js['accessors']
    for a in js.get('animations',[]):
        mx=0
        for s in a['samplers']:
            ia=acc[s['input']]
            mx=max(mx,ia.get('max',[0])[0])
        print(a['name'], round(mx,3), len(a['channels']))
