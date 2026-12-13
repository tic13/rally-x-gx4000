# offline render of arcade bg+sprites from a vram dump using our scroll formulas
import sys
sys.path.insert(0,'/home/claude/rx/tools')
import rxgfx
from PIL import Image
s=rxgfx.load_set('/home/claude/roms/rallyx','rallyx')
ch=rxgfx.chars(s['gfx']); sp=rxgfx.sprites(s['gfx']); pal=s['pal']; lut=s['lut']
v=open(sys.argv[1],'rb').read()
dx=int(sys.argv[3]) if len(sys.argv)>3 else 0
dy=int(sys.argv[4]) if len(sys.argv)>4 else 0
sx=v[0x4d]; sy=(-v[0x4f])&255
im=Image.new('RGB',(288,224))
for y in range(224):
    for x in range(224):
        tx=(x+sx-3+dx)&255; ty=(y+16+sy+dy)&255
        i=(ty>>3)*32+(tx>>3); code=v[0x400+i]; attr=v[0xc00+i]
        px,py=tx&7,ty&7
        if not ((attr>>6)&1)^1==0: pass
        fx=((attr>>6)&1)^1; fy=(attr>>7)&1
        if fx: px=7-px
        if fy: py=7-py
        im.putpixel((x,y),pal[lut[(attr&63)*4+ch[code][py][px]]])
for o in range(0x14,0x20,2):
    c=v[o]; sxx=v[o+1]+((v[0x801+o]&0x80)<<1); syy=241-v[0x800+o]-16; col=v[0x801+o]&63
    g=sp[c>>2]
    for yy in range(16):
        for xx in range(16):
            gx=15-xx if c&1 else xx; gy=15-yy if c&2 else yy
            cc=lut[col*4+g[gy][gx]]
            if cc and 0<=sxx+xx<288 and 0<=syy+yy<224: im.putpixel((sxx+xx,syy+yy),pal[cc])
im.save(sys.argv[2])
