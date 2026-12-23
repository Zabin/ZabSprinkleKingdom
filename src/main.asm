; main.asm - Sprinkle Kingdom: start-up, the main loop and the kernel.
;
; Build with:  python3 tools/build.py
;
; ROM map (MBC5): bank 0 = this kernel (fixed at $0000-$3FFF); bank 1 = the
; title, carousel, look picker and sticker book; bank 2+ = one mini-game each.
; A game bank starts with a small header the kernel calls through (see GAME_*).

INCLUDE "hardware.inc"
INCLUDE "ram.asm"
INCLUDE "gen/defs.inc"

; every game bank starts with this header
DEF GAME_ENTER  EQU $4000       ; jp: load the screen (LCD is off)
DEF GAME_UPDATE EQU $4003       ; jp: one frame; set wGameDone when the round is over
DEF GAME_STK    EQU $4006       ; db: first sticker of its set, how many
DEF GAME_NUM    EQU $4008       ; db: its number (for rounds and level)
DEF GAME_QUESTION EQU $4009     ; jp: fill wPkPics/wPkRight (pick games; others ret)

SECTION "VBlank interrupt", ROM0[$0040]
    push af
    ld a, 1
    ldh [hVBlank], a
    pop af
    reti

; Line 16 (just under the dots): the rest of the screen takes wSCX, so a game
; can scroll its picture while the top two rows stay put (wSplit = 1).
SECTION "STAT interrupt", ROM0[$0048]
    push af
    ld a, [wSCX]
    ldh [rSCX], a
    pop af
    reti

SECTION "Entry", ROM0[$0100]
    nop
    jp Start
    ; $0104-$014F: the cartridge header, written by tools/build.py

SECTION "Kernel", ROM0[$0150]
Start:
    di
    ld sp, $E000
    ld e, a                     ; A is $11 on a Game Boy Color
    call LcdOff
    ld hl, $C000
    ld bc, $1000
    xor a
    call MemFill                ; keeps DE
    ld a, e
    cp $11
    ld a, 0
    jr nz, .notcgb
    inc a
.notcgb:
    ld [wIsCGB], a

    ld hl, $FF80                ; the sprite DMA routine runs from high RAM
    ld de, DmaRoutine
    ld bc, DmaRoutineEnd - DmaRoutine
    call MemCopy
    call ClearVram
    ld a, 1
    call SetBank

    ld a, [wIsCGB]
    and a
    jp z, NeedColour

    ld a, $A5
    ld [wRand], a
    ldh a, [rDIV]
    or 1
    ld [wRand + 1], a
    ld a, 1                     ; the shared sprites go in VRAM bank 1
    ldh [rVBK], a
    ld hl, $8000
    ld de, KernelObjTiles
    ld bc, KernelObjTilesEnd - KernelObjTiles
    call MemCopy
    xor a
    ldh [rVBK], a
    call SoundInit
    call LoadGame
    ld a, $FF
    ld [wJoyHeld], a

    ld a, 16
    ldh [rLYC], a
    ld a, $40                   ; the STAT interrupt at LY = LYC
    ldh [rSTAT], a
    xor a
    ldh [rIF], a
    ld a, 3                     ; VBlank and STAT (line 16) interrupts
    ldh [rIE], a
    ei
    ld a, STATE_TITLE
    call GoNow

MainLoop:
    call WaitVBlank
    ldh a, [rLY]                ; woken late (a long frame): skip the screen
    cp 144                      ; work this time, it waits for the next VBlank
    jr c, LateWake
    call $FF80                  ; sprites to the screen
    call VBlankWork
AfterVBlank:                    ; (the tests check the VBlank work ends in time here,
    nop                         ; so a late wake-up skips past this label)
LateWake:
    call ReadJoypad
    call MusicTick
    call SfxTick
    ld hl, wFrame
    inc [hl]
    call RunState
    call PalRefresh
    jr MainLoop

RunState:
    ld a, [wState]
    add a, a
    ld e, a
    ld d, 0
    ld hl, StateTable
    add hl, de
    ld a, [hl+]
    ld h, [hl]
    ld l, a
    jp hl

StateTable:
    dw StTitle, StHub, StLook, StBook, StGame, CelebUpdate, StFadeOut, StFadeIn, StDmg, StParent

StTitle:
    ld a, 1
    call SetBank
    jp TitleUpdate
StHub:
    ld a, [wJoyHeld]            ; Select and B held 3 seconds: the grown-ups' menu
    and PAD_SELECT | PAD_B
    cp PAD_SELECT | PAD_B
    jr z, .parent
    xor a
    ld [wParentHold], a
    jr .hub
.parent:
    ld hl, wParentHold
    inc [hl]
    ld a, [hl]
    cp 180
    jr c, .hub
    xor a
    ld [hl], a
    ld a, STATE_PARENT
    jp GoTo
.hub:
    ld a, [wJoyHeld]            ; with Select held, B is only for the menu
    and PAD_SELECT
    jr z, .go
    ld a, [wJoyPressed]
    and ~(PAD_A | PAD_B)
    ld [wJoyPressed], a
.go:
    ld a, 1
    call SetBank
    jp HubUpdate
StLook:
    call HomeCheck
    ret c
    ld a, 1
    call SetBank
    jp LookUpdate
StBook:
    call HomeCheck
    ret c
    ld a, 1
    call SetBank
    jp BookUpdate
StGame:
    call HomeCheck
    ret c
    ld a, [wGameBank]
    call SetBank
    call GAME_UPDATE
    call DotRetry
    call BurstDraw
    call HintDraw
    ld a, [wGameDone]
    and a
    ret z
    jp CelebStart
StDmg:
    ret

; ---------------------------------------------------------------- screens and fades
; Fade to white, open state A's screen with the LCD off, fade back in.
GoTo:
    ld [wNextState], a
    ld a, STATE_FADEOUT
    ld [wState], a
    xor a
    ld [wFadeT], a
    ld [wHomeHold], a
    ret

StFadeOut:
    ld hl, wFadeT
    inc [hl]
    ld a, [hl]
    and 1
    ret nz
    ld hl, wFade
    ld a, [hl]
    cp 8
    jr nc, .open
    inc [hl]
    ld a, 1
    ld [wPalDirty], a
    ret
.open:
    ld a, [wNextState]
    ; fall through
; Open the screen for state A now (LCD off while it loads), then fade in.
GoNow:
    ld [wNextState], a
    call LcdOff
    call ClearOam
    call $FF80
    call ClearMap
    xor a
    ld [wSCX], a
    ld [wSCY], a
    ld [wSplit], a
    ld [wDotPend], a
    ldh [rSCX], a
    ldh [rSCY], a
    ld [wJobOn], a
    ld [wHintX], a
    ld [wHintY], a
    ld [wHomeHold], a
    ld [wGameDone], a
    ld a, 8
    ld [wFade], a
    call KernelPals
    ld a, [wNextState]
    add a, a
    ld e, a
    ld d, 0
    ld hl, EnterTable
    add hl, de
    ld a, [hl+]
    ld h, [hl]
    ld l, a
    call .jump
    ld a, [wSCX]
    ldh [rSCX], a
    ld a, [wSCY]
    ldh [rSCY], a
    ld a, 1
    ld [wPalDirty], a
    call PalRefresh
    call PalUploadNow
    ld a, LCDC_ON
    ldh [rLCDC], a
    ld a, STATE_FADEIN
    ld [wState], a
    xor a
    ld [wFadeT], a
    jp PadReleases
.jump:
    jp hl

EnterTable:
    dw EnTitle, EnHub, EnLook, EnBook, EnGame, EnHub, EnHub, EnHub, EnHub, EnParent

EnParent:
    ld a, 1
    call SetBank
    jp ParentEnter
StParent:
    ld a, 1
    call SetBank
    jp ParentUpdate

EnTitle:
    ld a, 1
    call SetBank
    jp TitleEnter
EnHub:
    ld a, 1
    call SetBank
    jp HubEnter
EnLook:
    ld a, 1
    call SetBank
    jp LookEnter
EnBook:
    ld a, 1
    call SetBank
    jp BookEnter
EnGame:
    ld a, [wGameBank]
    call SetBank
    ld a, [GAME_NUM]
    ld [wGameNum], a
    call GameLevel
    ld hl, wGame
    ld bc, GAME_RAM_SIZE
    xor a
    call MemFill
    jp GAME_ENTER

StFadeIn:
    ld hl, wFadeT
    inc [hl]
    ld a, [hl]
    and 1
    jr nz, .run
    ld hl, wFade
    ld a, [hl]
    and a
    jr z, .done
    dec [hl]
    ld a, 1
    ld [wPalDirty], a
.run:
    ; the screen keeps moving while it fades in (no input yet)
    ret
.done:
    ld a, [wNextState]
    ld [wState], a
    ret

; Start the game in bank A.
StartGame:
    ld [wGameBank], a
    ld a, STATE_GAME
    jp GoTo

; Level 1-3 for game wGameNum: one level up per 3 rounds finished.
GameLevel:
    ld a, [wGameNum]
    ld e, a
    ld d, 0
    ld hl, wRounds
    add hl, de
    ld a, [hl]
    ld b, 1
    cp 3
    jr c, .set
    inc b
    cp 6
    jr c, .set
    inc b
.set:
    ld a, b
    ld [wLevel], a
    ret

; Holding Start for 2 seconds goes back to the carousel. Carry set if it did.
HomeCheck:
    ld a, [wJoyHeld]
    and PAD_START
    jr nz, .held
    xor a
    ld [wHomeHold], a
    ld hl, ShadowOAM + OAM_METER
    ld [hl+], a
    inc hl
    inc hl
    inc hl
    ld [hl], a
    ret                         ; carry is clear after xor
.held:
    ld hl, wHomeHold
    inc [hl]
    ld a, [hl]
    cp HOME_HOLD
    jr c, .meter
    ld a, STATE_HUB
    call GoTo
    scf
    ret
.meter:
    srl a                       ; frame 0-3 over the 2 seconds
    srl a
    srl a
    srl a
    srl a
    cp 4
    jr c, .f
    ld a, 3
.f:
    add a, a
    add a, a
    add a, T_METER
    ld d, a
    ld hl, ShadowOAM + OAM_METER
    ld b, 4
    ld c, 140
    ld e, OAM_BANK1 | 2
    call Obj16
    and a
    ret

; The "press A" picture over the spot the game asked for, after 15 s idle.
HintDraw:
    ld hl, ShadowOAM + OAM_HINT
    ld a, [wHintX]
    and a
    jr z, .hide
    call IdleOver
    jr c, .hide
    ld a, [wFrame]
    and 32
    jr z, .hide
    ld a, [wFrame]
    and 16
    rrca
    rrca
    rrca
    ld b, a                     ; bob 0 / 2 pixels
    ld a, [wHintY]
    sub b
    ld b, a
    ld a, [wHintX]
    ld c, a
    ld d, T_HINT_A
    ld e, OAM_BANK1 | 2
    jp Obj16
.hide:
    xor a
    ld [hl+], a
    inc hl
    inc hl
    inc hl
    ld [hl], a
    ret

; Carry clear if nothing has been pressed for IDLE_HINT frames.
IdleOver:
    ld a, [wIdle + 1]
    cp HIGH(IDLE_HINT)
    ret nz                      ; carry set if below, clear if above
    ld a, [wIdle]
    cp LOW(IDLE_HINT)
    ret

; ---------------------------------------------------------------- the original Game Boy
NeedColour:
    ld hl, $8010                ; the font from tile 1 (tile 0 stays blank)
    ld de, FontTiles
    ld bc, FontTilesEnd - FontTiles
    call MemCopy
    ld hl, MAP0 + 32 * 7 + 4
    ld de, TxtNeed1
    call PutText
    ld hl, MAP0 + 32 * 9 + 3
    ld de, TxtNeed2
    call PutText
    ld a, %11100100
    ldh [rBGP], a
    ld a, %10010001
    ldh [rLCDC], a
    ld a, STATE_DMG
    ld [wState], a
.forever:
    halt
    nop
    jr .forever

; Write text DE (tile numbers, $FF ends) at HL.
PutText:
    ld a, [de]
    cp $FF
    ret z
    ld [hl+], a
    inc de
    jr PutText

; ---------------------------------------------------------------- VBlank work
VBlankWork:
    ld a, [wSplit]              ; split: the top band doesn't scroll
    and a
    ld a, [wSCX]
    jr z, .scx
    xor a
.scx:
    ldh [rSCX], a
    ld a, [wSCY]
    ldh [rSCY], a
    call DmaStep
    ld a, [wJobOn]
    and a
    jr z, .pal
    xor a
    ld [wJobOn], a
    jp DoJob
.pal:
    ld a, [wPalUpload]
    and a
    ret z
    bit 0, a
    jr z, .obj
    and $FE
    ld [wPalUpload], a
    ld a, $80
    ldh [rBCPS], a
    ld hl, wPalOut
    ld c, LOW(rBCPD)
    jr .copy
.obj:
    xor a
    ld [wPalUpload], a
    ld a, $80
    ldh [rOCPS], a
    ld hl, wPalOut + 64
    ld c, LOW(rOCPD)
.copy:
    ld b, 64
.loop:
    ld a, [hl+]
    ld [c], a
    dec b
    jr nz, .loop
    ret

; Write the job's tiles (VRAM bank 0) and attributes (bank 1).
DoJob:
    ld a, [wJobDst]
    ld l, a
    ld a, [wJobDst + 1]
    ld h, a
    ld de, wJobTiles
    call .block
    ld a, 1
    ldh [rVBK], a
    ld a, [wJobDst]
    ld l, a
    ld a, [wJobDst + 1]
    ld h, a
    ld de, wJobAttrs
    call .block
    xor a
    ldh [rVBK], a
    ret
.block:
    ld a, [wJobH]
    ld b, a
.row:
    push hl
    ld a, [wJobW]
    ld c, a
.col:
    ld a, [de]
    ld [hl+], a
    inc de
    dec c
    jr nz, .col
    pop hl
    ld a, l
    add a, 32
    ld l, a
    ld a, h
    adc a, 0
    ld h, a
    dec b
    jr nz, .row
    ret

; ---------------------------------------------------------------- VRAM DMA queue
; Pictures copied into VRAM while the LCD is on: one entry per VBlank, by the
; Game Boy Color's general DMA (256 bytes take about 130 cycles).
; An entry: ROM bank, source (16-aligned), VRAM destination, blocks of 16 - 1, VRAM bank.
DEF DMA_ENTRY EQU 7
DEF DMA_MAX   EQU 8

; Queue: A = ROM bank, HL = source, DE = VRAM address, B = blocks - 1, C = VRAM bank.
QueueDma:
    push bc
    push de
    push hl
    ld b, a
    ld a, [wDmaTail]
    ld c, a
    add a, a
    add a, a
    add a, a
    sub c                       ; * 7
    ld l, a
    ld h, 0
    ld de, wDmaQ
    add hl, de
    ld a, b
    ld [hl+], a                 ; bank
    pop de                      ; source
    ld a, e
    ld [hl+], a
    ld a, d
    ld [hl+], a
    pop de                      ; VRAM address
    ld a, e
    ld [hl+], a
    ld a, d
    ld [hl+], a
    pop bc
    ld a, b
    ld [hl+], a                 ; blocks - 1
    ld [hl], c                  ; VRAM bank
    ld hl, wDmaTail
    inc [hl]
    ret

; One queued copy, from VBlank.
DmaStep:
    ld a, [wDmaHead]
    ld b, a
    ld a, [wDmaTail]
    cp b
    ret z
    ld a, b
    add a, a
    add a, a
    add a, a
    sub b
    ld l, a
    ld h, 0
    ld de, wDmaQ
    add hl, de
    ld a, [hl+]
    ld [MBC_ROMB0], a
    ld a, [hl+]
    ldh [rHDMA2], a
    ld a, [hl+]
    ldh [rHDMA1], a
    ld a, [hl+]
    ldh [rHDMA4], a
    ld a, [hl+]
    ldh [rHDMA3], a
    ld a, [hl+]
    ld c, a
    ld a, [hl]
    ldh [rVBK], a
    ld a, c
    ldh [rHDMA5], a             ; copies now
    xor a
    ldh [rVBK], a
    ld a, [wCurBank]
    ld [MBC_ROMB0], a
    ld a, [wDmaHead]
    inc a
    ld [wDmaHead], a
    ld b, a
    ld a, [wDmaTail]
    cp b
    ret nz
    xor a                       ; empty: back to the start
    ld [wDmaHead], a
    ld [wDmaTail], a
    ret

; Run the whole queue now (LCD off).
DmaFlush:
    ld a, [wDmaHead]
    ld b, a
    ld a, [wDmaTail]
    cp b
    ret z
    call DmaStep
    jr DmaFlush

; Copy BC bytes from bank A, address DE, to HL (any RAM, or VRAM with the LCD off).
CopyFromBank:
    ld [MBC_ROMB0], a
    call MemCopy
    ld a, [wCurBank]
    ld [MBC_ROMB0], a
    ret

; Palette data in bank A at DE (B palettes) into wPalTarget at palette C.
SetPalsFromBank:
    ld [MBC_ROMB0], a
    ld a, c
    call SetPals
    ld a, [wCurBank]
    ld [MBC_ROMB0], a
    ret

; Sticker A: A = its ROM bank, HL = its picture (32x32, sprite order), DE = its palette.
StickerInfo:
    ld l, a
    ld h, 0
    ld d, h
    ld e, l
    add hl, hl
    add hl, hl
    add hl, de                  ; * 5
    ld de, StickerTable
    add hl, de
    ld a, [hl+]
    ld b, a
    ld a, [hl+]
    ld e, a
    ld a, [hl+]
    ld d, a
    push de
    ld a, [hl+]
    ld e, a
    ld d, [hl]
    pop hl
    ld a, b
    ret

; Copy all 128 palette bytes now (only with the LCD off).
PalUploadNow:
    ld a, $80
    ldh [rBCPS], a
    ld hl, wPalOut
    ld c, LOW(rBCPD)
    ld b, 64
.bg:
    ld a, [hl+]
    ld [c], a
    dec b
    jr nz, .bg
    ld a, $80
    ldh [rOCPS], a
    ld c, LOW(rOCPD)
    ld b, 64
.obj:
    ld a, [hl+]
    ld [c], a
    dec b
    jr nz, .obj
    xor a
    ld [wPalUpload], a
    ret

; ---------------------------------------------------------------- palettes and fading
; wPalOut = wPalTarget faded toward white by wFade (0-8), uploaded over the next two VBlanks.
PalRefresh:
    ld a, [wPalDirty]
    and a
    ret z
    xor a
    ld [wPalDirty], a
    ld a, [wFade]
    ld b, a
    and 7
    swap a
    add a, a
    ld [wRowLo], a
    ld a, b
    srl a
    srl a
    srl a
    add a, HIGH(FadeTab)
    ld [wRowHi], a
    ld hl, wPalTarget
    ld de, wPalOut
    ld c, 64
.loop:
    push bc
    ld a, [hl+]
    ld b, a                     ; gggrrrrr
    ld a, [hl+]
    ld c, a                     ; 0bbbbbgg
    push hl
    ld a, b
    and 31
    call Fade1
    ld [wTmpR], a
    ld a, c
    and 3
    add a, a
    add a, a
    add a, a
    ld l, a
    ld a, b
    swap a
    srl a
    and 7
    or l
    call Fade1
    ld [wTmpG], a
    ld a, c
    srl a
    srl a
    and 31
    call Fade1
    add a, a
    add a, a
    ld c, a
    ld a, [wTmpG]
    srl a
    srl a
    srl a
    or c
    ld c, a                     ; high byte
    ld a, [wTmpG]
    swap a
    add a, a
    and $E0
    ld b, a
    ld a, [wTmpR]
    or b
    ld [de], a
    inc de
    ld a, c
    ld [de], a
    inc de
    pop hl
    pop bc
    dec c
    jr nz, .loop
    ld a, 3
    ld [wPalUpload], a
    ret

; A = one 5-bit channel, faded by the current row of FadeTab.
Fade1:
    push hl
    ld hl, wRowLo
    add a, [hl]
    ld l, a
    ld a, [wRowHi]
    ld h, a
    ld a, [hl]
    pop hl
    ret

; Copy palette data DE (B palettes) into wPalTarget at palette A (0-7 background, 8-15 sprites).
SetPals:
    add a, a
    add a, a
    add a, a
    ld l, a
    ld h, 0
    push de
    ld de, wPalTarget
    add hl, de
    pop de
    ld a, b
    add a, a
    add a, a
    add a, a
    ld c, a
    ld b, 0
    call MemCopy
    ld a, 1
    ld [wPalDirty], a
    ret

; The kernel's own sprite palettes: princess (0-1), gold (2), confetti (6).
KernelPals:
    call PrincessObjPals
    ld de, PalGold
    ld a, 8 + 2
    ld b, 1
    call SetPals
    ld de, PalConfetti
    ld a, 8 + 6
    ld b, 1
    jp SetPals

; Sprite palettes 0 (head: skin, hair) and 1 (dress) from the chosen look.
PrincessObjPals:
    ld hl, wPalTarget + 64
    xor a
    ld [hl+], a
    ld [hl+], a
    call SkinColour
    call HairColour
    call InkColour
    xor a
    ld [hl+], a
    ld [hl+], a
    call DressColours
    jp InkColour

; These write one colour (two bytes) at HL and move HL on.
SkinColour:
    ld a, [wLookSkin]
    ld de, SkinCols
    jr Colour
HairColour:
    ld a, [wLookHair]
    ld de, HairCols
    jr Colour
InkColour:
    xor a
    ld de, InkCol
Colour:
    add a, a
    add a, e
    ld e, a
    ld a, d
    adc a, 0
    ld d, a
    ld a, [de]
    ld [hl+], a
    inc de
    ld a, [de]
    ld [hl+], a
    ld a, 1
    ld [wPalDirty], a
    ret
DressColours:                   ; main, then light
    ld a, [wLookDress]
    add a, a
    ld de, DressCols
    call Colour
    ld a, [wLookDress]
    add a, a
    inc a
    ld de, DressCols
    jr Colour

; ---------------------------------------------------------------- sprites
ClearOam:
    ld hl, ShadowOAM
    ld bc, 160
    xor a
    jp MemFill

; Hide sprites from HL to the end of the table except the kernel's (36-39).
HideFrom:
    ld a, l
    cp LOW(ShadowOAM + OAM_BURST)
    ret nc
    xor a
    ld [hl+], a
    inc hl
    inc hl
    inc hl
    jr HideFrom

; One 16x16 picture as two 8x16 sprites at HL: Y=B, X=C (screen), tile D, attributes E.
Obj16:
    ld a, b
    add a, 16
    ld [hl+], a
    ld a, c
    add a, 8
    ld [hl+], a
    ld a, d
    ld [hl+], a
    ld a, e
    ld [hl+], a
    ld a, b
    add a, 16
    ld [hl+], a
    ld a, c
    add a, 16
    ld [hl+], a
    ld a, d
    add a, 2
    ld [hl+], a
    ld a, e
    ld [hl+], a
    ret

; A picture of wObjCols x wObjRows 8x16 sprites at HL (screen Y=B, X=C), tiles from D, attributes E.
ObjPic:
    ld a, [wObjRows]
.row:
    push af
    push bc
    ld a, [wObjCols]
.col:
    push af
    ld a, b
    add a, 16
    ld [hl+], a
    ld a, c
    add a, 8
    ld [hl+], a
    ld a, d
    ld [hl+], a
    add a, 2
    ld d, a
    ld a, e
    ld [hl+], a
    ld a, c
    add a, 8
    ld c, a
    pop af
    dec a
    jr nz, .col
    pop bc
    ld a, b
    add a, 16
    ld b, a
    pop af
    dec a
    jr nz, .row
    ret

; The princess at HL (6 sprites): head top-left at screen Y=B, X=C.
DrawPrincess:
    push bc
    ld a, b
    sub 5
    ld b, a
    ld d, T_CROWN
    ld e, OAM_BANK1 | 2
    call Obj16
    pop bc
    push bc
    ld d, T_PRINCESS_HEAD
    ld e, OAM_BANK1 | 0
    call Obj16
    pop bc
    ld a, b
    add a, 16
    ld b, a
    ld d, T_PRINCESS_BODY
    ld e, OAM_BANK1 | 1
    jp Obj16

; ---------------------------------------------------------------- helpers
SetBank:
    ld [wCurBank], a
    ld [MBC_ROMB0], a
    ret

; Wait for the start of the next VBlank (a frame that ran long waits for the
; one after, rather than working at the top of the screen).
WaitVBlank:
    xor a
    ldh [hVBlank], a
.wait:
    halt
    ldh a, [hVBlank]
    and a
    jr z, .wait
    ret

LcdOff:
    ldh a, [rLCDC]
    bit 7, a
    ret z
.wait:
    ldh a, [rLY]
    cp 144
    jr c, .wait
    xor a
    ldh [rLCDC], a
    ret

; Clear the background map, tiles and attributes (LCD off).
ClearMap:
    ld a, 1
    ldh [rVBK], a
    ld hl, MAP0
    ld bc, $400
    xor a
    call MemFill
    xor a
    ldh [rVBK], a
    ld hl, MAP0
    ld bc, $400
    jp MemFill

; Clear tiles and both maps in both VRAM banks (LCD off).
ClearVram:
    ld a, 1
    ldh [rVBK], a
    ld hl, $8000
    ld bc, $2000
    xor a
    call MemFill
    xor a
    ldh [rVBK], a
    ld hl, $8000
    ld bc, $2000
    xor a
    jp MemFill

DmaRoutine:
    ld a, HIGH(ShadowOAM)
    ldh [rDMA], a
    ld a, 40
.wait:
    dec a
    jr nz, .wait
    ret
DmaRoutineEnd:

; Joypad into wJoyHeld / wJoyPressed; B counts as A everywhere.
ReadJoypad:
    call PadRaw
    ld a, b
    and PAD_B
    jr z, .nob
    ld a, b
    or PAD_A
    ld b, a
.nob:
    ld a, [wJoyHeld]
    cpl
    and b
    ld [wJoyPressed], a
    ld a, b
    ld [wJoyHeld], a
    ld a, [wJoyPressed]
    and a
    jr z, .idle
    xor a
    ld [wIdle], a
    ld [wIdle + 1], a
    ret
.idle:
    ld hl, wIdle
    inc [hl]
    ret nz
    inc hl
    inc [hl]
    ret

; Forget buttons let go of during screen-off work, so a press right after counts.
PadReleases:
    call PadRaw
    ld a, [wJoyHeld]
    and b
    ld [wJoyHeld], a
    ret

; B = the buttons down now (d-pad in the high nibble).
PadRaw:
    ld a, $20
    ldh [rP1], a
    ldh a, [rP1]
    ldh a, [rP1]
    cpl
    and $0F
    swap a
    ld b, a
    ld a, $10
    ldh [rP1], a
    ldh a, [rP1]
    ldh a, [rP1]
    ldh a, [rP1]
    ldh a, [rP1]
    cpl
    and $0F
    or b
    ld b, a
    ld a, $30
    ldh [rP1], a
    ret

; A = a random byte (xorshift on wRand).
Rand:
    push hl
    ld hl, wRand
    ld a, [hl+]
    ld h, [hl]
    ld l, a
    ; x ^= x << 7
    ld a, h
    rra
    ld a, l
    rra
    xor h
    ld h, a
    ld a, l
    rra
    ld a, h
    rra
    xor l
    ld l, a
    xor h
    ld h, a
    ld a, l
    ld [wRand], a
    ld a, h
    ld [wRand + 1], a
    xor l
    pop hl
    ret

; A = a random number below E (E > 0).
RandBelow:
    call Rand
.mod:
    cp e
    ret c
    sub e
    jr .mod

; Copy BC bytes from DE to HL.
MemCopy:
    ld a, b
    or c
    ret z
.loop:
    ld a, [de]
    ld [hl+], a
    inc de
    dec bc
    ld a, b
    or c
    jr nz, .loop
    ret

; Fill BC bytes at HL with A.
MemFill:
    push de
    ld d, a
    ld a, b
    or c
    jr z, .done
.loop:
    ld a, d
    ld [hl+], a
    dec bc
    ld a, b
    or c
    jr nz, .loop
.done:
    pop de
    ret

; Copy a W x H map at DE (tiles, then attributes) to MAP0 + HL (LCD off).
; B = height, C = width.
LoadMap:
    push hl
    push bc
    call .copy
    pop bc
    pop hl
    ld a, 1
    ldh [rVBK], a
    call .copy
    xor a
    ldh [rVBK], a
    ret
.copy:
    push hl
    push bc
.col:
    ld a, [de]
    ld [hl+], a
    inc de
    dec c
    jr nz, .col
    pop bc
    pop hl
    ld a, l
    add a, 32
    ld l, a
    ld a, h
    adc a, 0
    ld h, a
    dec b
    jr nz, .copy
    ret

; Copy BC bytes of tiles from DE to VRAM bank 0 at HL (LCD off).
LoadTiles:
    xor a
    ldh [rVBK], a
    jp MemCopy

INCLUDE "sound.asm"
INCLUDE "save.asm"
INCLUDE "celebrate.asm"
INCLUDE "pick.asm"
INCLUDE "dress.asm"
INCLUDE "gen/kernel.inc"
INCLUDE "gen/stickers.inc"

SECTION "Fade table", ROM0[$3E00]
INCLUDE "gen/fade.inc"

SECTION "Screens", ROMX[$4000], BANK[1]
INCLUDE "title.asm"
INCLUDE "hub.asm"
INCLUDE "look.asm"
INCLUDE "book.asm"
INCLUDE "parent.asm"
INCLUDE "gen/bank1.inc"

INCLUDE "gen/games.inc"
