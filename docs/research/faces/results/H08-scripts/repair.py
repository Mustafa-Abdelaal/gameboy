"""Safe repairs to a beat file before it is refused. Fixes form only; it never changes which faces were asked for. Returns (new doc, list of what was changed)."""
import difflib, copy
def repair(doc, L, marks):
    d=copy.deepcopy(doc); note=[]; B=[b for b in d.get('beats',[]) if isinstance(b,dict)]
    for b in B:
        for k in [k for k in b if k not in('at','beat','strength','look','head_tilt')]: b.pop(k); note.append('dropped field '+k)
        n=str(b.get('beat')).lower().replace(' ','_').replace('-','_')
        if n not in L['beats']:
            m=difflib.get_close_matches(n,L['beats'],1,.75)
            if m: note.append('%s -> %s'%(b.get('beat'),m[0])); n=m[0]
        b['beat']=n
        if 'strength' in b:
            try: s=min(1.0,max(.4,abs(float(b['strength']))))
            except Exception: s=1.0
            if s!=b['strength']: note.append('strength %s -> %s'%(b['strength'],s)); b['strength']=s
        if b.get('look','keep') not in L['looks']: b['look']='keep'; note.append('look -> keep')
        if isinstance(b.get('at'),float): b['at']=round(b['at'])
    out=[]                                    # keep the written order; move only the frames
    for b in B:
        if out and out[-1]['beat']==b['beat']: note.append('dropped a repeated beat'); continue
        out.append(b)
    lo=marks['start']; hi=marks['end']-30
    for b in out:
        at=b.get('at') if isinstance(b.get('at'),int) else lo
        new=max(lo,at)
        for p,q in marks.get('fast',[]):
            if p-12<new<q: new=q if new>=p else max(lo,p-24)
        lo2=new
        for p,q in marks.get('fast',[]):
            if p-12<lo2<q: lo2=q
        if lo2!=at: note.append('frame %s -> %s'%(b.get('at'),lo2))
        b['at']=lo2; lo=lo2+45
    d['beats']=out; return d,note
if __name__=='__main__':
    import glob,json,re,collections,facetrack as F
    L=F.lib(); MARK={'start':-120,'end':150,'fast':[[0,40]],'no_blink':[[0,14]]}; R=collections.Counter()
    from ast import literal_eval
    src=open('small.py').read(); T=eval(re.search(r"^T=(\[.*?\]\)\])",src,re.S|re.M).group(1))
    for f in sorted(glob.glob('out/s2/*.jsonl')):
        for l in open(f):
            r=json.loads(l)
            if r.get('fmt')!='beats': continue
            s=r['text']; k=('grammar' if r['gr'] else 'free'); R[k,'runs']+=1
            try: o=json.loads(s[s.index('{'):s.rindex('}')+1])
            except Exception: R[k,'cut or unreadable']+=1; continue
            d={'move':'t','beats':o['beats']}; ok0=not F.check_beats(d,L,MARK); d2,n=repair(d,L,MARK); bad=F.check_beats(d2,L,MARK); want=T[r['t']][1]
            R[k,'form ok before']+=ok0; R[k,'form ok after']+=not bad
            R[k,'right faces before']+=ok0 and [b['beat'] for b in d['beats']]==want; R[k,'right faces after']+=(not bad) and [b['beat'] for b in d2['beats']]==want
            if bad or [b['beat'] for b in d2['beats']]!=want: print(k,want,[b.get('beat') for b in o['beats']],bad[:1])
    print(dict(R))
