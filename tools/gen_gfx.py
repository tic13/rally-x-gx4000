#!/usr/bin/env python3
"""Convert Rally-X / New Rally-X graphics into GX4000 cartridge data.

Outputs (in build dir):
  tiles.bin    16 pages x 16KB : clut c -> page c//4, offset (c%4)*4096 + code*16
               each tile = 8 rows x 2 screen bytes (left, right), orientation =
               MAME attr flip bits 00 (decode mirrored in X, see rallyx_v.cpp)
  sprpix.bin   4 pages x 16KB : flip f (bit0=x, bit1=y) -> page f, code*256,
               256 pixel indices (0..3), row-major 16x16
  tables.bin   0x000 mirror table (256) for runtime X flip of a screen byte
               0x100 palette playfield (16 x 2 bytes ASIC format)
               0x120 palette sprites   (16 x 2 bytes, pen0 unused)
               0x140 lut (64 cluts x 4 colour indices)
"""
import os, sys
from collections import Counter
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import rxgfx
import font4


def mode0_byte(p0, p1):
    b = 0
    for pen, bits in ((p0, (7, 3, 5, 1)), (p1, (6, 2, 4, 0))):
        for i, bitpos in enumerate(bits):
            if pen >> i & 1:
                b |= 1 << bitpos
    return b


def mode1_byte(px):
    b = 0
    for n, pen in enumerate(px):
        if pen & 1: b |= 0x80 >> n
        if pen & 2: b |= 0x08 >> n
    return b


def mode0_pens(b):
    out = []
    for bits in ((7, 3, 5, 1), (6, 2, 4, 0)):
        out.append(sum(((b >> bp) & 1) << i for i, bp in enumerate(bits)))
    return out


def mode1_pens(b):
    return [((b >> (7 - n)) & 1) | (((b >> (3 - n)) & 1) << 1) for n in range(4)]


def asic_colour(rgb):
    r, g, b = (min(15, (c + 8) // 17) for c in rgb)
    return bytes([(r << 4) | b, g])


def tile_pixels(chars, code, attr):
    """MAME-exact 8x8 pixel (pen index 0..3) for tile code/attr flip bits."""
    g = chars[code]
    flipx = ((attr >> 6) & 1) ^ 1
    flipy = (attr >> 7) & 1
    rows = [list(r) for r in g]
    if flipx:
        rows = [r[::-1] for r in rows]
    if flipy:
        rows = rows[::-1]
    return rows


def halve(row_cols, counts):
    """8 colours -> 4 colours for mode 0; prefer the rarer colour of each pair."""
    out = []
    for i in range(0, 8, 2):
        a, b = row_cols[i], row_cols[i + 1]
        if a == b or counts[a] < counts[b]:
            out.append(a)
        elif counts[b] < counts[a]:
            out.append(b)
        else:
            out.append(a)
    return out


NUM_CODES = [0xA0, 0xA1, 0xA2, 0xA3, 0xA4, 0xA5, 0xA6, 0xA7, 0xA8, 0xAA, 0xAB, 0xAC]

HUD_CLUTS = {'rallyx': [5, 6, 9, 10, 13, 14, 15, 16, 17, 18, 22, 28, 32, 35, 38, 39, 40, 41, 42, 43, 47, 48, 49, 50, 53]}
HUD_CLUTS['nrallyx'] = HUD_CLUTS['rallyx']


def build(romdir, game, outdir, mode=0, mode1_inks=None):
    s = rxgfx.load_set(romdir, game)
    chars = rxgfx.chars(s['gfx'])
    sprites = rxgfx.sprites(s['gfx'])
    pal, lut = s['pal'], s['lut']

    tiles = bytearray(16 * 16384)
    fmap = font4.code_map()
    for clut in range(64):
        base = (clut // 4) * 16384 + (clut % 4) * 4096
        for code in range(256):
            px = tile_pixels(chars, code, 0x40)
            cols = [[(lut[clut * 4 + v] if lut[clut * 4 + v] != 1 else 0) for v in r] for r in px]
            counts = Counter(c for r in cols for c in r)
            if mode == 0 and code in NUM_CODES:
                # points numbers: plain background, the digits are overlaid by sprites
                bgc = lut[clut * 4 + 2]
                bgc = 0 if bgc == 1 else bgc
                for y in range(8):
                    tiles[base + code * 16 + y * 2] = mode0_byte(bgc, bgc)
                    tiles[base + code * 16 + y * 2 + 1] = mode0_byte(bgc, bgc)
                continue
            is_logo = font4.LOGO_FIRST <= code < font4.LOGO_FIRST + 7
            if mode == 0 and (code in fmap or is_logo):
                # text: hand-made 3x7 font (and namco logo) in the glyph's own pen
                pens = Counter(v for r in px for v in r if v)
                fg = pens.most_common(1)[0][0] if pens else 3
                g = font4.logo_pens(code, fg) if is_logo else font4.glyph_pens(fmap[code], fg)
                for y in range(8):
                    c = [(lut[clut * 4 + v] if lut[clut * 4 + v] != 1 else 0) for v in g[y]]
                    tiles[base + code * 16 + y * 2] = mode0_byte(c[0], c[1])
                    tiles[base + code * 16 + y * 2 + 1] = mode0_byte(c[2], c[3])
                continue
            for y in range(8):
                if mode == 0:
                    h = halve(cols[y], counts)
                    lb, rb = mode0_byte(h[0], h[1]), mode0_byte(h[2], h[3])
                else:
                    m = [mode1_inks.get(c, 0) for c in cols[y]]
                    lb, rb = mode1_byte(m[:4]), mode1_byte(m[4:])
                tiles[base + code * 16 + y * 2] = lb
                tiles[base + code * 16 + y * 2 + 1] = rb

    sprpix = bytearray(4 * 16384)
    for f in range(4):
        for code in range(64):
            g = sprites[code]
            rows = [list(r) for r in g]
            if f & 1:
                rows = [r[::-1] for r in rows]
            if f & 2:
                rows = rows[::-1]
            off = f * 16384 + code * 256
            for y in range(16):
                for x in range(16):
                    sprpix[off + y * 16 + x] = rows[y][x]

    tables = bytearray(0x400)
    for b in range(256):
        if mode == 0:
            p = mode0_pens(b)
            tables[b] = mode0_byte(p[1], p[0])
        else:
            p = mode1_pens(b)
            tables[b] = mode1_byte(p[::-1])
    for i in range(16):
        if mode == 0:
            # ink 1 is free (arcade colour 1 is black like 0): white, shared with the HUD
            tables[0x100 + i * 2:0x102 + i * 2] = asic_colour(pal[15] if i == 1 else pal[i])
        tables[0x120 + i * 2:0x122 + i * 2] = asic_colour(pal[i])
    if mode == 1:
        inv = {v: k for k, v in mode1_inks.items()}
        for i in range(4):
            tables[0x100 + i * 2:0x102 + i * 2] = asic_colour(pal[inv.get(i, 0)])
    tables[0x140:0x240] = bytes(lut)
    # points numbers: digit masks (pen 0 pixels, bit 7 = left), 8 bytes per code #A0..#AF
    for code in NUM_CODES:
        px = tile_pixels(chars, code, 0x40)
        for y in range(8):
            tables[0x340 + (code - 0xA0) * 8 + y] = sum(0x80 >> x for x in range(8) if px[y][x] == 0)
    # radar dot shapes (8 x 4x4, pen 0..3), see dotlayout in rallyx.cpp
    dots = rxgfx.dots(s['dots'])
    for d in range(8):
        for y in range(4):
            for x in range(4):
                tables[0x240 + d * 16 + y * 4 + x] = dots[d][y][x]
    # bullet palette (colours 0x10..0x13)
    for i in range(4):
        tables[0x2C0 + i * 2:0x2C2 + i * 2] = asic_colour(pal[0x10 + i])

    # ---- HUD tiles (mode 1, 4 inks) for the panel cluts
    hud_inks = {0: 0, 1: 0, 15: 1, 14: 1, 12: 1, 5: 1, 2: 2, 11: 2, 6: 2, 3: 3, 10: 3, 8: 3, 7: 3, 4: 3, 9: 1, 13: 1}
    hud_cluts = HUD_CLUTS[game]
    hud = bytearray(((len(hud_cluts) + 3) // 4) * 16384)
    for slot, clut in enumerate(hud_cluts):
        base = (slot // 4) * 16384 + (slot % 4) * 4096
        tables[0x300 + clut] = 0x80 | slot
        for code in range(256):
            px = tile_pixels(chars, code, 0x40)
            for y in range(8):
                m = [hud_inks[lut[clut * 4 + v]] for v in px[y]]
                hud[base + code * 16 + y * 2] = mode1_byte(m[:4])
                hud[base + code * 16 + y * 2 + 1] = mode1_byte(m[4:])
    # mode 1 mirror table at 0x200
    for b in range(256):
        p = mode1_pens(b)
        tables[0x200 + b] = mode1_byte(p[::-1])
    # HUD palette at 0x2E0 (4 inks)
    for i, c in enumerate((0, 15, 2, 3)):
        tables[0x2E0 + i * 2:0x2E2 + i * 2] = asic_colour(pal[c])
    # ---- radar mini tiles: 4x4 sprite pens per tile, 4 flip variants (attr bits 6,7),
    # clut of the radar (0x23 in Rally-X); pen 0 -> 1 (opaque black)
    radar = bytearray(16384)
    rclut = 0x23
    for f in range(4):
        for code in range(256):
            px = tile_pixels(chars, code, f << 6)
            cols = [[lut[rclut * 4 + v] for v in r] for r in px]
            counts = Counter(c for r in cols for c in r)
            for y in range(4):
                r0 = halve(cols[y * 2], counts)
                r1 = halve(cols[y * 2 + 1], counts)
                for x in range(4):
                    # one arcade row per radar row: a radar pixel is twice as tall
                    # as wide on screen, so this keeps the flags square
                    c = r1[x] if not (f & 2) else r0[x]
                    if code == 0xC6:
                        c = counts.most_common(1)[0][0]   # flag dot: drawn by the engine (update_flags)
                    radar[f * 4096 + code * 16 + y * 4 + x] = c or 1
    os.makedirs(outdir, exist_ok=True)
    open(os.path.join(outdir, 'hud.bin'), 'wb').write(hud)
    open(os.path.join(outdir, 'radar.bin'), 'wb').write(radar)
    open(os.path.join(outdir, 'tiles.bin'), 'wb').write(tiles)
    open(os.path.join(outdir, 'sprpix.bin'), 'wb').write(sprpix)
    open(os.path.join(outdir, 'tables.bin'), 'wb').write(tables)
    open(os.path.join(outdir, 'prg.bin'), 'wb').write(s['prg'])
    return s


if __name__ == '__main__':
    build(sys.argv[1], sys.argv[2], sys.argv[3], int(sys.argv[4]) if len(sys.argv) > 4 else 0)
