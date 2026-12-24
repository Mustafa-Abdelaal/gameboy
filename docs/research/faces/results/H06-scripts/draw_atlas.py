"""Draws a 4x2 sheet of cartoon mouths and a 4x1 sheet of eye symbols with plain shapes (needs pillow). Replace the drawings, keep the cells."""
from PIL import Image,ImageDraw; import math,sys,os
S=1024; O=sys.argv[1] if len(sys.argv)>1 else '.'
def cell(f):
    im=Image.new('RGBA',(S,S),(0,0,0,0)); f(ImageDraw.Draw(im)); return im.resize((256,256),Image.LANCZOS)
INK=(70,25,30,255); RED=(150,45,55,255); TNG=(235,120,120,255); W=(255,255,255,255); w=28
def line(d,p,c=INK): d.line(p,fill=c,width=w,joint='curve'); [d.ellipse([x-w/2,y-w/2,x+w/2,y+w/2],fill=c) for x,y in(p[0],p[-1])]
cur=lambda f,a=212,b=812,n=60:[(a+(b-a)*i/n,f(i/n)) for i in range(n+1)]
def shape(d,p,teeth=True,tongue=True):
    m=Image.new('L',(S,S)); ImageDraw.Draw(m).polygon(p,fill=255); q=Image.new('RGBA',(S,S),RED); e=ImageDraw.Draw(q); ys=[y for _,y in p]; 
    if tongue: e.ellipse([330,max(ys)-150,694,max(ys)+170],fill=TNG)
    if teeth: e.rectangle([0,0,S,min(ys)+60],fill=W)
    d._image.paste(q,(0,0),m); line(d,p+p[:2])
M=[lambda d:line(d,cur(lambda t:500)),                                                            # 0 closed line
 lambda d:line(d,cur(lambda t:470+70*abs(math.sin(2*math.pi*t)))),                                # 1 cat mouth
 lambda d:line(d,cur(lambda t:500+35*math.sin(6*math.pi*t))),                                     # 2 wavy, embarrassed
 lambda d:shape(d,[(232,420),(792,420)]+[(512+280*math.cos(a),420+330*math.sin(a)) for a in[math.pi*i/40 for i in range(41)]]),  # 3 big grin
 lambda d:shape(d,[(512+130*math.cos(a),512+170*math.sin(a)) for a in[2*math.pi*i/60 for i in range(60)]],False),                 # 4 small o
 lambda d:shape(d,[(512,380),(740,680),(284,680)],False),                                         # 5 triangle shout
 lambda d:line(d,cur(lambda t:560-240*t*(1-t))),                                                  # 6 sulk
 lambda d:[d.rounded_rectangle([242,410,782,614],60,fill=W,outline=INK,width=w),line(d,[(242,512),(782,512)])]+[line(d,[(x,410),(x,614)]) for x in(377,512,647)]] # 7 grit
def heart(d): d.polygon([(512+16*24*math.sin(a)**3,480-24*(13*math.cos(a)-5*math.cos(2*a)-2*math.cos(3*a)-math.cos(4*a))) for a in[2*math.pi*i/200 for i in range(200)]],fill=(240,60,110,255))
def star(d): d.polygon([(512+(430 if i%2==0 else 190)*math.sin(math.pi*i/5),512-(430 if i%2==0 else 190)*math.cos(math.pi*i/5)) for i in range(10)],fill=(255,205,40,255))
def swirl(d): d.line([(512+r*1.0*math.cos(r/22),512+r*math.sin(r/22)) for r in range(5,430)],fill=INK,width=44,joint='curve')
def cross(d): d.line([(180,180),(844,844)],fill=INK,width=110); d.line([(844,180),(180,844)],fill=INK,width=110)
a=Image.new('RGBA',(1024,512)); [a.paste(cell(f),(i%4*256,i//4*256)) for i,f in enumerate(M)]; a.save(O+'/mouth_atlas.png')
b=Image.new('RGBA',(1024,256)); [b.paste(cell(f),(i*256,0)) for i,f in enumerate((heart,star,swirl,cross))]; b.save(O+'/eye_atlas.png')
