import sys
import os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import godot_res as g, measure as m
def activity(b):
    N=len(b['Hips'][1])
    sp={x:m.speeds(b[x][1]) for x in m.MAIN if x in b}
    A=[sum(sp[x][i] for x in sp) for i in range(N)]
    return A,sp
def smooth(a,w=2):
    return [sum(a[max(0,i-w):i+w+1])/len(a[max(0,i-w):i+w+1]) for i in range(len(a))]
def keyposes(A,minsep=6):
    S=smooth(A,1); N=len(S); peak=max(S)
    mins=[i for i in range(1,N-1) if S[i]<=S[i-1] and S[i]<=S[i+1]]
    maxs=[i for i in range(1,N-1) if S[i]>=S[i-1] and S[i]>=S[i+1] and S[i]>0.25*peak]
    # thin minima: keep the lowest within minsep
    keep=[]
    for i in mins:
        if keep and i-keep[-1]<minsep:
            if S[i]<S[keep[-1]]: keep[-1]=i
        else: keep.append(i)
    return S,keep,maxs
if __name__=='__main__':
    c,clip=sys.argv[1],sys.argv[2]
    lib=g.animations(f'assets/characters/{c}/{c}_imported.res')
    b,hp=m.load_clip(lib[clip])
    A,sp=activity(b)
    S,mins,maxs=keyposes(A)
    N=len(A); peak=max(S)
    print(c,clip,'frames',N-1,'peak body deg/frame',round(peak,1))
    # strip: one char per frame
    chars=' .:-=+*#%@'
    strip=''.join(chars[min(9,int(9*S[i]/peak+0.5))] for i in range(N))
    for k in range(0,N,60): print(f'{k:4d} |{strip[k:k+60]}|')
    print('slow points (key-pose candidates):',[(i,round(S[i],1)) for i in mins])
    print('fast peaks:',[(i,round(S[i],1)) for i in maxs])
    # which bones dominate at main peak
    pk=max(range(N),key=lambda i:S[i])
    top=sorted(((sp[x][pk],x) for x in sp),reverse=True)[:5]
    print('at frame',pk,'fastest bones',[(x,round(v,1)) for v,x in top])
    ys=[p for p in hp[1]]
    print('hips pos (x,y,z) every 10f:',[tuple(round(v,2) for v in ys[i]) for i in range(0,N,10)])
