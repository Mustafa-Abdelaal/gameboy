import json,sys,urllib.request,re,subprocess,urllib.parse,os
import imageio_ffmpeg
FF=imageio_ffmpeg.get_ffmpeg_exe()
def txt(u):
    return urllib.request.urlopen(urllib.request.Request(u,headers={"User-Agent":"research-client/1.0"}),timeout=30).read().decode()
def movies(app):
    d=json.loads(txt(f"https://store.steampowered.com/api/appdetails?appids={app}&cc=us&l=en"))[str(app)]["data"]
    return {str(m["id"]):m for m in d["movies"]}
# spec: name:appid:movieid
for spec in sys.argv[1:]:
    name,app,mid=spec.split(":")
    m=movies(app)[mid]; master=m["hls_h264"]
    lines=txt(master).splitlines(); var=[]
    for i,l in enumerate(lines):
        r=re.search(r"RESOLUTION=(\d+)x(\d+)",l)
        if l.startswith("#EXT-X-STREAM-INF") and r:
            var.append((int(r.group(2)),urllib.parse.urljoin(master,lines[i+1])))
    var.sort(); pick=[v for v in var if v[0]<=720][-1]
    out=f"dl/{name}.mp4"
    subprocess.run([FF,"-v","error","-y","-i",pick[1],"-an","-c","copy",out],check=True)
    print(name,pick[0],os.path.getsize(out)//1000000,"MB")
