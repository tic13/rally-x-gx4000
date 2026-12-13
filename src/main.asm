; ---------------------------------------------------------------------------
; Rally-X -> Amstrad GX4000 / CPC Plus
; Page 1 of the cartridge: boot code (runs from upper ROM at #C000) and the
; runtime engine (copied to RAM at RUN_BASE).
; The original arcade Z80 program runs unmodified (apart from a few patches)
; from cartridge page 0 at #0000.
; ---------------------------------------------------------------------------
        DEVICE NOSLOT64K
        include "defs.asm"

        org #C000
; ===========================================================================
; BOOT (entered from patched arcade reset vector, upper ROM = page 1)
; ===========================================================================
boot:
        di
        ld sp,STACK_TOP
        ; --- unlock ASIC
        ld hl,unlock_seq
        ld bc,#BC00
        ld e,17
.unl:   ld a,(hl)
        out (c),a
        inc hl
        dec e
        jr nz,.unl
        ; --- ASIC registers at #4000, lower ROM page 0 at #0000
        ld bc,#7F00+RMR2_ASIC
        out (c),c
        ; --- mode 0, both ROMs enabled
        ld bc,#7F00+RMR_VAL
        out (c),c
        ; --- copy runtime to RAM
        ld hl,runtime_image
        ld de,RUN_BASE
        ld bc,runtime_end-runtime_start
        ldir
        ; --- tables
        ld hl,tables
        ld de,MIRROR_TAB
        ld bc,256
        ldir
        ld hl,tables+#140
        ld de,LUT_RAM
        ld bc,256
        ldir
        ld hl,tables+#200
        ld de,MIRROR1_TAB
        ld bc,256
        ldir
        ld hl,tables+#300
        ld de,HUD_MAP
        ld bc,64
        ldir

        ; --- palette: inks, border, sprite pens
        ld hl,tables+#100
        ld de,ASIC_PAL
        ld bc,32
        ldir
        xor a
        ld (ASIC_PAL+#20),a     ; border black
        ld (ASIC_PAL+#21),a
        ld hl,tables+#122       ; sprite pens 1..15 = arcade colours 1..15
        ld de,ASIC_PAL+#22
        ld bc,30
        ldir
        ; --- CRTC
        ld hl,crtc_tab
        ld bc,#BC00
        ld e,0
.crtc:  ld a,(hl)
        cp #FF
        jr z,.crtc_end
        out (c),e               ; select register
        inc b
        out (c),a               ; value
        dec b
        inc e
        inc hl
        jr .crtc
.crtc_end:
        ; --- clear our RAM areas and the arcade RAM
        ld hl,#8000
        ld bc,#2000             ; #8000-#9FFF (video, shadow, work ram)
        call memclr
        ld hl,#A000
        ld bc,#0200             ; mailbox
        call memclr
        ld hl,VARS
        ld bc,LUT_RAM-VARS
        call memclr
        ld hl,DOTS_SAVE
        ld bc,36
        call memclr
        ld hl,DOTS_RAW
        ld bc,36
        ld a,#FF
        call memset
        ld hl,MK_ROWS           ; marks, blank columns (CBL), column check state
        ld bc,14
        call memclr
        IFDEF LASTFLAG
        ld hl,0
        ld (#BBF0),hl
        ENDIF
        IFDEF NUMTEST
        ld hl,0
        ld (#BBF0),hl
        ENDIF
        ; shadow attrs = #FF so everything differs on first scan
        ld hl,SHADOW_ATTR
        ld bc,#0400
        ld a,#FF
        call memset
        ; --- screen RAM (writes go to RAM even with upper ROM enabled)
        ld hl,SCR_BASE
        ld bc,#4000
        call memclr
        ld hl,#0000             ; HUD bank (RAM under the lower ROM)
        ld bc,#4000
        call memclr
        ld hl,FG_SH_CODE
        ld bc,#0200
        ld a,#FF
        call memset
        ld hl,rt2_image         ; (routines living in the free ends of the panel shadow)
        ld de,FG_SH_CODE+#E0
        ld bc,rt2_end-rt2_start
        ldir
        ld hl,rt3_image
        ld de,FG_SH_ATTR+#E0
        ld bc,rt3_end-rt3_start
        ldir
        ; --- ASIC sprites: clear pixels, disable all
        ld hl,ASIC_SPR_PIX
        ld bc,#1000
        call memclr
        ld hl,ASIC_SPR_POS
        ld b,16
.sp:    ld (hl),0
        inc l
        ld (hl),0
        inc l
        ld (hl),0
        inc l
        ld (hl),0
        inc l
        ld (hl),0               ; mag 0 = disabled
        inc l
        inc l
        inc l
        inc l
        djnz .sp
        ; --- soft scroll: extend border, no scroll
        ld a,#80
        ld (ASIC_SSCR),a
        xor a
        ld (ASIC_SPLT),a
        ; --- inputs mailbox (active low)
        ld a,#FF
        ld (ARC_P1),a
        ld (MB_P2),a
        call cfg_boot           ; switches/sound/high score: warm restart or PicoGX save
        xor a
        ld (END_FLAG),a
        ld (TAINT),a
        ld (COIN_HOLD),a
        ; --- sprite cache invalid
        ld hl,spr_cache
        ld b,12
.sc:    ld (hl),#FF
        inc hl
        djnz .sc
        ; --- interrupts: IM 1 (RST #38 -> #2C -> irq_entry); the vectored
        ; IM 2 mode of the ASIC is buggy on real hardware
        im 1
        ; --- split screen: HUD on top (CRTC start), playfield from line 24
        ld a,HUD_SPLT
        ld (ASIC_SPLT),a
        ld a,#30
        ld (next_ssa),a
        ld (pend_ssa),a
        ld (ASIC_SSA),a
        xor a
        ld (ASIC_SSA+1),a
        ; --- radar + cover sprites
        call init_panel_sprites
        call panel_sprite_pos   ; radar sprite positions never change: once (spr_next is persistent)
        ld hl,spr_next          ; and into the ASIC now (commit_frame only does the cars/numbers)
        ld de,ASIC_SPR_POS
        ld b,SPR_CARS
.rp:    ld c,4
.rq:    ld a,(hl)
        ld (de),a
        inc hl
        inc de
        dec c
        jr nz,.rq
        ld a,e
        add a,4
        ld e,a
        djnz .rp
        ld hl,#FFFF
        ld (num_hint),hl
        ld (num_idx),hl
        call nums_hide
        ld a,PRI_VBL
        ld (ASIC_PRI),a
        ld (pri_copy),a         ; (PRI is write-only on real hardware)
        ld a,EV_VBL
        ld (next_event),a
        ld a,(BOOT_SLOW)        ; option: the screens of the arcade's start-up test
        or a
        call nz,boot_screens
        ; --- go! (arcade start code: sets SP, IM (patched to IM1), EI ...)
        jp #0003

; Start-up screens (option ARRANQUE ORIGINAL). The arcade's power-on test
; (#3800) cannot run here (it uses the stack as a table with interrupts off,
; and our patched ROM fails its checksum), so this is our own GX4000 test
; screen in the arcade's style, with real checks (CPU, ASIC, AY, RAM banks,
; PicoGX, a checksum of every cartridge page), "POWERED BY DRAGON" with a
; dragon breathing fire (and a roar, if the sound is on), then the arcade's
; white grid. Drawn by the engine (interrupts on, the game not started) from
; the arcade video RAM. A button skips it. Runs from the boot (page 1) on a
; stack of its own (the IRQ uses STACK_TOP); the game's start code clears
; the screen afterwards.
BS_RAM          equ #9800           ; RAM routines (arcade work RAM, cleared by the game later)
BS_ROW          equ #BBD0           ; (free engine RAM #BBD0-#BBDF) row of the last label
BS_PAGE         equ #BBD1           ; page being summed
BS_SUM          equ #BBD2
BS_TICK         equ #BBD3
BS_ADDR         equ #BBD4           ; 2
BS_BUF          equ #BBD8           ; 4: a number
BS_SEED         equ #BBDC           ; 2: noise of the radar sprites
BS_JSPR         equ #BBDE           ; radar sprite filled last
BS_COLR         equ 19              ; result column
CL_W            equ #66             ; white (as the arcade test)
CL_R            equ #40+51          ; red
boot_screens:
        pop hl                  ; (return address)
        ld sp,#A000
        push hl
        ld hl,bs_ram_img        ; RAM routines (they switch the upper ROM)
        ld de,BS_RAM
        ld bc,bs_ram_end-bs_ram_start
        ldir
        ld hl,#8000             ; blank screen: fg 0, bg blank tile, white
        ld bc,#0400
        call memclr
        ld hl,#8400
        ld bc,#0400
        ld a,#40
        call memset
        ld hl,#8800
        ld bc,#0400
        call memclr
        ld hl,#8C00
        ld bc,#0400
        ld a,CL_W
        call memset
        ld b,20
        call bs_wait
        jp nz,.end
        ld de,1*256+4
        ld hl,s_bs_title
        ld a,CL_R
        call bs_txt
        ld de,3*256+8
        ld hl,s_bs_ver
        ld a,CL_W
        call bs_txt
        ld b,40
        call bs_wait
        jp nz,.end
        ; --- Z80: a few flags and DAA
        ld de,5*256+2
        ld hl,s_bs_z80
        call bs_lbl
        ld a,#19
        add a,#28
        daa                     ; 19 + 28 = 47 (BCD)
        cp #47
        call bs_okerr
        jp nz,.end
        ; --- ASIC: sprite 15 pixel RAM (4-bit) written and read back
        ld de,7*256+2
        ld hl,s_bs_asic
        call bs_lbl
        di
        ld hl,ASIC_SPR_PIX+15*256+255
        ld (hl),#5A
        ld a,(hl)
        ld (hl),0
        ei
        and #0F
        cp #0A
        call bs_okerr
        jp nz,.end
        ; --- AY: register 11 written and read back (through the PPI)
        ld de,9*256+2
        ld hl,s_bs_ay
        call bs_lbl
        di
        call BS_RAM+(bs_ay_test-bs_ram_start)
        ei
        cp #A5
        call bs_okerr
        jp nz,.end
        ; --- RAM: 64K + the extra 64K blocks found (gate array #C4+8n)
        di
        call BS_RAM+(bs_ram_test-bs_ram_start)
        ei
        add a,a                 ; "nnnK" for 1 + A blocks of 64K
        add a,a
        add a,a
        ld l,a
        ld h,0
        ld de,s_bs_k
        add hl,de
        push hl
        ld de,11*256+2
        ld hl,s_bs_ram
        call bs_lbl
        pop hl
        ld de,11*256+6
        ld a,CL_W
        call bs_txt
        xor a
        call bs_okerr
        jp nz,.end
        ; --- PicoGX: its save bank in place of the lower ROM (command 5)?
        ld de,13*256+2
        ld hl,s_bs_pico
        call bs_lbl
        di
        ld hl,(#0000)           ; the lower ROM
        push hl
        ld c,5
        call pico_cmd
        ld hl,(#0000)
        push hl
        ld c,7
        call pico_cmd
        ei
        pop hl
        pop de
        or a
        sbc hl,de
        ld hl,s_bs_no
        jr z,.nopico
        ld hl,s_bs_ok
.nopico:
        ld de,13*256+BS_COLR
        ld a,CL_W
        call bs_txt
        ld b,15
        call bs_wait
        jp nz,.end
        ; --- cartridge: 8-bit sum of every 16K page against rom_sums (build.py)
        ld de,15*256+2
        ld hl,s_bs_cart
        call bs_lbl
        xor a
        ld (BS_PAGE),a
.pg:    ld a,(BS_PAGE)          ; page number while it is summed
        ld hl,BS_BUF
        call bs_num3
        ld hl,BS_BUF
        ld de,15*256+BS_COLR
        ld a,CL_W
        call bs_txt
        xor a
        ld (BS_SUM),a
        ld hl,#C000
        ld (BS_ADDR),hl
.ch:    call bs_frame           ; just after a frame: ~10 ms until the next one
        call bs_btn
        jp nz,.end
        ld a,(PANEL_TICK)
        ld (BS_TICK),a
        ld a,(BS_PAGE)
        or #80
        ld c,a
        ld hl,(BS_ADDR)
        ld a,(BS_SUM)
        ld e,a
        ld b,8                  ; 2K
        call BS_RAM+(bs_sum-bs_ram_start)
        ld a,(PANEL_TICK)       ; a frame came in the middle (its work switched
        ld hl,BS_TICK           ; the upper ROM): this chunk again
        cp (hl)
        jr nz,.ch
        ld a,e
        ld (BS_SUM),a
        call bs_junk            ; (the colours of the arcade's RAM test, on the radar)
        ld hl,(BS_ADDR)
        ld bc,#0800
        add hl,bc
        ld (BS_ADDR),hl
        ld a,h
        or a                    ; past #FFFF: page done
        jr nz,.ch
        ld a,(BS_PAGE)
        ld c,a
        ld b,0
        ld hl,rom_sums
        add hl,bc
        ld a,(BS_SUM)
        cp (hl)
        jr nz,.bad
        ld a,c
        inc a
        ld (BS_PAGE),a
        cp 32
        jr c,.pg
        ld hl,ASIC_SPR_PIX+SPR_RADAR*256  ; radar sprites clean again
        ld bc,#0800
        call memclr
        ld hl,s_bs_ok           ; all 32 pages (512K)
        ld de,15*256+BS_COLR
        ld a,CL_W
        call bs_txt
        jr .drag
.bad:   ld a,(BS_PAGE)          ; "ERROR nnn" (the page)
        ld hl,BS_BUF
        call bs_num3
        ld hl,s_bs_err5
        ld de,15*256+BS_COLR-2
        ld a,CL_R
        call bs_txt
        ld hl,BS_BUF
        ld de,15*256+BS_COLR+4
        ld a,CL_R
        call bs_txt
        ld b,200
        call bs_wait
        jp .end
        ; --- powered by dragon
.drag:  ld b,25
        call bs_wait
        jr nz,.end
        ld hl,s_bs_dragon
        ld de,24*256+0
        ld a,CL_W
        call bs_txt
        ld b,4                  ; (the row drawn)
        call bs_wait
        jr nz,.end
        xor a
        call bs_drag
        ld a,(cfg_dma)          ; the roar (not with the sound off)
        cp 2
        jr z,.nroar
        call bs_frame
.ea:    ld a,(RADAR_LATE)       ; after the mode switch to mode 0 of this frame
        or a                    ; (the HUD rows are blank: one mode for the
        jr z,.ea                ; whole screen is fine while it plays)
        di
        call BS_RAM+(bs_roar-bs_ram_start)
        ei
.nroar: ld c,0
.fl:    push bc
        ld b,6
        call bs_wait
        pop bc
        jr nz,.end
        ld a,c
        and 1
        call bs_drag            ; flame A / B
        inc c
        ld a,c
        cp 24
        jr c,.fl
        ld hl,bs_grid           ; the arcade's grid
        call bs_unrle
        ld b,90
        call bs_wait
.end:   di
        ld hl,snd_cache         ; the roar and the AY test changed the AY (the
        ld b,9                  ; mixer has tones off): rewrite every register
.sc:    ld (hl),#FF
        inc hl
        djnz .sc
        xor a
        ld (snd_mixer_done),a
        ret

; D = row, E = col, HL = label (white): its line, then a short pause
bs_lbl: ld a,CL_W
        call bs_txt
        ld b,12
        jp bs_wait
; Z -> "OK" else "ERROR" in the result column (row in D of the last bs_lbl:
; kept in bs_row); returns NZ if a button was pressed during the pause
bs_okerr:
        ld hl,s_bs_ok
        ld a,CL_W
        jr z,.p
        ld hl,s_bs_err5
        ld a,CL_R
.p:     push af
        ld a,(BS_ROW)
        ld d,a
        ld e,BS_COLR
        pop af
        call bs_txt
        ld b,15
        jp bs_wait
; D = window row, E = window column, A = attr, HL = text (0 end; space =
; blank tile): into the arcade bg RAM, the row marked so it is drawn at once
bs_txt: ld c,a
        ld a,d
        ld (BS_ROW),a
        push hl
        ld a,(cur_ty0)
        add a,d
        and 31
        ld d,a                  ; RAM row
        push de
        call bs_mark
        pop de
        ld a,d                  ; HL = #8400 + row*32 + col
        rrca
        rrca
        rrca
        ld h,a
        and #E0
        ld l,a
        ld a,h
        and 3
        or #84
        ld h,a
        ld a,(cur_tx0)
        add a,e
        ld b,a
        pop de
.c:     ld a,(de)
        or a
        ret z
        cp ' '
        jr nz,.nb
        ld a,#40
.nb:    push hl
        ld a,b
        and 31
        or l
        ld l,a
        ld a,(de)
        cp ' '
        jr nz,.nb2
        ld a,#40
.nb2:   ld (hl),a
        set 3,h
        ld (hl),c
        pop hl
        inc de
        inc b
        jr .c
; D = RAM row: its bit in MK_ROWS (the engine redraws it next frame)
bs_mark:
        ld a,d
        rrca
        rrca
        rrca
        and 3
        add a,MK_ROWS&255
        ld l,a
        ld h,MK_ROWS>>8
        ld a,d
        and 7
        ld b,a
        ld a,1
        jr z,.s
.l:     add a,a
        djnz .l
.s:     or (hl)
        ld (hl),a
        ret
; one of the 8 radar sprites (16x16 pixels, 4 bits) filled with coloured
; garbage: runs of 4 pixels of a random pen, or transparent (black) - the
; arcade shows its RAM test patterns there while it checks the memory
bs_junk:
        ld a,(BS_JSPR)
        inc a
        and 7
        ld (BS_JSPR),a
        add a,(ASIC_SPR_PIX>>8)+SPR_RADAR
        ld h,a
        ld l,0
        ld de,(BS_SEED)
        ld a,d
        or e
        jr nz,.g
        ld de,#ACE1
.g:     ld b,64                 ; 64 runs of 4 pixels
.l:     ld a,d                  ; 16-bit xorshift (7, 9, 8)
        rra
        ld a,e
        rra
        xor d
        ld d,a
        ld a,e
        rra
        ld a,d
        rra
        xor e
        ld e,a
        xor d
        ld d,a
        and #30                 ; 1 in 4 runs black
        ld a,0
        jr z,.p
        ld a,e
        and #0F
.p:     ld (hl),a
        inc l
        ld (hl),a
        inc l
        ld (hl),a
        inc l
        ld (hl),a
        inc l
        djnz .l
        ld (BS_SEED),de
        ret
; NZ if a button is pressed
bs_btn: ld a,(joy1)
        ld c,a
        ld a,(joy2)
        and c
        and #30
        cp #30
        ret
; A = 0..255 -> 3 digits + 0 at HL (RAM)
bs_num3:
        ld c,100
        call .d
        ld c,10
        call .d
        add a,'0'
        ld (hl),a
        inc hl
        ld (hl),0
        ret
.d:     ld b,'0'-1
.s:     inc b
        sub c
        jr nc,.s
        add a,c
        ld (hl),b
        inc hl
        ret
; A = flame frame (0/1): the dragon (40 x 24 mode 0 pixels = 10 tiles x 3
; rows) straight into the screen at window rows 21..23, columns 17..26
bs_drag:
        ld hl,dragon_px
        or a
        jr z,.f
        ld hl,dragon_px+480
.f:     ld b,0                  ; line 0..23
.ln:    push bc
        push hl
        ld a,b
        rrca
        rrca
        rrca
        and 31
        add a,21                ; window row
        call mulw               ; HL = start + row*35
        ld de,17
        add hl,de
        pop de                  ; DE = pixels
        pop bc
        push bc
        ld a,b
        and 7
        ld b,10                 ; 10 tiles (1 word = 2 bytes = 4 pixels each)
.t:     push bc
        push af
        push hl
        ld a,h
        and 3
        ld h,a
        call w2addr             ; line 0 of the tile
        pop bc                  ; (word index)
        pop af
        push af
        push bc
        add a,a
        add a,a
        add a,a
        add a,h                 ; + line * #800
        ld h,a
        ld a,(de)
        ld (hl),a
        inc de
        inc l
        ld a,(de)
        ld (hl),a
        inc de
        pop hl
        inc hl
        pop af
        pop bc
        djnz .t
        ex de,hl
        pop bc
        inc b
        ld a,b
        cp 24
        jr c,.ln
        ret
bs_unrle:
        ld de,#8000
.n:     ld b,(hl)
        inc hl
        ld a,b
        or a
        ret z
        ld a,(hl)
        inc hl
.p:     ld (de),a
        inc de
        djnz .p
        jr .n
; wait until a frame's work has been done
bs_frame:
        ei
        ld a,(PANEL_TICK)       ; (counted by every frame_work)
        ld c,a
.w:     ld a,(PANEL_TICK)
        cp c
        jr z,.w
        ret
; B = frames; NZ if a button was pressed
bs_wait:
        push bc
        call bs_frame
        pop bc
        push bc
        call bs_btn
        pop bc
        ret nz
        djnz bs_wait
        ret

; --- copied to BS_RAM (they switch the upper ROM away from page 1) ---
bs_ram_img:
        DISP BS_RAM
bs_ram_start:
; C = upper ROM select (#80 + page), HL = address, B = 256-byte blocks,
; E = sum in/out (8-bit). Page 1 selected again on return.
bs_sum: push bc
        ld b,ROMSEL_PORT
        out (c),c
        pop bc
        ld a,e
.b:     push bc
        ld b,32
.l:     REPT 8
        add a,(hl)
        inc l
        ENDR
        djnz .l
        inc h
        pop bc
        djnz .b
        ld e,a
        ld bc,ROMSEL_PORT*256+#80+PAGE_CODE
        out (c),c
        ret
; AY register 11 <- #A5, read back -> A (interrupts off)
bs_ay_test:
        ld bc,#F40B
        out (c),c
        ld bc,#F6C0
        out (c),c
        ld bc,#F600
        out (c),c
        ld bc,#F4A5
        out (c),c
        ld bc,#F680
        out (c),c
        ld bc,#F600
        out (c),c
        ld bc,#F792             ; port A input
        out (c),c
        ld bc,#F640             ; read
        out (c),c
        ld b,#F4
        in a,(c)
        ld bc,#F600
        out (c),c
        ld bc,#F782             ; port A output again
        out (c),c
        ret
; extra 64K RAM blocks (gate array config #C4 + 8n maps bank 4 of block n
; at #4000): A = how many answer on their own (interrupts off; ASIC
; registers unmapped meanwhile; RAM at #4000 kept)
bs_ram_test:
        ld bc,GA_PORT*256+#A0   ; RMR2: no ASIC registers at #4000
        out (c),c
        ld hl,#4000
        ld a,(hl)
        push af
        ld (hl),0
        ld d,0
.w:     ld a,d                  ; block d: write its signature
        add a,a
        add a,a
        add a,a
        or #C4
        ld b,GA_PORT
        out (c),a
        ld a,d
        xor #A5
        ld (hl),a
        ld bc,GA_PORT*256+#C0
        out (c),c
        ld a,(hl)               ; the base RAM must not see it
        or a
        jr z,.n
        ld (hl),0
.n:     inc d
        ld a,d
        cp 8
        jr c,.w
        ld de,0                 ; E = blocks found
.r:     ld a,d
        add a,a
        add a,a
        add a,a
        or #C4
        ld b,GA_PORT
        out (c),a
        ld a,d
        xor #A5
        cp (hl)
        jr nz,.m
        inc e
.m:     inc d
        ld a,d
        cp 8
        jr c,.r
        ld bc,GA_PORT*256+#C0
        out (c),c
        ld a,(hl)               ; base still 0? (else every block aliased it)
        or a
        jr z,.ok
        ld e,0
.ok:    pop af
        ld (hl),a
        ld bc,GA_PORT*256+RMR2_ASIC
        out (c),c
        ld a,e
        ret
; the roar: 4-bit samples (2 per byte) from cartridge page 30 to the AY
; volumes of the 3 channels (tones and noise off), ~6200 Hz (interrupts off)
bs_roar:
        ld bc,ROMSEL_PORT*256+#80+30
        out (c),c
        ld a,7
        ld e,#3F
        call .wr
        ld de,(#C000)           ; length (bytes), then the samples
        ld hl,#C002
.l:     push de
        ld a,(hl)
        rrca
        rrca
        rrca
        rrca
        and #0F
        call .smp
        ld a,(hl)
        and #0F
        call .smp
        inc hl
        pop de
        dec de
        ld a,d
        or e
        jr nz,.l
        xor a
        call .smp
        ld bc,ROMSEL_PORT*256+#80+PAGE_CODE
        out (c),c
        ld b,#F5                ; wait for the VSYNC: the raster interrupt left
.vs:    in a,(c)                ; pending meanwhile is then taken at about its
        rra                     ; normal place (EI by the caller): no frame with
        jr nc,.vs               ; the wrong mode on the way back
        ret
.smp:   ld e,a
        ld a,8
        call .wr
        ld a,9
        call .wr
        ld a,10
; AY register A <- E
.wr:    ld b,#F4
        out (c),a
        ld bc,#F6C0
        out (c),c
        ld bc,#F600
        out (c),c
        ld b,#F4
        out (c),e
        ld bc,#F680
        out (c),c
        ld bc,#F600
        out (c),c
        ret
bs_ram_end:
        ENT
        ASSERT bs_ram_end-bs_ram_start+BS_RAM <= #9F00

        IFDEF GAME_NRX
s_bs_title:     db "NEW RALLY-X  GX4000",0
        ELSE
s_bs_title:     db "  RALLY-X  GX4000",0
        ENDIF
s_bs_ver:       db "VERSION 78",0         ; (change it with each release)
s_bs_z80:       db "Z80 CPU",0
s_bs_asic:      db "ASIC PLUS",0
s_bs_ay:        db "AY-3-8912",0
s_bs_ram:       db "RAM",0
s_bs_k:         db " 64K",0,0,0,0, "128K",0,0,0,0, "192K",0,0,0,0, "256K",0,0,0,0, "320K",0,0,0,0
                db "384K",0,0,0,0, "448K",0,0,0,0, "512K",0,0,0,0, "576K",0,0,0,0
s_bs_pico:      db "PICOGX",0
s_bs_cart:      db "CARTRIDGE 512K",0
s_bs_ok:        db "OK ",0
s_bs_no:        db "NO ",0
s_bs_err5:      db "ERROR",0
s_bs_dragon:    db " POWERED BY DRAGON",0
rom_sums:       ds 32                   ; 8-bit sum of each cartridge page (build.py)
rom_comp:       db 0                    ; makes the sum of page 1 = rom_sums[1]
dragon_px:      incbin "../build/dragon.bin"
bs_romok:
        incbin "boot_romok.rle"
bs_grid:
        incbin "boot_grid.rle"

; (boot only)
; radar sprites 0..7 -> spr_next
panel_sprite_pos:
        ld hl,spr_next+SPR_RADAR*4
        ld c,0
.r:     ld a,c
        and 1
        rrca
        rrca                    ; 0 or #40 (64 mode-2 px)
        add a,RADAR_X&255
        ld (hl),a
        inc hl
        ld a,RADAR_X>>8
        adc a,0
        ld (hl),a
        inc hl
        ld a,c
        and #FE
        rlca
        rlca
        rlca
        rlca
        rlca                    ; (c>>1)*64
        add a,RADAR_SCR_Y
        ld (hl),a
        inc hl
        ld a,0
        adc a,0
        ld (hl),a
        inc hl
        inc c
        ld a,c
        cp 8
        jr nz,.r
        ret

; (boot only: kept out of the RAM engine)
init_panel_sprites:
        ; magnifications (positions are written every frame by commit_frame)
        ld hl,ASIC_SPR_POS+4
        ld b,16
.mg:    ld a,b
        cp 16-8+1
        ld a,#0F                ; radar 0..7: x4 / y4
        jr nc,.m1
        ld a,#09                ; cars 8..13, points numbers 14..15: x2 / y1
.m1:    ld (hl),a
        ld a,l
        add a,8
        ld l,a
        djnz .mg
        ; radar sprite pixels: opaque black
        ld hl,ASIC_SPR_PIX+SPR_RADAR*256
        ld bc,8*256
.cr:    ld (hl),1
        inc hl
        dec bc
        ld a,b
        or c
        jr nz,.cr
        ret

memclr: xor a
memset: ; plain writes (LDIR would read back through a mapped ROM)
        ld e,a
.l:     ld (hl),e
        inc hl
        dec bc
        ld a,b
        or c
        jr nz,.l
        ret

unlock_seq:
        db #FF,#00,#FF,#77,#B3,#51,#A8,#D4,#62,#39,#9C,#46,#2B,#15,#8A,#CD,#EE

        ; CRTC R0..R13
crtc_tab:
        db 63                   ; R0  horizontal total
        db R1_WORDS             ; R1  horizontal displayed
        db 46-(40-R1_WORDS)/2   ; R2  hsync position
        db #0E                  ; R3  hsync 14, vsync 16 lines (covers line 279)
        db 38                   ; R4  vertical total (rows-1)
        db 0                    ; R5  vertical adjust
        db TOT_ROWS             ; R6  vertical displayed
        db 34                   ; R7  vsync position
        db 0                    ; R8  interlace
        db 7                    ; R9  max raster
        db 0,0                  ; R10,R11 cursor
        db HUD_W0>>8,HUD_W0&255 ; R12,R13 start = HUD (bank #0000)
        db #FF

        IFDEF GAME_NRX
DSW_DEFAULT     equ #C3         ; arcade defaults: 1 coin 1 credit, 3 cars easy, bonus 20000/80000
        ELSE
DSW_DEFAULT     equ #CB         ; arcade defaults: 1 coin 1 credit, 3 cars easy, bonus 20000
        ENDIF

; boot (interrupts off): warm restart -> PERSIST is valid; cold -> PicoGX save
; (runs from the boot ROM; the PicoGX access itself is in RAM)
cfg_boot:
        call persist_ok
        jr z,.ok
        xor a                   ; cold boot: no cheats, first round 1
        ld (CHEATS),a
        inc a
        ld (START_RND),a
        call pico_read
        call persist_ok
        jr z,.ok
        ld a,DSW_DEFAULT        ; nothing saved: arcade defaults
        ld (PERSIST+P_DSW),a
        xor a
        ld (PERSIST+P_DMA),a
        ld a,#FF                ; no high score
        ld (PERSIST+P_HS),a
        call persist_seal
.ok:    ld a,(PERSIST+P_DSW)
        and #3E                 ; cars/level/bonus from the save, 1 coin 1 credit, no service
        or DSW_DEFAULT&#C1
        ld (MB_DSW),a
        ld (dsw_boot),a
        ld a,(PERSIST+P_DMA)    ; enemy AI patch: on unless bit 7
        rlca
        ccf
        sbc a,a
        and 1
        ld (AI_FLAG),a
        ld a,(PERSIST+P_DMA)    ; bit 2: NO start-up test screen (it is on
        rrca                    ; by default since v78)
        rrca
        and 1
        xor 1
        IFDEF BOOTSLOW
        ld a,1                  ; (test: always the ROM test screens)
        ENDIF
        ld (BOOT_SLOW),a
        ld a,(PERSIST+P_DMA)    ; bit 3: menu in English
        rrca
        rrca
        rrca
        and 1
        ld (LANG),a
        ld a,(PERSIST+P_DMA)    ; bits 5-6: coin / start mode (0..2)
        rlca
        rlca
        rlca
        and 3
        cp 3
        jr c,.cm
        xor a
.cm:    ld (COINM),a
        ld a,(PERSIST+P_DMA)    ; bit 4: round 255 -> round 1
        rrca
        rrca
        rrca
        rrca
        and 1
        ld (LOOP),a
        ld a,(PERSIST+P_DMA)    ; sound: 0 CPU, 1 DMA, 2 off
        and 3
        cp 3
        jr c,.snd
        xor a
.snd:   ld (cfg_dma),a
        ld a,(PERSIST+P_HS)
        cp #FF
        ret z
        ld a,1
        ld (hs_pending),a       ; put it back once the game has set its default one
        ret


; Z if PERSIST holds a valid block
persist_ok:
        ld hl,PERSIST
        ld de,p_magic
        ld b,4
.m:     ld a,(de)
        cp (hl)
        ret nz
        inc hl
        inc de
        djnz .m
        call persist_sum
        ld hl,PERSIST+P_SUM
        cp (hl)
        ret


; ===========================================================================
; Engine code that runs from the cartridge (upper ROM page 1 at #C000, like the
; boot), to save RAM. Entered from the RAM engine after sel_pg1. RAM routines
; that switch the upper ROM (drawing) are called through RAM stubs that select
; page 1 again before returning (pg_draw_row, pg_scan_body). The raster events
; never touch the upper ROM selection.
; ===========================================================================
MROW            equ #B7E0           ; 32 bytes at the end of the engine RAM: map row
                                    ; in each RAM row (written by the game's row writer, ROM)
MCOL            equ #BB40           ; 32 bytes (32-aligned): map column (cell x*3 + sub-col)
                                    ; in each RAM column (the game's row and column writers, ROM)
CBL             equ #BBE8           ; 4 bytes: RAM columns shown blank (not written yet)
CG_TX           equ #BBEC           ; tx0 at the last column check
CG_MK           equ #BBED           ; marks seen since the last column check
MIDC            equ 13              ; middle window column (the reference for MCOL)
MIDR            equ 14              ; middle window row (the reference for MROW)
P_PTR           equ #8056           ; the game's map writers: tile pointer
P_CELL          equ #8058           ; and cell (L = x, H = y)
        IFDEF GAME_NRX
ROW_W           equ #1314           ; its row writer (mapfast row_new, page 0)
COL_W           equ #12B0           ; its column writer (mapfast col_new)
        ELSE
ROW_W           equ #1162
COL_W           equ #10FE
        ENDIF
CZONE           equ 4               ; window columns checked at each side

; rows/columns the game has just written (MK_ROWS, MK_COLS, set by its row and
; column writers in ROM): look at them now instead of waiting for the rotation
pg_marks:
        ld hl,MK_ROWS
        ld c,0
.mb:    ld a,(hl)
        or a
        jr z,.mz
        ld (hl),0
        ld e,a
        ld (CG_MK),a            ; (pg_cguard: MCOL may have changed)
        ld d,c
.mbit:  srl e
        jr nc,.mn
        push hl
        push de
        push bc
        ld a,d
        cp 32
        jr nc,.mc
        ld a,(cur_ty0)
        ld b,a
        ld a,d
        sub b
        and 31
        cp ROWS
        jr nc,.ms               ; not in the window
        or a                    ; first/last window row: drawn only if it holds the
        jr z,.me                ; right map row (pg_row_edge), else blank
        cp ROWS-1
        jr z,.me
        ld b,a
        ld a,1
        ld (sc_n),a
        call pg_scan_body
        jr .ms
.me:    call pg_edge_row
        jr .ms
.mc:    call pg_col             ; (A = 32 + column)
.ms:    pop bc
        pop de
        pop hl
.mn:    inc d
        ld a,e
        or a
        jr nz,.mbit
.mz:    inc l
        ld a,c
        add a,8
        ld c,a
        cp 64
        jr c,.mb
        ret

; a column the game has written (A = 32 + its arcade column): compare it in
; the window rows; a row with a difference -> scan_body (draws what changed)
pg_col:
        and 31
        ld c,a
        call pg_cbit            ; shown blank: pg_cguard draws it when it is right
        and (hl)
        ret nz
        ld a,(cur_tx0)
        ld b,a
        ld a,c
        sub b
        and 31
        cp PF_WORDS
        ret nc                  ; not shown
        ld a,(cur_ty0)          ; idx = ty0*32 + column
        rrca
        rrca
        rrca
        ld h,a
        and #E0
        or c
        ld l,a
        ld a,h
        and 3
        ld h,a
        ld b,0                  ; window row
.r:     push hl
        push bc
        ld a,h
        or ARC_BG_CODE>>8
        ld d,a
        ld e,l
        ld a,h
        or SHADOW_CODE>>8
        ld h,a
        ld a,(de)
        cp (hl)
        jr nz,.d
        set 3,d                 ; attrs
        set 2,h
        ld a,(de)
        cp (hl)
        jr z,.n
.d:     ld a,1
        ld (sc_n),a
        call pg_scan_body       ; (B = window row)
.n:     pop bc
        pop hl
        ld a,l
        add a,32
        ld l,a
        jr nc,$+3
        inc h
        ld a,h
        and 3
        ld h,a
        inc b
        ld a,b
        cp ROWS
        jr c,.r
        ret

; A = window row entering, D = +1 (top: its neighbour is the row below) or -1
; (bottom: the row above). The game's row writer records in MROW which map row
; (cell y*3 + sub-row) it put in each RAM row: the entering row is right if it
; holds the map row next to its neighbour's and the neighbour is not blank.
; Z if it can be drawn; E = its arcade row
pg_edge_ok:
        ld b,a
        ld a,(cur_ty0)
        add a,b
        and 31
        ld e,a                  ; arcade row R
        add a,d
        and 31
        ld c,a                  ; neighbour N
        rrca                    ; neighbour blank (shadow #FF)? -> not right either
        rrca
        rrca
        ld h,a
        and #E0
        ld l,a
        ld a,h
        and 3
        or SHADOW_CODE>>8
        ld h,a
        ld a,(cur_tx0)          ; (middle column: never blanked as a column)
        add a,MIDC
        and 31
        or l
        ld l,a
        ld a,(hl)
        inc a
        jr nz,.nb
        ld d,a                  ; (D = 0: the neighbour is blank, B unknown)
        inc a                   ; NZ
        ret
.nb:    ld h,MROW>>8
        ld a,c
        or MROW&255
        ld l,a
        ld a,(hl)
        sub d                   ; the map row R should hold
        ld b,a
        ld a,e
        or MROW&255
        ld l,a
        ld a,(hl)
        cp b
        ret

; A = first (0) or last (ROWS-1) window row: D = its neighbour's side
pg_edge_d:
        ld d,1                  ; top: the row below
        or a
        ret z
        ld d,-1                 ; bottom: the row above
        ret
; rotation: Z if the edge row A may be drawn
pg_edge_side:
        push af
        call pg_live            ; (not the game map: Z, drawn as always)
        jr z,.l
        pop af
        xor a
        ret
.l:     pop af
        call pg_edge_d
        call pg_edge_ok
        ret z
        ld a,d                  ; wrong: write it now (as in pg_row_edge)
        or a
        jr z,.nz
        ld a,(#8020)            ; (playing only: see pg_row_edge)
        cp 2
        jr nz,.nz
        call pg_fill_row
        xor a                   ; Z: draw it
        ret
.nz:    or 1
        ret
; a marked row at the edge of the window (A): drawn if right, else blank
pg_edge_row:
        call pg_edge_d
        jp pg_row_edge

; early_top (scrolling up one row): Z if the new top row can be drawn early
; (written by the game); otherwise it is left for draw_pending (blank)
pg_top_ok:
        call pg_live
        jr z,.l
        xor a                   ; not the game map: Z (drawn early as always)
        ret
.l:     xor a
        ld d,1
        jr pg_edge_ok

; Z if the screen is the game map: playing (#8020 = 2), or a round start /
; lost car pause of a real game (3 with #8021 = 2). The attract screens
; (New Rally-X's CAST and texts also use state 3, with #8021 = 0) are not:
; no edge checks there (their rows do not come from the row writer: MROW
; means nothing). Returns NZ with A = 1 else... (A = 0 with Z)
pg_live:
        ld a,(#8020)
        cp 2
        jr z,.y
        cp 3
        jr nz,.n
        ld a,(#8021)
        or a
        jr z,.n
        push hl                 ; and the map is on the screen: the middle tile
        ld a,(cur_ty0)          ; of the window (where the car is: road) is a
        add a,MIDR              ; map tile, not text (CAST, PUSH START BUTTON...
        and 31                  ; also use state 3, with a credit in)
        rrca
        rrca
        rrca
        ld h,a
        and #E0
        ld l,a
        ld a,h
        and 3
        or #84
        ld h,a
        ld a,(cur_tx0)
        add a,MIDC
        and 31
        or l
        ld l,a
        ld a,(hl)
        pop hl
        cp #80                  ; (map tiles are #80 and up; text is ASCII)
        jr c,.n
.y:     xor a
        ret
.n:     xor a
        inc a                   ; NZ
        ret

; ---------------------------------------------------------------------------
; Columns at the left/right edges of the window. The game's map RAM is a ring
; of 32 columns (like the rows) and its column writer is sometimes late: the
; column entering at an edge may still hold the one 32 columns away. MCOL (ROM
; writers) says which map column each RAM column holds; window column k must
; hold MCOL(middle) - MIDC + k. While playing a column that does not is shown
; blank (tiles cleared, shadow #FF, bit in CBL) until it does.
; ---------------------------------------------------------------------------
; A = RAM column -> HL = its byte in CBL, A = its bit. Keeps C, DE.
pg_cbit:
        push af
        rrca
        rrca
        rrca
        and 3
        add a,CBL&255
        ld l,a
        ld h,CBL>>8
        pop af
        and 7
        ld b,a
        ld a,1
        ret z
.l:     add a,a
        djnz .l
        ret

; C = W (the map column window column 0 must hold), from the middle columns
; MIDC and MIDC+1, or MIDC-1 if those two disagree. Keeps B, DE.
pg_cw:  ld a,(cur_tx0)
        add a,MIDC
        and 31
        or MCOL&255
        ld l,a
        ld h,MCOL>>8
        ld a,(hl)
        sub MIDC
        ld c,a
        inc l
        res 5,l
        ld a,(hl)
        sub MIDC+1
        cp c
        ret z
        dec l
        dec l
        set 6,l                 ; (MCOL = #BB40: keep L in #40-#5F)
        res 5,l
        ld a,(hl)
        sub MIDC-1
        ld c,a
        ret

; B = window column k, C = W -> E = its RAM column; Z if it holds the right one
pg_cbad:
        ld a,(cur_tx0)
        add a,b
        and 31
        ld e,a
        or MCOL&255
        ld l,a
        ld h,MCOL>>8
        ld a,c
        add a,b
        cp (hl)
        ret

; B = window row, E = RAM column -> HL = index (row*32 + column, 0..#3FF)
pg_cidx:
        ld a,(cur_ty0)
        add a,b
        and 31
        rrca
        rrca
        rrca
        ld h,a
        and #E0
        or e
        ld l,a
        ld a,h
        and 3
        ld h,a
        ret

; B = window row, D = window column -> HL = screen address of the tile
pg_cscr:
        push de
        push bc
        ld a,b
        call mulw
        pop bc
        pop de
        ld a,d
        add a,l
        ld l,a
        jr nc,$+3
        inc h
        ld a,h
        and 3
        ld h,a
        jp w2addr

; draw_pending: A = window column k entering
pg_col_in:
        ld b,a
        call pg_live
        ld a,b
        jp nz,pg_draw_col
        call pg_cw
        call pg_cbad
        ld a,b
        jp z,pg_draw_col
        ld a,(#8020)            ; wrong. Playing: the game's column writer puts
        cp 2                    ; the right one there now (W+k), then draw it.
        jr nz,pg_cblk           ; (round start / lost car: the game is redrawing
        ld a,c                  ; the map: blank, no writes into it)
        add a,b
        push bc
        call pg_fill_col
        pop bc
        ld a,b
        jp pg_draw_col
; E = RAM column: shown blank until it is right
pg_cblk:
        ld a,e
        call pg_cbit
        or (hl)
        ld (hl),a
        ld a,e
        jp pg_cblank

; A = RAM column: clear its tiles on screen (those not blank already)
pg_cblank:
        ld e,a
        ld a,(cur_tx0)
        ld b,a
        ld a,e
        sub b
        and 31
        cp PF_WORDS
        ret nc
        ld d,a
        ld b,0
.r:     call pg_cidx
        ld a,h
        or SHADOW_CODE>>8
        ld h,a
        ld a,(hl)
        inc a
        jr z,.n
        ld (hl),#FF
        call pg_cscr
        push de
        push bc
        call clear_word
        pop bc
        pop de
.n:     inc b
        ld a,b
        cp ROWS
        jr c,.r
        ret

; A = RAM column, blank until now: draw its tiles (except in rows blanked as a
; whole: their middle column is #FF too) and forget it
pg_crec:
        ld e,a
        push de
        call pg_cbit
        cpl
        and (hl)
        ld (hl),a
        pop de
        ld a,(cur_tx0)
        ld b,a
        ld a,e
        sub b
        and 31
        cp PF_WORDS
        ret nc                  ; not shown: draw_pending draws it when it enters
        ld d,a
        ld b,0
.r:     call pg_cidx
        ld a,h
        or SHADOW_CODE>>8
        ld h,a
        ld a,(hl)
        inc a
        jr nz,.n
        ld a,l
        and #E0
        ld c,a
        ld a,(cur_tx0)
        add a,MIDC
        and 31
        or c
        ld l,a
        ld a,(hl)
        inc a
        jr z,.n
        push de
        push bc
        call pg_cscr
        pop bc
        push bc
        push hl
        call pg_cidx
        pop de
        call pg_draw_tile       ; HL = index, DE = screen
        pop bc
        pop de
.n:     inc b
        ld a,b
        cp ROWS
        jr c,.r
        ret

; B = window column k, C = W: blank it if wrong, draw it back if right again
pg_cchk:
        call pg_cbad
        ld a,e
        jr z,.ok
        ld a,(#8020)            ; wrong: playing: write the right one (W+k) and
        cp 2                    ; draw it; round start / lost car: blank
        jp nz,pg_cblk
        ld a,c
        add a,b
        push bc
        call pg_fill_col
        pop bc
        ld a,b
        jp pg_draw_col
.ok:    call pg_cbit
        and (hl)
        ret z
        ld a,e
        jp pg_crec

; ---------------------------------------------------------------------------
; The game is late with a row/column at an edge: call its own writer (ROM page
; 0, mapfast) for the right one now, with its pointer/cell variables saved.
; It writes exactly what the game will write there itself a little later
; (the tiles come only from the map cells and ROM tables), also MROW/MCOL and
; the marks. The 32-tile region (where the row/column starts in the ring) is
; taken from MCOL/MROW: the hidden columns/rows that hold the map from the
; other side of the window, else the window start.
; ---------------------------------------------------------------------------
; A = window column -> HL = its MCOL entry, A = its value
pg_mc:  ld hl,cur_tx0
        add a,(hl)
        and 31
        or MCOL&255
        ld l,a
        ld h,MCOL>>8
        ld a,(hl)
        ret
; A = window row -> HL = its MROW entry, A = its value
pg_mr:  ld hl,cur_ty0
        add a,(hl)
        and 31
        or MROW&255
        ld l,a
        ld h,MROW>>8
        ld a,(hl)
        ret
; C = V (the map row window row 0 must hold), from the middle rows. Keeps B, DE.
pg_rv:  ld a,MIDR
        call pg_mr
        sub MIDR
        ld c,a
        ld a,MIDR+1
        call pg_mr
        sub MIDR+1
        cp c
        ret z
        ld a,MIDR-1
        call pg_mr
        sub MIDR-1
        ld c,a
        ret
; -> E = first RAM column of the region, A = its map column
pg_cregion:
        call pg_cw
        ld b,PF_WORDS
.k:     ld a,b
        call pg_mc
        ld d,a
        ld a,c
        add a,b
        sub 32
        cp d
        jr z,.f
        inc b
        ld a,b
        cp 32
        jr c,.k
        xor a
        call pg_mc
        ld d,c
.f:     ld a,l
        and 31
        ld e,a
        ld a,d
        ret
; -> E = first RAM row of the region, A = its map row
pg_rregion:
        call pg_rv
        ld b,ROWS
.j:     ld a,b
        call pg_mr
        ld d,a
        ld a,c
        add a,b
        sub 32
        cp d
        jr z,.f
        inc b
        ld a,b
        cp 32
        jr c,.j
        xor a
        call pg_mr
        ld d,c
.f:     ld a,l
        and 31
        ld e,a
        ld a,d
        ret
; A = map row/column (cell*3 + sub; #C0-#FF = negative cells) -> C = cell,
; A = sub (0..2)
pg_div3:
        ld c,0
        cp #C0
        jr nc,.n
.p:     cp 3
        ret c
        sub 3
        inc c
        jr .p
.n:     dec c
        add a,3
        jr nc,.n
        ret
; E = RAM row, B = the map row it must hold
pg_fill_row:
        ld a,b
        push af
        push de
        call pg_cregion         ; E = first RAM column, A = its map column
        call pg_div3            ; C = cell x, A = sub-col
        ld b,a
        ld d,e
        pop hl                  ; L = RAM row
        ld a,l
        rrca
        rrca
        rrca
        ld h,a
        and #E0
        or d
        ld l,a
        ld a,h
        and 3
        or #84
        ld h,a                  ; HL = first tile
        ld e,b                  ; E = sub-col
        pop af                  ; map row
        push bc
        call pg_div3            ; C = cell y, A = sub-row
        ld d,a                  ; D = sub-row
        ld a,c
        pop bc
        ld b,a                  ; B = cell y, C = cell x
        jr pg_wrow
; E = RAM column, A = the map column it must hold
pg_fill_col:
        push af
        push de
        call pg_rregion         ; E = first RAM row, A = its map row
        call pg_div3            ; C = cell y, A = sub-row
        ld d,a                  ; D = sub-row
        ld a,e
        pop hl                  ; L = RAM column
        ld b,c                  ; B = cell y
        rrca
        rrca
        rrca
        ld h,a
        and #E0
        or l
        ld l,a
        ld a,h
        and 3
        or #84
        ld h,a                  ; HL = first tile
        pop af                  ; map column
        push bc
        call pg_div3            ; C = cell x, A = sub-col
        ld e,a                  ; E = sub-col
        ld a,c
        pop bc
        ld c,a                  ; B = cell y, C = cell x
        jr pg_wcol
; HL = first tile, B = cell y, C = cell x, D = sub-row, E = sub-col
pg_wrow:
        push hl
        ld hl,ROW_W
        ex (sp),hl
        jr pg_wcall
pg_wcol:
        push hl
        ld hl,COL_W
        ex (sp),hl
pg_wcall:
        push hl
        ld hl,(P_PTR)
        ex (sp),hl              ; (the game's pointer, kept)
        ld (P_PTR),hl
        ld hl,(P_CELL)
        push hl                 ; (and its cell)
        ld (P_CELL),bc
        ld hl,4
        add hl,sp
        ld a,(hl)
        inc hl
        ld h,(hl)
        ld l,a                  ; the writer
        ld bc,.back
        push bc
        jp (hl)
.back:  pop hl
        ld (P_CELL),hl
        pop hl
        ld (P_PTR),hl
        pop hl
        ret

; once per frame, after the scan: the edge rows and columns
pg_guards:
        call pg_score
        call pg_flagsum
        call pg_rguard
        jp pg_cguard
; a new flag list (new game/round) puts flags in the same 4x4 radar cell as the
; previous list's: the cell tile (flag) does not change, so the old flag pixels
; stayed drawn (a doubled flag). List changed with no flag taken (#8250 = 0)
; -> every radar cell is invalid in the shadow: redrawn (blank under the flags)
; cheat taint: no high score is saved when a cheat was on during the game
; (the score itself stops at 99999990: ch_add)
pg_score:
        ld a,(CHEATS)
        and 3
        jr z,.nt
        ld (TAINT),a
.nt:    ld a,(ARC_STATE)
        cp 2
        ret nz
        IFDEF SCORETEST                 ; test cartridge: record passed (the arcade
        ld a,1                          ; copies the score to it after each add)
        ld (#82D0),a
        ENDIF
        ret
pg_flagsum:
        ld a,(PANEL_TICK)       ; (every 8th frame: the sum costs ~600 cycles)
        and 7
        ret nz
        ld a,(FG_SH_ATTR+80)    ; radar not shown (attract screens): nothing
        and #3F
        cp #23
        ret nz
        ld a,(#8250)
        or a
        ret nz
        ld hl,(#8994)
        ld b,20
        xor a
.sm:    add a,(hl)
        inc hl
        djnz .sm
        ld hl,FL_SUM
        cp (hl)
        ret z
        inc hl                  ; FL_SUM+1: the new sum, seen at the last check
        cp (hl)                 ; (a flag taken changes the list a frame before
        ld (hl),a               ; #8250: the change must be seen twice)
        ret nz
        dec hl
        ld (hl),a
        ld hl,FG_SH_CODE+80
        ld de,FG_SH_CODE+81
        ld bc,127
        ld (hl),#FF
        ldir
        ret

read_joy2:
        ; directions: both pads (active low -> AND). In a 2 player game each
        ; player drives with his own pad (or both with one pad, by turns)
        ld a,(joy1)
        ld c,a
        ld a,(joy2)
        and c
        ld d,a                  ; D = combined pads
        ld e,#FF
        rra                     ; up
        jr c,$+4
        res 5,e
        rra                     ; down
        jr c,$+4
        res 4,e
        rra                     ; left
        jr c,$+4
        res 2,e
        rra                     ; right
        jr c,$+4
        res 3,e
        ld h,#FF                ; H = arcade P2 port (bit 6 START2, bit 0 upright)
        ; game state (#8020): 0 attract, 1 credit waiting, 2+ playing
        ld a,(ARC_STATE)
        cp 2
        jr c,.menu
        xor a
        ld (seq2p),a
        ld a,d                  ; playing: any button = smoke
        and #30
        cp #30
        jp z,.out
        res 1,e
        jp .out
.menu:  ld a,(COINM)            ; mode 2: button 2 (bit 4) of each pad = coin,
        cp 2                    ; button 1 (bit 5) = START1 (pad 1) / START2 (pad 2)
        jr nz,.mseq
        xor a
        ld (seq2p),a
        ld a,(joy1)
        bit 4,a
        jr nz,.b1
        res 7,e
.b1:    bit 5,a
        jr nz,.b2
        res 6,e
.b2:    ld a,(joy2)
        bit 4,a
        jr nz,.b3
        res 7,e
.b3:    bit 5,a
        jp nz,.out
        res 6,h
        jp .out
.mseq:  ; 2 player start sequence running?
        ld a,(seq2p)
        or a
        jr nz,.seq
        ld a,(joy2)
        and #30
        cp #30
        jr z,.p1
        ld a,1                  ; joystick 2 button: 2 coins + START2
        ld (seq2p),a
        jr .seq
.p1:    ld a,(joy1)
        and #30
        cp #30
        jr nz,.pr
        xor a
        ld (COIN_HOLD),a
        jp .out
.pr:    ld a,(COIN_HOLD)        ; mode 0: the coin press must be released first
        or a                    ; (coin line held 6 frames, as a real coin)
        jr z,.go
        cp 6
        jp nc,.out
        inc a
        ld (COIN_HOLD),a
        res 7,e
        jp .out
.go:
        ld a,(#8024)            ; credits (both games): START1
        or a
        jr nz,.cred
        ld a,(COINM)
        or a
        jr nz,.m1
        res 7,e                 ; mode 0: no credit -> coin (press again: START1)
        inc a
        ld (COIN_HOLD),a
        jp .out
.m1:        ld a,#80                ; no credit: one press = coin + START1
        ld (seq2p),a
        jr .seq
.cred:  res 1,e                 ; credit waiting: start 1 player
        res 6,e
        jr .out
.seq:   ; frames 1-5 coin, 6-12 -, 13-17 coin, 18-24 -, 25-60 START2
        bit 7,a                 ; (1 player: 1-5 coin, 13-30 START1)
        jr nz,.seq1
        inc a
        cp 61
        jr c,.s1
        xor a
.s1:    ld (seq2p),a
        or a
        jr z,.out
        cp 6
        jr c,.coin
        cp 13
        jr c,.out
        cp 18
        jr c,.coin
        cp 25
        jr c,.out
        res 6,h                 ; START2
        jr .out
        jr .out
.seq1:  inc a
        cp #80+31
        jr c,.t1
        xor a
.t1:    ld (seq2p),a
        or a
        jr z,.out
        and #7F
        cp 6
        jr c,.coin
        cp 13
        jr c,.out
        res 6,e                 ; START1
        jr .out
.coin:  res 7,e
.out:   ld a,h
        ld (MB_P2),a
        ld a,e
        ld (ARC_P1),a
        ret
; the first and last window rows must hold the map rows next to their
; neighbours' (MROW): a wrong one (e.g. the view moved while the game redraws
; the map after losing a car, rows that were in the middle reach an edge) is
; written by the game's row writer and drawn now, not when the rotation
; comes to it
pg_rguard:
        call pg_live
        ret nz
        xor a
        call .one
        ld a,ROWS-1
.one:   push af
        call pg_edge_d
        call pg_edge_ok
        jr z,.ok
        ld a,d
        or a                    ; (neighbour blank: not known)
        jr z,.ok
        ld a,(#8020)
        cp 2
        jr nz,.st3
        call pg_fill_row        ; playing: the right row written and drawn
        pop af
        jp pg_draw_row
.st3:   ld a,e                  ; round start / lost car: blank (once: the
        rrca                    ; shadow of its middle tile is #FF then)
        rrca
        rrca
        ld h,a
        and #E0
        ld l,a
        ld a,h
        and 3
        or SHADOW_CODE>>8
        ld h,a
        ld a,(cur_tx0)
        add a,MIDC
        and 31
        or l
        ld l,a
        ld a,(hl)
        inc a
        jr z,.ok
        pop af
        jp pg_row_edge          ; (checks again: not playing -> blank)
.ok:    pop af
        ret

; once per frame, after the scan (which may have drawn over a blank column)
pg_cguard:
        call pg_live
        jr nz,pg_cfree_all      ; not the game map: give every blank column back
        ld hl,CG_MK             ; anything to do? (marks, scroll or blank columns)
        ld a,(hl)
        ld (hl),0
        ld hl,CBL
        or (hl)
        inc l
        or (hl)
        inc l
        or (hl)
        inc l
        or (hl)
        ld b,a
        ld a,(cur_tx0)
        ld hl,CG_TX
        cp (hl)
        ld (hl),a
        jr nz,.go
        ld a,b
        or a
        ret z
.go:    call pg_cw
        ld b,0
.k:     push bc
        call pg_cchk
        pop bc
        inc b
        ld a,b
        cp CZONE
        jr nz,.k2
        ld b,PF_WORDS-CZONE
        jr .k
.k2:    cp PF_WORDS
        jr c,.k
        ld d,0                  ; blank columns now outside the zones
        jr pg_cf
pg_cfree_all:
        ld d,1
pg_cf:  ld hl,CBL
        ld a,(hl)
        inc l
        or (hl)
        inc l
        or (hl)
        inc l
        or (hl)
        ret z
        ld e,0
.c:     push de
        ld a,e
        call pg_cbit
        and (hl)
        jr z,.n
        ld a,d
        or a
        jr nz,.rec
        ld a,(cur_tx0)
        ld b,a
        ld a,e
        sub b
        and 31
        cp CZONE
        jr c,.n
        cp PF_WORDS-CZONE
        jr c,.rec
        cp PF_WORDS
        jr c,.n
.rec:   ld a,e
        call pg_crec
.n:     pop de
        inc e
        ld a,e
        cp 32
        jr c,.c
        ret

; a row entering at the bottom (A = window row; scrolling down). The game
; writes the new row late (its main loop runs at about half the arcade rate):
; if it has not written it since it left the window at the top, the map RAM
; still holds an old row from elsewhere -> show it blank until the game writes
; it (its row mark makes scan_body draw it: the shadow is set to #FF here)
pg_row_in:
        ld d,-1                 ; (its neighbour: the row above)
        jr pg_row_edge
; the same for the row entering at the top (A = 0; scrolling up)
pg_row_top:
        ld d,1                  ; (its neighbour: the row below)
pg_row_edge:
        push af
        call pg_live            ; not the game map (attract screens): just draw it
        jr nz,.draw
        pop af
        push af
        call pg_edge_ok
        jr nz,.wrong
.draw:  pop af
        jp pg_draw_row          ; written: draw it
.wrong: ld a,d                  ; playing and the right map row known (B): the
        or a                    ; game's own row writer puts it there now
        jr z,.blank
        ld a,(#8020)            ; (round start / lost car: the game is redrawing
        cp 2                    ; the map: blank, no writes into it)
        jr nz,.blank
        call pg_fill_row
        pop af
        jp pg_draw_row
.blank: ld a,30                 ; (rotation at full speed meanwhile: a safety net)
        ld (SCAN_HOT),a
        ld a,e                  ; shadow of row R = #FF (every tile "changed")
        rrca
        rrca
        rrca
        ld h,a
        and #E0
        ld l,a
        ld a,h
        and 3
        or SHADOW_CODE>>8
        ld h,a
        ld b,32
.f:     ld (hl),#FF
        inc l
        djnz .f
        pop af                  ; screen row: blank
        call mulw               ; (HL = start + r*35)
        ld b,PF_WORDS
.w:     push bc
        push hl
        ld a,h
        and 3
        ld h,a
        call w2addr
        call clear_word
        pop hl
        pop bc
        inc hl
        djnz .w
        ret

; ---------------------------------------------------------------------------
; Cheats (pause menu). The game code calls these from the ROM patches made by
; build.py (cheat_patch); the upper ROM is page 1 whenever the game runs.
; ---------------------------------------------------------------------------
;  "cp #0B / jr nc,next" in the game IRQ test of the player against each enemy
; car (the last of the distance tests): a hit crashes the player
        IFDEF GAME_NRX
CAR_NEXT        equ #03BD
        ELSE
CAR_NEXT        equ #03B7
        ENDIF
ch_car: cp #0B
        jr nc,.miss
        ld a,(CHEATS)
        rra
        ret nc                  ; hit: on to the crash
.miss:  inc sp
        inc sp
        jp CAR_NEXT
; "ld a,(de) / cp 3" (rock under the car) before "jp z,crash"
ch_rock:
        ld a,(CHEATS)
        rra
        jr c,.no
        ld a,(de)
        cp 3
        ret
.no:    ld a,1
        or a                    ; NZ: no rock
        ret
; "ld ix,(#898E)" at the start of the fuel work of each game frame (decrement,
; gauge, alarm). Endless fuel: skip it all (the fuel count at the end of a
; round calls the decrement directly and still empties it)
ch_fuel:
        ld a,(CHEATS)
        and 2
        jr nz,.skip
        ld ix,(#898E)
        ret
.skip:  inc sp
        inc sp
        ret
; "ld de,(#898E)" in the smoke screen: it takes its fuel from (DE+1). Endless
; fuel: from a copy instead
ch_smoke:
        ld de,(#898E)
        ld a,(CHEATS)
        and 2
        ret z
        inc de
        ld a,(de)
        ld de,SMOKE_FUEL+1
        ld (de),a
        dec de
        ret
; the game's "score + 10" routine (RX #1DF5 / NRX #210F) starts with
; "ld hl,(#8990)" -> jp ch_add: at 99999990 (the 8 digits of the panel) no more
; points, so the score never wraps (the carry out of the top digit would go
; into the fixed units digit and the score would start again from ~0)
ch_add:
        ld hl,(#8990)
        push hl
        push bc
        ld bc,#0800
.c:     ld a,c
        cp 3                    ; (offset 3: the fixed "0" of the units)
        jr z,.n
        ld a,(hl)
        cp 9
        jr nz,.go
.n:     inc hl
        inc c
        djnz .c
        pop bc
        pop hl
        ret
.go:    pop bc
        pop hl
        IFDEF GAME_NRX
        jp #2112
        ELSE
        jp #1DF8
        ENDIF

; "ld hl,(#898A)" before "inc (hl)": the round counter (round + 1 after the
; inc) is 1 only before the first round of a game -> START_RND, LAP = 0
ch_round:
        ld hl,(#898A)
        ld a,(hl)
        IFNDEF END_AT
END_AT  equ 255
        ENDIF
        cp END_AT               ; the counter would wrap to 0 ("level 0": the
        jr z,ch_end             ; game reads garbage): loop or game over instead
        dec a
        ret nz
        ld a,(LAP)              ; a new game: the arcade colours again
        or a
        jr z,.nl
        xor a
        ld (LAP),a
        call pal_lap
.nl:    ld a,(CHEATS)           ; a new game: cheats / first round > 1 taint it
        and 3
        ld b,a
        ld a,(START_RND)
        cp 2
        jr c,.t0
        inc b
.t0:    ld a,b
        ld (TAINT),a
        IFDEF SCORETEST                 ; test cartridge: every game starts with 99999000
        push hl
        ld hl,(#8990)
        ld (hl),9                       ; thousands
        inc hl
        ld (hl),0                       ; hundreds
        inc hl
        ld (hl),0                       ; tens
        inc hl
        ld (hl),#30                     ; units (fixed 0)
        inc hl
        ld b,4                          ; 10M, 1M, 100k, 10k
.st9:   ld (hl),9
        inc hl
        djnz .st9
        pop hl
        ENDIF
        ld a,(START_RND)
        cp 2
        ret c
        cp 255
        ret nc
        ld (hl),a
        ret
; round 254 done. LOOP option: back to round 1 (the counter is incremented
; after this: 1 -> round 1) with another colour set; otherwise the last life
; is lost the way the game does it (its own game over: the record screen if
; the score beats the record, so it is saved) and the game goes on as usual
ch_end:
        ld a,(LOOP)
        rra
        jr nc,.go
        ld a,(LAP)
        cp 250
        jr nc,.nlp
        inc a
        ld (LAP),a
.nlp:   call pal_lap
        ld (hl),1
        ret
.go:    ld a,1
        ld hl,(#8988)
        ld (hl),a               ; (lives byte = 1)
        ld ix,#8068             ; the player's car object
        ld a,3
        ld (ARC_IRQEN),a        ; (the round start runs with the game IRQ off)
        ld (#8020),a
        ei
        IFDEF GAME_NRX
        jp #1BCD                ; "game over" of the car crash routine (#1BAA)
        ELSE
        jp #19B9
        ENDIF

; colours of lap LAP: the arcade palette with its R, G, B components permuted
; (6 sets). Preserves HL.
pal_lap:
        push hl
        push ix
        ld a,(LAP)
.m6:    sub 6
        jr nc,.m6
        add a,6
        ld c,a
        add a,a
        add a,c
        ld e,a
        ld d,0
        ld ix,pl_perm
        add ix,de
        ld hl,tables+#100       ; 16 inks
        ld de,ASIC_PAL
        ld b,16
        call pl_conv
        ld hl,tables+#122       ; 15 sprite pens
        ld de,ASIC_PAL+#22
        ld b,15
        call pl_conv
        pop ix
        pop hl
        ret
pl_conv:
        push bc
        ld a,(hl)
        inc hl
        ld c,(hl)
        inc hl
        push hl
        ld b,a
        rrca
        rrca
        rrca
        rrca
        and 15
        ld (PL_BUF),a           ; R
        ld a,c
        and 15
        ld (PL_BUF+1),a         ; G
        ld a,b
        and 15
        ld (PL_BUF+2),a         ; B
        ld h,PL_BUF>>8
        ld l,(ix+0)
        ld a,(hl)
        rlca
        rlca
        rlca
        rlca
        and #F0
        ld b,a
        ld l,(ix+2)
        ld a,(hl)
        or b
        ld (de),a
        inc de
        ld l,(ix+1)
        ld a,(hl)
        ld (de),a
        inc de
        pop hl
        pop bc
        djnz pl_conv
        ret
pl_perm:
        db PL_BUF&255,(PL_BUF&255)+1,(PL_BUF&255)+2
        db (PL_BUF&255)+1,(PL_BUF&255)+2,PL_BUF&255
        db (PL_BUF&255)+2,PL_BUF&255,(PL_BUF&255)+1
        db PL_BUF&255,(PL_BUF&255)+2,(PL_BUF&255)+1
        db (PL_BUF&255)+2,(PL_BUF&255)+1,PL_BUF&255
        db (PL_BUF&255)+1,PL_BUF&255,(PL_BUF&255)+2

tables:
        incbin "../build/tables.bin"

; ===========================================================================
; RUNTIME (lives in RAM at RUN_BASE)
; ===========================================================================
runtime_image:
        DISP RUN_BASE
runtime_start:
        jp irq_entry            ; fixed entry at RUN_BASE (#002C jumps here)
        jp soft_di              ; #A203 (RST #28, patched game DIs)
        jp soft_ei              ; #A206 (RST #30, patched game EIs)

soft_di:
        push af
        ld a,1
        ld (arc_di),a
        xor a
        ld (arc_di_age),a
        pop af
        ret
soft_ei:
        push af
        xor a
        ld (arc_di),a
        pop af
        ret

; ---------------------------------------------------------------------------
; IM2 raster interrupt (once per frame at PRI_LINE)
; ---------------------------------------------------------------------------
; Raster events (IM 1 through #0038 -> #002C -> here):
;   EV_A  line 23      : end of HUD -> mode 0, playfield soft scroll (v,h)
;   EV_EXTRA line 120  : every 5th frame, extra arcade IRQ (60 Hz)
;   EV_VBL line 249    : HUD mode/scroll for the next frame, commit, work
EV_A     equ 0
EV_B     equ 1
EV_EXTRA equ 2
EV_VBL   equ 3
irq_entry:
        push af
        ld a,(next_event)
        or a
        jr nz,.notA
        ; --- EV_A (must be quick: next line is the first playfield line)
        ; The mode change takes effect at the next HSYNC and the PRI fires at the
        ; HSYNC of line PRI_A=22: switch to mode 0 now (it applies from line 24),
        ; then write the soft scroll once line 23 (last HUD line) has been displayed.
        push bc
        ld bc,#7F00+RMR_VAL     ; mode 0 (from the next HSYNC)
        out (c),c
        ; On real hardware PRI compares 8 bits: PRI=22 also fires at line 278,
        ; inside VSYNC (lines 272..287) -> undo and ignore that one.
        ld b,#F5
        in a,(c)
        rra
        jr nc,.realA
        ld bc,#7F00+RMR_VAL+1   ; back to mode 1 for the HUD
        out (c),c
        pop bc
        pop af
        ei
        ret
.realA: ld a,(pend_sscr)
        ; The PRI fires at the end of the HSYNC of line 22 (6-10 us after its
        ; start on the Plus; CPCEC fires at its start). SSCR must be written after
        ; the row-end check of line 23 (end of its display).
        ; and before line 24 starts: ~59-64 us after the interrupt here
        ld b,1
.dly:   djnz .dly
        ld (ASIC_SSCR),a
        pop bc
        ld a,1                  ; the radar is displayed from now on: radar_late
        ld (RADAR_LATE),a
        ld a,(extra_pending)
        or a
        jr z,.tovbl
        dec a                   ; one owed arcade IRQ per frame at EXTRA_LINE
        ld (extra_pending),a
        ld a,EXTRA_LINE
        ld (ASIC_PRI),a
        ld (pri_copy),a         ; (PRI is write-only on real hardware)
        ld a,EV_EXTRA
        ld (next_event),a
        pop af
        ei
        ret
.tovbl: ld a,PRI_VBL
        ld (ASIC_PRI),a
        ld (pri_copy),a         ; (PRI is write-only on real hardware)
        ld a,EV_VBL
        ld (next_event),a
        pop af
        ei
        ret
.notA:  cp EV_EXTRA
        jp nz,.vbl
        ; --- EV_EXTRA: extra arcade interrupt (6 arcade frames every 5 PAL frames)
        ; never run the game IRQ on top of our frame work: when the player
        ; dies the game resets SP and never returns
        ld a,(vbl_busy)
        or a
        jr nz,.xwait
        ld a,(arc_di)
        or a
        jr nz,.xwait
        ld a,(ARC_IRQEN)
        rra
        jr c,.xgo
.xwait: ld a,(pri_copy)
        add a,16
        cp PRI_VBL-24
        jr nc,.xgiveup
        ld (ASIC_PRI),a
        ld (pri_copy),a         ; (PRI is write-only on real hardware)
        pop af
        ei
        ret
.xgiveup:
        ; out of time: never chain the game IRQ on top of our frame work (it ran the
        ; arcade code on our stack and the work never returned -> hang). Drop it.
        ld a,(vbl_busy)
        or a
        jr z,.xgo
        call owe_irq            ; postpone it to the next frame (keeps 60 Hz)
        ld a,PRI_VBL
        ld (ASIC_PRI),a
        ld (pri_copy),a
        ld a,EV_VBL
        ld (next_event),a
        pop af
        ei
        ret
.xgo:   ld a,PRI_VBL
        ld (ASIC_PRI),a
        ld (pri_copy),a         ; (PRI is write-only on real hardware)
        ld a,EV_VBL
        ld (next_event),a
        pop af
        jp chain_arcade
.vbl:   ; --- EV_VBL: set up the HUD for the next frame
        push bc
        push de
        push hl
        ld bc,#7F00+RMR_VAL+1   ; mode 1 (applies from the next line)
        out (c),c
        ld a,#80
        ld (ASIC_SSCR),a
        ld a,HUD_SPLT
        ld (ASIC_SPLT),a
        ld a,PRI_A
        ld (ASIC_PRI),a
        ld (pri_copy),a         ; (PRI is write-only on real hardware)
        xor a
        ld (next_event),a
        ; extra arcade IRQ every 5th frame
        IF RATE60
        ld hl,frame_mod5
        inc (hl)
        ld a,(hl)
        cp 5
        jr c,.nox
        ld (hl),0
        call owe_irq
        ENDIF
.nox:   ; safety: a game path that never re-enables would block its IRQ forever
        ld a,(arc_di)
        or a
        jr z,.dio
        ld hl,arc_di_age
        inc (hl)
        ld a,(hl)
        cp 3
        jr c,.dio
        xor a
        ld (arc_di),a
.dio:   ld hl,vbl_busy
        ld a,(hl)
        or a
        jp nz,.busy
        ; work of the previous frame is complete: commit its results
        call commit_frame
        ld hl,vbl_busy
        inc (hl)
        pop hl
        pop de
        pop bc
        pop af
        ld (save_sp),sp
        ld sp,STACK_TOP
        push af
        push bc
        push de
        push hl
        push ix
        push iy
        exx
        ex af,af'
        push af
        push bc
        push de
        push hl
        ei                      ; raster events may interrupt the work
        call frame_work
        ; v67/v68: the register pops run with interrupts enabled (a DI tail ending
        ; near line 22 held EV_A back); only the last instructions are DI: the
        ; game IRQ chained below must never be entered with interrupts on (a raster
        ; event could chain a second game IRQ inside the first -> hang, odd sprites)
        pop hl
        pop de
        pop bc
        pop af
        ex af,af'
        exx
        pop iy
        pop ix
        pop hl
        pop de
        pop bc
        ; v70: no DI window (it held EV_A back when this tail ended near line 22:
        ; the border jitter of the text screens). The game IRQ chained below is
        ; guarded against a second one by clearing the IRQ enable (#A181) here, as
        ; the handler itself does first thing (EV_EXTRA only chains with it set)
        ld a,(arc_di)
        or a
        jr nz,.slow
        ld a,(ARC_IRQEN)
        rra
        jr nc,.slow
        pop af
        ld sp,(save_sp)         ; (vbl_busy still set: an EV_VBL now takes its
        push af                 ; .busy path; the game stack is the one to use)
        xor a
        ld (ARC_IRQEN),a        ; (what the handler does first) no raster event
        ld (vbl_busy),a         ; chains a second one before it gets there
        pop af
        ei
        jp #01F0                ; arcade handler ends with EI / RET
.slow:  di
        xor a
        ld (vbl_busy),a
        pop af
        ld sp,(save_sp)
        jp chain_arcade
.busy:  ld hl,busy_count
        inc (hl)
        call owe_irq            ; this frame's game IRQ is skipped: give it back later
        ; keep the previous playfield address
        ld a,(pend_ssa)
        ld (ASIC_SSA),a
        ld a,(pend_ssa+1)
        ld (ASIC_SSA+1),a
        pop hl
        pop de
        pop bc
        pop af
        ei                      ; (the game IRQ must not run inside our work:
        ret                     ;  on player death it never returns)

; next_* (computed by the work) -> pend_* (used by the raster events) + ASIC
; one more arcade IRQ owed (run at EXTRA_LINE of a later frame), max 3
owe_irq:
        ld a,(extra_pending)
        cp 3
        ret nc
        inc a
        ld (extra_pending),a
        ret

commit_frame:
        ld a,(next_v)
        ld (pend_v),a
        ld c,a
        rlca
        rlca
        rlca
        rlca
        ld b,a                  ; v<<4
        ld a,(next_h)
        or #80
        ld (pend_sscr_h),a
        or b
        ld (pend_sscr),a
        ld hl,next_ssa
        ld de,pend_ssa
        ldi
        ldi
        ld a,(pend_ssa)
        ld (ASIC_SSA),a
        ld a,(pend_ssa+1)
        ld (ASIC_SSA+1),a
        ; sprite positions (X,Y) of the cars and numbers (8..15); the radar ones
        ; (0..7) never change: written once at boot
        ld hl,spr_next+SPR_CARS*4
        ld de,ASIC_SPR_POS+SPR_CARS*8
        ld bc,#08FF             ; B = 8 sprites; C high so the LDIs (BC-1 each)
.sp:    ldi                     ; never borrow from B (it lost the last sprite)
        ldi
        ldi
        ldi
        ld a,e
        add a,4
        ld e,a
        djnz .sp
        ret

chain_arcade:
        ; chain to the arcade vblank IRQ if the game enabled it (the arcade
        ; handler clears #A181 while it runs, so it is never re-entered)
        push af
        ld a,(arc_di)           ; game inside a (soft) DI section: later
        or a
        jr z,.go
        call owe_irq
        pop af
        ei
        ret
.go:
        ld a,(ARC_IRQEN)
        rra
        jr nc,.noirq
        push hl
        ld hl,c_ok
        inc (hl)
        pop hl
        pop af
        ei                      ; let our raster events preempt it
        jp #01F0                ; arcade handler ends with EI / RET
.noirq: push hl
        ld hl,c_skip
        inc (hl)
        pop hl
        pop af
        ei
        ret

; ---------------------------------------------------------------------------
frame_work:
        IFDEF PROF
        ld a,1
        ld (#6807),a
        ENDIF
        IFDEF DMATEST
        ld a,DMATEST
        ld (cfg_dma),a
        ENDIF
        IFDEF NUMTEST
        ; test: at frame NUMTEST of play write "1000" with the "x2" 2 rows below
        ld a,(#8020)
        cp 2
        jr nz,.ntx
        ld hl,(#BBF0)
        inc hl
        ld (#BBF0),hl
        ld de,NUMTEST
        or a
        sbc hl,de
        jr nz,.ntx
        ld a,(cur_ty0)
        add a,12
        and 31
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld a,(cur_tx0)
        add a,5
        and 31
        or l
        ld l,a
        ld a,h
        or #84
        ld h,a
        ld (hl),#A0
        inc l
        ld (hl),#AA
        inc l
        ld (hl),#AB
        inc l
        ld de,64
        add hl,de
        ld (hl),#AC
        ld (#BBF2),hl
.ntx:
        ENDIF
        IFDEF LASTFLAG
        ; test: from frame LASTFLAG of play, 9 flags taken and the special flag
        ; (entry 10 of the list) moved under the car until it is taken
        ld a,(#8020)
        cp 2
        jr nz,.lfx
        ld hl,(#BBF0)
        inc hl
        ld (#BBF0),hl
        ld de,LASTFLAG
        or a
        sbc hl,de
        jr nz,.lf1
        ld a,9
        ld (#8250),a
        ld hl,(#898C)
        ld (hl),a
.lf1:   ld a,(#8250)
        cp 9
        jr nz,.lfx
        ld hl,(#8992)
        ld de,18
        add hl,de
        ld a,(#8079)
        ld (hl),a
        inc hl
        ld a,(#807A)
        ld (hl),a
.lfx:
        ENDIF
        call save_work
        ; 2. joystick -> arcade P1
        call read_joy
        ; GX4000 pause button (= key P): options menu
        ld a,(keyrow3)
        and 8
        ld hl,key_p_prev
        ld b,(hl)
        ld (hl),a
        jr nz,.nop
        ld a,b
        or a
        call nz,pause_menu
.nop:
        ; panel: HUD + radar, first, while the beam is in the bottom border / VBL:
        ; a write to the ASIC sprite RAM while the ASIC is showing that pixel
        ; shows it transparent for a frame on a real Plus (and ACE-DL): pixels
        ; of the map seen through the radar (later in the frame, the beam was
        ; already on the radar)
        xor a
        ld (RADAR_LATE),a
        call scan_panel
        ld hl,PANEL_TICK        ; (the radar dots and flags every other frame: they
        inc (hl)                ; move slowly; the time goes to the arcade)
        bit 0,(hl)
        jr nz,.nopanel
        IFDEF PROFPH
        ld a,18
        ld (#6807),a
        ENDIF
        call update_dots
        IFDEF PROFPH
        ld a,19
        ld (#6807),a
        ENDIF
        IFNDEF NOFLAGS
        call update_flags
        IFDEF PROFPH
        ld a,20
        ld (#6807),a
        ENDIF
        ENDIF
.nopanel:
        ; the window committed at this VBL is now on screen: draw the rows/columns
        ; that entered it (drawing them earlier would overwrite memory that the
        ; previous window was still showing: a wrong row for a frame), then the
        ; incremental refresh of that window
        call draw_pending
        IFDEF PROFPH
        ld a,21
        ld (#6807),a
        ENDIF
        call scan_tiles
        IFDEF PROFPH
        ld a,22
        ld (#6807),a
        ENDIF
        call scan_nb
        IFDEF PROFPH
        ld a,23
        ld (#6807),a
        ENDIF
        IFDEF DUMPDBG
        ld a,#10                ; emulator hook: dump #8000-#FFFF
        ld (#6807),a
        ENDIF
        IFDEF BURN
        ld bc,BURN              ; test: extra engine load per frame
.burn:  dec bc
        ld a,b
        or c
        jr nz,.burn
        ENDIF
        ; 3. scrolling playfield: next window (computes next_v used by the sprites)
        call update_scroll
        IFDEF PROFPH
        ld a,24
        ld (#6807),a
        ENDIF
        call early_top
        IFDEF PROFPH
        ld a,25
        ld (#6807),a
        ENDIF
        ; 4. sprites
        call update_sprites
        IFDEF PROFPH
        ld a,26
        ld (#6807),a
        ENDIF
        call update_nums
        ; 7. sound (Namco WSG registers -> AY)
        call update_sound
        IFDEF PROFPH
        ld a,29
        ld (#6807),a
        ENDIF
        IFDEF PROF
        ld a,2
        ld (#6807),a
        ENDIF
        IFDEF LATE
        ld a,(RADAR_LATE)       ; test: work ended after line 24 of the next frame
        or a
        jr z,.nl
        ld hl,(#BBF0)
        inc hl
        ld (#BBF0),hl
.nl:    ld hl,(#BBF2)
        inc hl
        ld (#BBF2),hl
        ENDIF
        ; upper ROM back to page 1: the game calls the cheat stubs there (ch_*)
        jp sel_pg1

; ---------------------------------------------------------------------------
; Joystick 1 -> arcade P1 (active low)
; GX4000: bit0 up, bit1 down, bit2 left, bit3 right, bit4 btn1, bit5 btn2
; arcade : bit1 button(smoke), bit2 left, bit3 right, bit4 down, bit5 up,
;          bit6 start1, bit7 coin1, bit0 service
; ---------------------------------------------------------------------------
read_joy:
        call read_pads
        call sel_pg1            ; (read_joy2 lives in page 1: saves 145 bytes of RAM)
        jp read_joy2

; PSG register 14 = keyboard row: 9 = joystick 1, 6 = joystick 2, 3 = P (pause)
read_pads:
        ld bc,#F40E
        out (c),c
        ld bc,#F6C0
        out (c),c
        ld bc,#F600
        out (c),c
        ld bc,#F792
        out (c),c
        ld bc,#F649
        out (c),c
        ld b,#F4
        in a,(c)
        ld (joy1),a
        ld bc,#F646
        out (c),c
        ld b,#F4
        in a,(c)
        ld (joy2),a
        IFDEF BOT
        ld a,(#BBF4)            ; test: a program drives joystick 1 (written through the emulator)
        ld (joy1),a
        ENDIF
        ld c,#43
        call kb_row
        ld (keyrow3),a
        IFNDEF NOKEYB           ; (test builds: room for the test code)
        ; CPC 464+/6128+ keyboard (nothing on a GX4000): cursor keys, SPACE (button 1,
        ; bit 5) and COPY (button 2, bit 4) -> joystick 1. Bits shifted in from 5 down to 0.
        ld c,#40
        call kb_row
        ld e,a                  ; row 0: b0 up, b1 right, b2 down
        ld c,#41
        call kb_row
        ld d,a                  ; row 1: b0 left, b1 copy
        ld c,#45
        call kb_row             ; row 5: b7 space
        ld c,3                  ; (bits 7,6 = 1)
        ld h,a
        ld a,h                  ; SPACE -> bit 5 (button 1)
        rla
        rl c
        ld a,d                  ; COPY -> bit 4 (button 2)
        rra
        rra
        rl c
        ld a,e                  ; right -> bit 3
        rra
        rra
        rl c
        ld a,d                  ; left -> bit 2
        rra
        rl c
        ld a,e                  ; down -> bit 1
        rra
        rra
        rra
        rl c
        ld a,e                  ; up -> bit 0
        rra
        rl c
        ld a,(joy1)
        and c
        ld (joy1),a
        ENDIF
        ld bc,#F782
        out (c),c
        ld bc,#F600
        out (c),c
        ret

; C = #40 + keyboard row -> A (PSG register 14 selected, port A input)
kb_row: ld b,#F6
        out (c),c
        ld b,#F4
        in a,(c)
        ret

; ---------------------------------------------------------------------------
; Sprites: arcade slots 0..5 (offsets #14..#1E) -> ASIC sprites 0..5
; ---------------------------------------------------------------------------
update_sprites:
        ; bg tiles with attr bit 5 are drawn over the sprites in the arcade; the game
        ; only uses it for whole screens (the high score congratulations), so check two tiles
        ld a,(#8C00)
        ld hl,#8E10
        and (hl)
        and #20
        ld (spr_hide),a
        xor a
        ld (spr_num),a
.loop:
        ; fetch arcade slot i: #8014+2i code/flip, #8015+2i xlo,
        ;                      #8814+2i y,         #8815+2i colour|xhi
        ; (in registers: C code/flip, B xlo, D colour|xhi, E y)
        ld a,(spr_num)
        add a,a
        add a,#14
        ld l,a
        ld h,#80
        ld c,(hl)
        inc l
        ld b,(hl)
        set 3,h
        ld d,(hl)
        dec l
        ld e,(hl)
        ; cache check
        ld a,(spr_num)
        add a,a
        add a,spr_cache&255
        ld l,a
        ld h,spr_cache>>8
        ld a,c
        cp (hl)
        jr nz,.conv
        inc l
        ld a,d
        and #3F
        cp (hl)
        jr z,.pos
        dec l
.conv:  ld a,c
        ld (s_cf),a
        ld a,d
        ld (s_c),a
        push bc
        push de
        call convert_sprite
        pop de
        pop bc
.pos:   ; ASIC regs for sprite 8+i
        ld a,(spr_num)
        add a,a
        add a,a
        add a,(spr_next+SPR_CARS*4)&255
        ld l,a
        ld h,(spr_next+SPR_CARS*4)>>8
        ; X = 2 * (xlo + (xhi<<8))
        ld a,b
        rlca
        and 1
        ld c,a
        ld a,b
        add a,a
        ld (hl),a
        inc l
        ld a,d
        rlca
        and 1
        add a,a
        or c
        ld (hl),a
        inc l
        ; Y = 24 (HUD) + (225 - y) ; hidden (far above the screen, #FF00) if its
        ; top would cover the HUD (y > 225) or the screen covers the sprites
        ld a,(spr_hide)
        or a
        jr nz,.hide
        ld a,e
        cp 226
        jr nc,.hide
        ld a,249
        sub e
        ld (hl),a
        inc l
        ld (hl),0
        jr .nx
.hide:  ld (hl),0
        inc l
        ld (hl),#FF
.nx:    ld hl,spr_num
        inc (hl)
        ld a,(hl)
        cp 6
        jp nz,.loop
        ret
        ASSERT (spr_next+SPR_CARS*4)>>8 == (spr_next+SPR_CARS*4+23)>>8
        ASSERT spr_cache>>8 == (spr_cache+11)>>8

; HL -> cache entry, s_cf / s_c hold the new values, spr_num = ASIC sprite
convert_sprite:
        ld a,(s_cf)
        ld (hl),a
        inc hl
        ld c,a
        ld a,(s_c)
        and #3F
        ld (hl),a
        ; clut -> CLUT_TAB[0..3]
        add a,a
        add a,a
        ld l,a
        ld h,LUT_RAM>>8
        ld de,CLUT_TAB
        ldi
        ldi
        ldi
        ldi                     ; (LDI decrements BC: reload the code)
        ld a,(s_cf)
        ld c,a
        ; ROM page = sprpix + flip
        ld a,c
        and 3
        add a,#80+PAGE_SPRPIX
        ld b,ROMSEL_PORT
        out (c),a
        ; src = #C000 + code*256
        ld a,c
        rrca
        rrca
        and #3F
        or #C0
        ld h,a
        ld l,0
        ; dst = #4000 + n*256
        ld a,(spr_num)
        add a,(ASIC_SPR_PIX>>8)+SPR_CARS
        ld d,a
        ld e,0
        ld b,CLUT_TAB>>8
.cv:
        REPT 16
        ld c,(hl)
        ld a,(bc)
        ld (de),a
        inc l
        inc e
        ENDR
        jr nz,.cv
        ret

; ---------------------------------------------------------------------------
; Scroll handling
; ---------------------------------------------------------------------------
update_scroll:
        ; X = scrollx + 5 ; T0 = ((X+7) & #F8) - 8 ; h = T0 + 8 - X
        ld a,(ARC_SCROLLX)
        add a,5
        ld c,a                  ; X
        add a,7
        and #F8
        sub 8
        ld b,a                  ; T0
        add a,8
        sub c                   ; h (0..7)
        ; mode 0: the ASIC delay must be a multiple of 4 hi-res pixels (one
        ; mode 0 pixel = 2 arcade pixels), otherwise the pen bits get mixed
        and 6
        add a,a                 ; mode 2 pixels (0,4,8,12)
        ld e,a
        ld a,b
        rrca
        rrca
        rrca
        and 31
        ld (new_tx0),a
        ; Y = scrolly + 16 ; ty0 = Y>>3 ; v = Y&7
        ld a,e
        ld (new_h),a
        ld a,(ARC_SCROLLY)
        add a,16
        ld c,a
        and 7
        ld (new_v),a
        rlca
        rlca
        rlca
        rlca
        or e
        or #80
        ld a,c
        rrca
        rrca
        rrca
        and 31
        ld (new_ty0),a

        ld a,(screen_valid)
        or a
        jr z,.full
        ; dx = new_tx0 - cur_tx0 (signed 5 bits)
        ld a,(cur_tx0)
        ld b,a
        ld a,(new_tx0)
        sub b
        and 31
        ld (dx),a
        ld a,(cur_ty0)
        ld b,a
        ld a,(new_ty0)
        sub b
        and 31
        ld (dy),a
        ; |dx|<=2 and |dy|<=2 -> incremental, else full redraw
        ld a,(dx)
        add a,2
        and 31
        cp 5
        jr nc,.full
        ld a,(dy)
        add a,2
        and 31
        cp 5
        jr nc,.full
        ld a,(dx)
        ld (pend_dx),a
        ld a,(dy)
        ld (pend_dy),a
.steps:
        ld a,(dx)
        or a
        jr z,.ydone_x
        cp 16
        jr nc,.left
        call step_right
        ld hl,dx
        dec (hl)
        jr .steps
.left:  call step_left
        ld hl,dx
        inc (hl)
        ld a,(hl)
        and 31
        ld (hl),a
        jr .steps
.ydone_x:
        ld a,(dy)
        or a
        jr z,.done
        cp 16
        jr nc,.up
        call step_down
        ld hl,dy
        dec (hl)
        jr .ydone_x
.up:    call step_up
        ld hl,dy
        inc (hl)
        ld a,(hl)
        and 31
        ld (hl),a
        jr .ydone_x
.full:
        xor a
        ld (pend_dx),a
        ld (pend_dy),a
        ld a,(new_tx0)
        ld (cur_tx0),a
        ld a,(new_ty0)
        ld (cur_ty0),a
        call full_redraw
        ld a,1
        ld (screen_valid),a
.done:
        ; playfield start address for the split (same format as R12/R13)
        ld hl,(cur_start)
        ld a,h
        and 3
        or #30
        ld (next_ssa),a
        ld a,l
        ld (next_ssa+1),a
        ld a,(new_v)
        ld (next_v),a
        ld a,(new_h)
        ld (next_h),a
        ret

; draw the columns/rows that entered the current window (pend_dx/dy: signed
; 5-bit step counts of the last update_scroll)
; page 1 of the cartridge at #C000 (engine code that lives there: pg_*)
sel_pg1:
        push bc
        ld bc,ROMSEL_PORT*256+#80+PAGE_CODE
        out (c),c
        pop bc
        ret
pg_draw_row:
        call draw_row
        jr sel_pg1
pg_scan_body:
        call scan_body
        jr sel_pg1
pg_draw_col:
        call draw_col
        jr sel_pg1
pg_draw_tile:
        call draw_tile
        jr sel_pg1
col_in: call sel_pg1            ; (page 1: blank until the game has written it)
        jp pg_col_in

draw_pending:
        ld a,(pend_dx)
        or a
        jr z,.y
        cp 16
        jr nc,.left
        ; right: columns PF_WORDS-n .. PF_WORDS-1
        ld b,a
.r:     push bc
        ld a,PF_WORDS
        sub b
        call col_in
        pop bc
        djnz .r
        jr .y
.left:  neg
        and 31
        ld b,a                  ; columns 0 .. n-1
.l:     push bc
        ld a,b
        dec a
        call col_in
        pop bc
        djnz .l
.y:     ld a,(pend_dy)
        or a
        jr z,.done
        cp 16
        jr nc,.up
        ld b,a                  ; down: rows ROWS-n .. ROWS-1
.d:     push bc
        ld a,ROWS
        sub b
        call sel_pg1
        call pg_row_in          ; (page 1: blank until the game has written it)
        pop bc
        djnz .d
        jr .done
.up:    neg
        and 31
        ld b,a                  ; up: rows 0 .. n-1
.u:     push bc
        ld a,b
        dec a
        jr nz,.ufull
        ld a,(pa_done)          ; row 0: drawn by early_top (lines pa_v..7)?
        or a
        jr z,.ufull0
        ld a,(pa_v)             ; then only lines 0..pa_v-1 (often none)
        or a
        jr z,.unx
        ld (rf_k1),a
        xor a
        ld (rf_k0),a
        ld (rf_sh),a
        call row_fast
        jr .unx
.ufull0:
        call sel_pg1            ; row 0 not drawn early: blank until the game has
        xor a                   ; written it (page 1)
        call pg_row_top
        jr .unx
.ufull: call draw_row
.unx:   pop bc
        djnz .u
.done:  xor a
        ld (pend_dx),a
        ld (pend_dy),a
        ret

step_right:
        ld hl,cur_tx0
        inc (hl)
        ld a,(hl)
        and 31
        ld (hl),a
        ld hl,(cur_start)
        inc hl
        ld a,h
        and 3
        ld h,a
        ld (cur_start),hl
        ret                     ; (column PF_WORDS-1 drawn by draw_pending)

step_left:
        ld hl,cur_tx0
        dec (hl)
        ld a,(hl)
        and 31
        ld (hl),a
        ld hl,(cur_start)
        dec hl
        ld a,h
        and 3
        ld h,a
        ld (cur_start),hl
        ret                     ; (column 0 drawn by draw_pending)

step_down:
        ld hl,cur_ty0
        inc (hl)
        ld a,(hl)
        and 31
        ld (hl),a
        ld hl,(cur_start)
        ld de,R1_WORDS
        add hl,de
        ld a,h
        and 3
        ld h,a
        ld (cur_start),hl
        ret                     ; (row ROWS-1 drawn by draw_pending)

step_up:
        ld hl,cur_ty0
        dec (hl)
        ld a,(hl)
        and 31
        ld (hl),a
        ld hl,(cur_start)
        ld de,-R1_WORDS
        add hl,de
        ld a,h
        and 3
        ld h,a
        ld (cur_start),hl
        ret                     ; (row 0 drawn by draw_pending)

full_redraw:
        xor a
.r:     push af
        call draw_row
        pop af
        inc a
        cp ROWS
        jr nz,.r
        ret

; ---------------------------------------------------------------------------
; word index (HL, 0..1023) -> screen address (HL)
; ---------------------------------------------------------------------------
w2addr:
        add hl,hl
        ld a,h
        and 7
        or SCR_BASE>>8
        ld h,a
        ret

; ---------------------------------------------------------------------------
; draw_col: A = window column k (0..26) ; rows 0..ROWS-1
; ---------------------------------------------------------------------------
draw_col:
        ld (dc_k),a
        ; idx = ty0*32 + ((tx0+k)&31)
        ld b,a
        ld a,(cur_tx0)
        add a,b
        and 31
        ld l,a
        ld a,(cur_ty0)
        ld h,0
        ld e,a
        ld d,0
        ex de,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld a,l
        or e
        ld l,a
        ld (dc_idx),hl
        ; w = start + k
        ld hl,(cur_start)
        ld a,(dc_k)
        ld e,a
        ld d,0
        add hl,de
        ld (dc_w),hl
        ld a,ROWS
.loop:  ld (dc_n),a
        ld hl,(dc_w)
        call w2addr
        ex de,hl
        ld hl,(dc_idx)
        call draw_tile
        ld hl,(dc_idx)
        ld de,32
        add hl,de
        ld a,h
        and 3
        ld h,a
        ld (dc_idx),hl
        ld hl,(dc_w)
        ld de,R1_WORDS
        add hl,de
        ld a,h
        and 3
        ld h,a
        ld (dc_w),hl
        ld a,(dc_n)
        dec a
        jr nz,.loop
        ret

; HL = cur_start + A*R1_WORDS (unmasked)
mulw:   ld hl,0
        ld de,R1_WORDS
        or a
        jr z,.m1
.m0:    add hl,de
        dec a
        jr nz,.m0
.m1:    ld de,(cur_start)
        add hl,de
        ret

; ---------------------------------------------------------------------------
; draw_row: A = window row r (0..28): playfield words 0..26, clear panel
; ---------------------------------------------------------------------------
draw_row:
        ld b,a
        xor a
        ld (rf_k0),a
        inc a
        ld (rf_sh),a
        ld a,8
        ld (rf_k1),a
        ld a,b
; A = window row; draws tile lines rf_k0..rf_k1-1 of the 27 tiles of the row
; (rf_sh: also the shadow / points number hint). The copy_* routines are
; entered at line k0 and get a RET patched at line k1.
row_fast:
        ld (dc_k),a
        call rf_setup
        ; arcade pointer = ARC_BG_CODE + ((ty0+r)&31)*32 + tx0
        ld a,(dc_k)
        ld b,a
        ld a,(cur_ty0)
        add a,b
        and 31
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld a,(cur_tx0)
        or l
        ld l,a
        ld a,h
        or ARC_BG_CODE>>8
        ld h,a
        push hl
        ; screen: word start + r*35, line k0
        ld a,(dc_k)
        call mulw
        ld a,h
        and 3
        ld h,a
        call w2addr
        ld a,(rf_k0)
        add a,a
        add a,a
        add a,a
        add a,h
        ld h,a
        ex de,hl
        pop hl
        ld a,PF_WORDS
        ld (dc_n),a
rf_loop:
        ld c,(hl)               ; code
        set 3,h
        ld b,(hl)               ; attr
        res 3,h
        ld a,(rf_sh)
        or a
        call nz,rf_shadow
        push hl
        ; src = #C000 + (clut&3)*4096 + code*16, page = clut>>2
        ld a,b
        and 3
        rlca
        rlca
        rlca
        rlca
        ld h,a
        ld a,c
        and #F0
        rrca
        rrca
        rrca
        rrca
        or h
        or #C0
        ld h,a
        ld a,c
        rlca
        rlca
        rlca
        rlca
        and #F0
        ld l,a
        ld a,b
        and #3C
        rrca
        rrca
        add a,#80+PAGE_TILES
        ld c,b
        ld b,ROMSEL_PORT
        out (c),a
        ld a,c                  ; flips (pages are pre-rendered for 01)
        xor #40
        and #C0
        jr z,rf_n
        cp #80
        jr z,rf_y
        cp #40
        jr z,rf_x
        ld a,l
rf_oxy: or 0
        ld l,a
        ld b,MIRROR_TAB>>8
rf_cxy: call 0
        jr rf_nx
rf_y:   ld a,l
rf_oy:  or 0
        ld l,a
rf_cy:  call 0
        jr rf_nx
rf_x:   ld a,l
rf_ox:  or 0
        ld l,a
        ld b,MIRROR_TAB>>8
rf_cx:  call 0
        jr rf_nx
rf_n:   ld a,l
rf_on:  or 0
        ld l,a
rf_cn:  call 0
rf_nx:  ld a,d
rf_ds:  sub 0
        ld d,a
        pop hl
        inc l                   ; next column (wrap inside the arcade row)
        ld a,l
        and 31
        jr nz,rf_c1
        ld a,l
        sub 32
        ld l,a
rf_c1:  inc e                   ; next screen word (wrap inside the 2KB block)
        inc e
        jr nz,rf_c2
        ld a,d
        inc a
        and 7
        ld b,a
        ld a,d
        and #F8
        or b
        ld d,a
rf_c2:  ld a,(dc_n)
        dec a
        ld (dc_n),a
        jp nz,rf_loop
; put back the bytes patched by rf_setup
; (draw_row falls through into it after its last tile: it undoes the RET patches
; of rf_setup in the copy_* routines -- NOT dead code)
rf_restore:
        ld hl,(rf_p+0)
        ld a,(rf_s+0)
        ld (hl),a
        ld hl,(rf_p+2)
        ld a,(rf_s+1)
        ld (hl),a
        ld hl,(rf_p+4)
        ld a,(rf_s+2)
        ld (hl),a
        ld hl,(rf_p+6)
        ld a,(rf_s+3)
        ld (hl),a
        ret

; HL = arcade code pointer, C = code, B = attr
rf_shadow:
        push hl
        ld a,h
        xor (ARC_BG_CODE^SHADOW_CODE)>>8
        ld h,a
        ld (hl),c
        set 2,h                 ; SHADOW_ATTR
        ld (hl),b
        pop hl
        ld a,c                  ; small points number tile? -> note where
        sub #A0
        cp #0D
        ret nc
        ld a,h
        and 3
        ld (num_hint+1),a
        ld a,l
        ld (num_hint),a
        ret

; entries at line k0, RET at line k1, src offsets, D correction
rf_setup:
        ld a,(rf_k0)
        ld c,a
        ld hl,copy_n
        ld de,12
        call rf_mul
        ld (rf_cn+1),hl
        ld hl,copy_x+2
        ld de,14
        call rf_mul
        ld (rf_cx+1),hl
        ld hl,copy_y+4
        ld de,14
        call rf_mul
        ld (rf_cy+1),hl
        ld hl,copy_xy+6
        ld de,16
        call rf_mul
        ld (rf_cxy+1),hl
        ld a,c
        add a,a
        ld (rf_on+1),a
        ld (rf_ox+1),a
        ld b,a
        ld a,14
        sub b
        ld (rf_oy+1),a
        ld (rf_oxy+1),a
        ld a,(rf_k1)
        sub c
        add a,a
        add a,a
        add a,a
        ld (rf_ds+1),a
        ld a,(rf_k1)
        ld c,a
        ld ix,rf_p
        ld iy,rf_s
        ld hl,copy_n
        ld de,12
        call rf_ret
        ld hl,copy_x+2
        ld de,14
        call rf_ret
        ld hl,copy_y+4
        ld de,14
        call rf_ret
        ld hl,copy_xy+6
        ld de,16
rf_ret: call rf_mul
        ld (ix+0),l
        ld (ix+1),h
        ld a,(hl)
        ld (iy+0),a
        ld (hl),#C9             ; RET
        inc ix
        inc ix
        inc iy
        ret
; HL += DE * C
rf_mul: ld b,c
        inc b
        jr .t
.l:     add hl,de
.t:     djnz .l
        ret

; Moving up: the row entering at the top is on screen from line 24 of the next
; frame, and drawing a whole row takes longer than the time between the VBL and
; line 24 (-> a strip of old lines under the HUD). It is drawn now, a frame
; early: its memory is shared with the last row of the window on screen now,
; which only shows its lines 0..v-1, so lines v..7 are free (they include the
; visible ones v'..7, v <= v'). Lines 0..v-1 are drawn by draw_pending after the
; commit (hidden until v' goes down).
early_top:
        xor a
        ld (pa_done),a
        ld a,(pend_dy)
        cp 31
        ret nz                  ; not moving up exactly one row (with two, the new row 0
                                ; shares its memory with rows that are on screen now)
        call sel_pg1
        call pg_top_ok          ; (page 1) not written by the game yet: not now
        ret nz
        ld a,(next_v)
        ld hl,pend_v
        cp (hl)
        ret c                   ; (would touch lines on screen: do it later)
        ld a,(hl)
        ld (pa_v),a
        ld (rf_k0),a
        ld a,8
        ld (rf_k1),a
        ld a,1
        ld (rf_sh),a
        xor a
        call row_fast           ; A = 0: row 0 of the next window
        ld a,1
        ld (pa_done),a
        ret


; clear_col: A = window column (panel), all rows
; HL = screen address: zero 2 bytes x 8 lines
clear_word:
        xor a
        ld de,#0800-1
        REPT 7
        ld (hl),a
        inc l
        ld (hl),a
        add hl,de
        ENDR
        ld (hl),a
        inc l
        ld (hl),a
        ret

; ---------------------------------------------------------------------------
; draw_tile: HL = arcade bg index (0..#3FF), DE = screen address (line 0)
; reads code/attr from arcade RAM, updates shadow, draws.
; ---------------------------------------------------------------------------
draw_tile:
        ld (dt_idx),hl
        ld a,h
        or ARC_BG_CODE>>8
        ld h,a
        ld c,(hl)               ; code
        ld a,c                  ; small points number tile? -> note where
        sub #A0
        cp #0D
        jr nc,.nonum
        push hl
        ld hl,(dt_idx)
        ld (num_hint),hl
        pop hl
.nonum:
        set 3,h                 ; #8Cxx
        ld b,(hl)               ; attr
        ld a,h
        xor (ARC_BG_ATTR^SHADOW_ATTR)>>8
        ld h,a                  ; #94xx
        ld (hl),b
        res 2,h                 ; #90xx
        ld (hl),c
; C = code, B = attr, DE = screen
draw_tile_cb:
        ld a,b
        and #3F
        ld l,a                  ; clut
        rrca
        rrca
        and #0F
        add a,#80+PAGE_TILES
        push bc
        ld b,ROMSEL_PORT
        out (c),a
        pop bc
        ld a,l
        and 3
        rlca
        rlca
        rlca
        rlca
        ld h,a
        ld a,c
        rrca
        rrca
        rrca
        rrca
        ld l,a
        and #0F
        or h
        or #C0
        ld h,a
        ld a,l
        and #F0
        ld l,a
tile_dispatch:                  ; HL = src, DE = dst, B = attr
        ld a,b
        xor #40                 ; pages are pre-rendered for flip bits 01
        and #C0
        jp z,copy_n
        cp #80
        jp z,copy_y
        cp #40
        jp z,copy_x
        jp copy_xy

copy_n:
        REPT 8
        ld a,(hl)
        ld (de),a
        inc l
        inc e
        ld a,(hl)
        ld (de),a
        inc l
        dec e
        ld a,d
        add a,8
        ld d,a
        ENDR
        ret

        ASSERT copy_y-copy_n == 8*12+1
copy_y:
        ld a,l
        add a,14
        ld l,a
        REPT 8
        ld a,(hl)
        ld (de),a
        inc l
        inc e
        ld a,(hl)
        ld (de),a
        dec l
        dec l
        dec l
        dec e
        ld a,d
        add a,8
        ld d,a
        ENDR
        ret

        ASSERT copy_x-copy_y == 4+8*14+1
copy_x:
mir_x:  ld b,MIRROR_TAB>>8
        REPT 8
        ld c,(hl)
        inc l
        ld a,(bc)
        inc e
        ld (de),a
        ld c,(hl)
        inc l
        ld a,(bc)
        dec e
        ld (de),a
        ld a,d
        add a,8
        ld d,a
        ENDR
        ret

        ASSERT copy_xy-copy_x == 2+8*14+1
copy_xy:
        ld a,l
        add a,14
        ld l,a
mir_xy: ld b,MIRROR_TAB>>8
        REPT 8
        ld c,(hl)
        inc l
        ld a,(bc)
        inc e
        ld (de),a
        ld c,(hl)
        ld a,(bc)
        dec e
        ld (de),a
        dec l
        dec l
        dec l
        ld a,d
        add a,8
        ld d,a
        ENDR
        ret

; ---------------------------------------------------------------------------
; scan_tiles: compare SCAN_ROWS tilemap rows against the shadow copy,
; redraw changed visible tiles
; ---------------------------------------------------------------------------
        ASSERT $-copy_xy == 4+2+8*16+1

; A = first column -> DE = arcade code pointer, HL = shadow code pointer (row sc_idx)
sc_ptr: ld hl,(sc_idx)
        or l
        ld l,a
        ld e,a
        ld a,h
        or ARC_BG_CODE>>8
        ld d,a
        ld a,h
        or SHADOW_CODE>>8
        ld h,a
        ret

; compare A (1..PF_WORDS) bytes (DE) with (HL) (no page crossing): Z if all equal
sc_cmp: push de
        ld e,a
        add a,a
        add a,a
        add a,e                 ; 5 bytes per compare
        ld e,a
        ld d,0
        push hl
        ld hl,sc_cmp_end
        or a
        sbc hl,de
        ld (sc_cmp_j+1),hl
        pop hl
        pop de
sc_cmp_j:
        jp 0
        REPT PF_WORDS           ; (the longest compare: the visible columns of a row)
        ld a,(de)
        cp (hl)
        ret nz
        inc e
        inc l
        ENDR
sc_cmp_end:
        xor a                   ; Z (inc e/inc l changed the flags)
        ret

; a flag was taken (#8250 = flags taken changes): the game blanked its 2x2
; tiles and wrote the points; the car (and so the flag) is always near the
; middle of the window: look at those rows now instead of waiting up to ~15
; frames for the rotating scan (half a flag stayed next to the points)
FLAGS_SEEN      equ #BBFB
PANEL_TICK      equ #BBEF
SCAN_HOT        equ #BBEE           ; frames left at 2 scanned rows per frame           ; frame parity for the half-rate panel work
scan_nb:
        ld a,(#8250)
        ld hl,FLAGS_SEEN
        cp (hl)
        ret z
        ld (hl),a
        ; and redraw the radar cells of the 3 rows around the player's dot (the
        ; flag just taken was there): a flag dot drawn again between the game
        ; rewriting its radar cell and taking it off the flag list stayed there
        ld a,(DOTS_SAVE+1)      ; player's dot y (radar pixels)
        rrca
        rrca
        and 15                  ; its cell row
        add a,10-1              ; fg row above it
        ld (panel_row),a        ; scan_panel redraws those 3 rows first thing next
                                ; frame, before a dot is erased there (the restore
                                ; reads the shadow: #FF -> black blocks)
        rlca
        rlca
        rlca
        ld l,a
        ld h,FG_SH_CODE>>8
        ld b,3*8
.i:     ld (hl),#FF
        inc l
        djnz .i
        ld b,11                 ; window rows 11..18
.r:     push bc
        ld a,1
        ld (sc_n),a
        call scan_body
        pop bc
        inc b
        ld a,b
        cp 19
        jr c,.r
        ret
SCAN_ROWS       equ 2
MK_ROWS         equ #BBE0           ; 4 bytes: map rows the game's row writer has written (ROM, mapfast)
MK_COLS         equ #BBE4           ; 4 bytes: map columns written by its column writer
scan_tiles:
        call sel_pg1
        call pg_marks           ; (page 1) rows/columns the game has just written
        call scan_rot
        call sel_pg1
        jp pg_guards            ; (page 1) edge rows/columns not written yet
scan_rot:
        ; playing: 1 row per frame; 2 while differences keep turning up (the rows
        ; and columns of the scroll and the smoke are marked by the game's writers,
        ; MK_ROWS/MK_COLS). Not playing (attract texts, screens): always 2
        ld a,(#8020)
        cp 2
        ld a,2
        jr nz,.rows
        ld hl,SCAN_HOT
        ld a,(hl)
        or a
        ld a,1
        jr z,.rows
        dec (hl)
        inc a
.rows:  ld (sc_n),a
        ; only the visible window rows (the others are drawn fresh when they enter)
        ld a,(scan_row)
        ld b,a
        inc a
        cp ROWS
        jr c,.sr
        xor a
.sr:    ld (scan_row),a
        ld a,b                  ; playing, first or last window row: only if it holds
        or a                    ; the map row next to its neighbour's (the game may
        jr z,.edge              ; have written there the row for the other edge, or
        cp ROWS-1               ; not written it yet)
        jr nz,scan_body
.edge:  ld a,(#8020)
        and #FE
        cp 2
        jr nz,scan_body
        push bc
        call sel_pg1
        ld a,b
        call pg_edge_side       ; (page 1)
        pop bc
        jr z,scan_body
        jp scan_body.rowdone    ; (left as it is: blank until the right row comes)
scan_body:
        ld a,(cur_ty0)
        add a,b
        and 31
        ld l,a
        ; HL = row*32
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld (sc_idx),hl
        ; fast compare of the visible columns only (tx0..tx0+PF_WORDS-1, wrapping
        ; inside the row; codes then attrs): the arcade keeps rewriting the columns
        ; that we do not show, and a whole-row compare sent almost every row to the
        ; slow path (~1.5 ms per frame)
        ld a,(cur_tx0)
        ld (sc_k),a             ; first column
        ld b,a
        ld a,32
        sub b
        cp PF_WORDS+1
        jr c,.na
        ld a,PF_WORDS
.na:    ld (dc_n),a             ; columns up to the end of the arcade row
        ld a,(sc_k)
        call sc_ptr
        ld a,(dc_n)
        call sc_cmp
        jr nz,.slow
        ld a,(sc_k)
        call sc_ptr
        set 3,d                 ; attrs
        set 2,h
        ld a,(dc_n)
        call sc_cmp
        jr nz,.slow
        ld a,(dc_n)             ; the rest, from column 0
        ld b,a
        ld a,PF_WORDS
        sub b
        jp z,.rowdone
        ld (dc_n),a
        xor a
        call sc_ptr
        ld a,(dc_n)
        call sc_cmp
        jr nz,.slow
        xor a
        call sc_ptr
        set 3,d
        set 2,h
        ld a,(dc_n)
        call sc_cmp
        jr nz,.slow
        jp .rowdone
.slow:  ld a,30                 ; (busy: full rotation speed for 30 frames)
        ld (SCAN_HOT),a
        xor a
        ld (sc_nd),a
        ld b,32
.col:   push bc
        ld hl,(sc_idx)
        ld a,h
        or ARC_BG_CODE>>8
        ld d,a
        ld e,l
        ld a,h
        or SHADOW_CODE>>8
        ld h,a
        ld a,(de)
        cp (hl)
        jr nz,.diff
        set 3,d                 ; arcade attr #8C
        set 2,h                 ; shadow attr #94
        ld a,(de)
        cp (hl)
        jr z,.next
.diff:  ; visible ?  k = (tx - tx0)&31 < PF_WORDS ; r = (ty - ty0)&31 < ROWS
        ld hl,(sc_idx)
        ld a,(cur_tx0)
        ld b,a
        ld a,l
        and 31
        sub b
        and 31
        cp PF_WORDS
        jr nc,.invis
        ld (sc_k),a
        ; ty = idx >> 5
        ld a,l
        rlca
        rlca
        rlca
        and 7
        ld c,a
        ld a,h
        rlca
        rlca
        rlca
        or c
        ld c,a                  ; ty
        ld a,(cur_ty0)
        ld b,a
        ld a,c
        sub b
        and 31
        cp ROWS
        jr nc,.invis
        ld hl,sc_nd             ; many tiles of the row changed (the game wrote a
        inc (hl)                ; whole maze row): redraw the row at once (~32 lines)
        bit 2,(hl)              ; instead of tile by tile (~70)
        jr nz,.bulk
        ; w = start + r*35 + k
        call mulw
        ld a,(sc_k)
        ld e,a
        ld d,0
        add hl,de
        ld a,h
        and 3
        ld h,a
        call w2addr
        ex de,hl
        ld hl,(sc_idx)
        call draw_tile
        jr .next
.bulk:  call draw_row          ; A = window row (also updates the shadow of its tiles)
        jr .next
.invis: ; just update shadow
        ld hl,(sc_idx)
        ld a,h
        or ARC_BG_CODE>>8
        ld h,a
        ld c,(hl)
        set 3,h
        ld b,(hl)
        ld a,h
        xor (ARC_BG_ATTR^SHADOW_ATTR)>>8
        ld h,a
        ld (hl),b
        res 2,h
        ld (hl),c
.next:  ld hl,(sc_idx)
        inc hl
        ld (sc_idx),hl
        pop bc
        dec b
        jp nz,.col
.rowdone:
        ld a,(sc_n)
        dec a
        jp nz,scan_rot.rows
        ret


; ---------------------------------------------------------------------------
; Sound: the 3 Namco WSG voices (mailbox #A100-#A11F, 4-bit regs) are mapped
; to the 3 AY tone channels. pitch_wsg = 96000*f/2^20 ; AY period = 1e6/(16*pitch)
; = 43690 / (f>>4)
; ---------------------------------------------------------------------------
update_sound:
        ld a,(cfg_dma)          ; sound off (silenced by the menu)
        cp 2
        ret z
        ld hl,dma_list
        ld (dma_ptr),hl
        call snd_body
        ld a,(cfg_dma)
        or a
        ret z
        ; DMA mode: the AY writes were queued as DMA LOAD instructions; run them
        ; now (one per line) -> nobody else touches the PSG until the next frame
        ld hl,(dma_ptr)
        ld de,dma_list
        or a
        sbc hl,de
        ret z
        add hl,de
        ld (hl),#20             ; STOP (#4020)
        inc hl
        ld (hl),#40
        ld hl,dma_list
        ld (ASIC_DMA0),hl
        xor a
        ld (ASIC_DMA0+2),a      ; prescaler
        inc a
        ld (ASIC_DCSR),a        ; channel 0 on
        ret

snd_body:
        ; BANG (explosion) requested by the game -> AY noise + decay envelope on C
        ld a,(MB_BANG)
        or a
        jr z,.nob
        xor a
        ld (MB_BANG),a
        ld a,25
        ld (bang_timer),a
        ld a,6
        ld c,31
        call ay_write           ; noise period
        ld a,7
        ld c,#18                ; tones A,B,C + noise C
        call ay_write
        ld a,11
        ld c,#00
        call ay_write
        ld a,12
        ld c,#18                ; envelope period
        call ay_write
        ld a,13
        ld c,0                  ; \___
        call ay_write
        ld a,10
        ld c,16                 ; channel C: envelope
        call ay_write
.nob:   ld a,(bang_timer)
        or a
        jr z,.nob2
        dec a
        ld (bang_timer),a
        jr nz,.nob2
        ld a,7
        ld c,#38
        call ay_write
        ld a,#FF
        ld (snd_cache+8),a      ; force channel C volume rewrite
.nob2:
        ld ix,#A111             ; ch0 nibbles 1..4, volume #A115
        ld iy,snd_cache
        ld e,0
        call snd_voice
        ld ix,#A116             ; ch1
        ld iy,snd_cache+3
        ld e,2
        call snd_voice
        ld a,(bang_timer)
        or a
        jr nz,.skipc
        ld ix,#A11B             ; ch2
        ld iy,snd_cache+6
        ld e,4
        call snd_voice
.skipc:
        ld a,(snd_mixer_done)
        or a
        ret nz
        inc a
        ld (snd_mixer_done),a
        ld a,7
        ld c,#38                ; tones on, noise off, port A input
        jp ay_write

; IX -> 4 freq nibbles then volume, IY -> cache (f lo, f hi, vol), E = AY period reg
snd_voice:
        ld a,(ix+0)
        and #0F
        ld l,a
        ld a,(ix+1)
        rlca
        rlca
        rlca
        rlca
        and #F0
        or l
        ld l,a
        ld a,(ix+2)
        and #0F
        ld h,a
        ld a,(ix+3)
        rlca
        rlca
        rlca
        rlca
        and #F0
        or h
        ld h,a                  ; HL = f >> 4
        ld a,(ix+4)
        and #0F
        ld d,a                  ; volume
        ; waveform (#A105/#A10A/#A10F = IX-12): an AY square only matches wave 7.
        ; Waves 0 and 2 are mostly 3rd harmonic (heard 3x higher); the non square
        ; waves have less energy than a square (1 AY volume step)
        ld a,(ix-12)
        and 7
        push hl
        ld c,a
        ld b,0
        ld hl,wave_vdrop
        add hl,bc
        ld a,d
        cp 2
        jr c,.vd
        sub (hl)
        ld d,a
.vd:    ld hl,wave_x3
        add hl,bc
        ld a,(hl)
        pop hl
        or a
        jr z,.nx3
        ld b,h
        ld c,l
        add hl,hl
        jr c,.ovf
        add hl,bc
        jr nc,.nx3
.ovf:   ld h,b                  ; overflow: keep the written pitch
        ld l,c
.nx3:
        ; too low -> silent
        ld a,h
        or a
        jr nz,.ok
        ld a,l
        cp 11
        jr nc,.ok
        ld d,0
.ok:    ; volume changed?
        ld a,d
        cp (iy+2)
        jr z,.fq
        ld (iy+2),a
        push de
        push hl
        ld hl,vol_tab
        add a,l
        ld l,a
        jr nc,$+3
        inc h
        ld c,(hl)
        ld a,e
        rrca
        add a,8
        call ay_write
        pop hl
        pop de
.fq:    ld a,d
        or a
        ret z                   ; silent: keep old period
        ld a,l
        cp (iy+0)
        jr nz,.nf
        ld a,h
        cp (iy+1)
        ret z
.nf:    ld (iy+0),l
        ld (iy+1),h
        push de
        ex de,hl                ; DE = divisor
        ld hl,43690
        call div16              ; BC = period
        pop de
        ld h,b
        ld l,c
        ld a,e
        ld c,l
        push hl
        push de
        call ay_write
        pop de
        pop hl
        ld a,e
        inc a
        ld c,h
        jp ay_write

; A = AY register, C = value  (PPI port A must be output)
ay_write:
        ld b,a
        ld a,(cfg_dma)
        or a
        ld a,b
        jr z,ay_write_ppi
        push hl                 ; DMA: queue LOAD R,D (#0RDD)
        ld hl,(dma_ptr)
        ld (hl),c
        inc hl
        ld (hl),a
        inc hl
        ld (dma_ptr),hl
        pop hl
        ret
ay_write_ppi:
        ld b,#F4
        out (c),a
        ld b,#F6
        ld a,#C0
        out (c),a
        xor a
        out (c),a
        ld b,#F4
        out (c),c
        ld b,#F6
        ld a,#80
        out (c),a
        xor a
        out (c),a
        ret

; BC = HL / DE (unsigned 16 bit)
div16:
        ld a,h
        ld c,l
        ld hl,0
        ld b,16
.l:     sla c
        rla
        adc hl,hl
        sbc hl,de
        jr nc,.n
        add hl,de
        dec c
.n:     inc c
        djnz .l
        ld b,a
        ret

vol_tab: db 0,7,9,10,11,12,12,13,13,14,14,14,15,15,15,15
;               wave 0 1 2 3 4 5 6 7
wave_x3:        db 1,0,1,0,0,0,0,0
wave_vdrop:     db 1,1,1,1,0,1,1,0

; ===========================================================================
; PANEL: the arcade 8x28 "radar" tilemap (fg) is split into
;   - a HUD strip (mode 1, split screen at the bottom) for score/fuel/round
;   - 8 hardware sprites (x4,y2 magnification) for radar + lives
; ===========================================================================
SPR_RADAR       equ 0           ; radar 0..7 (highest priority)
SPR_CARS        equ 8           ; cars 8..13
RADAR_X         equ 216*2       ; mode 2 pixels
RADAR_Y         equ 96          ; arcade screen y of the radar top
RADAR_SCR_Y     equ 24          ; radar covers the whole column (lines 24..247)


; ---------------------------------------------------------------------------
; scan_panel: compare 14 fg rows (alternating halves) with the shadow
; ---------------------------------------------------------------------------
scan_panel:
        ld a,PANEL_ROWS_PER_FRAME
.rows:  ld (pn_n),a
        ld a,(panel_row)
        ld c,a
        inc a
        cp 28
        jr c,$+3
        xor a
        ld (panel_row),a
        ld a,c
        ld (pn_row),a
        ; DE = #8000 + (row+2)*32 , HL = shadow + row*8
        add a,2
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld a,h
        or #80
        ld d,a
        ld e,l
        ld a,c
        rlca
        rlca
        rlca
        ld l,a
        ld h,FG_SH_CODE>>8
        push de
        push hl
        REPT 8
        ld a,(de)
        cp (hl)
        jr nz,.slow
        inc e
        inc l
        ENDR
        pop hl
        pop de
        push de
        push hl
        set 3,d
        inc h
        REPT 8
        ld a,(de)
        cp (hl)
        jr nz,.slow
        inc e
        inc l
        ENDR
        pop hl
        pop de
        jp .nextrow
.slow:  pop hl
        pop de
        ld b,8
.cell:  ld a,(de)
        cp (hl)
        jr nz,.chg
        set 3,d
        inc h
        ld a,(de)
        cp (hl)
        res 0,h                 ; (not dec h: it would lose the Z of the compare)
        res 3,d
        jr z,.nc
.chg:   ld a,(RADAR_LATE)       ; radar on screen: the rest of the row on its next turn
        or a
        ret nz
        ld a,(de)
        ld (hl),a
        ld (pn_code),a
        set 3,d
        inc h
        ld a,(de)
        ld (hl),a
        ld (pn_attr),a
        dec h
        res 3,d
        ; screen column j = (arccol - 4) & 7
        ld a,e
        sub 4
        and 7
        ld (pn_col),a
        push bc
        push de
        push hl
        call panel_cell
        pop hl
        pop de
        pop bc
.nc:    inc e
        inc l
        djnz .cell
.nextrow:
        ld a,(pn_n)
        dec a
        jp nz,.rows
        ret

; pn_row, pn_col, pn_code, pn_attr
panel_cell:
        ld a,(pn_row)
        cp 10
        jr c,.hud
        cp 24
        jp c,radar_cell
        sub 14                  ; rows 24..27 -> 10..13 (the radar rows have no entry)
.hud:   ; HUD position table: row -> (hud row, first word) or 0
        ld e,a
        ld d,0
        ld hl,hud_rows
        add hl,de
        add hl,de
        ld a,(hl)
        or a
        ret z
        ld b,a                  ; hud char row
        inc hl
        ld a,(pn_col)
        add a,(hl)
        ld c,a                  ; word
        ; w = HUD_W0 + (row-1)*35 + word
        ld hl,HUD_W0-R1_WORDS
        ld de,R1_WORDS
.m:     add hl,de
        djnz .m
        ld e,c
        add hl,de
        add hl,hl
        ld a,h
        and 7
        ld h,a                  ; bank #0000
        ex de,hl                ; DE = screen addr
        ; clut -> HUD slot
        ld a,(pn_attr)
        and #3F
        ld l,a
        ld h,HUD_MAP>>8
        ld a,(hl)
        or a
        jp p,.blank
        and #7F
        ld l,a                  ; slot
        rrca
        rrca
        and #3F
        add a,#80+PAGE_HUD
        ld b,ROMSEL_PORT
        out (c),a
        ld a,l
        and 3
        rlca
        rlca
        rlca
        rlca
        ld h,a
        ld a,(pn_code)
        rrca
        rrca
        rrca
        rrca
        ld l,a
        and #0F
        or h
        or #C0
        ld h,a
        ld a,l
        and #F0
        ld l,a
        ld a,MIRROR1_TAB>>8
        ld (mir_x+1),a
        ld (mir_xy+1),a
        ld a,(pn_attr)
        ld b,a
        call tile_dispatch
        ld a,MIRROR_TAB>>8
        ld (mir_x+1),a
        ld (mir_xy+1),a
        ret
.blank: ex de,hl
        jp clear_word

        ; fg row -> HUD char row (1/2), first word ; 0 = not shown
hud_rows:
        db 1,1, 1,9, 1,18, 1,26     ; HI-SCORE, hiscore, 1UP, score
        db 3,1, 3,9, 0,0            ; 2UP, 2UP score (2 player game), 6
        db 2,1, 2,9                 ; FUEL label, fuel bar
        db 0,0                      ; 9
        db 2,18, 3,18               ; lives (2 rows of car icons)
        db 3,26, 0,0                ; ROUND, 27

; ---------------------------------------------------------------------------
; radar_cell: fg rows 10..25 -> 4x4 sprite pixels at (col*4, (row-10)*4)
; ---------------------------------------------------------------------------
radar_cell:
        ld a,#80+PAGE_RADAR
        ld (FLAGS_DIRTY),a      ; the cell is redrawn: flags to be drawn again
        ld (DOTS_ARM),a         ; ... and the dots (a standing car lost its dot)
        ld b,ROMSEL_PORT
        out (c),a
        ; the mini tiles are made for the radar clut (#23); any other clut (attract
        ; screens: clut 0, all black) -> blank tile #10
        ld a,(pn_attr)
        and #3F
        cp #23
        jr z,.clut_ok
        xor a
        ld (pn_attr),a
        ld a,#10
        ld (pn_code),a
.clut_ok:
        ; src = #C000 + flip*4096 + code*16
        ld a,(pn_attr)
        rlca
        rlca
        and 3
        rlca
        rlca
        rlca
        rlca
        ld h,a
        ld a,(pn_code)
        rrca
        rrca
        rrca
        rrca
        ld l,a
        and #0F
        or h
        or #C0
        ld h,a
        ld a,l
        and #F0
        ld l,a
        ; x0 = col*4, y0 = (row-10)*4
        ld a,(pn_col)
        add a,a
        add a,a
        ld (rc_x),a
        ld a,(pn_row)
        sub 10
        add a,a
        add a,a
        ld c,a                  ; y (multiple of 4)
.y:     ld a,(rc_x)             ; one row of 4 pixels: the first one by
        ld b,a                  ; radar_plot (-> HL = its sprite address),
        ld a,(hl)               ; the other 3 follow it in the same sprite
        push hl
        call radar_plot
        ex de,hl
        pop hl
        REPT 3
        inc hl
        ld a,(hl)
        inc e
        ld (de),a
        ENDR
        inc hl
        inc c
        ld a,c
        and 3
        jr nz,.y
        ret

; B = x (0..31), C = y (0..63), A = pen -> sprite RAM
radar_plot:
        push af
        ld a,c
        and #30
        rrca
        rrca
        rrca                    ; (y>>4)*2
        ld h,a
        ld a,b
        rlca
        rlca
        rlca
        rlca
        and 1                   ; x>>4
        or h
        add a,(ASIC_SPR_PIX>>8)+SPR_RADAR
        ld h,a
        ld a,c
        rlca
        rlca
        rlca
        rlca
        and #F0
        ld l,a
        ld a,b
        and #0F
        or l
        ld l,a
        pop af
        ld (hl),a
        ret

; B = x, C = y : restore background pen from the fg tile under it
radar_restore:
        push bc
        ; the tile of the cell in the arcade fg RAM, not in our shadow (the shadow
        ; may be #FF = "redraw me" there: black blocks around a flag just taken)
        ; #8000 + (y/4 + 12)*32 + ((x/4 + 4) & 7)
        ld a,c
        rrca
        rrca
        and 15
        add a,12
        rrca
        rrca
        rrca
        ld h,a
        and #E0
        ld l,a
        ld a,b
        rrca
        rrca
        add a,4
        and 7
        or l
        ld l,a
        ld a,h
        and 3
        or #80
        ld h,a
        ld e,(hl)               ; code
        set 3,h
        ld d,(hl)               ; attr
        ld a,d                  ; not the radar clut -> blank (see radar_cell)
        and #3F
        cp #23
        jr z,.rok
        ld de,#0010
.rok:   ld a,#80+PAGE_RADAR
        ld b,ROMSEL_PORT
        out (c),a
        pop bc
        ; src = #C000 + (attr>>6)*4096 + code*16 + (y&3)*4 + (x&3)
        ld a,d
        rlca
        rlca
        and 3
        rlca
        rlca
        rlca
        rlca
        ld h,a
        ld a,e
        rrca
        rrca
        rrca
        rrca
        ld l,a
        and #0F
        or h
        or #C0
        ld h,a
        ld a,l
        and #F0
        ld l,a
        ld a,c
        and 3
        add a,a
        add a,a
        ld d,a
        ld a,b
        and 3
        or d
        or l
        ld l,a
        ld a,(hl)
        jp radar_plot

; ---------------------------------------------------------------------------
; radar dots ("bullets"): offsets #14..#1F
;  x = (#8020+o) + ((~attr&1)<<8), y = 253 - (#8820+o), attr = (#A000+(o&15))
; ---------------------------------------------------------------------------
update_dots:
        ld a,(DOTS_ARM)
        or a
        jr nz,.go               ; a radar cell was redrawn: every dot again
        ; nothing changed (the usual case): three fast compares
        ld de,#8034
        ld hl,DOTS_RAW
        ld a,12
        call sc_cmp
        jr nz,.go
        ld de,#8834
        ld hl,DOTS_RAW+12
        ld a,12
        call sc_cmp
        jr nz,.go
        ld de,#A004
        ld hl,DOTS_RAW+24
        ld a,12
        call sc_cmp
        ret z
.go:    ld ix,DOTS_SAVE
        ld iy,DOTS_RAW
        ld a,(DOTS_RES)         ; a pass cut short by the radar coming on screen
        sub #14                 ; goes on with the next dot (else a pass that
        cp 12                   ; never fits never gets past the first dot);
        jr nc,.fr               ; 0 = none (or the RAM was never cleared)
        ld e,a
        ld d,0
        add iy,de
        add a,a
        add a,e
        ld e,a
        add ix,de
        ld a,(DOTS_RES)
        jr .st
.fr:    ld a,#14
.st:    ld (FLAGS_DIRTY),a      ; (a dot erased may have been over a flag)
.d:     ld (dt_n),a
        ; raw values: x (#8020+o), y (#8820+o), attr (#A000+(o&15))
        add a,#20
        ld l,a
        ld h,#80
        ld b,(hl)
        set 3,h
        ld c,(hl)
        ld a,(dt_n)
        and #0F
        ld l,a
        ld h,#A0
        ld a,(hl)
        ld (dt_attr),a
        cp (iy+24)
        jr nz,.chg
        ld a,b
        cp (iy+0)
        jr nz,.chg
        ld a,c
        xor (iy+12)
        ld hl,DOTS_ARM          ; a radar cell was redrawn: redraw every dot
        or (hl)
        jp z,.dn
.chg:   ld (iy+0),b
        ld (iy+12),c
        ld a,(dt_attr)
        ld (iy+24),a
        ; erase previous
        ld a,(ix+2)
        or a
        jr z,.new
        ld b,(ix+0)
        ld c,(ix+1)
        ld e,0                  ; restore
        call dot_blk
.new:   ld (ix+2),0
        ld a,(dt_attr)
        and #0E
        rrca
        xor 7
        ld e,a
        ld d,0
        ld hl,dot_size
        add hl,de
        ld a,(hl)
        or a
        jr z,.dn
        ld (dt_size),a
        ld hl,dot_pen
        add hl,de
        ld a,(hl)
        ld (dt_pen),a
        ; arcade x = rawx + ((~attr&1)<<8); radar spans x 224..287
        ld a,(dt_attr)
        rra
        ld a,(iy+0)
        jr nc,.xhi
        cp 224                  ; x < 256: left half needs rawx 224..255
        jr c,.dn
        jr .xok
.xhi:   cp 32                   ; x >= 256: right half needs rawx 0..31
        jr nc,.dn
.xok:   add a,32                ; 224..255 -> 0..31, 0..31 -> 32..63
        rra
        and 31
        ld b,a
        ld a,253
        sub (iy+12)
        sub RADAR_Y
        jr c,.dn
        cp 112
        jr nc,.dn
        srl a                   ; (carry is set here: rra would add 128)
        ld c,a
        ld (ix+0),b
        ld (ix+1),c
        ld a,(dt_size)
        ld (ix+2),a
        ld a,(dt_pen)
        ld e,a
        ld a,(ix+2)
        call dot_blk
.dn:    ld de,3
        add ix,de
        inc iy
        ld a,(dt_n)
        inc a
        cp #20
        jr z,.fin
        ld hl,RADAR_LATE
        bit 0,(hl)              ; (RADAR_LATE is 0/1) radar on screen: the rest next frame
        jp z,.d
        ld (DOTS_RES),a
        ret
.fin:   xor a
        ld (DOTS_ARM),a         ; all of them redrawn
        ld (DOTS_RES),a
        ret

; ---------------------------------------------------------------------------
; flags on the radar: exact position from the arcade flag list (pointer at
; #8994, 10 x (x,y), #FF = none) in radar pixels, drawn 2x1 like a car dot, on
; top of everything, every frame (the mini tile of the flag draws nothing).
; ---------------------------------------------------------------------------
update_flags:
        ld a,(FLAGS_DIRTY)
        or a
        ret z
        ld a,(FG_SH_ATTR+80)    ; radar not shown (attract screens): nothing
        and #3F
        cp #23
        ret nz
        ld hl,(#8994)
        ld b,10
.f:     ld a,(RADAR_LATE)       ; radar on screen: the rest next frame
        or a
        ret nz
        ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        ld a,e
        and #FE                 ; (even: both pixels stay inside one 4 pixel tile
        cp 32                   ; cell, so the arcade erasing the tile erases the
        jr nc,.n                ; dot; #FF = none)
        push hl
        push bc
        ld b,a
        ld c,d
        ld a,FLAG_PEN           ; 2x1 pixels like a car dot (plain writes: a
        call radar_plot         ; flag takes ~100 cycles, not a line and a half)
        inc l
        ld (hl),FLAG_PEN
        pop bc
        pop hl
.n:     djnz .f
        xor a
        ld (FLAGS_DIRTY),a
        ret

;
; ---------------------------------------------------------------------------
; Small points numbers ("100", "1000x2"...): tiles #A0-#AC hold two 3-pixel
; digits each, unreadable in mode 0. The mode 0 tiles are drawn as plain
; background and the digits are overlaid with sprites 14,15 (x2 = arcade
; resolution, 2 tiles each). One number at a time.
; ---------------------------------------------------------------------------
SPR_NUM         equ 14
NUM_MASKS       equ tables+#340         ; page 1: 8 bytes per code #A0..#AF
update_nums:
        ld hl,(num_hint)
        ld a,h
        inc a
        jr z,.track             ; no new number tile drawn
        ld de,#FFFF
        ld (num_hint),de
        ; walk left to the first tile of the run (same row, max 3)
.walk:  ld b,3
.wl:    ld a,l
        and 31
        jr z,.wdone
        dec hl
        call num_code_at
        jr nc,.wback
        djnz .wl
        jr .wdone
.wback: inc hl
.wdone: ; a lone "x2": the game put it 1-3 rows below the digits when the
        ; tile after them was not empty -> track the digits (up-left of it)
        call num_code_at
        cp #AC
        jr nz,.wst
        push hl
        ld c,3
.up:    ld a,l
        sub 33
        ld l,a
        ld a,h
        sbc a,0
        and 3
        ld h,a
        call num_code_at
        jr nc,.up1
        cp #AC
        jr nz,.upok
.up1:   dec c
        jr nz,.up
        pop hl
        jr .wst
.upok:  pop af
        jr .walk
.wst:   ld (num_idx),hl
.track: ld hl,(num_idx)
        ld a,h
        inc a
        jp z,nums_hide
        ; codes of the run (up to 4, 0 after its end)
        ld de,num_new
        ld b,4
        ld c,1                  ; still in the run
.rd:    ld a,c
        or a
        jr z,.st0
        call num_code_at
        jr c,.st
        ld c,0
        ; end of the run: "x2" not in it -> it may be 1-3 rows below the
        ; tile after the run; shown right after the digits
        ld a,b
        cp 4
        jr z,.st0
        dec de
        ld a,(de)
        inc de
        cp #AC
        jr z,.st0
        call num_x2
        jr c,.st
.st0:   xor a
.st:    ld (de),a
        inc de
        ld a,l                  ; next tile in the same row
        inc a
        xor l
        and 31
        xor l
        ld l,a
        djnz .rd
        ld a,(num_new)
        or a
        jr nz,.have
        ld hl,#FFFF             ; the number is gone
        ld (num_idx),hl
        jp nums_hide
.have:  ; clut of the first tile
        ld hl,(num_idx)
        ld a,h
        or ARC_BG_ATTR>>8
        ld h,a
        ld a,(hl)
        and #3F
        ld (num_new+4),a
        ; changed? -> redraw the sprite pixels
        ld hl,num_new
        ld de,num_cur
        ld b,5
.cmp:   ld a,(de)
        cp (hl)
        jr nz,.redraw
        inc hl
        inc de
        djnz .cmp
        jr .pos
.redraw:
        ld hl,num_new
        ld de,num_cur
        ld bc,5
        ldir
        call nums_render
.pos:   ; window position of the first tile
        ld hl,(num_idx)
        ld a,(cur_tx0)
        ld b,a
        ld a,l
        and 31
        sub b
        and 31
        cp PF_WORDS-1
        jp nc,nums_hide
        ld e,a                  ; k
        ; ty = idx >> 5
        ld a,l
        rlca
        rlca
        rlca
        and 7
        ld c,a
        ld a,h
        rlca
        rlca
        rlca
        or c
        ld c,a
        ld a,(cur_ty0)
        ld b,a
        ld a,c
        sub b
        and 31
        cp ROWS
        jp nc,nums_hide
        ; Y = 24 + r*8 - v (hidden if it would cover the HUD)
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        ld a,(next_v)
        ld c,a
        ld a,l
        sub c
        ld l,a
        jr nc,.yok
        dec h
.yok:   bit 7,h
        jp nz,nums_hide
        ld bc,24
        add hl,bc
        push hl                 ; Y
        ; X = k*16 + h
        ld l,e
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld a,(next_h)
        ld c,a
        ld b,0
        add hl,bc
        pop de                  ; DE = Y, HL = X
        ld ix,spr_next+SPR_NUM*4
        ld (ix+0),l
        ld (ix+1),h
        ld (ix+2),e
        ld (ix+3),d
        ld bc,32
        add hl,bc
        ld (ix+4),l
        ld (ix+5),h
        ld (ix+6),e
        ld (ix+7),d
        ret

; HL = tile after a run of digits -> carry, A = #AC if an "x2" is 1-3 rows below
nums_hide:
        ld hl,spr_next+SPR_NUM*4
        ld b,2
.h:     ld (hl),0
        inc hl
        ld (hl),0
        inc hl
        ld (hl),0
        inc hl
        ld (hl),#FF             ; Y = -256
        inc hl
        djnz .h
        ret

; HL = arcade bg index -> A = code, carry set if it is a points number tile
num_code_at:
        push hl
        ld a,h
        or ARC_BG_CODE>>8
        ld h,a
        ld a,(hl)
        pop hl
        cp #A0
        jr c,.no
        cp #AD
        jr nc,.no
        cp #A9
        jr z,.no
        scf
        ret
.no:    or a
        ret

; num_cur[0..3] codes, num_cur[4] clut -> pixels of sprites 14,15
nums_render:
        ld a,#80+PAGE_CODE
        ld b,ROMSEL_PORT
        out (c),a
        ; digit colour = clut pen 0 (black -> opaque sprite pen 1)
        ld a,(num_cur+4)
        add a,a
        add a,a
        ld l,a
        ld h,LUT_RAM>>8
        ld a,(hl)
        or a
        jr nz,$+3
        inc a
        ld (num_col),a
        ; clear both sprites
        ld hl,ASIC_SPR_PIX+SPR_NUM*256
        ld bc,512
.cl:    ld (hl),0
        inc hl
        dec bc
        ld a,b
        or c
        jr nz,.cl
        ld ix,num_cur
        ld b,0                  ; tile 0..3
.t:     ld a,(ix+0)
        or a
        jr z,.tn
        push bc
        ; src = NUM_MASKS + (code-#A0)*8
        sub #A0
        add a,a
        add a,a
        add a,a
        ld e,a
        ld d,0
        ld hl,NUM_MASKS
        add hl,de
        ; dst = #4000 + (14 + t/2)*256 + (t&1)*8
        ld a,b
        srl a
        add a,(ASIC_SPR_PIX>>8)+SPR_NUM
        ld d,a
        ld a,b
        and 1
        rlca
        rlca
        rlca
        ld e,a
        ld c,8                  ; rows
.r:     ld a,(hl)
        inc hl
        push hl
        ld h,a
        ld b,8
        push de
.p:     xor a
        rlc h
        jr nc,.z
        ld a,(num_col)
.z:     ld (de),a
        inc e
        djnz .p
        pop de
        ld a,e
        add a,16
        ld e,a
        pop hl
        dec c
        jr nz,.r
        pop bc
.tn:    inc ix
        inc b
        ld a,b
        cp 4
        jr nz,.t
        ret

; dot block: B=x, C=y, A=size (1: 2x1, 2: 3x2 sprite pixels -> squarer on screen,
; a radar pixel is 4 hi-res pixels wide and 4 lines tall), E=pen or 0 = restore tiles
dot_blk:
        ld d,2                  ; width
        ld h,1                  ; height
        cp 2
        jr c,.s1
        inc d
        inc h
.s1:    ld a,h
.row:   push af
        push bc
        ld a,d
.col:   push af
        ld a,b
        cp 32
        jr nc,.skip
        ld a,c
        cp 56
        jr nc,.skip
        push bc
        push de
        ld a,e
        or a
        jr z,.rst
        call radar_plot
        jr .done
.rst:   call radar_restore
.done:  pop de
        pop bc
.skip:  inc b
        pop af
        dec a
        jr nz,.col
        pop bc
        inc c
        pop af
        dec a
        jr nz,.row
        ret

dot_size: db 1,1,0,1,2,2,0,2
dot_pen:  db 15,2,0,1,15,2,0,15

; ---------------------------------------------------------------------------
; pause: the options menu is an overlay kept in cartridge page 1, copied over
; the bg shadow while paused (the shadow is rebuilt afterwards)
; ---------------------------------------------------------------------------
pause_menu:
        ld a,#80+31
        ld b,ROMSEL_PORT
        out (c),a
        ld hl,overlay_image
        ld de,OVL_BASE
        ld bc,overlay_end-overlay_start
        ldir
        ld a,#80+PAGE_CODE
        ld b,ROMSEL_PORT
        out (c),a
        call menu_main          ; (saves / restarts if something changed)
ov_restore:
        ; shadow = #FF: every tile differs from the arcade -> redrawn
        ld hl,SHADOW_CODE
        ld de,SHADOW_CODE+1
        ld (hl),#FF
        ld bc,#07FF
        ldir
        call full_redraw
        ld a,#09                ; cars and points numbers visible again
        call set_mags
        ld hl,snd_cache         ; rewrite every AY register
        ld b,9
.sc:    ld (hl),#FF
        inc hl
        djnz .sc
        xor a
        ld (snd_mixer_done),a
        ld (extra_pending),a    ; no burst of owed game frames
        ret

; A = magnification for ASIC sprites 8..15
set_mags:
        ld hl,ASIC_SPR_POS+8*8+4
        ld b,8
.l:     ld (hl),a
        ld e,a
        ld a,l
        add a,8
        ld l,a
        ld a,e
        djnz .l
        ret

; ---------------------------------------------------------------------------
; Persistent settings + high score (PERSIST, survives a warm restart) and the
; PicoGX save (firmware 1.0.5+: commands = reads of #133C, #25C4, then the
; command number from bank 0; code must run from RAM with interrupts off)
; ---------------------------------------------------------------------------
; every frame (first thing of the work)
save_work:
        ld a,(hs_pending)
        or a
        jr z,.chk
        ld a,(ARC_IRQEN)        ; the game enables its IRQ after its init (default
        rra                     ; high score from the switches)
        ret nc
        ld hl,PERSIST+P_HS
        ld de,ARC_HISCORE
        ld bc,8
        ldir
        xor a
        ld (hs_pending),a
        ret
.chk:   ld a,(ARC_STATE)        ; only when nobody is playing (0/1: attract or
        cp 2                    ; credit; New Rally-X attract also uses 1)
        ret nc
        ld a,(ARC_IRQEN)
        rra
        ret nc
        ld a,(MB_DSW)           ; switches changed during a game: restart now
        ld hl,dsw_boot
        cp (hl)
        jp nz,warm_reboot
        ld hl,ARC_HISCORE       ; new high score -> save it
        ld de,PERSIST+P_HS
        ld b,8
.cmp:   ld a,(de)
        cp (hl)
        jr nz,.new
        inc hl
        inc de
        djnz .cmp
        ret
.new:   ld a,(TAINT)            ; cheats used: no record (the old one is put back)
        or a
        jr z,.sv
        ld a,(PERSIST+P_HS)     ; (but there is nothing to put back yet: #FF)
        inc a
        jr z,.sv
        ld hl,PERSIST+P_HS
        ld de,ARC_HISCORE
        ld bc,8
        ldir
        ret
.sv:    ld hl,ARC_HISCORE
        ld de,PERSIST+P_HS
        ld bc,8
        ldir
        call persist_seal
        jp pico_write

; restart the arcade program with the new switches, keeping the high score
warm_reboot:
        di
        ld a,(hs_pending)
        ld hl,TAINT
        or (hl)
        jr nz,.k
        ld hl,ARC_HISCORE
        ld de,PERSIST+P_HS
        ld bc,8
        ldir
.k:     ld a,(MB_DSW)
        ld (PERSIST+P_DSW),a    ; (P_DMA: written by the menu, the only place that changes it)
        call persist_seal
        call pico_write
        xor a
        ld (ASIC_DCSR),a        ; DMA off
        ld bc,#DF00+#80+PAGE_CODE
        out (c),c
        jp #C000                ; boot

persist_seal:
        ld hl,p_magic
        ld de,PERSIST
        ld bc,4
        ldir
        call persist_sum
        ld (PERSIST+P_SUM),a
        ret

persist_sum:
        ld hl,PERSIST
        ld b,P_SUM
        ld a,#5A
.s:     rlca
        add a,(hl)
        inc hl
        djnz .s
        ret

p_magic: db "RXG1"

; C = command (5 read, 6 write, 7 stop); interrupts off, bank 0 at #0000
pico_cmd:
        ld b,0
        ld a,(#133C)
        ld a,(#25C4)
        ld a,(bc)
        ret

; PERSIST -> PicoGX save (each read of bank 0 writes the low byte of its address)
pico_write:
        ld a,i                  ; P/V = interrupts enabled
        push af
        di
        ld c,6
        call pico_cmd
        ld hl,PERSIST
        ld b,SV_LEN
        ld d,0
.w:     ld e,(hl)
        ld a,(de)
        inc hl
        djnz .w
        ld c,7                  ; stop: written to the SD card, bank 0 back
        call pico_cmd
        pop af
        ret po
        ei
        ret

; PicoGX save -> PERSIST (boot, interrupts off). Without a PicoGX this reads
; the ROM (bad magic -> ignored)
pico_read:
        ld c,5
        call pico_cmd
        ld hl,#0000
        ld de,PERSIST
        ld bc,SV_LEN
        ldir
        ld c,7
        jp pico_cmd

runtime_end:
        ENT

; two small routines in the unused ends of the panel shadow rows (#B8E0, #B9E0:
; the panel uses rows 0..27 x 8 = #E0 entries), copied at boot after it is filled
rt2_image:
        DISP FG_SH_CODE+#E0
rt2_start:
clear_col:
        ld hl,(cur_start)
        ld e,a
        ld d,0
        add hl,de
        ld b,ROWS
.l:     push bc
        push hl
        ld a,h
        and 3
        ld h,a
        call w2addr
        call clear_word
        pop hl
        ld de,R1_WORDS
        add hl,de
        pop bc
        djnz .l
        ret

rt2_end:
        ASSERT rt2_end <= FG_SH_CODE+#100
        ENT
rt3_image:
        DISP FG_SH_ATTR+#E0
rt3_start:
num_x2: push hl
        push bc
        ld c,3
.k:     ld a,l
        add a,32
        ld l,a
        ld a,h
        adc a,0
        and 3
        ld h,a
        call num_code_at
        cp #AC
        jr z,.yes
        dec c
        jr nz,.k
        pop bc
        pop hl
        or a
        ret
.yes:   pop bc
        pop hl
        scf
        ret

rt3_end:
        ASSERT rt3_end <= FG_SH_ATTR+#100
        ENT

; ---------------------------------------------------------------------------
; variables
; ---------------------------------------------------------------------------
        org VARS
save_sp:        dw 0
cur_start:      dw 0
cur_tx0:        db 0
cur_ty0:        db 0
new_tx0:        db 0
new_ty0:        db 0
new_v:          db 0
new_h:          db 0
next_v:         db 0
next_h:         db 0
next_ssa:       dw 0
pend_v:         db 0
pend_sscr:      db #80
pend_sscr_h:    db #80
pend_ssa:       dw 0
pri_b:          db 31
splt_bot:       db 247
extra_pending:  db 0
spr_next:       ds 64
num_hint:       dw 0                    ; idx of the last drawn number tile (#FFFF none)
num_idx:        dw 0                    ; first tile of the tracked number (#FFFF none)
num_new:        ds 5                    ; 4 codes + clut
num_cur:        ds 5
num_col:        db 0
dt_idx:         dw 0
spr_hide:       db 0
joy1:           db 0
joy2:           db 0
seq2p:          db 0
pend_dx:        db 0
arc_di:         db 0
arc_di_age:     db 0
pend_dy:        db 0
screen_valid:   db 0
dx:             db 0
dy:             db 0
dc_k:           db 0
dc_n:           db 0
dc_idx:         dw 0
dc_w:           dw 0
scan_row:       db 0
sc_n:           db 0
sc_k:           db 0
sc_idx:         dw 0
spr_num:        db 0
spr_cache:      ds 12
next_event:     db 0
vbl_busy:       db 0
busy_count:     db 0
pri_copy:       db 0
busy_run:       db 0
x_retry:        db 0
x_go:           db 0
snd_cache:      ds 9
snd_mixer_done: db 0
bang_timer:     db 0
c_ok:           db 0
c_skip:         db 0
panel_half:     db 0
pn_row:         db 0
pn_n:           db 0
panel_row:      db 0
dt_size:        db 0
pn_col:         db 0
pn_code:        db 0
pn_attr:        db 0
rc_x:           db 0
dt_n:           db 0
dt_attr:        db 0
dt_pen:         db 0
frame_mod5:     db 0
s_cf:           db 0
s_x:            db 0
s_y:            db 0
s_c:            db 0
keyrow3:        db 0
rf_k0:          db 0
pa_done:        db 0
pa_v:           db 0
edge_cnt:       db 0
edge_row:       db 0
rf_k1:          db 0
rf_sh:          db 0
rf_p:           ds 8
rf_s:           ds 4
hs_pending:     db 0
dsw_boot:       db 0
mn_changed:     db 0
mn_done:        db 0
key_p_prev:     db 0
menu_prev:      db 0
menu_sel:       db 0
cfg_dma:        db 0
mn_attr:        db 0
mn_w:           db 0
mn_row:         db 0
mn_col:         db 0
mn_buf:         ds 2
mn_idx:         db 0
dma_ptr:        dw 0
sc_nd:          db 0                    ; diffs drawn in this row by the slow scan
        ALIGN 2
dma_list:       ds 40
vars_end:

LUT_RAM         equ #BD00       ; 256 bytes (64 cluts x 4)

        ASSERT runtime_end <= MROW
        ASSERT vars_end <= LUT_RAM

        SAVEBIN "../build/page1.bin",#C000,#4000

; ---------------------------------------------------------------------------
; page 31: the pause menu overlay (copied to OVL_BASE by pause_menu). The end
; scene of v71 (end.asm + endart.py) is not used.
; ---------------------------------------------------------------------------
        org #C000
overlay_image:
        DISP OVL_BASE
overlay_start:
        INCLUDE "menu.asm"
overlay_end:
        ENT
        ASSERT overlay_end <= SHADOW_CODE+#800
        SAVEBIN "../build/page31.bin",#C000,#4000
