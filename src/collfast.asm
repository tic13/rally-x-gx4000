; Faster car-vs-car collision loop (Rally-X #15D7, New Rally-X #17C5).
;
; Each main-loop pass the arcade tests every pair of enemy cars (7 cars, up to
; 28 pairs) with a call to the distance routine (DIST, already a table lookup
; in the port: result = QTAB[dy] + dx - 2) and a lot of IX/IY work. Same reads,
; same order, same results; the first test of each pair is done inline
; (C = dx, H:L -> QTAB). The rare second test and the collision call (HIT) are
; the original instructions, in a free ROM gap.
; build.py defines: COLL_AT (the original loop, 80 bytes), AFTER (what follows
; it), DIST, HIT, QPAGE (page of the port's QTAB), SLOW_AT (free space).

        OUTPUT OUT_CMAIN
        org COLL_AT
coll:   ld ix,#8088
        ld iy,#80A8
        ld b,7
.out:   push bc
        push iy
        ld de,#0020
.chk:   ld a,(ix+#13)
        and a
        jr z,.in
        dec (ix+#13)
        jr .endin
.in:    ld a,(ix+#08)
        sub (iy+#08)
        ld c,a                  ; dx (the original keeps it in L)
        ld a,(ix+#05)
        sub (iy+#05)
        ld l,a
        ld h,QPAGE
        ld a,(hl)
        add a,c
        sub 2
        jp z,cslow              ; close on one axis: second test
        add iy,de
        djnz .in
.endin: pop iy
        pop bc
        add ix,de
        add iy,de
        djnz .out
        jp AFTER
coll_end:
        ASSERT coll_end <= AFTER
        OUTEND

        OUTPUT OUT_CSLOW
        org SLOW_AT
cslow:  ld a,(ix+#0A)
        sub (iy+#0A)
        ld l,a
        ld a,(iy+#07)
        sub (ix+#07)
        call DIST
        call z,HIT
        ld de,#0020
        add iy,de
        dec b                   ; (djnz in the original; the flags are not used)
        jp nz,coll.chk          ; a collision sets the counters: test again
        jp coll.endin
cslow_end:
        ASSERT cslow_end <= SLOW_AT+48
        OUTEND
