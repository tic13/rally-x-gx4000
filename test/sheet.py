import sys
from PIL import Image
out=sys.argv[1]; fs=sys.argv[2:]
ims=[Image.open(f).convert('RGB') for f in fs]
w=max(i.width for i in ims); h=max(i.height for i in ims)
cols=min(3,len(ims)); rows=(len(ims)+cols-1)//cols
o=Image.new('RGB',(cols*(w+8),rows*(h+8)),(60,0,60))
for n,im in enumerate(ims): o.paste(im,((n%cols)*(w+8),(n//cols)*(h+8)))
o.save(out); print(o.size)
