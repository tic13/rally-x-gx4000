"""Pixel art of the 'powered by dragon' dragon for the start-up screen: 40x24
mode 0 pixels (10 tiles x 3 rows), 2 frames (flame). make() writes the frame
A then B (24 lines x 20 bytes each, CPC mode 0 encoding) with the pens of the
game's palette (build/tables.bin +#100: the 16 inks differ between the games)
nearest to the wanted colours."""
import sys, os
# wanted colours (R, G, B in 0..15)
WANT = {'.': (0, 0, 0), 'K': (0, 0, 0), 'G': (4, 11, 0), 'D': (0, 6, 0), 'Y': (15, 15, 0),
        'W': (13, 13, 15), 'R': (13, 0, 0), 'O': (13, 9, 5), 'L': (15, 15, 10), 'E': (6, 0, 0),
        'B': (11, 4, 0)}
P = {}
BODY = [
"........................................",
"........................................",
"..................DD....................",
".................DGGD.......DDDD........",
"................DGGGGD....DDGGGGD.......",
"...............DGGWKGD...DGGDDGGGD......",
"..............DGGGWWGGD.DGGD..DGGD......",
".............DGGGGGGGGGDGGD....DD.......",
"............DGGGGGGGGGGGGGD.............",
"...........$$GGGGGGGGGGGGGGD............",
"...........$$DDDDGGGGGGGGGGGD...........",
"................DGGGBBBGGGGGGD.......DD.",
"...............DGGGBBBBBGGGGGGD.....DGD.",
"...............DGGGBBBBBBGGGGGGD...DGD..",
"................DGGGBBBBBBGGGGGGDDDDGGD.",
".................DGGGBBBBBGGGGGGGGGGGD..",
"..................DGGGGGGGGGGGGGGGDDD...",
"...................DDGGGGGGGGGGDDD......",
"....................DGGD...DGGD.........",
"....................DGGD...DGGD.........",
"...................DDDDD..DDDDD.........",
"........................................",
"........................................",
"........................................",
]
FIRE_A = [
"...........",
"...........",
"...........",
"...........",
"...........",
"...........",
"...........",
"...LL......",
"..OYYLYO...",
"ROOYYLLYOO$",
".RROYYLYO.$",
"...RROO....",
"...........",
]
FIRE_B = [
"...........",
"...........",
"...........",
"...........",
"...........",
"...........",
"...........",
"...........",
".....OYO...",
"...RROYLLO$",
".....ROYO.$",
"...........",
"...........",
]
def frame(fire):
    g = [list(r) for r in BODY]
    for y, row in enumerate(fire):
        for x, c in enumerate(row):
            if c not in '.$':
                g[y][x] = c
    for y in range(len(g)):
        for x in range(len(g[y])):
            if g[y][x] == '$':
                g[y][x] = 'R'          # open mouth
    return g
def enc(g):
    out = bytearray()
    for row in g:
        assert len(row) == 40, len(row)
        for x in range(0, 40, 2):
            a, b = P[row[x]], P[row[x + 1]]
            v = 0
            for bit, (pa, pb) in enumerate(((7, 6), (3, 2), (5, 4), (1, 0))):
                if a >> bit & 1: v |= 1 << pa
                if b >> bit & 1: v |= 1 << pb
            out.append(v)
    return out
def make(tables_path, out_path):
    t = open(tables_path, 'rb').read()[0x100:0x120]
    inks = []
    for i in range(16):
        v = t[2 * i] | t[2 * i + 1] << 8
        inks.append(((v >> 4) & 15, (v >> 8) & 15, v & 15))
    for c, (r, g, b) in WANT.items():
        P[c] = min(range(16), key=lambda k: (inks[k][0] - r) ** 2 + (inks[k][1] - g) ** 2 * 1.3 + (inks[k][2] - b) ** 2)
    fa, fb = frame(FIRE_A), frame(FIRE_B)
    open(out_path, 'wb').write(enc(fa) + enc(fb))
    return inks
if __name__ == '__main__' and len(sys.argv) > 3:
    inks = make(sys.argv[1], sys.argv[2])
    fa, fb = frame(FIRE_A), frame(FIRE_B)
    from PIL import Image
    pal = {k: tuple(x * 17 for x in inks[k]) for k in range(16)}
    im = Image.new('RGB', (84 * 2, 24))
    for f, g in enumerate((fa, fb)):
        for y, row in enumerate(g):
            for x, c in enumerate(row):
                col = pal[P[c]]
                im.putpixel((f * 84 + x * 2, y), col); im.putpixel((f * 84 + x * 2 + 1, y), col)
    im.resize((84 * 2 * 4, 24 * 4), Image.NEAREST).save(sys.argv[3])
