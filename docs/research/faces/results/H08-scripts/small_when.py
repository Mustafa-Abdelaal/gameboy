"""Same tiny model, same ten moments: beats placed by a NAMED MOMENT, not a frame number. usage: small_when.py SHARD N"""
import sys,json; SH,N=map(int,sys.argv[1:3]); sys.argv=['x','99','100','1','none,9']
exec(open('small.py').read().split("out=[]; i=0")[0])
W=["start","windup","before_hit","after_hit","end"]; AT=dict(zip(W,(-114,-70,-26,46,104)))
S=obj({"beats":{"type":"array","minItems":1,"maxItems":4,"items":obj({"when":{"enum":W},"beat":{"enum":bn},"strength":{"enum":[.6,.7,.8,.9,1.0]},"look":{"enum":lk}})}}); G=LlamaGrammar.from_json_schema(json.dumps(S),verbose=False)
P="Write a face track as JSON. Put each beat on one moment of the move. Moments in order: "+", ".join(W)+". Beats: "+", ".join(bn)+". Looks: "+", ".join(lk)+". Strength is 0.6 to 1.0. Use each moment once. Reply with JSON only."
X=('Words: "happy with shut eyes, then angry"','{"beats":[{"when":"start","beat":"happy_shut","strength":0.8,"look":"camera"},{"when":"before_hit","beat":"angry","strength":1.0,"look":"target"}]}')
i=0
for ti,(w,want) in enumerate(T):
    for gr in (0,1):
        i+=1
        if i%N!=SH: continue
        r=m.create_chat_completion([{"role":"system","content":P},{"role":"user","content":X[0]},{"role":"assistant","content":X[1]},{"role":"user","content":'Words: "%s"'%w}],temperature=.3,seed=1,max_tokens=200,grammar=G if gr else None)
        s=r["choices"][0]["message"]["content"]; rec=dict(t=ti,gr=gr,text=s[:400])
        try:
            o=json.loads(s[s.index('{'):s.rindex('}')+1]); B=o["beats"]; rec['names']=[b["beat"] for b in B]; rec['when']=[b["when"] for b in B]; rec['seq']=rec['names']==want
            ks=[W.index(x) for x in rec['when']]; rec['order']=all(a<b for a,b in zip(ks,ks[1:]))
            d={"move":"t","beats":[dict(at=AT[b["when"]],**{k:v for k,v in b.items() if k!="when"}) for b in B]}; bad=F.check_beats(d,L,MARK); rec['form']=not bad; rec['msg']=[x[:90] for x in bad]
        except Exception as e: rec['err']=repr(e)[:90]; rec['form']=False
        print(json.dumps(rec),flush=True)
