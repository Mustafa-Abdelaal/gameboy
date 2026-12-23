import json,sys
def at(keys,f):
    # value of the key nearest frame f (keys are stepped at beats, so nearest is fine for a paper check)
    return min(keys,key=lambda k:abs(round(k[0]*60)-f))
for path,beats in [(a.split('@')[0],[int(x) for x in a.split('@')[1].split(',')]) for a in sys.argv[1:]]:
    r=json.load(open(path)); K=r['keys']; wu,con,hold=beats
    def chest(f): return sum(at(K[b],f)[2] for b in ['Hips','Spine','Chest','UpperChest'])
    def tilt(f): return sum(at(K[b],f)[3] for b in ['Hips','Spine','Chest','UpperChest'])
    feet=lambda f: at(K['L_FootPos'],f)[3]-at(K['R_FootPos'],f)[3]
    out=dict(chest_swing=round(chest(con)-chest(wu),1), hip_turn=max(abs(at(K['Hips'],wu)[2]),abs(at(K['Hips'],con)[2])),
             tilt=round(max(abs(tilt(wu)),abs(tilt(con))),1), feet=round(max(abs(feet(con)),abs(feet(hold))),3),
             sink=at(K['Hips_pos'],con)[2], length=round(r['length']*60))
    print(r['name'],out)
