#!/usr/bin/env python3
"""Original art of the end scene: a red coupe (32x16) and a tower with a flag
(32x32), as 4-bit pens (see e_pal in end.asm). Writes build/endart.bin:
6 sprites of 16x16 pixels, packed two pixels per byte (high nibble first):
car left, car right, tower top-left, top-right, bottom-left, bottom-right."""
import sys, os
CAR = """
................................
................................
..........DDDDDDDDDDDD..........
.........DGGGGGKGGGGGGD.........
........DGGGGGGKGGGGGGGD........
.......DRGGGGGGKGGGGGGGRD.......
...DDDDRRRRRRRRRRRRRRRRRRDDDD...
..DRRRRRRRRRRRRRRRRRRRRRRRRRRD..
.DRRRRRRRRRRRRRRRRRRRRRRRRRYYRD.
.DRRWWRRRRRRRRRRRRRRRRRRRRRYYRD.
.DDDDDDDDDDDDDDDDDDDDDDDDDDDDDD.
..KKKKK.DDDDDDDDDDDDDD.KKKKK....
.KKWWWKK.............KKWWWKK....
.KWWKWWK.............KWWKWWK....
.KKWWWKK.............KKWWWKK....
..KKKKK...............KKKKK.....
""".strip().split('\n')
PEN = {'.': 0, 'R': 1, 'D': 2, 'G': 3, 'K': 4, 'W': 5, 'Y': 6, 'S': 7, 'T': 8,
       'L': 9, 'B': 10, 'O': 11, 'F': 12}

def tower():
    g = [['.'] * 32 for _ in range(32)]
    def box(x0, y0, x1, y1, c):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                g[y][x] = c
    box(15, 0, 15, 6, 'W')                 # mast
    box(16, 0, 21, 3, 'F')                 # flag
    box(8, 7, 23, 9, 'T')                  # roof block
    box(5, 10, 26, 31, 'S')                # wall
    box(5, 10, 26, 10, 'T')
    box(2, 26, 29, 31, 'S')                # wide base
    box(2, 26, 29, 26, 'T')
    for r in range(3):                      # windows
        for c in range(3):
            x, y = 8 + c * 7, 12 + r * 5
            box(x, y, x + 3, y + 2, 'L' if (r + c) % 2 == 0 else 'B')
    box(13, 27, 18, 31, 'O')              # door
    box(17, 29, 17, 29, 'Y')
    return [''.join(r) for r in g]

def sprite(rows, x0, y0):
    out = bytearray()
    px = [PEN[rows[y0 + y][x0 + x]] for y in range(16) for x in range(16)]
    for i in range(0, 256, 2):
        out.append(px[i] << 4 | px[i + 1])
    return bytes(out)

def main(path):
    for r in CAR:
        assert len(r) == 32, (len(r), r)
    assert len(CAR) == 16
    t = tower()
    data = sprite(CAR, 0, 0) + sprite(CAR, 16, 0)
    for y0 in (0, 16):
        for x0 in (0, 16):
            data += sprite(t, x0, y0)
    assert len(data) == 768
    open(path, 'wb').write(data)
    if len(sys.argv) > 2:       # preview
        from PIL import Image
        pal = [(0, 0, 0), (224, 48, 48), (144, 16, 16), (128, 208, 240), (32, 32, 32), (240, 240, 240),
               (240, 224, 64), (160, 160, 176), (80, 80, 112), (240, 208, 96), (64, 112, 192), (144, 80, 32), (48, 208, 80)]
        im = Image.new('RGB', (96, 40))
        for y in range(16):
            for x in range(32):
                im.putpixel((x, y), pal[PEN[CAR[y][x]]])
        for y in range(32):
            for x in range(32):
                im.putpixel((40 + x, y), pal[PEN[t[y][x]]])
        im.resize((96 * 8, 40 * 8), Image.NEAREST).save(sys.argv[2])

if __name__ == '__main__':
    main(sys.argv[1])
