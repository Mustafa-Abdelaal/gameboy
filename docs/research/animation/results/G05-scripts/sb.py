import json,sys,urllib.request,urllib.parse,time
UA={'User-Agent':'research-client/1.0'}
def get(path,params):
    u='https://www.sakugabooru.com/'+path+'?'+urllib.parse.urlencode(params)
    return json.load(urllib.request.urlopen(urllib.request.Request(u,headers=UA),timeout=40))
if sys.argv[1]=='tags':
    for q in sys.argv[2:]:
        r=get('tag.json',{'name':q,'order':'count','limit':8})
        print(q,[(t['name'],t['count']) for t in r]); time.sleep(0.5)
elif sys.argv[1]=='posts':
    for q in sys.argv[2:]:
        r=get('post.json',{'tags':q+' order:score','limit':14})
        print('##',q)
        for p in r:
            print(p['id'],p['score'],p['file_ext'],p['file_size']//1024,'KB','|',p.get('source','')[:40],'|',p['tags'][:200])
        time.sleep(0.7)
