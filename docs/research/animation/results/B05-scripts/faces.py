"""Count face expression kinds in Wuthering Waves' FaceExpressionData table.
Usage: python3 -I faces.py <WutheringWaves_Data>/BinData"""
import json, sys, collections, re
d = json.load(open(f"{sys.argv[1]}/FaceExpressionData/faceexpressiondata.json"))
print(len(d), "rows", collections.Counter(x["FaceExpression"]["Type"] for x in d))
names = collections.Counter(re.sub(r"[_0-9]+$", "", x["FaceExpression"]["Path"].split("/")[-1].split(".")[0])
                            for x in d if x["FaceExpression"]["Type"] == "AnimSequence")
print(names.most_common(20))
print(sum(1 for x in d if x.get("CloseAutoBlink")), "rows switch auto blink off")
