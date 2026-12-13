import struct,os,sys
d=sys.argv[1];ev=set()
for fn in os.listdir(d):
    b=open(f'{d}/{fn}','rb').read();o=0
    while o+8<=len(b):
        t=b[o:o+4];s=struct.unpack('<I',b[o+4:o+8])[0]
        if t==b'HIRC':
            n=struct.unpack('<I',b[o+8:o+12])[0];p=o+12
            for _ in range(n):
                ty=b[p];sz=struct.unpack('<I',b[p+1:p+5])[0]
                if ty==4: ev.add(struct.unpack('<I',b[p+5:p+9])[0])
                p+=5+sz
        o+=8+s
def fnv(s):
    h=2166136261
    for c in s.lower().encode(): h=((h*16777619)&0xffffffff)^c
    return h
print(len(ev))
for g in ['Play_Welt_Skill01','Play_Welt_skill01','Play_Avatar_Welt_Skill01','Play_Skill_Welt_01','Play_Welt_Skill03','Welt_Skill01','Play_Avatar_Welt_00_Skill01','Play_Avatar_Welt_Skill_01','Play_SFX_Welt_Skill01','Stop_Welt_Skill03']:
    print(g,fnv(g) in ev)
