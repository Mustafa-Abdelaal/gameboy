import json,sys,urllib.request,urllib.parse,time,os
UA={'User-Agent':'research-client/1.0'}
def op(u): return urllib.request.urlopen(urllib.request.Request(u,headers=UA),timeout=90)
for a in sys.argv[1:]:
    name,i=a.split('=')
    p=json.load(op('https://www.sakugabooru.com/post.json?'+urllib.parse.urlencode({'tags':'id:'+i})))[0]
    path=f'clips/{name}.mp4'
    open(path,'wb').write(op(p['file_url']).read())
    print(name,i,p.get('source'),os.path.getsize(path)//1024,'KB')
    time.sleep(1)
