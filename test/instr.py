import sys
p=sys.argv[1]; s=open(p).read()
old="""draw_tile:
        ld (dt_idx),hl"""
new="""draw_tile:
        ld (dt_idx),hl
        ; DEBUG: count draws while the displayed window differs from cur_start
        push hl
        ld hl,(cur_start)
        ld a,(pend_ssa+1)
        cp l
        jr nz,.dbgm
        ld a,(pend_ssa)
        and 3
        xor h
        and 3
        jr z,.dbgok
.dbgm:  ld hl,(dbg_mis)
        inc hl
        ld (dbg_mis),hl
.dbgok: pop hl"""
assert old in s; s=s.replace(old,new)
s=s.replace("dt_idx:         dw 0\n","dt_idx:         dw 0\ndbg_mis:        dw 0\n")
open(p,'w').write(s)
