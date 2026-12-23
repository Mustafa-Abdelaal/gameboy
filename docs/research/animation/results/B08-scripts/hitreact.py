import sys, glob, os, statistics as st, collections
sys.path.insert(0, os.path.dirname(__file__))
from bbs import parse
root=sys.argv[1]
files=sorted(f for f in glob.glob(os.path.join(root,'BBS_*.txt')) if 'EF' not in os.path.basename(f) and 'BOSS' not in f)
by=collections.defaultdict(list); first=[]; seqs={}
for f in files:
    ch=os.path.basename(f)[4:7]; S=parse(f)
    for lv in range(1,6):
        name=f'CmnActNokezoriHighLv{lv}'
        ev=S.get(name)
        if not ev: continue
        pre=[]; i=0
        while i<len(ev) and ev[i][0]!='L':
            if ev[i][0]=='S': pre.append(ev[i][2])
            i+=1
        top=[]; on=False
        for e in ev:
            if e[0]=='L': on = (e[1]=='top'); continue
            if on and e[0]=='S': top.append(e[2])
        seq=pre+top
        by[lv].append(sum(seq)); first.append(pre[0] if pre else None)
        if ch in ('SOL','KYK','NAG','TST','MAY'): seqs[(ch,lv)]=seq
for lv,v in by.items(): print('High Lv',lv,'listed frames median',st.median(v),'range',min(v),max(v),'n',len(v))
print('first pose hold counts', collections.Counter(first))
for k,v in sorted(seqs.items()): print(k,v)
