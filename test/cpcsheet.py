import sys,glob
from PIL import Image
d=sys.argv[1]; out=sys.argv[2]
fs=sorted(glob.glob(d+'/*.ppm'))
ims=[Image.open(f).crop((0,0,768,536)).resize((384,268)) for f in fs]
cols=3; rows=(len(ims)+2)//3
o=Image.new('RGB',(cols*392,rows*276),(60,0,60))
for i,im in enumerate(ims): o.paste(im,((i%cols)*392,(i//cols)*276))
o.save(out)
