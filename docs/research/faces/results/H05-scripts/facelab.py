"""Draws a Genshin-style shape face from its .glb with numpy: no Godot, no Blender, no GPU.
Used for H05 (acted beats) to look at every face shape and every key of a beat, and to measure how many pixels change.
Flat colour plus a soft light; the game's toon shader, outline and bloom are NOT copied."""
import json, struct, sys, math, os
import numpy as np
from numba import njit
from PIL import Image, ImageDraw, ImageFont

CT = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
NC = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}

def rot(axis, deg):
    a = math.radians(deg); c, s = math.cos(a), math.sin(a)
    if axis == 'x': return np.array([[1,0,0],[0,c,-s],[0,s,c]])
    if axis == 'y': return np.array([[c,0,s],[0,1,0],[-s,0,c]])
    return np.array([[c,-s,0],[s,c,0],[0,0,1]])

class Glb:
    def __init__(self, path):
        b = open(path, 'rb').read()
        n = struct.unpack('<I', b[12:16])[0]
        self.j = json.loads(b[20:20+n]); self.bin = b[20+n+8:]
        self.cache = {}
    def acc(self, i):
        if i in self.cache: return self.cache[i]
        a = self.j['accessors'][i]; nc = NC[a['type']]; dt = np.dtype(CT[a['componentType']])
        out = np.zeros((a['count'], nc), dt)
        if 'bufferView' in a:
            v = self.j['bufferViews'][a['bufferView']]
            off = v.get('byteOffset', 0) + a.get('byteOffset', 0); st = v.get('byteStride', dt.itemsize*nc)
            raw = np.frombuffer(self.bin, np.uint8, count=st*(a['count']-1)+dt.itemsize*nc, offset=off)
            out = np.lib.stride_tricks.as_strided(raw, (a['count'], dt.itemsize*nc), (st, 1)).copy().view(dt).reshape(a['count'], nc)
        if 'sparse' in a:
            s = a['sparse']; iv = self.j['bufferViews'][s['indices']['bufferView']]; vv = self.j['bufferViews'][s['values']['bufferView']]
            idx = np.frombuffer(self.bin, CT[s['indices']['componentType']], s['count'], iv.get('byteOffset',0)+s['indices'].get('byteOffset',0))
            val = np.frombuffer(self.bin, dt, s['count']*nc, vv.get('byteOffset',0)+s['values'].get('byteOffset',0)).reshape(-1, nc)
            out = out.copy(); out[idx] = val
        if a.get('normalized'):
            out = out.astype(np.float32) / np.iinfo(dt).max
        self.cache[i] = out
        return out

@njit(cache=True)
def raster(px, pz, uv, nshade, tris, tex, cut, flagL, flagR, W, H, zb, col, ids, mid, tint):
    th, tw = tex.shape[0], tex.shape[1]
    for t in range(tris.shape[0]):
        a, b, c = tris[t, 0], tris[t, 1], tris[t, 2]
        if pz[a] <= 0.02 or pz[b] <= 0.02 or pz[c] <= 0.02: continue
        x0, y0, x1, y1, x2, y2 = px[a,0], px[a,1], px[b,0], px[b,1], px[c,0], px[c,1]
        ar = (x1-x0)*(y2-y0)-(x2-x0)*(y1-y0)
        if abs(ar) < 1e-9: continue
        mnx = max(0, int(math.floor(min(x0,x1,x2)))); mxx = min(W-1, int(math.ceil(max(x0,x1,x2))))
        mny = max(0, int(math.floor(min(y0,y1,y2)))); mxy = min(H-1, int(math.ceil(max(y0,y1,y2))))
        ia, ib, ic = 1/pz[a], 1/pz[b], 1/pz[c]
        for y in range(mny, mxy+1):
            for x in range(mnx, mxx+1):
                fx, fy = x+.5, y+.5
                w0 = ((x1-fx)*(y2-fy)-(x2-fx)*(y1-fy))/ar
                w1 = ((x2-fx)*(y0-fy)-(x0-fx)*(y2-fy))/ar
                w2 = 1-w0-w1
                if w0 < 0 or w1 < 0 or w2 < 0: continue
                iz = w0*ia+w1*ib+w2*ic
                if iz <= zb[y, x]: continue
                u = (w0*uv[a,0]*ia+w1*uv[b,0]*ib+w2*uv[c,0]*ic)/iz
                v = (w0*uv[a,1]*ia+w1*uv[b,1]*ib+w2*uv[c,1]*ic)/iz
                uu, vv = u-math.floor(u), v-math.floor(v)
                tx = min(tw-1, int(uu*tw)); ty = min(th-1, int(vv*th))
                if cut > 0 and tex[ty, tx, 3] < cut*255:
                    if not ((uu < .5 and flagR) or (uu >= .5 and flagL)): continue
                sh = w0*nshade[a]+w1*nshade[b]+w2*nshade[c]
                zb[y, x] = iz
                for k in range(3): col[y, x, k] = tex[ty, tx, k]*sh*tint[k]
                ids[y, x] = mid

class Face:
    """model = one character. Shapes are given as {'Mouth_A01': 1, ...}; eye_shut_l / eye_shut_r as in the game."""
    def __init__(self, repo, char):
        d = f'{repo}/assets/characters/{char}'
        self.g = Glb(f'{d}/{char}.glb'); j = self.g.j
        self.names = [n.get('name', '') for n in j['nodes']]
        self.parent = {}
        for i, n in enumerate(j['nodes']):
            for c in n.get('children', []): self.parent[c] = i
        self.local = []
        for n in j['nodes']:
            m = np.eye(4)
            if 'matrix' in n: m = np.array(n['matrix']).reshape(4, 4).T
            else:
                if 'rotation' in n:
                    x, y, z, w = n['rotation']
                    m[:3,:3] = [[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]]
                if 'scale' in n: m[:3,:3] = m[:3,:3]*np.array(n['scale'])
                if 'translation' in n: m[:3,3] = n['translation']
            self.local.append(m)
        def img(p): return np.array(Image.open(p).convert('RGBA'))
        import glob
        def find(s):
            r = [p for p in glob.glob(f'{d}/*{s}*.png')]
            return img(r[0]) if r else None
        self.tex = {}
        for mi, m in enumerate(j['materials']):
            nm = m['name']; key = 'Hair' if 'Hair' in nm else 'Body' if 'Body' in nm else 'Dress' if 'Dress' in nm else 'Face'
            if 'Pupil' in nm: key = 'Body'
            t = find('Hair_Tex_Diffuse' if False else key + '_Diffuse')
            if t is None: t = find(key + '_Tex_Diffuse')
            if t is None: t = find('Body_Diffuse')
            if 'Eye' in nm and find('eyes_Diffuse') is not None: t = find('eyes_Diffuse')
            if t is None: t = np.full((2,2,4), 200, np.uint8)
            self.tex[mi] = (t, 0.5 if ('Eye' in nm and find('eyes_Diffuse') is not None) else 0.0)
        self.head = self.names.index('Bip001 Head') if 'Bip001 Head' in self.names else self.names.index('Head')
        self.prims = []
        for i, n in enumerate(j['nodes']):
            if 'mesh' not in n or n.get('name') in ('Face_Eye.UV1', 'Face_Eye.UV2', 'Body.UV1'): continue
            mesh = j['meshes'][n['mesh']]
            if mesh['name'].endswith(('.002', '.003')) and mesh['name'][:-4] in [m['name'] for m in j['meshes']]: continue
            tn = mesh.get('extras', {}).get('targetNames', [])
            for p in mesh['primitives']:
                at = p['attributes']
                self.prims.append(dict(name=mesh['name'], node=i, skin=n.get('skin'), mat=p['material'], pos=self.g.acc(at['POSITION']).astype(float),
                    nrm=self.g.acc(at['NORMAL']).astype(float), uv=self.g.acc(at['TEXCOORD_0']).astype(float), jn=self.g.acc(at['JOINTS_0']).astype(int),
                    wt=self.g.acc(at['WEIGHTS_0']).astype(float), idx=self.g.acc(p['indices']).reshape(-1, 3).astype(np.int64),
                    tg={tn[k]: self.g.acc(t['POSITION']).astype(float) for k, t in enumerate(p.get('targets', []))}))
        self.shapes = [s for p in self.prims for s in p['tg']]
        self.anchor = self.world({})[self.head][:3, 3]
    def world(self, pose):
        """pose: {bone name: 3x3 world-space turn about the bone}"""
        W = {}
        def get(i):
            if i in W: return W[i]
            m = self.local[i] if i not in self.parent else get(self.parent[i]) @ self.local[i]
            r = pose.get(self.names[i])
            if r is not None:
                m = m.copy(); m[:3,:3] = r @ m[:3,:3]
            W[i] = m; return m
        return [get(i) for i in range(len(self.names))]
    def verts(self, shapes, head=(0,0,0), gaze=(0,0)):
        """head = (nod down +, turn to her left +, tilt to her left +) degrees; gaze = (to her left +, up +) degrees, optional third number = iris size"""
        pose = {self.names[self.head]: rot('y', head[1]) @ rot('x', head[0]) @ rot('z', -head[2])}
        for s in 'LR':
            pose[f'+EyeBone {s} A01'] = rot('y', gaze[0]) @ rot('x', -gaze[1])
            if len(gaze) > 2: pose[f'+EyeBone {s} A02'] = np.eye(3)*gaze[2]   # iris size
        W = self.world(pose); out = []
        for p in self.prims:
            v = p['pos']
            for s, w in shapes.items():
                if s in p['tg'] and w: v = v + w*p['tg'][s]
            if p['skin'] is not None:
                sk = self.g.j['skins'][p['skin']]; ibm = self.g.acc(sk['inverseBindMatrices']).reshape(-1, 4, 4).transpose(0, 2, 1)
                M = np.array([W[jn] @ ibm[k] for k, jn in enumerate(sk['joints'])])
                Mv = np.einsum('vk,vkij->vij', p['wt'], M[p['jn']])
            else: Mv = np.repeat(W[p['node']][None], len(v), 0)
            q = np.einsum('vij,vj->vi', Mv[:, :3, :3], v) + Mv[:, :3, 3]
            nn = np.einsum('vij,vj->vi', Mv[:, :3, :3], p['nrm'])
            out.append((q, nn/np.maximum(1e-9, np.linalg.norm(nn, axis=1, keepdims=True))))
        return out
    def draw(self, shapes, head=(0,0,0), gaze=(0,0), W=480, H=540, dist=0.72, side=0.2, height=-0.02, look=0.12, fov=43.0, ss=2, bg=(38,40,52), hide=()):
        """camera like the game's face_close: `dist` in front of the head bone, `side` to one side"""
        w, h = W*ss, H*ss
        cam = self.anchor + np.array([side, height, dist]); tgt = self.anchor + np.array([0, look, 0])
        f = tgt-cam; f /= np.linalg.norm(f); r = np.cross(f, [0,1,0]); r /= np.linalg.norm(r); u = np.cross(r, f)
        F = h/2/math.tan(math.radians(fov)/2)
        zb = np.zeros((h, w)); col = np.zeros((h, w, 3)); col[:] = bg; ids = np.full((h, w), -1, np.int64)
        L = np.array([0.35, 0.45, 0.82]); L /= np.linalg.norm(L)
        for k, (p, (q, n)) in enumerate(zip(self.prims, self.verts(shapes, head, gaze))):
            if p['name'] in hide: continue
            d = q-cam; z = d@f; px = np.stack([w/2+F*(d@r)/np.maximum(z,1e-6), h/2-F*(d@u)/np.maximum(z,1e-6)], 1)
            flat = p['name'] in ('Face', 'Face_Eye', 'Brow', 'EyeStar', 'Pupil')
            sh = np.ones(len(q)) if flat else 0.80+0.20*np.clip(n@L, 0, 1)
            tex, cut = self.tex[p['mat']]
            raster(px, z, p['uv'], sh, p['idx'], tex, cut, shapes.get('eye_shut_l', 0) >= .95, shapes.get('eye_shut_r', 0) >= .95, w, h, zb, col, ids, k, np.ones(3))
        im = col.reshape(H, ss, W, ss, 3).mean((1, 3))
        self.ids = ids[::ss, ::ss]
        return np.clip(im, 0, 255).astype(np.uint8)

def sheet(cells, cols, path, label=22):
    """cells = [(title, array)]"""
    H, W = cells[0][1].shape[:2]; rows = -(-len(cells)//cols)
    S = Image.new('RGB', (cols*W, rows*(H+label)), (250, 250, 250)); D = ImageDraw.Draw(S)
    try: ft = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', 13)
    except OSError: ft = ImageFont.load_default()
    for i, (t, a) in enumerate(cells):
        x, y = (i % cols)*W, (i//cols)*(H+label)
        S.paste(Image.fromarray(a), (x, y+label)); D.text((x+4, y+3), t, fill=(10, 10, 10), font=ft)
    S.save(path)
