#!/usr/bin/env python3
"""Build the GX4000 cartridge (.cpr) from MAME ROM sets.

usage: build.py <romdir> <game> [mode]
"""
import os, sys, struct, subprocess
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)
import gen_gfx
import dragon

SJASM = os.environ.get('SJASMPLUS', 'sjasmplus')


def patch(rom, addr, data, expect=None):
    if expect is not None:
        cur = bytes(rom[addr:addr + len(expect)])
        if cur != bytes(expect):
            raise SystemExit(f'patch at {addr:04X}: expected {bytes(expect).hex()} got {cur.hex()}')
    rom[addr:addr + len(data)] = bytes(data)


def common_patches(rom, stub_at, di_sites, ei_sites):
    # reset -> boot stub in free ROM space (both ROMs enabled at reset)
    patch(rom, 0x0000, [0xC3, stub_at & 0xFF, stub_at >> 8], [0xC3, 0x00, 0x38])
    stub = [0x01, 0x81, 0xDF, 0xED, 0x49,  # ld bc,#DF81 / out (c),c : upper ROM = cart page 1
            0xC3, 0x00, 0xC0]              # jp #C000
    patch(rom, stub_at, stub, [0] * len(stub))
    # "soft DI/EI": the game disables interrupts around its car/enemy updates; a
    # real DI also delays our raster events (mode/scroll at line 22 -> a wrong
    # line and a shifted map for a frame). DI -> RST #28 (sets a flag), EI ->
    # RST #30 (clears it); the game IRQ is postponed while the flag is set.
    # (#0030 was the IM 0 entry of the original IRQ, unused with our IM 1)
    patch(rom, 0x0028, [0xC3, 0x03, 0xA2], [0, 0, 0])            # jp soft_di
    patch(rom, 0x0030, [0xC3, 0x06, 0xA2], [0xC3, 0xF0, 0x01])   # jp soft_ei
    for a in di_sites:
        patch(rom, a, [0xEF], [0xF3])
    for a in ei_sites:
        patch(rom, a, [0xF7], [0xFB])
    # IM 1: RST #38 (was "jr #0000") -> jr #002C -> jp RUN_BASE (irq_entry)
    patch(rom, 0x0038, [0x18, 0xF2], [0x18, 0xC6])
    patch(rom, 0x002C, [0xC3, 0x00, 0xA2], [0, 0, 0])
    patch(rom, 0x003A, [0xED, 0x56], [0xED, 0x46])


def flag_check_patch(rom, mainloop, flagchk, free):
    """The arcade looks for a picked-up flag only in phase 3 of its main loop
    (1 of 5 phases; the car moves in phases 0, 2 and 4). It needs about one
    main loop per 60 Hz frame; the port does ~34/s and the car moves in bigger
    steps between checks, so it sometimes drives over a flag (or a rock) without taking it.
    Copy of the flag and rock tests also at the start of phases 0 and 1 (= after the
    moves of phases 4 and 0; phase 3 already follows the move of phase 2)."""
    code = bytes(rom[flagchk:flagchk + 0x44])     # ld ix,player .. djnz (jp z,pickup inside)
    assert code[:4] == bytes.fromhex('DD216880') and code[-2:] == bytes([0x10, 0xF3]), code.hex()
    # then the rock test, as in phase 3 (not while the start-of-life counter runs)
    rock = bytes(rom[flagchk + 0x44:flagchk + 0x51])
    assert rock[:5] == bytes.fromhex('3A4C82A7C2') and rock[7:11] == bytes.fromhex('1AFE03CA'), rock.hex()
    tail = [0x3A, 0x4C, 0x82,           # ld a,(kill_flag)
            0xA7,                       # and a
            0x20, 6,                    # jr nz,.out
            0xCD] + list(lst_label('ch_rock').to_bytes(2, 'little')) + [  # ld a,(de) / cp 3: rock under the car? (ch_rock: the invincible cheat)
            0xCA, rock[11], rock[12]]   # jp z,player_killed_by_rock
    # skipped when the car has not moved since the last test (most loop passes)
    C = 0xBBFC                          # last cell (2), offsets x, y (free engine RAM)
    pre = [0x2A, 0x79, 0x80,            # ld hl,(player cell)
           0xED, 0x5B, C & 0xFF, C >> 8,  # ld de,(C)
           0xB7, 0xED, 0x52,            # or a / sbc hl,de
           0x20, 16,                    # jr nz,.do
           0x3A, 0x6D, 0x80,            # ld a,(offset x)
           0x21, (C + 2) & 0xFF, (C + 2) >> 8,  # ld hl,C+2
           0xBE, 0x20, 7,               # cp (hl) / jr nz,.do
           0x3A, 0x6F, 0x80,            # ld a,(offset y)
           0x23, 0xBE]                  # inc hl / cp (hl)
    do = [0x2A, 0x79, 0x80, 0x22, C & 0xFF, C >> 8,          # .do: save cell
          0x3A, 0x6D, 0x80, 0x32, (C + 2) & 0xFF, C >> 8,     # and offsets
          0x3A, 0x6F, 0x80, 0x32, (C + 3) & 0xFF, C >> 8]
    body = do + list(code) + tail
    r = [0xDD, 0xE5,                    # push ix
         0x3A, 0x22, 0x80,              # ld a,($8022)
         0xFE, 0x02,                    # cp 2
         0x30, len(pre) + 2 + len(body)]  # jr nc,.out
    r += pre + [0x28, len(body)]        # jr z,.out (same place)
    r += body
    r += [0xDD, 0xE1,                   # .out: pop ix
          0x3A, 0x50, 0x80,             # ld a,($8050) (the instruction replaced)
          0xC9]                         # ret
    # flag taken here: the pickup routine ends in the rest of phase 3, which
    # moves on to the next phase; without this the phase we are in (0: the
    # player's turn at a corner) was skipped and the car could run on into a wall
    j = len(code) - 5                   # ... jp z,pickup / djnz
    assert code[j] == 0xCA, code.hex()
    pickup = code[j + 1] | code[j + 2] << 8
    tramp = free + len(r)
    k = r.index(0xDD, 9 + len(pre) + 2 + len(do)) + j   # jp z inside the copy
    assert r[k] == 0xCA and (r[k + 1] | r[k + 2] << 8) == pickup
    r[k + 1], r[k + 2] = tramp & 0xFF, tramp >> 8
    r += [0xE5,                         # push hl
          0x21, 0x22, 0x80,             # ld hl,$8022
          0x35,                         # dec (hl)  (the pickup routine increments it)
          0xE1,                         # pop hl
          0xC3, pickup & 0xFF, pickup >> 8]  # jp pickup
    assert len(r) <= 0xA0
    patch(rom, free, r, [0] * len(r))
    patch(rom, mainloop + 3, [0xCD, free & 0xFF, free >> 8], [0x3A, 0x50, 0x80])


def enemy_phase_patch(rom, call_site, enemies, free):
    """The enemies only choose their way (and see the walls) in phase 1 of the
    main loop, but the IRQ moves them every tick. The arcade does ~60 loops per
    second; the port ~30, so an enemy sometimes went past the middle of a
    square before it was told to turn and drove through a wall. Extra phase 5
    (enemies again) before the end of the loop: phase 1 twice per loop, about
    as often per second as on the arcade. Only with the menu option
    "IA COCHES" on (AI_FLAG, #BBFA)."""
    assert bytes(rom[call_site:call_site + 3])[0] == 0xCD
    end = rom[call_site + 1] | rom[call_site + 2] << 8
    F = 0xBBFA                                  # AI_FLAG (menu option "IA COCHES")
    r = [0x3D,                                  # dec a
         0x20, 7,                               # jr nz,.end (phase 6)
         0x3A, F & 0xFF, F >> 8,                # ld a,(AI_FLAG)
         0xB7,                                  # or a
         0xC2, enemies & 0xFF, enemies >> 8,    # jp nz,enemies (they end with inc ($8022))
         0xCD, end & 0xFF, end >> 8,            # .end: call end-of-loop routine (as before)
         0xC3, (call_site + 3) & 0xFF, (call_site + 3) >> 8]  # jp back (xor a / ld ($8022),a)
    patch(rom, free, r, [0] * len(r))
    patch(rom, call_site, [0xC3, free & 0xFF, free >> 8])


def mapfast_patch(rom, game):
    """Faster map row/column writers (src/mapfast.asm): same tiles, written in the
    same order, ~3x faster. Replaces the row routine, the column loop and the
    cell->tile routine; simple-cell tables precomputed from the ROM table."""
    if game == 'rallyx':
        L = dict(ROW_AT=0x1162, COL_AT=0x10FE, CELL_AT=0x131E, FREE1=0x34E0, FREE2=0x3700, MARK_AT=0x37A0, MROW1_AT=0x3590, MROW2_AT=0x35B0, MCOL_AT=0x3E40,
                 TC=0x223B, TCODE=0x225F, SPAGE=0x36)
        ts = 0x2288
        orig = {0x1162: 'C5D506202A5880CD1E13', 0x10FE: '0620482A5880CD1E13',
                0x131E: 'C5D5E57CFE38D2B513'}
    else:
        L = dict(ROW_AT=0x1314, COL_AT=0x12B0, CELL_AT=0x150C, FREE1=0x3588, FREE2=0x3F50, MARK_AT=0x37C8, MROW1_AT=0x3767, MROW2_AT=0x37E6, MCOL_AT=0x3FC0,
                 TC=0x2505, TCODE=0x2529, SPAGE=0x37)
        ts = 0x2552
        orig = {0x1314: 'C5D506202A5880CD0C15', 0x12B0: '0620482A5880CD0C15',
                0x150C: 'C5D5E57CFE38D2A315'}
    for a, h in orig.items():
        assert bytes(rom[a:a + len(h) // 2]).hex().upper() == h, (hex(a), bytes(rom[a:a + 10]).hex())
    # simple cells (value 0..7): code = (v & #1F) | #80, attr = (v & #C0) | #15, +1 if bit 5
    sp = L['SPAGE'] << 8
    code = [(v & 0x1F) | 0x80 for v in rom[ts:ts + 72]]
    attr = [((v & 0xC0) | 0x15) + (1 if v & 0x20 else 0) for v in rom[ts:ts + 72]]
    patch(rom, sp, code, [0] * 72)
    patch(rom, sp + 0x80, attr, [0] * 72)
    tmp = os.path.join(ROOT, 'build', 'mapfast')
    os.makedirs(tmp, exist_ok=True)
    outs = dict(OUT_ROW='row', OUT_FREE1='free1', OUT_COL='col', OUT_CELL='cell', OUT_FREE2='free2', OUT_MARK='mark', OUT_MROW1='mrow1', OUT_MROW2='mrow2', OUT_MCOL='mcol')
    defs = ['-D%s=%d' % kv for kv in L.items()]
    defs += ['-D%s="%s"' % (k, os.path.join(tmp, v + '.bin')) for k, v in outs.items()]
    r = subprocess.run([SJASM, '--nologo', '--msg=war', '--lst=' + os.path.join(tmp, game + '.lst')]
                       + defs + ['mapfast.asm'], cwd=os.path.join(ROOT, 'src'), capture_output=True, text=True)
    if r.returncode:
        print(r.stdout, r.stderr)
        raise SystemExit('mapfast assembly failed')
    at = dict(row='ROW_AT', free1='FREE1', col='COL_AT', cell='CELL_AT', free2='FREE2', mark='MARK_AT', mrow1='MROW1_AT', mrow2='MROW2_AT', mcol='MCOL_AT')
    for name, key in at.items():
        b = open(os.path.join(tmp, name + '.bin'), 'rb').read()
        a = L[key]
        if key.startswith('FREE') or key in ('MARK_AT', 'MROW1_AT', 'MROW2_AT', 'MCOL_AT'):
            patch(rom, a, b, [0] * len(b))
        else:
            patch(rom, a, b)
    # smoke screen: "ld hl,#8291" after the 3x3 block -> call smoke_mark (marks its rows)
    sm = None
    for l in open(os.path.join(tmp, game + '.lst'), errors='replace'):
        p_ = l.split()
        if len(p_) >= 3 and p_[2] == 'smoke_mark:':
            sm = int(p_[1], 16)
    hook = 0x0E50 if game == 'rallyx' else 0x1002
    patch(rom, hook, [0xCD, sm & 0xFF, sm >> 8], [0x21, 0x91, 0x82])



def collfast_patch(rom, game):
    """Faster car-vs-car collision loop (src/collfast.asm): same reads and results."""
    if game == 'rallyx':
        L = dict(COLL_AT=0x15D7, AFTER=0x1627, DIST=0x16C3, HIT=0x167A, QPAGE=0x2F, SLOW_AT=0x3560)
    else:
        L = dict(COLL_AT=0x17C5, AFTER=0x1815, DIST=0x18B1, HIT=0x1868, QPAGE=0x36, SLOW_AT=0x3748)
    assert bytes(rom[L['COLL_AT']:L['COLL_AT'] + 10]).hex().upper() == 'DD218880FD21A8800607'
    tmp = os.path.join(ROOT, 'build', 'collfast')
    os.makedirs(tmp, exist_ok=True)
    outs = dict(OUT_CMAIN='main', OUT_CSLOW='slow')
    defs = ['-D%s=%d' % kv for kv in L.items()]
    defs += ['-D%s="%s"' % (k, os.path.join(tmp, v + '.bin')) for k, v in outs.items()]
    r = subprocess.run([SJASM, '--nologo', '--msg=war', '--lst=' + os.path.join(tmp, game + '.lst')]
                       + defs + ['collfast.asm'], cwd=os.path.join(ROOT, 'src'), capture_output=True, text=True)
    if r.returncode:
        print(r.stdout, r.stderr)
        raise SystemExit('collfast assembly failed')
    patch(rom, L['COLL_AT'], open(os.path.join(tmp, 'main.bin'), 'rb').read())
    b = open(os.path.join(tmp, 'slow.bin'), 'rb').read()
    patch(rom, L['SLOW_AT'], b, [0] * len(b))

def lst_label(name):
    """address of a label in build/main.lst (the engine, assembled before)"""
    for l in open(os.path.join(ROOT, 'build', 'main.lst'), errors='replace'):
        p_ = l.split()
        if len(p_) >= 3 and name + ':' in p_[2:] and len(p_[1]) == 4:
            return int(p_[1], 16)
    raise SystemExit('no label ' + name)


def cheat_patch(rom, game):
    """Pause menu cheats: the game calls the engine stubs ch_* (cartridge page 1,
    upper ROM) at the player/enemy car test (game IRQ), the rock test, the fuel
    work of each frame and the round counter increment."""
    if game == 'rallyx':
        car, rock, fuel, rnd, smoke = 0x03AA, 0x15D1, 0x1C84, 0x07BD, 0x0DDB
    else:
        car, rock, fuel, rnd, smoke = 0x03B0, 0x17BF, 0x1EE5, 0x08BF, 0x0F8D
    def call(at, label, expect, pad=0):
        a = lst_label(label)
        patch(rom, at, [0xCD, a & 0xFF, a >> 8] + [0] * pad, expect)
    call(car, 'ch_car', [0xFE, 0x0B, 0x30, 0x09], 1)
    call(rock, 'ch_rock', [0x1A, 0xFE, 0x03])
    call(fuel, 'ch_fuel', [0xDD, 0x2A, 0x8E, 0x89], 1)
    call(rnd, 'ch_round', [0x2A, 0x8A, 0x89])
    call(smoke, 'ch_smoke', [0xED, 0x5B, 0x8E, 0x89], 1)
    # score + 10: saturates at 99999990 (jp ch_add)
    a = lst_label('ch_add')
    patch(rom, 0x1DF5 if game == 'rallyx' else 0x210F, [0xC3, a & 0xFF, a >> 8], [0x2A, 0x90, 0x89])


def patch_rallyx(rom):
    common_patches(rom, 0x2D00, (0x0EC2, 0x100D, 0x1055, 0x13D7), (0x0F2C, 0x10C8, 0x10FD, 0x142A))
    # OUT ($00),A (interrupt vector on the arcade) -> NOP NOP
    for a in (0x003F, 0x059A, 0x0764):
        patch(rom, a, [0, 0], [0xD3, 0x00])
    # reads of P2 ($A080, also the watchdog address) -> mailbox $A280
    for a in (0x056F, 0x072B, 0x14E7):
        patch(rom, a + 1, [0xF0, 0xA1], [0x80, 0xA0])
    # $2972: A = (A&15)*((HL)&15) by repeated addition (writing the unused latch
    # $A170 each time) - 18% of the CPU in game. Replace with a table at $2E00.
    patch(rom, 0x2E00, [(b * c) & 0xFF for b in range(16) for c in range(16)], [0] * 256)
    patch(rom, 0x2972, [0xE5, 0xC5, 0xE6, 0x0F, 0x07, 0x07, 0x07, 0x07, 0x4F, 0x7E, 0xE6, 0x0F,
                        0xB1, 0x6F, 0x26, 0x2E, 0x7E, 0xC1, 0xE1, 0xC9],
          [0xE5, 0xC5, 0xE6, 0x0F, 0x47, 0x7E, 0xE6, 0x0F, 0x4F, 0xAF, 0x80, 0x32, 0x70, 0xA1,
           0x0D, 0x20, 0xF9, 0xC1, 0xE1, 0xC9])
    # $16C3: L = L-2+q(A), A = L ; q = loop count of "a+=$23; while !(a&$80): a-=$18"
    def q(a):
        a = (a + 0x23) & 0xFF
        n = 0
        while not (a & 0x80):
            n += 1
            a = (a - 0x18) & 0xFF
        return n
    patch(rom, 0x2F00, [q(a) for a in range(256)], [0] * 256)
    patch(rom, 0x16C3, [0xE5, 0x6F, 0x26, 0x2F, 0x7E, 0xE1, 0x85, 0xD6, 0x02, 0x6F, 0xA7, 0xC9],
          [0x2D, 0x2D, 0xC6, 0x23, 0xCB, 0x7F, 0x20, 0x05, 0x2C, 0xD6, 0x18, 0x18])
    # $2437: BANG trigger = 255-iteration loop pulsing $A180 -> flag in mailbox $A1F2
    patch(rom, 0x2437, [0x3E, 0x01, 0x32, 0xF2, 0xA1, 0xAF, 0, 0, 0, 0, 0],
          [0x3E, 0xFF, 0x3D, 0x32, 0x80, 0xA1, 0x32, 0x70, 0xA1, 0x20, 0xF7])
    # reads of DSW ($A100, also a sound register) -> mailbox $A300
    for a in (0x044B, 0x04F5):
        patch(rom, a + 1, [0xF1, 0xA1], [0x00, 0xA1])
    flag_check_patch(rom, 0x0A7A, 0x1586, 0x2D20)
    enemy_phase_patch(rom, 0x0AB0, 0x0B24, 0x2DC0)


def qtable():
    def q(a):
        a = (a + 0x23) & 0xFF
        n = 0
        while not (a & 0x80):
            n += 1
            a = (a - 0x18) & 0xFF
        return n
    return [q(a) for a in range(256)]


def patch_nrallyx(rom):
    common_patches(rom, 0x3580, (0x1074, 0x11BF, 0x1207, 0x15C5), (0x10DE, 0x127A, 0x12AF, 0x1618))
    for a in (0x003F, 0x0592, 0x0866):
        patch(rom, a, [0, 0], [0xD3, 0x00])
    for a in (0x0567, 0x082D, 0x16D5):
        patch(rom, a + 1, [0xF0, 0xA1], [0x80, 0xA0])
    for a in (0x045B, 0x0505):
        patch(rom, a + 1, [0xF1, 0xA1], [0x00, 0xA1])
    # division loop -> table at $3600 (same routine as Rally-X $16C3)
    patch(rom, 0x3600, qtable(), [0] * 256)
    patch(rom, 0x18B1, [0xE5, 0x6F, 0x26, 0x36, 0x7E, 0xE1, 0x85, 0xD6, 0x02, 0x6F, 0xA7, 0xC9],
          [0x2D, 0x2D, 0xC6, 0x23, 0xCB, 0x7F, 0x20, 0x05, 0x2C, 0xD6, 0x18, 0x18])
    # BANG: 255 writes to $A180 -> flag for the AY engine
    patch(rom, 0x28B2, [0x21, 0x80, 0xA1, 0x3E, 0x01, 0x32, 0xF2, 0xA1, 0xAF],
          [0x21, 0x80, 0xA1, 0x3E, 0xFF, 0x77, 0x3D, 0x20, 0xFC])
    flag_check_patch(rom, 0x0C2C, 0x1774, 0x3E90)
    enemy_phase_patch(rom, 0x0C62, 0x0CD6, 0x3F40)


def write_cpr(path, pages):
    chunks = b''
    for i, p in enumerate(pages):
        assert len(p) == 0x4000
        chunks += b'cb%02d' % i + struct.pack('<I', 0x4000) + p
    data = b'AMS!' + chunks
    open(path, 'wb').write(b'RIFF' + struct.pack('<I', len(data)) + data)


def main():
    romdir, game = sys.argv[1], sys.argv[2]
    mode = int(sys.argv[3]) if len(sys.argv) > 3 else 0
    bdir = os.path.join(ROOT, 'build')
    s = gen_gfx.build(romdir, game, bdir, mode)
    import subprocess as _sp
    _sp.check_call([sys.executable, os.path.join(ROOT, 'tools', 'endart.py'), os.path.join(bdir, 'endart.bin')])
    dragon.make(os.path.join(bdir, 'tables.bin'), os.path.join(bdir, 'dragon.bin'))
    defs = ['-DGAME_NRX=1'] if game != 'rallyx' else []
    defs += os.environ.get('EXTRA_DEFS', '').split()
    r = subprocess.run([SJASM, '--nologo', '--msg=war', '--lst=../build/main.lst'] + defs + ['main.asm'],
                       cwd=os.path.join(ROOT, 'src'), capture_output=True, text=True)
    print(r.stdout, r.stderr)
    if r.returncode:
        raise SystemExit('assembly failed')
    rom = bytearray(s['prg'])
    if game == 'rallyx':
        patch_rallyx(rom)
    else:
        patch_nrallyx(rom)
    if not os.environ.get('NOMAPFAST'):
        mapfast_patch(rom, game)
    if not os.environ.get('NOCOLLFAST'):
        collfast_patch(rom, game)
    if os.environ.get('ROUND'):
        # test only: every round starts as round N (the level counter is set instead of incremented)
        n = int(os.environ['ROUND'])
        at, free, back = (0x7C0, 0x2FC0, 0x7C5) if game == 'rallyx' else (0x8C2, 0x3F26, 0x8C7)
        stub = [0x36, n + 1, 0xAF, 0x2A, 0x8C, 0x89, 0xC3, back & 0xFF, back >> 8]
        patch(rom, free, stub, [0] * len(stub))
        patch(rom, at, [0xC3, free & 0xFF, free >> 8], [0x34, 0xAF, 0x2A])
    cheat_patch(rom, game)
    page1 = open(os.path.join(bdir, 'page1.bin'), 'rb').read()
    tiles = open(os.path.join(bdir, 'tiles.bin'), 'rb').read()
    spr = open(os.path.join(bdir, 'sprpix.bin'), 'rb').read()
    pages = [bytes(rom), page1]
    pages += [tiles[i * 0x4000:(i + 1) * 0x4000] for i in range(16)]
    pages += [spr[i * 0x4000:(i + 1) * 0x4000] for i in range(4)]
    radar = open(os.path.join(bdir, 'radar.bin'), 'rb').read()
    hud = open(os.path.join(bdir, 'hud.bin'), 'rb').read()
    pages.append(radar)
    pages += [hud[i * 0x4000:(i + 1) * 0x4000] for i in range(len(hud) // 0x4000)]
    pages = [bytes(p) + bytes(0x4000 - len(p)) for p in pages]
    # page 30: the dragon's roar of the start-up screen (length, 4-bit samples);
    # page 31 empty: 512K (the start-up test sums all 32 pages)
    assert len(pages) <= 30, len(pages)
    pages += [bytes(0x4000)] * (30 - len(pages))
    roar = open(os.path.join(ROOT, 'src', 'roar.bin'), 'rb').read()
    pages.append(len(roar).to_bytes(2, 'little') + roar + bytes(0x4000 - 2 - len(roar)))
    pages.append(open(os.path.join(bdir, 'page31.bin'), 'rb').read())
    # page sums for the start-up test: rom_sums[] in page 1, and rom_comp so that
    # page 1 itself sums to its entry (0)
    p1 = bytearray(pages[1])
    rs, rc = lst_label('rom_sums') - 0xC000, lst_label('rom_comp') - 0xC000
    for i, p in enumerate(pages):
        p1[rs + i] = 0 if i == 1 else sum(p) & 0xFF
    p1[rc] = 0
    p1[rc] = -sum(p1) & 0xFF
    pages[1] = bytes(p1)
    assert all(sum(p) & 0xFF == pages[1][rs + i] for i, p in enumerate(pages))
    out = os.path.join(bdir, f'{game}_gx4000.cpr')
    write_cpr(out, pages)
    print('wrote', out, len(pages), 'pages')


if __name__ == '__main__':
    main()
