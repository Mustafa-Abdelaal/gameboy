import json,sys,urllib.request,urllib.parse,time
UA={'User-Agent':'research-client/1.0'}
for q in sys.argv[1:]:
    u='https://www.sakugabooru.com/post.json?'+urllib.parse.urlencode({'tags':q+' order:score','limit':10})
    r=json.load(urllib.request.urlopen(urllib.request.Request(u,headers=UA),timeout=40))
    print('##',q)
    for p in r:
        t=p['tags']
        for drop in ['animated ','effects ','fighting ','smears ','debris ']: t=t.replace(drop,'')
        print(p['id'],p['score'],p['file_size']//1024,'KB|',p.get('source','')[:45],'|',t[:130])
    time.sleep(0.7)
