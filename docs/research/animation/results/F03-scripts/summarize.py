"""F03 M1 summary. Usage: python3 -I summarize.py cheats.json"""
import json, sys, collections, statistics as st, re
d = json.load(open(sys.argv[1]))
def skill(a):
    if not a: return "?"
    m = re.search(r"_(Skill\d+|PassiveSkill\w*|Ability\w*)", a); return m.group(1) if m else a
def val(x):
    if isinstance(x, dict) and "FixedValue" in x: return x["FixedValue"].get("Value")
    return x
def alias(p):
    t = p.get("TargetType")
    if isinstance(t, dict): return t.get("Alias") or t.get("$type","").replace("RPG.GameCore.","")
    return None
print("== ScaleCharacterModel")
sc = [r for r in d if r["type"]=="ScaleCharacterModel"]
c = collections.Counter((alias(r["params"]), skill(r["ability"])) for r in sc)
for k,n in c.most_common(20): print(n, k)
vals = [val(r["params"].get("ModelScaleBase")) for r in sc]
print("scale values", collections.Counter(vals).most_common(20))
print("reset/other keys", collections.Counter(tuple(sorted(r["params"].keys())) for r in sc).most_common(8))
mult = collections.Counter(json.dumps(r["params"].get("Multiplier"), sort_keys=True) for r in sc if r["params"].get("Multiplier"))
print("multipliers", mult.most_common(6))
outl = collections.Counter(r["params"].get("OutlineWidthScale") for r in sc)
print("outline", outl.most_common(10))
for r in sc:
    if alias(r["params"])=="Caster": print("  caster", r["hero"], skill(r["ability"]), val(r["params"].get("ModelScaleBase")), r["params"].get("OutlineWidthScale"))
print("== SetAttachmentScale")
for r in [r for r in d if r["type"]=="SetAttachmentScale"]:
    print(" ", r["hero"], skill(r["ability"]), [a.get("Name") for a in r["params"].get("AttachPoints",[])], r["params"].get("Scale"))
print("== SetAttachmentVisibility")
for r in [r for r in d if r["type"]=="SetAttachmentVisibility"]:
    p=r["params"]; print(" ", r["hero"], skill(r["ability"]), [a.get("Name") for a in p.get("AttachPoints",[])], {k:v for k,v in p.items() if k not in("TargetType","AttachPoints")})
print("== SetCharacterPartsVisibility")
for r in [r for r in d if r["type"]=="SetCharacterPartsVisibility"]:
    p=r["params"]; print(" ", r["hero"], skill(r["ability"]), {k:v for k,v in p.items() if k!="TargetType"})
print("== SetTeamRootOffset")
for r in [r for r in d if r["type"]=="SetTeamRootOffset"]:
    p=r["params"]
    if not p.get("Reset"): print(" ", r["hero"], skill(r["ability"]), p.get("Team"), p.get("Offset"))
print("== MoveStageOnTargetForward")
print(collections.Counter((r["params"].get("StageRootOffset"), skill(r["ability"])) for r in d if r["type"]=="MoveStageOnTargetForward"))
print("== SetEntityVisible")
print(collections.Counter((alias(r["params"]), r["params"].get("Visible", r["params"].get("IsVisible")), skill(r["ability"])) for r in d if r["type"]=="SetEntityVisible").most_common(15))
print(collections.Counter(tuple(sorted(r["params"].keys())) for r in d if r["type"]=="SetEntityVisible").most_common(5))
print("== HideLevelStage by skill", collections.Counter(skill(r["ability"]) for r in d if r["type"]=="HideLevelStage" and r["params"].get("IsHide")).most_common(8))
print("== SetTeamFormation types", collections.Counter((r["params"].get("Team"), r["params"].get("FormationType")) for r in d if r["type"]=="SetTeamFormation").most_common(15))
print("== Forbid dither", [(r["hero"], skill(r["ability"])) for r in d if r["type"]=="SetEntityForbidCameraDither"])
print("== VisibleInViewMode", [(r["hero"], skill(r["ability"]), {k:v for k,v in r["params"].items() if k!="TargetType"}) for r in d if r["type"]=="SetCharacterVisibleInViewMode"])
print("== SetCharacterFormation", [(r["hero"], skill(r["ability"]), {k:v for k,v in r["params"].items() if k!="TargetType"}) for r in d if r["type"]=="SetCharacterFormation"][:6])
