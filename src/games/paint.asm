; paint.asm - Paint the Unicorn: colour in a picture.
;
; The d-pad hops the brush from part to part (Right/Down to the next, Left/Up
; to the one before), so every press lands on something. A (or B) paints the
; part the brush is on; pressing again tries the next colour. If R only ever
; presses A, the brush moves on by itself after a few colours, so the picture
; still gets finished. Each part is one background palette, so painting is
; just a palette change. A dot fills the first time each part is painted; once
; every part has colour, R gets a few more seconds to change colours and then
; the celebration comes.

DEF PT_SPEED    EQU 3
DEF PT_HOP_AFTER EQU 5         ; dabs on a painted part before the brush moves on alone
DEF PT_TAIL_T   EQU 200         ; frames of extra painting after the last part
DEF PT_COLOURS  EQU 8

; ---- variables in wGame ----
DEF gPtX        EQU wGame + 0   ; brush (screen, top left)
DEF gPtY        EQU wGame + 1
DEF gPtPic      EQU wGame + 2
DEF gPtN        EQU wGame + 3   ; parts in the picture
DEF gPtSeen     EQU wGame + 4   ; bit per part painted
DEF gPtCount    EQU wGame + 5
DEF gPtDoneT    EQU wGame + 6
DEF gPtLast     EQU wGame + 7   ; last picture (so it changes each round)
DEF gPtCol      EQU wGame + 8   ; 8: colour of each part (0 = white)
DEF gPtMap      EQU wGame + 16  ; 2: the picture's map in ROM
DEF gPtAnc      EQU wGame + 18  ; 2: its brush spots (y, x per part)
DEF gPtSel      EQU wGame + 20  ; the part the brush is on (1-N)
DEF gPtTY       EQU wGame + 21  ; where the brush is going
DEF gPtTX       EQU wGame + 22
DEF gPtHits     EQU wGame + 23  ; dabs since it got here
DEF gPtLeft     EQU wGame + 24  ; pictures still to paint after this one

PaintUnicorn:
    jp PaintEnter
    jp PaintUpdate
    db STK_FIRST_PAINT, STK_COUNT_PAINT
    db GAME_PAINT
    ret
    nop
    nop

PaintEnter:
    ld hl, $8000
    ld de, PaintTiles
    ld bc, PaintTilesEnd - PaintTiles
    call LoadTiles
    ld a, [wLevel]              ; pictures in a round: 2, 2, 3
    inc a
    srl a
    ld [gPtLeft], a
    xor a
    ld [wBurstT], a
    ; fall through

; A new picture (LCD off): random, but not the one from last time.
PaintNewPicture:
    ld a, [wPaintLast]
    ld b, a
.pick:
    ld e, 3
    call RandBelow
    cp b
    jr z, .pick
    ld [wPaintLast], a
    ld [gPtPic], a
    ld e, a
    ld d, 0
    ld hl, PaintParts
    add hl, de
    ld a, [hl]
    ld [gPtN], a
    ld hl, PaintAnchorTab
    add hl, de
    add hl, de
    ld a, [hl+]
    ld [gPtAnc], a
    ld a, [hl]
    ld [gPtAnc + 1], a
    ld hl, PaintPics
    add hl, de
    add hl, de
    ld a, [hl+]
    ld [gPtMap], a
    ld e, a
    ld a, [hl]
    ld [gPtMap + 1], a
    ld d, a
    ld hl, MAP0
    ld b, 18
    ld c, 20
    call LoadMap
    ld de, PaintBgPals
    xor a
    ld b, 8
    call SetPals
    ld de, PaintObjPals
    ld a, 8 + 3
    ld b, 1
    call SetPals
    xor a
    ld [gPtSeen], a
    ld [gPtCount], a
    ld [gPtDoneT], a
    ld hl, gPtCol
    ld b, 8
.c:
    ld [hl+], a
    dec b
    jr nz, .c
    ld a, 1
    call PaintGo
    ld a, [gPtTX]
    ld [gPtX], a
    ld a, [gPtTY]
    ld [gPtY], a
    ld a, [gPtN]
    call DotsInit
    ld hl, TunePaintUnicorn
    jp MusicPlay

PaintUpdate:
    call PaintMove
    ld a, [wJoyPressed]
    and PAD_A
    call nz, PaintDab
    call PaintDraw
    ld a, [gPtDoneT]
    and a
    ret z
    dec a
    ld [gPtDoneT], a
    ret nz
    ld a, [gPtLeft]
    and a
    jr nz, .another
    ld a, 1
    ld [wGameDone], a
    ret
.another:
    ; the next picture: a blink of white while it goes in
    dec a
    ld [gPtLeft], a
    call LcdOff
    call PaintNewPicture
    ld hl, SfxOpen
    call SfxPlay
    ld a, LCDC_ON
    ldh [rLCDC], a
    ret

PaintMove:
    ld a, [wJoyPressed]
    ld b, a
    and %11000000 | %00110000
    jr z, .glide
    ld a, [gPtN]
    ld c, a
    ld a, [gPtSel]
    bit 4, b
    jr nz, .next
    bit 7, b
    jr nz, .next
    dec a                       ; Left/Up: the part before
    jr nz, .go
    ld a, c
    jr .go
.next:
    cp c
    jr c, .n2
    xor a
.n2:
    inc a
.go:
    call PaintGo
    ld hl, SfxTurn
    call SfxPlay
.glide:
    ld hl, gPtX
    ld a, [gPtTX]
    call .step
    ld hl, gPtY
    ld a, [gPtTY]
    ; fall through
.step:                          ; move [HL] up to PT_SPEED toward A
    sub [hl]
    ret z
    jr c, .down
    cp PT_SPEED
    jr c, .add
    ld a, PT_SPEED
.add:
    add a, [hl]
    ld [hl], a
    ret
.down:
    cpl
    inc a
    cp PT_SPEED
    jr c, .sub
    ld a, PT_SPEED
.sub:
    ld c, a
    ld a, [hl]
    sub c
    ld [hl], a
    ret

; Send the brush to part A.
PaintGo:
    ld [gPtSel], a
    dec a
    add a, a
    ld e, a
    ld d, 0
    ld a, [gPtAnc]
    ld l, a
    ld a, [gPtAnc + 1]
    ld h, a
    add hl, de
    ld a, [hl+]
    ld [gPtTY], a
    ld a, [hl]
    ld [gPtTX], a
    xor a
    ld [gPtHits], a
    ret

PaintDab:
    ld a, [gPtSel]
.part:
    ld c, a                     ; C = part
    ; its next colour
    ld e, a
    ld d, 0
    ld hl, gPtCol
    add hl, de
    ld a, [hl]
    cp PT_COLOURS
    jr c, .inc
    xor a
.inc:
    inc a
    ld [hl], a
    ld b, a                     ; B = colour 1-8
    add a, 4
    ld e, a
    ld d, 0
    ld hl, PopScale
    add hl, de
    ld a, [hl]
    push bc
    call SfxNote
    pop bc
    ; palette C, colours 1 and 2
    ld a, b
    add a, a
    add a, a
    ld e, a
    ld d, 0
    ld hl, PaintCols
    add hl, de
    ld d, h
    ld e, l
    ld a, c
    add a, a
    add a, a
    add a, a
    add a, 2
    ld l, a
    ld h, 0
    push bc
    ld bc, wPalTarget
    add hl, bc
    pop bc
    ld a, [de]
    ld [hl+], a
    inc de
    ld a, [de]
    ld [hl+], a
    inc de
    ld a, [de]
    ld [hl+], a
    inc de
    ld a, [de]
    ld [hl], a
    ld a, 1
    ld [wPalDirty], a
    push bc
    ld a, [gPtY]
    add a, 14
    ld b, a
    ld a, [gPtX]
    inc a
    ld c, a
    call Burst
    pop bc
    ; the first time this part gets colour, a dot
    ld hl, gPtHits
    inc [hl]
    ld a, c
    ld b, 1
.bit:
    dec a
    jr z, .got
    sla b
    jr .bit
.got:
    ld a, [gPtSeen]
    ld c, a
    and b
    jr nz, PaintMaybeHop
    ld a, c
    or b
    ld [gPtSeen], a
    ld a, [gPtCount]
    ld e, a
    inc a
    ld [gPtCount], a
    call DotFill
    ld a, [gPtCount]
    ld b, a
    ld a, [gPtN]
    cp b
    ret nz
    ld a, PT_TAIL_T
    ld [gPtDoneT], a
    ld hl, SfxTwinkle
    jp SfxPlay

; A painted part got another dab: after a few, move on to a part with no colour yet.
PaintMaybeHop:
    ld a, [gPtHits]
    cp PT_HOP_AFTER
    ret c
    ld a, [gPtCount]
    ld b, a
    ld a, [gPtN]
    cp b
    ret z                       ; all painted: stay put
    ld c, a
    ld a, [gPtSel]
.try:
    cp c
    jr c, .t2
    xor a
.t2:
    inc a
    push af
    ld b, a
    ld a, 1
.sh:
    dec b
    jr z, .m
    add a, a
    jr .sh
.m:
    ld b, a
    ld a, [gPtSeen]
    and b
    jr z, .found
    pop af
    jr .try
.found:
    pop af
    jp PaintGo

PaintDraw:
    ld hl, ShadowOAM
    ld a, [gPtY]
    ld b, a
    ld a, [gPtX]
    ld c, a
    ld d, T_PT_BRUSH
    ld e, 3
    call Obj16
    ld a, [gPtX]
    ld [wHintX], a
    ld a, [gPtY]
    sub 18
    ld [wHintY], a
    jp HideFrom
