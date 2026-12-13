; ---------------------------------------------------------------------------
; End scene (after round 254 + the record screen). Overlay image stored in
; cartridge page 31, loaded at OVL_BASE by end_run (runtime), then called.
; Original art (tools/endart.py), original text and an original AY tune.
; ---------------------------------------------------------------------------
E_CAR_X0        equ 16
E_CAR_X1        equ 126
E_STEP          equ 6                   ; frames per note
e_main:
        xor a
        ld (END_FLAG),a
        call e_silence
        xor a
        call set_mags                   ; arcade cars / points numbers hidden
        ld hl,ASIC_SPR_POS+4            ; radar sprites 0..7 hidden (their pens change)
        ld de,e_mag
        ld b,8
.hr:    ld a,(hl)
        ld (de),a
        inc de
        ld (hl),0
        ld a,l
        add a,8
        ld l,a
        djnz .hr
        ld hl,e_pal                     ; sprite pens 1..12
        ld de,ASIC_PAL+#22
        ld bc,24
        ldir
        ld a,#80+31                     ; art: page 31 (upper ROM)
        ld b,ROMSEL_PORT
        out (c),a
        ld hl,art_rom
        ld de,ASIC_SPR_PIX+8*256
        ld bc,768
.u:     ld a,(hl)
        rrca
        rrca
        rrca
        rrca
        and 15
        ld (de),a
        inc de
        ld a,(hl)
        inc hl
        and 15
        ld (de),a
        inc de
        dec bc
        ld a,b
        or c
        jr nz,.u
        ld hl,e_spr                     ; sprites 8..13: position, size
        ld de,ASIC_SPR_POS+8*8
        ld bc,48
        ldir
        ; black box
        ld d,0
.bx:    push de
        ld e,0
        ld a,CL_TXT
        ld b,27
        ld hl,e_blank
        call e_at
        pop de
        inc d
        ld a,d
        cp 29
        jr nz,.bx
        ; texts
        ld hl,e_txt
.tx:    ld a,(hl)
        cp #FF
        jr z,.txe
        ld c,0
        call e_ent
        jr .tx
.txe:
        ; ground line
        ld d,19
        ld e,0
        ld a,CL_TXT
        ld b,26
        ld hl,e_ground
        call e_at
        call read_pads                  ; a button held now does not count
        xor a
        ld (e_t),a
        ld (e_step),a
        ld (e_arm),a
        ld hl,E_CAR_X0
        ld (e_x),hl
.loop:  call e_wait
        call read_pads
        call e_music
        ; car
        ld hl,(e_x)
        ld de,E_CAR_X1
        or a
        sbc hl,de
        jr nc,.stop
        ld hl,(e_x)
        inc hl
        inc hl
        ld (e_x),hl
        ld (ASIC_SPR_POS+8*8),hl
        ld de,64
        add hl,de
        ld (ASIC_SPR_POS+9*8),hl
        jr .loop
.stop:  ; the car is parked: prompt (blinks), wait for a fire press
        ld a,(e_t)
        cp 250
        jr nc,.t1
        inc a
        ld (e_t),a
.t1:    ld a,(e_t)
        and 16
        ld c,CL_TXT
        jr z,.pa
        ld c,CL_SEL
.pa:    ld hl,e_prompt
        call e_ent
        ld a,(joy1)
        ld c,a
        ld a,(joy2)
        and c
        and #30
        cp #30
        jr z,.free                      ; no fire now
        ld a,(e_arm)
        or a
        jr z,.loop
        ld a,(e_t)
        cp 100
        jr c,.loop
        jr .done
.free:  ld a,1
        ld (e_arm),a
        jr .loop
.done:  call e_silence
        call sel_pg1
        ld hl,tables+#122               ; arcade sprite pens again
        ld de,ASIC_PAL+#22
        ld bc,30
        ldir
        ld hl,ASIC_SPR_POS+4
        ld de,e_mag
        ld b,8
.sr:    ld a,(de)
        inc de
        ld (hl),a
        ld a,l
        add a,8
        ld l,a
        djnz .sr
        ld hl,ASIC_SPR_PIX+8*256        ; my art out of the arcade's sprites
        ld de,ASIC_SPR_PIX+8*256+1
        ld bc,6*256-1
        ld (hl),0
        ldir
        ld hl,spr_cache                 ; arcade sprites re-converted
        ld b,12
.sc:    ld (hl),#FF
        inc hl
        djnz .sc
        ret

e_wait:
        ld a,(busy_count)
        ld b,a
.w:     ld a,(busy_count)
        cp b
        jr z,.w
        ret

e_silence:
        ld a,8
        ld c,0
        call ay_write_ppi
        ld a,9
        ld c,0
        call ay_write_ppi
        ld a,10
        ld c,0
        call ay_write_ppi
        ld a,7
        ld c,#3F
        call ay_write_ppi
        xor a
        ld (bang_timer),a
        ret

; one frame of the tune: lead (channel A) every E_STEP frames, bass (B) at each
; chord (8 notes), volumes decay inside the note
e_music:
        ld a,(e_ph)
        or a
        jr nz,.nn
        ld a,(e_step)                   ; a new note: step 0..31
        ld e,a
        and 7
        jr nz,.nb
        ld a,e                          ; chord start: bass
        rrca
        rrca
        and 6
        ld l,a
        ld h,0
        ld bc,e_bass
        add hl,bc
        ld c,(hl)
        ld a,2
        call ay_write_ppi
        inc hl
        ld c,(hl)
        ld a,3
        call ay_write_ppi
        ld a,9
        ld c,11
        call ay_write_ppi
        ld a,7
        ld c,#3C
        call ay_write_ppi
.nb:    ld a,(e_step)
        add a,a
        ld l,a
        ld h,0
        ld bc,e_lead
        add hl,bc
        ld c,(hl)
        ld a,0
        call ay_write_ppi
        inc hl
        ld c,(hl)
        ld a,1
        call ay_write_ppi
.nn:    ld a,(e_ph)
        ld b,a
        ld a,12
        sub b
        ld c,a
        ld a,8
        call ay_write_ppi
        ld a,(e_ph)
        inc a
        cp E_STEP
        jr nz,.ph
        xor a
        ld hl,e_step
        inc (hl)
        res 5,(hl)                      ; 32 steps
.ph:    ld (e_ph),a
        ret

; HL = entry (row, col, attr, Spanish string, English string), C = attr
; override (0 = the entry's): LANG picks the string; HL -> next entry
e_ent:  ld d,(hl)
        inc hl
        ld e,(hl)
        inc hl
        ld a,(hl)
        inc hl
        ld b,a
        ld a,c
        or a
        jr nz,.o
        ld a,b
.o:     push af
        push hl                 ; Spanish string
.s1:    ld a,(hl)
        inc hl
        or a
        jr nz,.s1
        ld (e_en),hl            ; English string
.s2:    ld a,(hl)
        inc hl
        or a
        jr nz,.s2
        ld (e_nx),hl            ; next entry
        pop hl
        ld a,(LANG)
        or a
        jr z,.es
        ld hl,(e_en)
.es:    ld a,26
        sub e
        ld b,a                  ; width: to the end of the box
        pop af
        call e_at
        ld hl,(e_nx)
        ret

; D = row, E = col, A = attr, B = width, HL = string (0 end, padded)
e_at:   ld (mn_attr),a
        ld a,d
        ld (mn_row),a
        ld a,e
        ld (mn_col),a
        ld a,b
        ld (mn_w),a
.es:    ld a,(mn_w)
        ld b,a
.c:     ld a,(hl)
        or a
        jr z,.pad
        inc hl
        call e_putc
        djnz .c
        ret
.pad:   ld a,' '
        call e_putc
        djnz .pad
        ret

e_putc:
        push hl
        push bc
        cp ' '
        jr nz,.nc
        ld a,#40
.nc:    ld c,a
        push bc
        ld a,(mn_row)
        ld b,a
        inc b
        ld hl,(cur_start)
        ld de,R1_WORDS
        jr .m2
.m1:    add hl,de
.m2:    djnz .m1
        ld a,(mn_col)
        ld e,a
        ld d,0
        add hl,de
        inc a
        ld (mn_col),a
        ld a,h
        and 3
        ld h,a
        call w2addr
        ex de,hl
        pop bc
        ld a,(mn_attr)
        ld b,a
        call draw_tile_cb
        pop bc
        pop hl
        ret

e_t:    db 0
e_ph:   db 0
e_step: db 0
e_arm:  db 0
e_x:    dw 0
e_mag:  ds 8
e_en:   dw 0
e_nx:   dw 0
e_blank:  db 0
e_ground: db "--------------------------",0
e_prompt: db 22,7,CL_TXT,"PULSA FUEGO",0,"PRESS FIRE",0
; sprite pens 1..12 (R<<4|B, G)
e_pal:  db #E3,#03, #91,#01, #8F,#0D, #22,#02, #FF,#0F, #F4,#0E
        db #AB,#0A, #57,#05, #F6,#0D, #4C,#07, #92,#05, #35,#0D
; sprites 8..13: Xlo Xhi Ylo Yhi MAG pad pad pad (x4, y2)
e_spr:  db E_CAR_X0,0,144,0,#0E,0,0,0
        db E_CAR_X0+64,0,144,0,#0E,0,0,0
        db 6,1,112,0,#0E,0,0,0          ; tower: X = 262
        db 70,1,112,0,#0E,0,0,0
        db 6,1,144,0,#0E,0,0,0
        db 70,1,144,0,#0E,0,0,0
; row, col, attr; ES, EN
e_txt:  db 4,5,CL_SEL,"FELICIDADES",0,"CONGRATULATIONS",0
        db 6,2,CL_TXT,"254 RONDAS COMPLETADAS",0,"ALL 254 ROUNDS CLEARED",0
        db 8,2,CL_TXT,"ULTIMA BANDERA: TUYA",0,"THE LAST FLAG IS YOURS",0
        db #FF
; lead: 32 notes (periods), bass: 4 chords
e_lead: dw 142,120,95,120,142,120,95,120
        dw 179,142,120,142,179,142,120,142
        dw 159,120,95,120,159,120,95,120
        dw 127,106,80,106,127,106,80,106
e_bass: dw 568,718,477,638
e_end:
