import sys,json; from PIL import Image,ImageDraw
jobs=json.load(open(sys.argv[1])); d=sys.argv[2]; cols=int(sys.argv[4])
im=[Image.open(f"{d}/{j['name']}.png").convert('RGB') for j in jobs]; w=max(i.width for i in im); h=max(i.height for i in im)+18
S=Image.new('RGB',(w*cols,h*((len(im)+cols-1)//cols)),'white'); D=ImageDraw.Draw(S)
for k,(i,j) in enumerate(zip(im,jobs)): x,y=(k%cols)*w,(k//cols)*h; S.paste(i,(x,y+18)); D.text((x+4,y+3),j['name'],fill='black')
S.save(sys.argv[3])
