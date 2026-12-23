"""Read a .glb (glTF 2.0 binary) and sample its animations at 60 frames a second, without Godot.
Own code for C07. Returns world positions and rotations of every node, frame by frame.
Supports LINEAR and STEP samplers (CUBICSPLINE: the value part only)."""
import json, struct, re, numpy as np

FPS = 60.0
CT = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
NC = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}


def qmul(a, b):
    x1, y1, z1, w1 = a[..., 0], a[..., 1], a[..., 2], a[..., 3]
    x2, y2, z2, w2 = b[..., 0], b[..., 1], b[..., 2], b[..., 3]
    return np.stack([w1*x2+x1*w2+y1*z2-z1*y2, w1*y2-x1*z2+y1*w2+z1*x2,
                     w1*z2+x1*y2-y1*x2+z1*w2, w1*w2-x1*x2-y1*y2-z1*z2], -1)


def qrot(q, v):
    u = q[..., :3]; w = q[..., 3:4]
    t = 2*np.cross(u, v)
    return v + w*t + np.cross(u, t)


def slerp(a, b, u):
    d = np.sum(a*b, -1, keepdims=True)
    b = np.where(d < 0, -b, b); d = np.abs(d)
    th = np.arccos(np.clip(d, -1, 1)); s = np.sin(th)
    small = s < 1e-6
    wa = np.where(small, 1-u, np.sin((1-u)*th)/np.where(small, 1, s))
    wb = np.where(small, u, np.sin(u*th)/np.where(small, 1, s))
    q = wa*a + wb*b
    return q/np.linalg.norm(q, axis=-1, keepdims=True)


class Glb:
    def __init__(s, path):
        b = open(path, 'rb').read()
        L = struct.unpack('<I', b[12:16])[0]
        s.j = json.loads(b[20:20+L])
        o = 20+L
        bl = struct.unpack('<I', b[o:o+4])[0]
        s.bin = b[o+8:o+8+bl]
        s.nodes = s.j['nodes']
        s.parent = {}
        for i, n in enumerate(s.nodes):
            for c in n.get('children', []):
                s.parent[c] = i
        s.order = []
        seen = set()

        def visit(i):
            if i in seen: return
            if i in s.parent: visit(s.parent[i])
            seen.add(i); s.order.append(i)
        for i in range(len(s.nodes)): visit(i)
        s.names = [n.get('name', f'node{i}') for i, n in enumerate(s.nodes)]
        s.anims = {a.get('name', f'anim{k}'): a for k, a in enumerate(s.j.get('animations', []))}

    def acc(s, k):
        a = s.j['accessors'][k]; bv = s.j['bufferViews'][a['bufferView']]
        off = bv.get('byteOffset', 0)+a.get('byteOffset', 0)
        dt = CT[a['componentType']]; nc = NC[a['type']]
        cnt = a['count']; isz = np.dtype(dt).itemsize
        stride = bv.get('byteStride', 0) or isz*nc
        raw = np.frombuffer(s.bin, dtype=np.uint8, count=stride*(cnt-1)+isz*nc, offset=off)
        out = np.lib.stride_tricks.as_strided(raw, shape=(cnt, isz*nc), strides=(stride, 1)).copy()
        arr = out.view(dt).reshape(cnt, nc).astype(np.float64)
        if a.get('normalized'):
            arr = arr/np.iinfo(dt).max
        return arr

    def rest(s, i):
        n = s.nodes[i]
        if 'matrix' in n:
            M = np.array(n['matrix']).reshape(4, 4).T
            t = M[:3, 3]; R = M[:3, :3]
            sc = np.linalg.norm(R, axis=0); R = R/sc
            # matrix to quaternion
            tr = np.trace(R)
            if tr > 0:
                S = np.sqrt(tr+1)*2; q = [(R[2, 1]-R[1, 2])/S, (R[0, 2]-R[2, 0])/S, (R[1, 0]-R[0, 1])/S, 0.25*S]
            else:
                i0 = int(np.argmax(np.diag(R)))
                if i0 == 0:
                    S = np.sqrt(1+R[0, 0]-R[1, 1]-R[2, 2])*2; q = [0.25*S, (R[0, 1]+R[1, 0])/S, (R[0, 2]+R[2, 0])/S, (R[2, 1]-R[1, 2])/S]
                elif i0 == 1:
                    S = np.sqrt(1+R[1, 1]-R[0, 0]-R[2, 2])*2; q = [(R[0, 1]+R[1, 0])/S, 0.25*S, (R[1, 2]+R[2, 1])/S, (R[0, 2]-R[2, 0])/S]
                else:
                    S = np.sqrt(1+R[2, 2]-R[0, 0]-R[1, 1])*2; q = [(R[0, 2]+R[2, 0])/S, (R[1, 2]+R[2, 1])/S, 0.25*S, (R[1, 0]-R[0, 1])/S]
            return np.array(t, float), np.array(q, float), sc
        return (np.array(n.get('translation', [0, 0, 0]), float), np.array(n.get('rotation', [0, 0, 0, 1]), float),
                np.array(n.get('scale', [1, 1, 1]), float))

    def sample(s, name):
        a = s.anims[name]
        chans = {}
        tmax = 0.0
        for c in a['channels']:
            sm = a['samplers'][c['sampler']]
            t = s.acc(sm['input'])[:, 0]; v = s.acc(sm['output'])
            if sm.get('interpolation') == 'CUBICSPLINE':
                v = v.reshape(len(t), 3, -1)[:, 1, :]
            chans[(c['target']['node'], c['target']['path'])] = (t, v, sm.get('interpolation', 'LINEAR'))
            tmax = max(tmax, t[-1])
        n = int(round(tmax*FPS))+1
        times = np.arange(n)/FPS
        N = len(s.nodes)
        T = np.zeros((N, n, 3)); Q = np.zeros((N, n, 4)); SC = np.ones((N, n, 3))
        for i in range(N):
            t0, q0, s0 = s.rest(i)
            T[i] = t0; Q[i] = q0; SC[i] = s0
        for (i, path), (t, v, interp) in chans.items():
            j = np.clip(np.searchsorted(t, times, side='right')-1, 0, len(t)-1)
            j2 = np.clip(j+1, 0, len(t)-1)
            dt = np.where(j2 > j, t[j2]-t[j], 1.0)
            u = np.clip((times-t[j])/dt, 0, 1)[:, None]
            if interp == 'STEP': u = u*0
            if path == 'rotation':
                Q[i] = slerp(v[j], v[j2], u)
            elif path == 'translation':
                T[i] = v[j]+(v[j2]-v[j])*u
            elif path == 'scale':
                SC[i] = v[j]+(v[j2]-v[j])*u
        # world
        GQ = np.zeros_like(Q); GP = np.zeros_like(T); GS = np.ones_like(SC)
        for i in s.order:
            p = s.parent.get(i)
            if p is None:
                GQ[i] = Q[i]; GP[i] = T[i]; GS[i] = SC[i]
            else:
                GQ[i] = qmul(GQ[p], Q[i])
                GP[i] = GP[p]+qrot(GQ[p], T[i]*GS[p])
                GS[i] = GS[p]*SC[i]
        return GP, GQ, n


STD = ['Hips', 'Spine', 'Chest', 'UpperChest', 'Neck', 'Head',
       'LeftShoulder', 'LeftUpperArm', 'LeftLowerArm', 'LeftHand', 'RightShoulder', 'RightUpperArm', 'RightLowerArm', 'RightHand',
       'LeftUpperLeg', 'LeftLowerLeg', 'LeftFoot', 'LeftToes', 'RightUpperLeg', 'RightLowerLeg', 'RightFoot', 'RightToes',
       'LeftIndexProximal', 'LeftIndexIntermediate', 'LeftIndexDistal', 'RightIndexProximal', 'RightIndexIntermediate', 'RightIndexDistal',
       'LeftMiddleProximal', 'LeftMiddleIntermediate', 'LeftMiddleDistal', 'RightMiddleProximal', 'RightMiddleIntermediate', 'RightMiddleDistal',
       'LeftThumbProximal', 'RightThumbProximal']

MIXAMO = {'Hips': 'Hips', 'Spine': 'Spine', 'Spine1': 'Chest', 'Spine2': 'UpperChest', 'Neck': 'Neck', 'Head': 'Head',
          'LeftShoulder': 'LeftShoulder', 'LeftArm': 'LeftUpperArm', 'LeftForeArm': 'LeftLowerArm', 'LeftHand': 'LeftHand',
          'RightShoulder': 'RightShoulder', 'RightArm': 'RightUpperArm', 'RightForeArm': 'RightLowerArm', 'RightHand': 'RightHand',
          'LeftUpLeg': 'LeftUpperLeg', 'LeftLeg': 'LeftLowerLeg', 'LeftFoot': 'LeftFoot', 'LeftToeBase': 'LeftToes',
          'RightUpLeg': 'RightUpperLeg', 'RightLeg': 'RightLowerLeg', 'RightFoot': 'RightFoot', 'RightToeBase': 'RightToes'}
for side in ['Left', 'Right']:
    for f in ['Index', 'Middle', 'Thumb']:
        for k, nm in [(1, 'Proximal'), (2, 'Intermediate'), (3, 'Distal')]:
            MIXAMO[f'{side}Hand{f}{k}'] = f'{side}{f}{nm}'

UAL = {'pelvis': 'Hips', 'spine_01': 'Spine', 'spine_02': 'Chest', 'spine_03': 'UpperChest', 'neck_01': 'Neck', 'Head': 'Head', 'head': 'Head',
       'clavicle_l': 'LeftShoulder', 'upperarm_l': 'LeftUpperArm', 'lowerarm_l': 'LeftLowerArm', 'hand_l': 'LeftHand',
       'clavicle_r': 'RightShoulder', 'upperarm_r': 'RightUpperArm', 'lowerarm_r': 'RightLowerArm', 'hand_r': 'RightHand',
       'thigh_l': 'LeftUpperLeg', 'calf_l': 'LeftLowerLeg', 'foot_l': 'LeftFoot', 'ball_l': 'LeftToes',
       'thigh_r': 'RightUpperLeg', 'calf_r': 'RightLowerLeg', 'foot_r': 'RightFoot', 'ball_r': 'RightToes',
       'index_01_l': 'LeftIndexProximal', 'index_02_l': 'LeftIndexIntermediate', 'index_03_l': 'LeftIndexDistal',
       'index_01_r': 'RightIndexProximal', 'index_02_r': 'RightIndexIntermediate', 'index_03_r': 'RightIndexDistal',
       'middle_01_l': 'LeftMiddleProximal', 'middle_02_l': 'LeftMiddleIntermediate', 'middle_03_l': 'LeftMiddleDistal',
       'middle_01_r': 'RightMiddleProximal', 'middle_02_r': 'RightMiddleIntermediate', 'middle_03_r': 'RightMiddleDistal',
       'thumb_01_l': 'LeftThumbProximal', 'thumb_01_r': 'RightThumbProximal'}


def std_name(n):
    n2 = re.sub(r'^.*mixamorig\d*[:_]', '', n)
    if n2 != n or n2 in MIXAMO:
        return MIXAMO.get(n2)
    return UAL.get(n)


def clip(path, name):
    """dict standard bone -> (positions (n,3), rotations (n,4)), and n"""
    g = Glb(path)
    GP, GQ, n = g.sample(name)
    out = {}
    for i, nm in enumerate(g.names):
        s = std_name(nm)
        if s and s not in out:
            out[s] = (GP[i], GQ[i])
    return out, n
