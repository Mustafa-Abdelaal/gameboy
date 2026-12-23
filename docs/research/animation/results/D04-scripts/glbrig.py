"""Read a character's rest skeleton (and the vertices each foot carries) straight from its .glb.
Used by the D04 scripts. Positions are in skeleton space (the space of the skeleton's parent node),
which is what tools/anim/pose_lib.gd works in. Bone names go through the .glb.import bone map."""
import json, struct, re, os
import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), *(['..'] * 5)))
CHARS = os.path.join(ROOT, 'assets', 'characters')

def _local(nd):
    if 'matrix' in nd:
        return np.array(nd['matrix'], float).reshape(4, 4).T
    t = np.array(nd.get('translation', [0, 0, 0]), float)
    x, y, z, w = nd.get('rotation', [0, 0, 0, 1])
    s = np.array(nd.get('scale', [1, 1, 1]), float)
    R = np.array([[1-2*(y*y+z*z), 2*(x*y-z*w), 2*(x*z+y*w)],
                  [2*(x*y+z*w), 1-2*(x*x+z*z), 2*(y*z-x*w)],
                  [2*(x*z-y*w), 2*(y*z+x*w), 1-2*(x*x+y*y)]])
    M = np.eye(4); M[:3, :3] = R * s; M[:3, 3] = t
    return M

def find_glb(cid):
    d = os.path.join(CHARS, cid)
    for name in (f'{cid}.glb', f'{cid}_rigged.glb'):
        if os.path.exists(os.path.join(d, name)):
            return os.path.join(d, name)
    for f in sorted(os.listdir(d)):
        if f.endswith('.glb'):
            return os.path.join(d, f)
    return None

class Rig:
    def __init__(self, glb_path):
        self.path = glb_path
        imp = open(glb_path + '.import').read() if os.path.exists(glb_path + '.import') else ''
        bmap = {b: a for a, b in re.findall(r'"bone_map/(\w+)": &"([^"]+)"', imp)}
        raw = open(glb_path, 'rb').read()
        n = struct.unpack_from('<I', raw, 12)[0]
        self.j = j = json.loads(raw[20:20 + n])
        off = 20 + n
        self.bin = None
        if off + 8 <= len(raw):
            ln, typ = struct.unpack_from('<II', raw, off)
            self.bin = raw[off + 8: off + 8 + ln]
        nodes = j['nodes']
        parent = {}
        for i, nd in enumerate(nodes):
            for c in nd.get('children', []):
                parent[c] = i
        gm = {}
        def glob(i):
            if i not in gm:
                m = _local(nodes[i])
                gm[i] = glob(parent[i]) @ m if i in parent else m
            return gm[i]
        skin = j['skins'][0]
        joints = skin['joints']
        jset = set(joints)
        roots = [i for i in joints if parent.get(i) not in jset]
        # Godot's import with a bone map runs the rest fixer ("apply node transforms"), which bakes the
        # nodes above the skeleton into its rest: skeleton space is then the scene's own space (Y up).
        self.to_skel = np.eye(4)
        self.pos, self.name_of, self.idx = {}, {}, {}
        for i in joints:
            nm = nodes[i].get('name', str(i)); nm = bmap.get(nm, nm)
            self.name_of[i] = nm; self.idx[nm] = i
            self.pos[nm] = (self.to_skel @ glob(i))[:3, 3]
        self.glob, self.parent, self.nodes, self.joints = glob, parent, nodes, joints
        self.mapped = bool(bmap)

    def has(self, *names):
        return all(n in self.pos for n in names)

    # ---------------------------------------------------------------- foot vertices
    def _acc(self, k):
        a = self.j['accessors'][k]; bv = self.j['bufferViews'][a['bufferView']]
        comp = {5126: ('f', 4), 5123: ('H', 2), 5121: ('B', 1), 5125: ('I', 4)}[a['componentType']]
        ncomp = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}[a['type']]
        stride = bv.get('byteStride', comp[1] * ncomp)
        start = bv.get('byteOffset', 0) + a.get('byteOffset', 0)
        out = np.zeros((a['count'], ncomp))
        dt = np.dtype('<' + comp[0])
        buf = np.frombuffer(self.bin, dtype=np.uint8)
        for c in range(ncomp):
            idx = start + np.arange(a['count']) * stride + c * comp[1]
            out[:, c] = np.frombuffer(buf[(idx[:, None] + np.arange(comp[1])).ravel()].tobytes(), dtype=dt)
        if a.get('normalized') and comp[0] in 'HB':
            out /= 65535.0 if comp[0] == 'H' else 255.0
        return out

    def carried_points(self, bone_names, min_w=0.5):
        """Rest-pose positions (skeleton space) of vertices mostly weighted to the given bones."""
        want = {self.idx[b] for b in bone_names if b in self.idx}
        skin = self.j['skins'][0]
        pts = []
        for ni, nd in enumerate(self.nodes):
            if 'mesh' not in nd or nd.get('skin', 0) != 0:
                continue
            M = self.to_skel @ self.glob(ni)   # glTF: skinned mesh node transform is ignored; bind via inverse bind matrices
            ibm = self._acc(skin['inverseBindMatrices']).reshape(-1, 4, 4).transpose(0, 2, 1) if 'inverseBindMatrices' in skin else None
            for prim in self.j['meshes'][nd['mesh']]['primitives']:
                at = prim['attributes']
                if 'JOINTS_0' not in at:
                    continue
                P = self._acc(at['POSITION']); J = self._acc(at['JOINTS_0']).astype(int); W = self._acc(at['WEIGHTS_0'])
                for k, ji in enumerate(skin['joints']):
                    if ji not in want:
                        continue
                    sel = ((J == k) * W).sum(1) >= min_w
                    if not sel.any():
                        continue
                    # skinned rest position = jointGlobal * inverseBind * vertex
                    G = self.to_skel @ self.glob(ji)
                    B = ibm[k] if ibm is not None else np.eye(4)
                    V = np.c_[P[sel], np.ones(sel.sum())] @ (G @ B).T
                    pts.append(V[:, :3])
        return np.vstack(pts) if pts else np.zeros((0, 3))
