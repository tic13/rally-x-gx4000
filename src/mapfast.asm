; Fast map row / column writers for the arcade code (Rally-X and New Rally-X).
;
; The arcade main loop draws one map row (or column) of 32 tiles each time the
; scroll crosses 8 pixels, calling a cell->tile routine per tile (~160-195 us
; per tile on the GX4000: a row took ~88 raster lines). These replacements
; write exactly the same codes/attributes in the same order:
;   - each map cell (3x3 tiles) is read once for its 3 tiles,
;   - "simple" cells (value 0..7) use code/attr tables precomputed by build.py
;     from the ROM table (code at SPAGE*256+i, attr at SPAGE*256+128+i,
;     i = cell*9 + subrow*3 + subcol),
;   - "complex" cells and the map border use the original masks and formulas.
; Assembled once per game by build.py, in 5 pieces (OUTPUT files):
;   ROW_AT  the old row routine (47 bytes)    COL_AT  the old column loop (41)
;   CELL_AT the old cell->tile routine (177)  FREE1 (120)  FREE2 (112)
;   TC mask table (attr base + 3 masks per sub-tile), TCODE codes, SPAGE tables
; Uses IX/IY (8-bit halves) and AF', all saved and restored.

MK_ROWS equ #BBE0           ; rows written (engine: scan_tiles)
MK_COLS equ #BBE4           ; columns written
MROW    equ #B7E0           ; 32 bytes (engine RAM): map row (cell y*3 + sub-row) in each RAM row
MCOL    equ #BB40           ; 32 bytes (engine RAM, 32-aligned): map column (cell x*3 + sub-col) in each RAM column
P_PTR   equ #8056           ; tile pointer (#84xx-#87xx)
P_CELL  equ #8058           ; L = cell x, H = cell y
V_ATTR  equ #82B1           ; colour of "complex" cells
V_BORD  equ #82D6           ; border tile base

; ===========================================================================
; row: D = sub-row, E = first sub-col; 32 tiles to the right (wrapping inside
; the 32-tile row). Returns like the original: BC, E kept, D+1, (P_PTR) back
; to its start value, (P_CELL) unchanged.
        OUTPUT OUT_ROW
        org ROW_AT
row_new:
        push bc
        push de
        ex af,af'
        push af
        ex af,af'
        push ix
        push iy
        ld a,d
        add a,a
        add a,d
        ld iyh,a                ; d*3
        ld iyl,32               ; tiles left
        ld b,e                  ; sub-col
        ld hl,(P_CELL)
        ld a,l
        ld ixl,a                ; cell x
        ld de,(P_PTR)
        ld a,h
        cp #38
        jr c,.in
        ld ixl,#20              ; row outside the map: every cell is a border cell
.in:    ld l,0                  ; HL = #9800 + y*32
        srl h
        rr l
        jp mrow                 ; (records which map row goes into this RAM row)
row_a_end:
        ASSERT row_a_end <= ROW_AT+47
        OUTEND

        OUTPUT OUT_FREE1
        org FREE1
row_b:  srl h
        rr l
        srl h
        rr l
        ld a,h
        or #98
        ld h,a
        push hl                 ; row base
.cell:  ld a,ixl
        cp #20
        jr nc,.xb
        pop hl
        push hl
        or l
        ld l,a
        ld c,(hl)               ; cell value
        ld a,c
        and #F8
        jr nz,.cx
        ld a,c                  ; simple: i = c*9 + d*3 + e
        add a,a
        add a,a
        add a,a
        add a,c
        add a,iyh
        add a,b
        ld l,a
        ld h,SPAGE
.st:    ld a,(hl)
        ld (de),a
        set 7,l
        ld a,(hl)
        res 7,l
        set 3,d
        ld (de),a
        res 3,d
        inc l
        call rnext
        jr nz,.st
.nc:    ld b,0
        inc ixl
        jr .cell
.cx:    ld h,TC>>8
.ct:    ld a,iyh
        add a,b
        add a,a
        add a,a
        add a,TC&255
        ld l,a
        call ctile
        call rnext
        jr nz,.ct
        jr .nc
.xb:    call btile              ; cell outside the map
        call rnext
        jr nz,.xb
        jr .nc

; next tile to the right inside the 32-tile row; B+1, NZ while in the same
; cell; after the 32nd tile it does not return: it ends the row
rnext:  inc e
        ld a,e
        and #1F
        jr nz,.ok
        ld a,e
        sub #20
        ld e,a
.ok:    dec iyl
        jr z,.done
        inc b
        ld a,b
        cp 3
        ret
.done:  pop af                  ; (return address)
        pop hl                  ; row base
        jp end_row
free1_end:
        ASSERT free1_end <= FREE1+120
        OUTEND

; ===========================================================================
; column: D = first sub-row, E = sub-col; 32 tiles down (wrapping in the map
; RAM). (P_PTR) ends on the last tile, as in the original loop.
        OUTPUT OUT_COL
        org COL_AT
col_new:
        ex af,af'
        push af
        ex af,af'
        push ix
        push iy
        ld a,e
        ld iyh,a                ; sub-col
        ld a,d
        add a,a
        add a,d
        ld b,a                  ; sub-row*3
        ld iyl,32
        ld hl,(P_CELL)
        ld a,l
        ld ixl,a                ; cell x
        ld a,h
        ld ixh,a                ; cell y
        ld de,(P_PTR)
        jp col_b
col_a_end:
        ASSERT col_a_end <= COL_AT+41
        OUTEND

        OUTPUT OUT_CELL
        org CELL_AT
col_b:
.cell:  ld a,ixl
        cp #20
        jr nc,.bd
        ld a,ixh
        cp #38
        jr nc,.bd
        rrca                    ; HL = #9800 + y*32 + x
        rrca
        rrca
        ld h,a
        and #E0
        or ixl
        ld l,a
        ld a,h
        and #07
        or #98
        ld h,a
        ld c,(hl)
        ld a,c
        and #F8
        jr nz,.cx
        ld a,c                  ; simple
        add a,a
        add a,a
        add a,a
        add a,c
        add a,iyh
        add a,b
        ld l,a
        ld h,SPAGE
.st:    ld a,(hl)
        ld (de),a
        set 7,l
        ld a,(hl)
        res 7,l
        set 3,d
        ld (de),a
        res 3,d
        inc l
        inc l
        inc l
        call cnext
        jr nz,.st
.nc:    ld b,0
        inc ixh
        jr .cell
.cx:    ld h,TC>>8
.ct:    ld a,iyh
        add a,b
        add a,a
        add a,a
        add a,TC&255
        ld l,a
        call ctile
        call cnext
        jr nz,.ct
        jr .nc
.bd:    call btile
        call cnext
        jr nz,.bd
        jr .nc

; next tile down (+32, inside #84xx-#87xx), B+3, NZ while in the same cell;
; after the 32nd tile it ends the column (no pointer step after the last)
cnext:  dec iyl
        jr z,.done
        ld a,e
        add a,#20
        ld e,a
        jr nc,.n
        ld a,d
        inc a
        and 3
        or #84
        ld d,a
.n:     ld a,b
        add a,3
        ld b,a
        cp 9
        ret
.done:  pop af                  ; (return address)
        ld (P_PTR),de
        ld a,e                  ; mark the map column just written
        and #1F
        call mcol               ; (records its map column, then mark_col)
        pop iy
        pop ix
        ex af,af'
        pop af
        ex af,af'
        ret
; the smoke screen (3x3 tiles) has just been written: DE = the tile 3 rows
; below its first one; mark its 3 rows. Replaces the "ld hl,#8291" that follows
; the block in the game (BC, DE, HL are popped by it right after; A unused)
smoke_mark:
        ld a,e
        rlca
        rlca
        rlca
        and 7
        ld c,a
        ld a,d
        and 3
        rlca
        rlca
        rlca
        or c                    ; row of DE
        ld b,3
.l:     dec a
        and 31
        push af
        push bc
        call mark_row
        pop bc
        pop af
        djnz .l
        ld hl,#8291
        ret
cell_end:
        ASSERT cell_end <= CELL_AT+177
        OUTEND

; ===========================================================================
        OUTPUT OUT_FREE2
        org FREE2
end_row:
        ld hl,(P_PTR)           ; mark the map row just written (#84xx: row = ptr>>5 & 31)
        ld a,l
        rlca
        rlca
        rlca
        and 7
        ld c,a
        ld a,h
        and 3
        add a,a
        add a,a
        add a,a
        or c
        call mark_row
        pop iy
        pop ix
        ex af,af'
        pop af
        ex af,af'
        pop de
        pop bc
        inc d
        ret

; complex cell tile. L = TC entry (H = its page), C = cell, DE = tile ptr.
; Keeps B, C, DE.
ctile:  push bc
        ld a,(hl)
        ex af,af'               ; attr base
        ld b,0
        inc l
        ld a,(hl)
        and c
        jr z,$+4
        set 2,b
        inc l
        ld a,(hl)
        and c
        jr z,$+4
        set 1,b
        inc l
        ld a,(hl)
        and c
        jr z,$+4
        set 0,b
        ld a,b
        add a,TCODE&255
        ld l,a
        ld a,(hl)
        ld (de),a
        ld a,(V_ATTR)
        ld b,a
        ex af,af'
        or b
        set 3,d
        ld (de),a
        res 3,d
        pop bc
        ret

; border tile: code = (V_BORD) + idx (idx = IYH + B), attr = #51 + n where n =
; how many times 9 is taken from (V_BORD) until it is below #5F. Keeps BC, DE.
btile:  push bc
        ld a,(V_BORD)
        ld c,a
        add a,iyh
        add a,b
        ld (de),a
        ld b,#51
        ld a,c
.l:     cp #5F
        jr c,.s
        sub 9
        inc b
        jr .l
.s:     ld a,b
        set 3,d
        ld (de),a
        res 3,d
        pop bc
        ret
free2_end:
        ASSERT free2_end <= FREE2+112
        OUTEND

; ===========================================================================
; A = arcade map row (0..31): set its bit in MK_ROWS (4 bytes); the engine
; looks at those rows at once (scan_tiles). Clobbers A, B, C, HL.
        OUTPUT OUT_MARK
        org MARK_AT
mark_col:
        ld l,MK_COLS&255
        jr mark
mark_row:
        ld l,MK_ROWS&255
mark:   ld c,a
        rrca
        rrca
        rrca
        and 3
        add a,l
        ld l,a
        ld h,MK_ROWS>>8
        ld a,c
        and 7
        ld b,a
        ld a,1
        jr z,.s
.l:     add a,a
        djnz .l
.s:     or (hl)
        ld (hl),a
        ret
mark_end:
        ASSERT mark_end <= MARK_AT+56
        OUTEND

; ===========================================================================
; at the start of a row: MROW[RAM row] = map row being written (cell y*3 +
; sub-row). The engine compares it with the row next to it to know whether a
; row entering at an edge holds the right map row yet. Called from row_new
; (B = sub-col, DE = tile pointer, HL kept for row_b; the caller's DE is on the
; stack: iy, ix, af', de, bc)
        OUTPUT OUT_MROW1
        org MROW1_AT
mrow:   push hl
        push bc
        ld hl,6+4+1             ; the caller's D (sub-row)
        add hl,sp
        ld a,(P_CELL+1)         ; cell y
        ld c,a
        add a,a
        add a,c
        add a,(hl)
        ld c,a                  ; map row
        ld a,e                  ; RAM row = (DE >> 5) & 31
        rlca
        rlca
        rlca
        and 7
        jp mrow2
mrow1_end:
        ASSERT mrow1_end <= MROW1_AT+25
        OUTEND
        OUTPUT OUT_MROW2
        org MROW2_AT
mrow2:  ld b,a
        ld a,d
        and 3
        add a,a
        add a,a
        add a,a
        or b
        or MROW&255
        ld l,a
        ld h,MROW>>8
        ld (hl),c
        pop bc
        pop hl
        jp mcolr
mrow2_end:
        ASSERT mrow2_end <= MROW2_AT+26
        OUTEND

; ===========================================================================
; MCOL: the map column (cell x*3 + sub-col) the game last put in each RAM column.
; The engine compares the columns at the left/right edges of its window with
; the middle one to know whether the game has written them yet.
        OUTPUT OUT_MCOL
        org MCOL_AT
; end of a column (cnext .done): A = its RAM column; IXL = cell x, IYH = sub-col
mcol:   push af
        ld a,ixl
        ld b,a
        add a,a
        add a,b
        add a,iyh
        ld b,a
        pop af
        push af
        or MCOL&255
        ld l,a
        ld h,MCOL>>8
        ld (hl),b
        pop af
        jp mark_col
; start of a row (from mrow2): its 32 tiles are 32 consecutive map columns from
; (P_CELL) x*3 + B (sub-col) at RAM column E&31. Keeps BC, DE, HL.
mcolr:  push hl
        push bc
        ld a,(P_CELL)
        ld c,a
        add a,a
        add a,c
        add a,b
        ld c,a
        ld a,e
        and #1F
        or MCOL&255
        ld l,a
        ld h,MCOL>>8
        ld b,32
.l:     ld (hl),c
        inc c
        inc l
        res 5,l
        djnz .l
        pop bc
        pop hl
        jp row_b
mcol_end:
        ASSERT mcol_end <= MCOL_AT+56
        OUTEND
