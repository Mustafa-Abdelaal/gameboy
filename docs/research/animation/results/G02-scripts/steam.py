import json,sys,urllib.request,urllib.parse
def get(u):
    r=urllib.request.Request(u,headers={"User-Agent":"research-client/1.0"})
    return json.load(urllib.request.urlopen(r,timeout=30))
for term in sys.argv[1:]:
    s=get("https://store.steampowered.com/api/storesearch/?cc=us&l=en&term="+urllib.parse.quote(term))
    for it in s.get("items",[])[:2]:
        a=get(f"https://store.steampowered.com/api/appdetails?appids={it['id']}&cc=us&l=en")[str(it['id'])]
        if not a["success"]: continue
        d=a["data"]
        print("##",it["id"],d["name"],d.get("type"))
        for m in d.get("movies",[])[:8]:
            print("  ",m["id"],m["name"][:70],[k for k in m if k not in("id","name","thumbnail","highlight")], (m.get("hls_h264") or m.get("mp4",{}).get("max",""))[:140])
