"""Leg and foot maths shared by the D04 scripts: the same two-bone leg solve as tools/anim/pose_lib.gd
(_leg_ik), the same Euler order (X then Y then Z about fixed model axes), and the foot's mesh points."""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glbrig import Rig, find_glb

REF = 1.1454          # pose_lib.REF_HIPS_HEIGHT
HARD = 0.9995         # pose_lib: the leg is never stretched past this share of its length

def rx(a):
    c, s = np.cos(np.radians(a)), np.sin(np.radians(a)); return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])
def ry(a):
    c, s = np.cos(np.radians(a)), np.sin(np.radians(a)); return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
def rz(a):
    c, s = np.cos(np.radians(a)), np.sin(np.radians(a)); return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])
def euler(v):
    """pose_lib.euler_quat: Quaternion(X, x) * Quaternion(Y, y) * Quaternion(Z, z)."""
    return rx(v[0]) @ ry(v[1]) @ rz(v[2])

def soft(d, L, zone):
    """A01's soft stop: past L - zone the reach grows ever more slowly and never gets to L."""
    if zone <= 0:
        return min(d, L * HARD)
    k = L - zone
    return d if d <= k else k + zone * (1 - np.exp(-(d - k) / zone))

class Body:
    def __init__(self, cid):
        self.cid = cid
        self.rig = rig = Rig(find_glb(cid))
        p = rig.pos
        self.sc = p['Hips'][1] / REF
        self.hips0 = p['Hips']
        self.side = {}
        floor = None
        for s, S in (('L', 'Left'), ('R', 'Right')):
            H, K, A = p[S + 'UpperLeg'], p[S + 'LowerLeg'], p[S + 'Foot']
            foot = rig.carried_points([S + 'Foot'])
            toes = rig.carried_points([S + 'Toes']) if S + 'Toes' in p else np.zeros((0, 3))
            if len(foot) > 400: foot = foot[:: len(foot) // 400]
            if len(toes) > 200: toes = toes[:: len(toes) // 200]
            self.side[s] = dict(H=H, K=K, A=A, l1=np.linalg.norm(K - H), l2=np.linalg.norm(A - K),
                                T=p.get(S + 'Toes'), foot=foot, toes=toes)
            lows = [x[:, 1].min() for x in (foot, toes) if len(x)]
            if lows:
                floor = min(lows) if floor is None else min(floor, min(lows))
        self.floor = floor if floor is not None else min(self.side[s]['A'][1] for s in 'LR')

    def leg(self, s, hips_pos, hips_rot, foot_pos, foot_rot, toes_rot=(0, 0, 0), zone=0.0):
        """One leg in one pose. hips_pos, foot_pos in recipe metres; rotations in degrees.
        Returns stretch wanted, stretch used, knee bend (deg), how far the ankle misses its mark (m, real),
        and the lowest mesh point of foot and toes above the rest floor (m, real)."""
        d = self.side[s]
        Rh = euler(hips_rot)
        hip = self.hips0 + np.array(hips_pos) * self.sc + Rh @ (d['H'] - self.hips0)
        target = d['A'] + np.array(foot_pos) * self.sc
        to = target - hip
        dist = np.linalg.norm(to); L = d['l1'] + d['l2']
        used = soft(dist, L, zone)
        ankle = hip + to / dist * used
        l1, l2 = d['l1'], d['l2']
        cosk = np.clip((l1 * l1 + l2 * l2 - used * used) / (2 * l1 * l2), -1, 1)
        knee = 180 - np.degrees(np.arccos(cosk))
        Rf = euler(foot_rot)
        pts = []
        if len(d['foot']):
            pts.append(ankle + (d['foot'] - d['A']) @ Rf.T)
        if len(d['toes']) and d['T'] is not None:
            Rt = Rf @ euler(toes_rot)
            T = ankle + Rf @ (d['T'] - d['A'])
            pts.append(T + (d['toes'] - d['T']) @ Rt.T)
        pts = np.vstack(pts) if pts else ankle[None, :]
        return dict(want=dist / L, used=used / L, knee=knee, miss=np.linalg.norm(target - ankle),
                    low=pts[:, 1].min() - self.floor, ankle=ankle, pts=pts)
