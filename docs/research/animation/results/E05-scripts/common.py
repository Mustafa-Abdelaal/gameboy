import sys, numpy as np
sys.path.insert(0,'/home/user/e05')
import fk
HEROES=['welt','mydei','phainon','saber','archer','gilgamesh']
_cache={}
def char(c):
    if c not in _cache: _cache[c]=fk.Char(c)
    return _cache[c]
def hands_rel(ch,rot,pos,n):
    G,P=ch.fk(rot,pos,n,bones=['LeftHand','RightHand','Hips','Head','LeftFoot','RightFoot'])
    return G,P
def speed(P,b,rel='Hips'):
    x=P[b]-(P[rel] if rel else 0)
    v=np.linalg.norm(np.diff(x,axis=0),axis=1)
    return np.concatenate([[0],v])
def phases(sp):
    """sp: per-frame hand speed (m/frame). Returns dict of phase frame counts."""
    pk=int(np.argmax(sp)); peak=sp[pk]; hi=0.35*peak; lo=0.10*peak
    a=pk
    while a>0 and sp[a-1]>=hi: a-=1
    b=pk
    while b<len(sp)-1 and sp[b+1]>=hi: b+=1
    # wait = still run right before strike start
    w=a
    while w>0 and sp[w-1]<hi and sp[w-1]>=0: 
        if sp[w-1]<lo: w-=1
        else: break
    # find still frames just before a (allow up to some frames of slow-but-not-still)
    k=a-1; still=0
    while k>=0 and sp[k]<hi:
        if sp[k]<lo: still+=1
        k-=1
        if a-k>30: break
    return dict(peak_frame=pk,peak=peak,strike_start=a,strike_end=b,strike=b-a+1,wait=still,windup=a)
