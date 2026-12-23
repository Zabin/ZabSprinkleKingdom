; dress.asm - the dress-up engine (bank 0) for Dress the Princess and the Ice
; Cream Shop: a picture made of stacked 32x32 cards, each card a "part" with a
; few variants (its own tiles and colours).
;
; Up/Down picks a part (arrows show which), Left/Right changes it, A (or B)
; shows it off: a camera flash or a sparkle, a jingle and a dot. If nothing
; changed since the last show, the parts spin through surprise variants first,
; so pressing only A still plays. The round ends after wDrGoal shows.
;
; The game's Enter sets wDrData (in its own bank) and wDrGoal, draws the cards'
; map (part p's card uses tiles DR_TILES + 16p, palette 1 + p), then calls DressEnter.
; wDrData: db parts (1-3), then per part: db map column, db map row, db variants,
; dw its variant table; a variant table entry: dw tiles (16, ALIGN 16), dw palette.

DEF DR_TILES    EQU $40
DEF DR_SHOW_T   EQU 90
DEF DR_ROLL_T   EQU 56

; ---- variables in wGame (the game itself uses wGame + 32 on) ----
DEF gDrSel      EQU wGame + 0
DEF gDrVar      EQU wGame + 1   ; 3: the variant of each part
DEF gDrChanged  EQU wGame + 4
DEF gDrShows    EQU wGame + 5
DEF gDrTimer    EQU wGame + 6   ; > 0: showing off
DEF gDrRoll     EQU wGame + 7   ; > 0: surprise spin
DEF gDrDoneT    EQU wGame + 8
DEF gDrParts    EQU wGame + 9
DEF gDrPartPtr  EQU wGame + 10  ; 2

; Load every part's first variant (LCD off) and set up.
DressEnter:
    xor a
    ld [gDrSel], a
    ld [gDrChanged], a
    ld [gDrShows], a
    ld [gDrTimer], a
    ld [gDrRoll], a
    ld [gDrDoneT], a
    ld [gDrVar], a
    ld [gDrVar + 1], a
    ld [gDrVar + 2], a
    ld [wBurstT], a
    ld a, [wDrData]
    ld l, a
    ld a, [wDrData + 1]
    ld h, a
    ld a, [hl]
    ld [gDrParts], a
    ld c, 0
.part:
    push bc
    call DressShow0
    pop bc
    inc c
    ld a, [gDrParts]
    cp c
    jr nz, .part
    ld a, [wDrGoal]
    jp DotsInit

; Part C's current variant straight into VRAM and its palette (LCD off).
DressShow0:
    call DressVariant           ; HL = tiles, DE = palette, C = part
    push de
    push bc
    ld d, h
    ld e, l
    ld a, c
    swap a
    add a, DR_TILES
    ld l, a
    ld h, $08                   ; $8000 + tile * 16
    add hl, hl
    add hl, hl
    add hl, hl
    add hl, hl
    ld bc, 256
    call MemCopy
    pop bc
    pop de
    ld a, c
    inc a
    ld b, 1
    jp SetPals

; Part C's current variant while the screen is on: DMA its tiles, set its palette.
DressShowLive:
    call DressVariant
    push de
    push bc
    ld a, c
    swap a
    add a, DR_TILES
    ld e, a
    ld d, $08
    sla e
    rl d
    sla e
    rl d
    sla e
    rl d
    sla e
    rl d
    ld a, [wCurBank]
    ld b, 15
    ld c, 0
    call QueueDma
    pop bc
    pop de
    ld a, c
    inc a
    ld b, 1
    jp SetPals

; Part C: HL = its record in wDrData (after the count).
DressPart:
    ld a, [wDrData]
    ld l, a
    ld a, [wDrData + 1]
    ld h, a
    inc hl
    ld a, c
    add a, a
    add a, a
    add a, c                    ; * 5
    ld e, a
    ld d, 0
    add hl, de
    ret

; Part C's current variant: HL = tiles, DE = palette (keeps C).
DressVariant:
    call DressPart
    inc hl
    inc hl
    inc hl
    ld a, [hl+]
    ld h, [hl]
    ld l, a
    push hl
    ld hl, gDrVar
    ld e, c
    ld d, 0
    add hl, de
    ld a, [hl]
    add a, a
    add a, a
    ld e, a
    pop hl
    add hl, de
    ld a, [hl+]
    ld e, a
    ld a, [hl+]
    ld d, a
    ld a, [hl+]
    ld h, [hl]
    ld l, a
    push hl
    ld h, d
    ld l, e
    pop de
    ret

; A = how many variants part C has.
DressCount:
    call DressPart
    inc hl
    inc hl
    ld a, [hl]
    ret

; Change part C by one variant: B = 1 forward, $FF back.
DressStep:
    push bc
    call DressCount
    pop bc
    ld d, a                     ; D = count
    ld hl, gDrVar
    ld a, l
    add a, c
    ld l, a
    jr nc, .ok
    inc h
.ok:
    ld a, [hl]
    add a, b
    cp $FF
    jr nz, .nw
    ld a, d
    dec a
.nw:
    cp d
    jr c, .set
    xor a
.set:
    ld [hl], a
    jp DressShowLive

DressUpdate:
    call DressFlash
    ; showing off: wait (presses click)
    ld a, [gDrDoneT]
    and a
    jr z, .notdone
    dec a
    ld [gDrDoneT], a
    jp nz, DressDraw
    ld a, 1
    ld [wGameDone], a
    jp DressDraw
.notdone:
    ld a, [gDrRoll]
    and a
    jp nz, DressRoll
    ld a, [gDrTimer]
    and a
    jr z, .input
    dec a
    ld [gDrTimer], a
    ld a, [wJoyPressed]
    and a
    jp z, DressDraw
    ld hl, SfxClick
    call SfxPlay
    jp DressDraw
.input:
    ld a, [wJoyPressed]
    ld b, a
    bit 6, b                    ; up: the part above
    jr z, .dn
    ld a, [gDrSel]
    and a
    jr z, .bump
    dec a
    ld [gDrSel], a
    jr .moved
.dn:
    bit 7, b
    jr z, .lr
    ld a, [gDrParts]
    dec a
    ld c, a
    ld a, [gDrSel]
    cp c
    jr z, .bump
    inc a
    ld [gDrSel], a
.moved:
    ld hl, SfxTurn
    call SfxPlay
    jp DressDraw
.bump:
    ld hl, SfxClick
    call SfxPlay
    jp DressDraw
.lr:
    ld a, b
    and %00110000
    jr z, .a
    ld a, [gDrSel]
    ld c, a
    bit 4, b
    ld b, 1
    jr nz, .step
    ld b, $FF
.step:
    call DressStep
    ld a, 1
    ld [gDrChanged], a
    ld a, [gDrSel]              ; a note: higher for each variant
    ld e, a
    ld d, 0
    ld hl, gDrVar
    add hl, de
    ld a, [hl]
    add a, 4
    ld e, a
    ld hl, PopScale
    add hl, de
    ld a, [hl]
    call SfxNote
    jp DressDraw
.a:
    ld a, b
    and PAD_A
    jp z, DressDraw
    ld a, [gDrChanged]
    and a
    jr nz, DressShowOff
    ld a, DR_ROLL_T             ; nothing new: a surprise spin first
    ld [gDrRoll], a
    jp DressDraw

DressRoll:
    dec a
    ld [gDrRoll], a
    jr z, DressShowOff
    and 7
    jp nz, DressDraw
    ld a, [gDrParts]            ; every 8 frames, one part changes
    ld e, a
    call RandBelow
    ld c, a
    push bc
    call DressCount
    ld e, a
    call RandBelow
    pop bc
    ld hl, gDrVar
    ld e, c
    ld d, 0
    add hl, de
    ld [hl], a
    call DressShowLive
    ld a, [gDrRoll]
    and 15
    add a, 24
    call SfxNote
    jp DressDraw

DressShowOff:
    xor a
    ld [gDrChanged], a
    ld [gDrRoll], a
    ld a, DR_SHOW_T
    ld [gDrTimer], a
    ld hl, SfxSticker
    call SfxPlay
    ld a, [wDrFlash]
    and a
    jr z, .sparkle
    ld a, 7                     ; a camera flash
    ld [wFade], a
    ld a, 1
    ld [wPalDirty], a
.sparkle:
    ld b, 64
    ld c, 80
    call Burst
    ld a, [gDrShows]
    ld e, a
    inc a
    ld [gDrShows], a
    call DotFill
    ld a, [gDrShows]
    ld b, a
    ld a, [wDrGoal]
    cp b
    jr nz, DressDraw
    ld a, DR_SHOW_T + 30
    ld [gDrDoneT], a
    jr DressDraw

; The camera flash fades back.
DressFlash:
    ld a, [wFade]
    and a
    ret z
    ld a, [wFrame]
    and 1
    ret nz
    ld hl, wFade
    dec [hl]
    ld a, 1
    ld [wPalDirty], a
    ret

; Arrows either side of the chosen part (kernel tiles), then the game's own sprites.
DressDraw:
    ld hl, ShadowOAM
    ld a, [gDrTimer]
    or a
    jr nz, .noarrows
    ld a, [gDrRoll]
    and a
    jr nz, .noarrows
    ld a, [gDrSel]
    ld c, a
    push hl
    call DressPart
    ld a, [hl+]                 ; column
    ld c, a
    ld a, [hl]                  ; row
    pop hl
    add a, a
    add a, a
    add a, a
    add a, 8
    ld b, a                     ; y: the card's middle - 8
    ld a, c
    add a, a
    add a, a
    add a, a
    ld c, a                     ; x: the card's left
    ld a, [wFrame]
    and 16
    rrca
    rrca
    rrca
    ld e, a                     ; 0 / 2: they nudge in and out
    push bc
    ld a, c
    sub 14
    add a, e
    ld c, a
    ld d, T_ARROW_L
    call DrArrow
    pop bc
    ld a, [wFrame]
    and 16
    rrca
    rrca
    rrca
    ld e, a
    ld a, c
    add a, 40
    sub e
    ld c, a
    ld d, T_ARROW_R
    call DrArrow
.noarrows:
    ld a, 72
    ld [wHintX], a
    ld a, 140 - 24
    ld [wHintY], a
    jp HideFrom

; One 8x16 arrow sprite at HL: screen Y=B, X=C, tile D.
DrArrow:
    ld a, b
    add a, 16
    ld [hl+], a
    ld a, c
    add a, 8
    ld [hl+], a
    ld a, d
    ld [hl+], a
    ld a, OAM_BANK1 | 2
    ld [hl+], a
    ret
