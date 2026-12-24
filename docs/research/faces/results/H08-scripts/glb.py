import json,struct,numpy as np
CT={5120:np.int8,5121:np.uint8,5122:np.int16,5123:np.uint16,5125:np.uint32,5126:np.float32}
NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
class G:
    def __init__(s,p):
        b=open(p,'rb').read(); n=struct.unpack_from('<I',b,12)[0]; s.j=json.loads(b[20:20+n]); o=20+n; m=struct.unpack_from('<I',b,o)[0]; s.b=b[o+8:o+8+m]
    def acc(s,i):
        a=s.j['accessors'][i]; c=NC[a['type']]; dt=np.dtype(CT[a['componentType']]); out=np.zeros((a['count'],c),dt)
        if 'bufferView' in a:
            v=s.j['bufferViews'][a['bufferView']]; off=v.get('byteOffset',0)+a.get('byteOffset',0); st=v.get('byteStride',0) or dt.itemsize*c
            out=np.ndarray((a['count'],c),dt,s.b,off,(st,dt.itemsize)).copy()
        if 'sparse' in a:
            sp=a['sparse']; iv=s.j['bufferViews'][sp['indices']['bufferView']]; vv=s.j['bufferViews'][sp['values']['bufferView']]
            ix=np.frombuffer(s.b,CT[sp['indices']['componentType']],sp['count'],iv.get('byteOffset',0)+sp['indices'].get('byteOffset',0))
            va=np.frombuffer(s.b,dt,sp['count']*c,vv.get('byteOffset',0)+sp['values'].get('byteOffset',0)).reshape(-1,c); out[ix]=va
        return out/np.iinfo(dt).max if a.get('normalized') else out
