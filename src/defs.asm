; ---------------------------------------------------------------------------
; Rally-X for GX4000 - shared definitions
; ---------------------------------------------------------------------------

; cartridge pages
PAGE_ARCADE     equ 0
PAGE_CODE       equ 1
PAGE_TILES      equ 2           ; 16 pages: clut>>2
PAGE_SPRPIX     equ 18          ; 4 pages : flip variants
PAGE_RADAR      equ 22          ; radar mini tiles (4 flips x 4KB)
PAGE_HUD        equ 23          ; 7 pages HUD tiles (mode 1)

; hardware ports
GA_PORT         equ #7F         ; gate array (B)
ROMSEL_PORT     equ #DF         ; upper ROM select (B)
CRTC_SEL        equ #BC
CRTC_DATA       equ #BD
RMR2_ASIC       equ #B8         ; lower ROM page 0 at #0000, ASIC regs at #4000
RMR_MODE0       equ #8C         ; mode 0, lower ROM ON (bit2=0)... see below
; RMR = %100 I UR LR MM : bit2 = lower ROM disable, bit3 = upper ROM disable
RMR_VAL         equ #80         ; mode 0, both ROMs enabled

; ASIC registers (mapped at #4000)
ASIC_SPR_PIX    equ #4000       ; 16 x 256 bytes
ASIC_SPR_POS    equ #6000       ; 16 x 8: Xlo Xhi Ylo Yhi MAG ...
ASIC_PAL        equ #6400       ; 16 inks + border (#6420) + 15 sprite pens (#6422)
ASIC_PRI        equ #6800
ASIC_SPLT       equ #6801
ASIC_SSA        equ #6802       ; hi, lo
ASIC_SSCR       equ #6804
ASIC_IVR        equ #6805
ASIC_DMA0       equ #6C00       ; channel 0: addr lo, hi, prescaler
ASIC_DCSR       equ #6C0F

; screen geometry
SCR_BASE        equ #C000
R1_WORDS        equ 35          ; words per char row
PF_WORDS        equ 27          ; playfield words (0..26), 26 fully visible
ROWS            equ 29          ; content rows (28 visible + 1 for fine scroll)
VIS_ROWS        equ 28
PRI_A           equ 22          ; HSYNC of line 22 -> mode change at line 24
PRI_VBL         equ 249         ; just after the playfield (lines 24..247)
EXTRA_LINE      equ 120
HUD_SPLT        equ 23          ; playfield from logical line 24
HUD_W0          equ #200        ; HUD bitmap: word offset in bank #0000
BLANK_W         equ #300        ; blank area (bank #0000) below the playfield
TOT_ROWS        equ 3+VIS_ROWS  ; HUD + 28 playfield rows
RATE60          equ 1

; arcade memory
ARC_FG_CODE     equ #8000
ARC_BG_CODE     equ #8400
ARC_FG_ATTR     equ #8800
ARC_BG_ATTR     equ #8C00
ARC_SPR_A       equ #8014       ; code/flip, x lo
ARC_SPR_B       equ #8814       ; y, colour|xhi
ARC_P1          equ #A000
ARC_RADAR_ATTR  equ #A000
ARC_HISCORE     equ #8060       ; 8 tiles of the panel (same in both games)
ARC_STATE       equ #8020       ; 0 attract, 1 credit, 2 playing
ARC_SCROLLX     equ #A130
ARC_SCROLLY     equ #A140
ARC_IRQEN       equ #A181
MB_P2           equ #A1F0       ; mailbox (patched reads)
MB_DSW          equ #A1F1
MB_BANG         equ #A1F2

; our RAM
SHADOW_CODE     equ #9000       ; shadow of arcade bg tilemap
SHADOW_ATTR     equ #9400
OVL_BASE        equ #9000       ; pause menu overlay (over the shadow)
RUN_BASE        equ #A200       ; runtime code copied here
FG_SH_CODE      equ #B800       ; fg panel shadow (row*8+arccol)
FG_SH_ATTR      equ #B900
MIRROR1_TAB     equ #BA00       ; X mirror for mode 1 (HUD)
HUD_MAP         equ #BB00       ; 64: clut -> #80|slot
PAL_PF4         equ #BB40
PAL_HUD4        equ #BB48
DOTS_SAVE       equ #BB60       ; 12 x (x,y,size)
MN_FUSED        equ #BB84       ; menu: fire held for the Namco code (no fire action at its release)
EGG_POS         equ #BB85       ; menu: steps of the Namco code entered
MN_RBUF         equ #BB86       ; menu: 4 bytes, a number
BOOT_SLOW       equ #BB8A       ; 1 = the arcade's ROM test screens at start-up (P_DMA bit 2)
LANG            equ #BB8B       ; menu language: 0 Spanish, 1 English (P_DMA bit 3)
CHEATS          equ #BB8C       ; bit 0 invincible, bit 1 endless fuel (set at a cold boot only)
START_RND       equ #BB8D       ; round a new game starts at (1..254)
SMOKE_FUEL      equ #BB8E       ; 2 bytes: the smoke's fuel with endless fuel
DOTS_RAW        equ #BB90       ; 12 rawx, 12 rawy, 12 attr (planar)
PANEL_ROWS_PER_FRAME equ 3
PERSIST         equ #BBC0       ; 15 bytes kept by a warm restart (= PicoGX save)
; #BBFA: AI_FLAG (1 = enemies checked twice per arcade loop, read by the ROM patch); #BBFB: flags taken seen by scan_nb; #BBFC-#BBFF: used by the extra flag/rock test patched into the ROM (build.py)
P_DSW           equ 4           ; (0..3 magic "RXG1")
P_DMA           equ 5           ; bits 0-1 sound, bit 2 start-up, bit 3 English, bit 7 = enemy AI patch off
AI_FLAG         equ #BBFA
; the ASIC hides a sprite at the beam while its pixel data is written: radar
; sprites (0-7) only written before line 22 (set by EV_A, cleared by frame_work)
RADAR_LATE      equ #BBF9
DOTS_ARM        equ #BBF7       ; <>0: a radar cell was redrawn -> every dot is drawn again
FLAGS_DIRTY     equ #BBF8       ; 1 = radar tiles/dots changed: redraw the flag dots
FLAG_PEN        equ 3           ; radar flag dot (pen of the arcade flag tile #C6)
P_HS            equ 6           ; 8 bytes, arcade high score (#FF = none)
P_SUM           equ 14
SV_LEN          equ 15
VARS            equ #BC00
MIRROR_TAB      equ #BE00       ; 256 bytes, X-mirror of a screen byte
CLUT_TAB        equ #BF00       ; 4 bytes sprite clut (page aligned)
STACK_TOP       equ #BFF0
IM2_VEC         equ #BFFE       ; I=#BF, IVR=#F8 -> raster vector #FE

FL_SUM          equ #BBB6       ; sum of the radar flag list drawn (pg_flagsum); +1 = candidate
DOTS_RES        equ #BBB5       ; next dot (#14..#1F) of a radar dots pass cut short; 0 = none
LAP             equ #BBB8       ; laps done (round 255 -> round 1 with the LOOP option): colour set
LOOP            equ #BBB9       ; 1 = round 255 goes back to round 1 (P_DMA bit 4)
END_FLAG        equ LAP
PL_BUF          equ #BBBA       ; 3 bytes: R, G, B of the colour being permuted (pal_lap)
TAINT          equ #BBBD       ; <> 0: a cheat was on in this game (no high score is saved)
COINM          equ #BBBE       ; coin / start: 0 two presses, 1 one press, 2 button 2 = coin, button 1 = start (P_DMA bits 5-6)
COIN_HOLD      equ #BBBF       ; coin mode 0: the button that inserted the coin is still held
