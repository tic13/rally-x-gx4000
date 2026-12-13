# Rally-X / New Rally-X graphics decoding (layouts from MAME rallyx.cpp)
import os, sys
sys.path.insert(0, os.path.dirname(__file__))
def bit(data, n):
    return (data[n >> 3] >> (7 - (n & 7))) & 1

def decode(data, w, h, planes, xoff, yoff, size, count):
    out = []
    for t in range(count):
        base = t * size
        g = []
        for y in range(h):
            row = []
            for x in range(w):
                v = 0
                for p in planes:
                    v = (v << 1) | bit(data, base + p + xoff[x] + yoff[y])
                row.append(v)
            g.append(row)
        out.append(g)
    return out

CHAR_X = [64, 65, 66, 67, 0, 1, 2, 3]
CHAR_Y = [i * 8 for i in range(8)]
SPR_X = [64, 65, 66, 67, 128, 129, 130, 131, 192, 193, 194, 195, 0, 1, 2, 3]
SPR_Y = [i * 8 for i in range(8)] + [256 + i * 8 for i in range(8)]

def chars(gfx):
    return decode(gfx, 8, 8, [0, 4], CHAR_X, CHAR_Y, 128, len(gfx) * 8 // 128)

def sprites(gfx):
    return decode(gfx, 16, 16, [0, 4], SPR_X, SPR_Y, 512, len(gfx) * 8 // 512)

def dots(prom):
    # 4x4, 8 dots, planes {6,7}, x {0,8,16,24}, y {0,32,64,96}, 128 bits each
    return decode(prom, 4, 4, [6, 7], [0, 8, 16, 24], [0, 32, 64, 96], 128, 8)

def weights(res, pulldown=0):
    n = len(res)
    def v(bits):
        g = sum(1 / r for r, b in zip(res, bits) if b)
        gt = sum(1 / r for r in res) + (1 / pulldown if pulldown else 0)
        return g / gt
    full = v([1] * n)
    return [v([1 if j == i else 0 for j in range(n)]) / full * 255 for i in range(n)]

def palette(prom):
    rw = weights([1000, 470, 220]); bw = weights([470, 220], 1000)
    out = []
    for c in prom[:32]:
        r = sum(w for i, w in enumerate(rw) if c >> i & 1)
        g = sum(w for i, w in enumerate(rw) if c >> (3 + i) & 1)
        b = sum(w for i, w in enumerate(bw) if c >> (6 + i) & 1)
        out.append((round(r), round(g), round(b)))
    return out

def load_set(romdir, game):
    j = lambda *n: b''.join(open(os.path.join(romdir, x), 'rb').read() for x in n)
    if game == 'rallyx':
        prg = j('1b', 'rallyxn.1e', 'rallyxn.1h', 'rallyxn.1k')
        gfx = j('8e'); pal = j('rx1-1.11n'); lut = j('rx1-7.8p')
    else:
        r = lambda n: open(os.path.join(romdir, n), 'rb').read()
        p = [r('nrx_prg1.1d'), r('nrx_prg2.1e'), r('nrx_prg3.1k'), r('nrx_prg4.1l')]
        prg = p[0][:0x800] + p[1][:0x800] + p[0][0x800:] + p[1][0x800:] + \
              p[2][:0x800] + p[3][:0x800] + p[2][0x800:] + p[3][0x800:]
        gfx = j('nrx_chg1.8e', 'nrx_chg2.8d'); pal = j('nrx1-1.11n'); lut = j('nrx1-7.8p')
    dotp = j('rx1-6.8m')
    return dict(prg=prg, gfx=gfx, pal=palette(pal), lut=[x & 15 for x in lut], dots=dotp)
