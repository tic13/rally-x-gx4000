; ---------------------------------------------------------------------------
; Options menu (GX4000 pause button = key P). Runs inside frame_work: the arcade
; code is frozen (we are inside its interrupt), the raster events keep running.
; Options: cars, level (arcade DSW bits 3-5), bonus life (DSW bits 1-2),
; sound path (AY through the PPI by the CPU, or by ASIC DMA), enemy AI patch,
; factory values, clear high score, continue.
; ---------------------------------------------------------------------------
MENU_TOP        equ 3
MENU_BOT        equ 24
MENU_L          equ 1
MENU_W          equ 24
OPT_ROW0        equ 6
NOPT            equ 16
NVAL            equ 12              ; options 0..11 have a value; 12..15 are actions
OPT_RESET       equ 14              ; restart the machine (as at power-on, settings kept)
OPT_RND         equ 10              ; first round (fire: +10)
CL_TXT          equ #40+38          ; white on black
CL_SEL          equ #40+51          ; red on black

menu_main:
        xor a
        ld (mn_done),a
        ; silence (direct PPI writes, the DMA list is not running now)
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
        ; hide the cars and the points numbers
        xor a
        call set_mags
        ; black box
        ld a,MENU_TOP
.bx:    push af
        ld d,a
        ld e,MENU_L
        ld a,CL_TXT
        ld b,MENU_W
        ld hl,s_empty
        call mn_at
        pop af
        inc a
        cp MENU_BOT+1
        jr nz,.bx
        call menu_all
        call read_pads          ; buttons already held do not count
        call pads_now
        ld (menu_prev),a
        and #30                 ; fire held now: no action at its release
        cp #30
        ld a,0
        ld (EGG_POS),a
        jr z,.m0
        inc a
.m0:    ld (MN_FUSED),a
.loop:  call wait_frame
        call read_pads
        ld a,(keyrow3)          ; pause again -> back to the game
        and 8
        ld hl,key_p_prev
        ld b,(hl)
        ld (hl),a
        jr nz,.np
        ld a,b
        or a
        jp nz,.exit
.np:    call pads_now
        ld hl,menu_prev
        ld b,(hl)
        ld (hl),a
        ld e,a
        cpl
        and b                   ; newly pressed (active low)
        ld c,a
        ld a,b
        cpl
        and e                   ; newly released
        and #30
        jr z,.nrel
        ld a,(MN_FUSED)         ; fire released: its action, unless the
        or a                    ; directions were used with it held
        ld a,0
        ld (MN_FUSED),a
        jr nz,.loop
        jr .fire
.nrel:  ld a,c
        and #0F
        jr z,.loop
        ld a,e                  ; directions with fire held: the Namco code of
        and #30                 ; the arcade test mode (up 2, down 7, right 1,
        cp #30                  ; left 6)
        jr z,.dirs
        ld a,1
        ld (MN_FUSED),a
        call egg_step
        jr .loop
.dirs:  bit 0,c                 ; up
        jr z,.n_up
        ld a,(menu_sel)
        or a
        jr nz,.u1
        ld a,NOPT
.u1:    dec a
        ld (menu_sel),a
        jr .redraw
.n_up:  bit 1,c                 ; down
        jr z,.n_dn
        ld a,(menu_sel)
        inc a
        cp NOPT
        jr c,.d1
        xor a
.d1:    ld (menu_sel),a
        jr .redraw
.n_dn:  ld b,1
        bit 3,c                 ; right
        jr nz,.chg
        bit 2,c                 ; left
        jr z,.loop
        ld b,-1
        jr .chg
.fire:  ld a,(menu_sel)         ; fire: next value (round: +10) / continue
        cp NOPT-1
        jr z,.exit
        cp OPT_RESET
        jr nz,.nrs
        call mn_pdma            ; restart: settings kept (as the PicoGX save)
        jp warm_reboot
.nrs:
        ld b,1
        cp OPT_RND
        jr nz,.chg
        ld b,10
.chg:   call menu_change
.redraw:
        call menu_all
        jp .loop
.exit:  ld a,(mn_changed)
        or a
        ret z
        xor a
        ld (mn_changed),a
        ld a,(MB_DSW)
        ld (PERSIST+P_DSW),a
        call mn_pdma
        ld a,(MB_DSW)           ; new switches: the game reads them only at reset
        ld hl,dsw_boot
        cp (hl)
        jr z,.save
        ld a,(ARC_STATE)
        cp 2
        jp c,warm_reboot        ; not playing: restart now
.save:  call persist_seal       ; (playing: restart when the game is over)
        jp pico_write

; sound, enemy AI and start-up options -> PERSIST+P_DMA
mn_pdma:
        ld a,(AI_FLAG)          ; bit 7 = enemy AI patch off
        xor 1
        rrca
        ld hl,cfg_dma
        or (hl)
        ld hl,BOOT_SLOW         ; bit 2 = NO start-up test screen
        bit 0,(hl)
        jr nz,.bs
        or 4
.bs:    ld hl,LANG              ; bit 3 = menu in English
        bit 0,(hl)
        jr z,.lg
        or 8
.lg:    ld hl,LOOP              ; bit 4 = round 255 -> round 1
        bit 0,(hl)
        jr z,.lq
        or 16
.lq:    ld b,a
        ld a,(COINM)            ; bits 5-6 = coin / start mode
        rrca
        rrca
        rrca
        or b
        ld (PERSIST+P_DMA),a
        ret

; title, notes and options (all of it: the language may have changed)
menu_all:
        ld hl,s_title
        ld de,(MENU_TOP+1)*256+10
        ld a,CL_SEL
        ld b,6
        call mn_at
        ld hl,s_note1
        ld de,MENU_BOT*256+1
        ld a,CL_TXT
        ld b,24
        call mn_at
        jp menu_items

wait_frame:
        ld a,(busy_count)       ; counted by every VBL while we are busy
        ld b,a
.w:     ld a,(busy_count)
        cp b
        jr z,.w
        ret

; A = both pads (active low), bits 0..5
pads_now:
        ld a,(joy1)
        ld c,a
        ld a,(joy2)
        and c
        and #3F
        ret

menu_items:
        xor a
.o:     ld (mn_idx),a
        ld c,a
        ld a,(menu_sel)
        cp c
        ld a,CL_TXT
        ld e,' '
        jr nz,.a1
        ld a,CL_SEL
        ld e,'>'
.a1:    ld (mn_attr),a
        ld a,c
        ld hl,opt_rows
        call byte_at
        ld (mn_row),a
        ld a,2
        ld (mn_col),a
        ld a,e
        call mn_putc            ; marker (col 2)
        ld a,(mn_idx)
        ld hl,lbl_tab
        call ptr_at
        ld a,(mn_idx)
        cp NVAL
        ld a,11
        jr c,.w1
        ld a,18
.w1:    ld (mn_w),a
        call mn_print           ; label (cols 3..13, actions 3..20)
        ld a,(mn_idx)
        call opt_value
        ld a,(mn_idx)
        cp NVAL
        ld a,10
        jr c,.w2
        ld a,3
.w2:    ld (mn_w),a
        call mn_print           ; value (cols 14..23, actions 21..23)
        ld a,(mn_idx)
        inc a
        cp NOPT
        jr nz,.o
        ret

; A = option -> HL = value string
opt_value:
        or a
        jr nz,.v1
        call lvl_idx            ; cars
        ld hl,cars_tab
        call byte_at
        add a,'0'
        ld (mn_buf),a
        xor a
        ld (mn_buf+1),a
        ld hl,mn_buf
        ret
.v1:    dec a
        jr nz,.v2
        call lvl_idx            ; level
        ld hl,grp_tab
        call byte_at
        ld hl,lvl_names
        jp ptr_at
.v2:    dec a
        jr nz,.v3
        call lvl_idx            ; bonus life (values depend on the level bits)
        ld hl,bset_tab
        call ptr_at
        ld a,(MB_DSW)
        rra
        and 3
        jp ptr_at
.v3:    dec a
        jr nz,.v4
        ld a,(cfg_dma)
        ld hl,snd_names
        jp ptr_at
.v4:    dec a
        jr nz,.v5
        ld a,(AI_FLAG)          ; enemy AI
        ld hl,ai_names
        jp ptr_at
.v5:    dec a
        jr nz,.v5b
        ld a,(BOOT_SLOW)        ; start-up: fast / the arcade's ROM test screens
        ld hl,boot_names
        jp ptr_at
.v5b:   dec a
        jr nz,.v5x
        ld a,(LANG)             ; language
        ld hl,lang_names
        jp ptr_at
.v5x:   dec a
        jr nz,.v5c
        ld a,(COINM)            ; coin / start: 2 presses, 1 press, buttons
        ld hl,coin_names
        jp ptr_at
.v5c:   dec a
        jr nz,.v6
        ld a,(CHEATS)           ; invincible
        and 1
        ld hl,yn_names
        jp ptr_at
.v6:    dec a
        jr nz,.v7
        ld a,(CHEATS)           ; fuel
        rra
        and 1
        ld hl,yn_names
        jp ptr_at
.v7:    dec a
        jr nz,.v7b
        ld a,(START_RND)        ; first round
        jp num_dec
.v7b:   dec a
        jr nz,.v8
        ld a,(LOOP)             ; round 255: back to round 1 (other colours)
        ld hl,yn_names
        jp ptr_at
.v8:    dec a                   ; 9 factory, 10 high score: OK once done
        ld b,a
        inc b
        ld a,(mn_done)
.vb:    rrca
        djnz .vb
        ld hl,s_ok
        ret c
        ld hl,s_empty
        ret

; B = +1 / -1 on option menu_sel
menu_change:
        ld a,1
        ld (mn_changed),a
        ld a,(menu_sel)
        or a
        jr nz,.c1
        ; cars: next/previous entry of the same level group
        call lvl_idx
        ld c,a
        ld hl,grp_first
        call byte_at
        ld d,a
        ld a,c
        ld hl,grp_last
        call byte_at
        ld e,a
        bit 7,b
        jr nz,.dec
        ld a,c
        cp e
        ld a,d
        jp z,set_lvl
        ld a,c
        inc a
        jp set_lvl
.dec:   ld a,c
        cp d
        ld a,e
        jp z,set_lvl
        ld a,c
        dec a
        jp set_lvl
.c1:    dec a
        jr nz,.c2
        ; level: next/previous group, same cars when the arcade has them
        call lvl_idx
        ld c,a
        ld hl,cars_tab
        call byte_at
        ld e,a
        ld a,c
        ld hl,grp_tab
        call byte_at
        add a,b
        cp #FF
        jr nz,.g1
        ld a,2
        jr .g
.g1:    cp 3
        jr c,.g
        xor a
.g:     ld d,a
        ld c,0
.s:     ld a,c
        ld hl,grp_tab
        call byte_at
        cp d
        jr nz,.sn
        ld a,c
        ld hl,cars_tab
        call byte_at
        cp e
        ld a,c
        jp z,set_lvl
.sn:    inc c
        ld a,c
        cp 8
        jr nz,.s
        ld a,d
        ld hl,grp_start
        call byte_at
        jp set_lvl
.c2:    dec a
        jr nz,.c3
        ; bonus life
        ld a,(MB_DSW)
        rra
        and 3
        add a,b
        and 3
        IFDEF GAME_NRX
        jr nz,.bk               ; New Rally-X has no "none" setting: 1..3
        ld a,1
        bit 7,b
        jr z,.bk
        ld a,3
.bk:
        ENDIF
        rlca
        ld c,a
        ld a,(MB_DSW)
        and #F9
        or c
        ld (MB_DSW),a
        ret
.c3:    dec a
        jp z,.snd
        dec a
        jp z,.ai
        dec a
        jr z,.boot
        dec a
        jr z,.lang
        dec a
        jp z,.coin
        dec a
        jr z,.inv
        dec a
        jr z,.fuel
        dec a
        jr z,.rnd
        dec a
        jr z,.lp
        dec a
        jp z,.factory
        dec a
        ret nz
        ; high score -> the arcade default of the level the game started with
        IFDEF GAME_NRX
        ld hl,#24C5             ; (New Rally-X: one table)
        ELSE
        ld a,(dsw_boot)
        rra
        rra
        rra
        and 7
        ld hl,grp_tab
        call byte_at
        ld hl,hs_tabs
        call ptr_at
        ENDIF
        ld de,ARC_HISCORE
        ld bc,8
        ldir
        xor a
        ld (#82D0),a            ; "high score beaten" off: compare again
        ld a,(mn_done)
        or 2
        jr .done
.factory:
        ld a,DSW_DEFAULT        ; arcade switches, sound by the CPU
        ld (MB_DSW),a
        xor a
        ld (cfg_dma),a
        inc a
        ld (AI_FLAG),a
        ld (BOOT_SLOW),a        ; (start-up test screen on)
        ld a,(mn_done)
        or 1
.done:  ld (mn_done),a
        ret
.boot:  ld a,(BOOT_SLOW)
        xor 1
        ld (BOOT_SLOW),a
        ret
.lang:  ld a,(LANG)
        xor 1
        ld (LANG),a
        ret
.inv:   ld a,(CHEATS)
        xor 1
        ld (CHEATS),a
        ret
.fuel:  ld a,(CHEATS)
        xor 2
        ld (CHEATS),a
        ret
.lp:    ld hl,LOOP
        ld a,(hl)
        xor 1
        ld (hl),a
        ret
.rnd:   ld a,(START_RND)        ; 1..254: +1, -1, +10 (fire), wrapping
        add a,b
        bit 7,b
        jr nz,.rd
        jr c,.r1
        cp 255
        jr c,.rs
.r1:    ld a,1
        jr .rs
.rd:    or a
        jr nz,.rs
        ld a,254
.rs:    ld (START_RND),a
        ret
.ai:    ld a,(AI_FLAG)
        xor 1
        ld (AI_FLAG),a
        ret
.coin:  ld hl,COINM
        jr .cy3
.snd:   ld hl,cfg_dma           ; sound: CPU -> DMA -> off
.cy3:   ld a,(hl)
        add a,b
        cp #FF
        jr nz,.s1
        ld a,2
.s1:    cp 3
        jr c,.s2
        xor a
.s2:    ld (hl),a
        ret

; A = 1..255 -> HL = decimal string (mn_rbuf)
num_dec:
        ld hl,mn_rbuf
        ld d,0
        ld c,100
        call .dig
        ld c,10
        call .dig
        add a,'0'
        ld (hl),a
        inc hl
        ld (hl),0
        ld hl,mn_rbuf
        ret
.dig:   ld b,'0'
.d:     sub c
        jr c,.e
        inc b
        jr .d
.e:     add a,c
        ld e,a
        ld a,b
        cp '0'
        jr nz,.p
        inc d
        dec d
        jr z,.s                 ; (no leading zeros)
.p:     ld (hl),a
        inc hl
        ld d,1
.s:     ld a,e
        ret

; C = directions just pressed (fire held): next step of the Namco code
egg_step:
        ld a,(EGG_POS)
        ld e,a
        ld d,0
        ld hl,egg_seq
        add hl,de
        ld a,c
        cp (hl)
        jr z,.ok
        cp 1                    ; wrong: start again (an "up" is its first step)
        ld a,0
        jr nz,.st
        inc a
.st:    ld (EGG_POS),a
        ret
.ok:    inc e
        ld a,e
        cp 16
        jr c,.st
        xor a
        ld (EGG_POS),a
        ld hl,s_namco
        ld de,22*256+3
        ld a,CL_TXT
        ld b,18
        jp mn_at
egg_seq:        db 1,1,2,2,2,2,2,2,2,8,4,4,4,4,4,4
s_namco:        db #18," NAMCO LTD. 1980",0
mn_rbuf         equ MN_RBUF

; A = level index 0..7 -> DSW bits 3..5
set_lvl:
        rlca
        rlca
        rlca
        and #38
        ld c,a
        ld a,(MB_DSW)
        and #C7
        or c
        ld (MB_DSW),a
        ret

lvl_idx:
        ld a,(MB_DSW)
        rra
        rra
        rra
        and 7
        ret

byte_at:
        add a,l
        ld l,a
        jr nc,.b
        inc h
.b:     ld a,(hl)
        ret

ptr_at:
        add a,a
        add a,l
        ld l,a
        jr nc,.p
        inc h
.p:     ld a,(hl)
        inc hl
        ld h,(hl)
        ld l,a
        ret

; D = row, E = col, A = attr, B = width, HL = string
mn_at:  ld (mn_attr),a
        ld a,d
        ld (mn_row),a
        ld a,e
        ld (mn_col),a
        ld a,b
        ld (mn_w),a
; HL = string (0 end), padded with spaces to mn_w
mn_print:
        ld a,(LANG)             ; English: the string after the Spanish one
        or a
        jr z,.es
        push de
        ld de,tr_lo
        or a
        sbc hl,de
        add hl,de
        jr c,.nt
        ld de,tr_hi
        or a
        sbc hl,de
        add hl,de
        jr nc,.nt
.sk:    ld a,(hl)
        inc hl
        or a
        jr nz,.sk
.nt:    pop de
.es:    ld a,(mn_w)
        ld b,a
.c:     ld a,(hl)
        or a
        jr z,.pad
        inc hl
        call mn_putc
        djnz .c
        ret
.pad:   ld a,' '
        call mn_putc
        djnz .pad
        ret

; A = ASCII char at (mn_row, mn_col) of the playfield window, mn_col + 1
mn_putc:
        push hl
        push bc
        cp ' '
        jr nz,.nc
        ld a,#40                ; arcade blank tile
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

        IFDEF GAME_NRX
cars_tab:       db 3,4,1,2,3,1,2,3
bset_tab:       dw bs_d,bs_s,bs_d,bs_s,bs_d,bs_s,bs_d,bs_d
bs_d:           dw s_empty,s_b2080,s_b20100,s_b20120
bs_s:           dw s_empty,s_b20,s_b40,s_b60
s_b2080:        db "20K/80K",0
s_b20100:       db "20K/100K",0
s_b20120:       db "20K/120K",0
s_b20:          db "20000",0
s_b40:          db "40000",0
s_b60:          db "60000",0
        ELSE
cars_tab:       db 2,3,1,2,3,1,2,3
bset_tab:       dw bs_15,bs_20,bs_10,bs_15,bs_20,bs_10,bs_15,bs_20
bs_15:          dw s_none,s_b15,s_b30,s_b40
bs_20:          dw s_none,s_b20,s_b40,s_b60
bs_10:          dw s_none,s_b10,s_b20,s_b30
s_b10:          db "10000",0
s_b15:          db "15000",0
s_b20:          db "20000",0
s_b30:          db "30000",0
s_b40:          db "40000",0
s_b60:          db "60000",0
        ENDIF
grp_tab:        db 0,0,1,1,1,2,2,2
grp_first:      db 0,0,2,2,2,5,5,5
grp_last:       db 1,1,4,4,4,7,7,7
grp_start:      db 0,2,5
lvl_names:      dw s_easy,s_med,s_hard
snd_names:      dw s_cpu,s_dma,s_off
lbl_tab:        dw s_l0,s_l1,s_l2,s_l3,s_l7,s_l11,s_l13,s_l15,s_l8,s_l9,s_l10,s_l14,s_l5,s_l6,s_l12,s_l4
opt_rows:       db 6,7,8,9,10,11,12,13, 15,16,17,18, 19,20,21,22
lang_names:     dw s_esp,s_eng
s_esp:          db "ESPANOL",0
s_eng:          db "ENGLISH",0
boot_names:     dw s_fast,s_orig
yn_names:       dw s_no2,s_si
coin_names:     dw s_med,s_fast,s_btn
ai_names:       dw s_no,s_yes
        IFNDEF GAME_NRX
hs_tabs:        dw #2213,#220B,#2203    ; Rally-X default high score per level group
        ENDIF
s_orig:         db "ORIGINAL",0
s_no2:          db "NO",0
s_ok:           db "OK",0
s_no:
s_med:          db "NORMAL",0
s_cpu:          db "CPU",0
s_dma:          db "DMA",0
s_empty:        db 0
; translated strings: Spanish, then English (mn_print skips to it)
tr_lo:
s_l0:           db "COCHES*",0,"CARS*",0
s_l1:           db "NIVEL*",0,"LEVEL*",0
s_l2:           db "VIDA EXT.*",0,"BONUS CAR*",0
s_l3:           db "SONIDO",0,"SOUND",0
s_l7:           db "IA COCHES",0,"CAR AI",0
s_l11:          db "ARRANQUE",0,"BOOT",0
s_l13:          db "IDIOMA",0,"LANGUAGE",0
s_l8:           db "INVENCIBLE",0,"INVINCIBLE",0
s_l9:           db "GAS INF.",0,"INF. FUEL",0
s_l10:          db "RONDA",0,"ROUND",0
s_l14:          db "VUELTA",0,"LOOP",0
s_l15:          db "MONEDA",0,"COIN",0
s_l5:           db "VALORES DE FABRICA",0,"FACTORY SETTINGS",0
s_l6:           db "BORRAR RECORD",0,"CLEAR HIGH SCORE",0
s_l12:          db "REINICIAR",0,"RESTART",0
s_l4:           db "CONTINUAR",0,"CONTINUE",0
s_fast:         db "RAPIDO",0,"FAST",0
s_si:           db "SI",0,"YES",0
s_btn:          db "BOTONES",0,"BUTTONS",0
s_yes:          db "MEJORADA",0,"IMPROVED",0
s_easy:         db "FACIL",0,"EASY",0
s_hard:         db "DIFICIL",0,"HARD",0
s_off:          db "APAGADO",0,"OFF",0
s_none:         db "NINGUNA",0,"NONE",0
s_title:        db "PAUSA",0,"PAUSE",0
s_note1:        db "*: AL ACABAR LA PARTIDA",0,"*: AFTER THE GAME",0
tr_hi:
