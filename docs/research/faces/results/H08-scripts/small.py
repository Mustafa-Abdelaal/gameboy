"""Tiny model test: same ten moments, two formats, with and without a grammar. usage: small.py SHARD NSHARDS"""
import sys, json, os, time, re; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import facetrack as F
from llama_cpp import Llama, LlamaGrammar
sh,ns=int(sys.argv[1]),int(sys.argv[2]); L=F.lib()
MARK={'start':-120,'end':150,'fast':[[0,40]],'no_blink':[[0,14]]}
T=[("smug, then oh, then an innocent smile",["smug","oh","innocent_smile"]),("angry the whole way, then a grin after the hit",["angry","grin"]),("half smile, then a wink",["half_smile","wink"]),
("hurt, then neutral",["hurt","neutral"]),("delighted, then happy with shut eyes",["delighted","happy_shut"]),("grin, then oh",["grin","oh"]),("neutral, then smug",["neutral","smug"]),
("oh, then angry",["oh","angry"]),("innocent smile, then delighted",["innocent_smile","delighted"]),("smug, then a wink, then a grin",["smug","wink","grin"])]
shapes=sorted({k for d in L['beats'].values() for g in ('mouth','lids','brow') for k in d[g]}); bn=sorted(L['beats']); lk=sorted(L['looks'])
obj=lambda p:{"type":"object","properties":p,"required":list(p),"additionalProperties":False}
at={"type":"integer","minimum":-120,"maximum":110}
SB=obj({"beats":{"type":"array","minItems":1,"maxItems":4,"items":obj({"at":at,"beat":{"enum":bn},"strength":{"enum":[.6,.7,.8,.9,1.0]},"look":{"enum":lk}})}})
SK=obj({"keys":{"type":"array","minItems":2,"maxItems":24,"items":obj({"at":at,"shape":{"enum":shapes},"weight":{"type":"number","minimum":0,"maximum":1}})}})
PB="Write a face track as JSON. The move runs from frame -120 to 150. The hit is frame 0. Do not start a beat from -12 to 40. Beats: "+", ".join(bn)+". Looks: "+", ".join(lk)+". Strength is 0.6 to 1.0. Reply with JSON only."
PK="Write a face track as JSON. The move runs from frame -120 to 150. The hit is frame 0. Change nothing from 0 to 40. Shapes: "+", ".join(shapes)+". Weight is 0 to 1. Reply with JSON only."
XB=('Words: "happy with shut eyes, then angry"','{"beats":[{"at":-110,"beat":"happy_shut","strength":0.8,"look":"camera"},{"at":-40,"beat":"angry","strength":1.0,"look":"target"}]}')
g=lambda n,x:L['beats'][n][x]
XK=('Words: "happy with shut eyes, then angry"',json.dumps({"keys":[{"at":a,"shape":s,"weight":w} for a,s,w in [(-110,"Mouth_Smile01",0),(-96,"Mouth_Smile01",.8),(-110,"Eye_WinkA_L",0),(-104,"Eye_WinkA_L",1),(-110,"Eye_WinkA_R",0),(-104,"Eye_WinkA_R",1),(-40,"Mouth_Smile01",.8),(-26,"Mouth_Smile01",0),(-40,"Mouth_Angry01",0),(-26,"Mouth_Angry01",1),(-40,"Eye_WinkA_L",1),(-34,"Eye_WinkA_L",0),(-40,"Eye_WinkA_R",1),(-34,"Eye_WinkA_R",0)] if s in shapes]},separators=(',',':')))
m=Llama(os.path.expanduser('~/w/llm/m/llm_smollm2/SmolLM2-135M-Instruct.Q4_1.gguf'),n_ctx=3072,n_threads=1,verbose=False)
GB,GK=[LlamaGrammar.from_json_schema(json.dumps(s),verbose=False) for s in (SB,SK)]
def judge_beats(o,want):
    d={"move":"t","beats":o["beats"]}; bad=F.check_beats(d,L,MARK); names=[b.get("beat") for b in d["beats"]]
    # what the script does by itself: sort, move out of the no-go zone, keep 45 frames apart
    return dict(form=not bad,seq=names==want,n=len(names),names=names,msg=[str(x)[:90] for x in bad[:3]])
def judge_keys(o,want):
    n=271; C={}; by={}
    for k in o["keys"]: by.setdefault(k["shape"],[]).append((int(k["at"]),float(k["weight"])))
    for s,l in by.items():
        l=sorted(dict(l).items()); x=[]
        for f in range(-120,151):
            p=[q for q in l if q[0]<=f]; q=[q for q in l if q[0]>f]
            x.append(p[-1][1]+(q[0][1]-p[-1][1])*F.ease((f-p[-1][0])/(q[0][0]-p[-1][0])) if p and q else (p[-1][1] if p else 0))
        C[s]=x
    res=F.lint({'start':-120,'end':150,'curves':C},generic=True); fails=sorted({c for lv,c,_,_ in res if lv=='FAIL'})
    # nearest named face at the end of each stretch
    def near(i):
        best=None
        for b in bn:
            t=F.target({'beat':b},L); e=sum((C.get(s,[0]*n)[i]-t.get(s,0))**2 for s in shapes)
            if best is None or e<best[0]: best=(e,b)
        return best
    e,b=near(min(270,sorted(k["at"] for k in o["keys"])[-1]+121)); 
    return dict(form=not fails and bool(C) and any(max(x)>.05 for x in C.values()),moves=any(max(x)-min(x)>.05 for x in C.values()),shapes=len(C),fails=fails,last_ok=b==want[-1] and e<.5)
out=[]; i=0
for ti,(w,want) in enumerate(T):
    for fmt,(P,X,G,J) in dict(beats=(PB,XB,GB,judge_beats),keys=(PK,XK,GK,judge_keys)).items():
        for gr in (0,1):
            if len(sys.argv)>4 and (fmt,str(gr))!=tuple(sys.argv[4].split(',')): continue
            for seed in (int(sys.argv[3]),):
                i+=1
                if i%ns!=sh: continue
                t=time.time(); G and G.__init__  # grammar objects are re-used
                r=m.create_chat_completion([{"role":"system","content":P},{"role":"user","content":X[0]},{"role":"assistant","content":X[1]},{"role":"user","content":'Words: "%s"'%w}],temperature=.3,seed=seed,max_tokens=900 if fmt=='keys' else 200,grammar=G if gr else None)
                s=r["choices"][0]["message"]["content"]; rec=dict(t=ti,fmt=fmt,gr=gr,seed=seed,sec=round(time.time()-t,1),copy=re.sub(r'\s','',s)==re.sub(r'\s','',X[1]))
                try: o=json.loads(s[s.index('{'):s.rindex('}')+1]); rec['json']=True; rec.update(J(o,want))
                except Exception as e: rec['json']=rec.get('json',False); rec['err']=repr(e)[:80]
                rec['text']=s[:300]; print(json.dumps(rec),flush=True)
