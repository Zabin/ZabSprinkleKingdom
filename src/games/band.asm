; band.asm - Unicorn Band: free music.
;
; Up rings the bell, Right blows the horn, Down strums the harp, Left beats the
; drum, and A (or B) makes the unicorn sing, changing her mane colour. Every
; press floats a music note up. There is nothing to get right: a dot fills for
; every few seconds of playing, and when they're all full the round is over.

DEF UB_ACTIVE   EQU 120         ; frames after a press that still count as playing
DEF UB_DOT_T    EQU 200         ; playing frames per dot
DEF UB_NOTES    EQU 4
DEF UB_NOTE_T   EQU 40

; ---- variables in wGame ----
DEF gUbWig      EQU wGame + 0   ; 4: wiggle frames per instrument
DEF gUbNY       EQU wGame + 4   ; UB_NOTES each: note y, x, frames left
DEF gUbNX       EQU wGame + 8
DEF gUbNT       EQU wGame + 12
DEF gUbNext     EQU wGame + 16
DEF gUbIdle     EQU wGame + 17  ; frames since the last press (stops at 255)
DEF gUbTick     EQU wGame + 18
DEF gUbDots     EQU wGame + 19
DEF gUbGoal     EQU wGame + 20
DEF gUbMane     EQU wGame + 21
DEF gUbDoneT    EQU wGame + 22

UnicornBand:
    jp BandEnter
    jp BandUpdate
    db STK_FIRST_BAND, STK_COUNT_BAND
    db GAME_BAND
    ret
    nop
    nop

BandEnter:
    ld hl, $8000
    ld de, BandTiles
    ld bc, BandTilesEnd - BandTiles
    call LoadTiles
    ld hl, MAP0
    ld de, BandMap
    ld b, 18
    ld c, 20
    call LoadMap
    ld de, BandBgPals
    xor a
    ld b, 4
    call SetPals
    ld de, BandObjPals
    ld a, 8 + 3
    ld b, 3
    call SetPals
    ld hl, wGame
    ld b, 24
    xor a
.clr:
    ld [hl+], a
    dec b
    jr nz, .clr
    ld [wBurstT], a
    ld a, 255
    ld [gUbIdle], a
    ld a, [wLevel]
    add a, 10                   ; 11, 12 or 13 dots (8-10 was under 30 s)
    ld [gUbGoal], a
    call DotsInit
    ld hl, TuneUnicornBand
    jp MusicPlay

; Where each instrument sits: y, x (screen, top left). Up, Right, Down, Left.
BandSpots:
    db 14, 64, 56, 108, 92, 64, 56, 20
BandTilesOf:
    db T_UB_BELL, T_UB_HORN, T_UB_HARP, T_UB_DRUM
BandPalOf:
    db 3, 3, 5, 4

BandUpdate:
    ld a, [wJoyPressed]
    ld b, a
    bit 6, b
    ld c, 0
    call nz, BandPlay
    bit 4, b
    ld c, 1
    call nz, BandPlay
    bit 7, b
    ld c, 2
    call nz, BandPlay
    bit 5, b
    ld c, 3
    call nz, BandPlay
    ld a, b
    and PAD_A
    call nz, BandSing
    call BandTime
    call BandDraw
    ld a, [gUbDoneT]
    and a
    ret z
    dec a
    ld [gUbDoneT], a
    ret nz
    ld a, 1
    ld [wGameDone], a
    ret

; Instrument C was played (keeps B).
BandPlay:
    push bc
    xor a
    ld [gUbIdle], a
    ld hl, gUbWig
    ld e, c
    ld d, 0
    add hl, de
    ld [hl], 12
    ld a, c
    add a, a
    ld e, a
    ld hl, BandSpots
    add hl, de
    ld a, [hl+]
    ld b, a
    ld a, [hl]
    add a, 12
    ld c, a
    call BandNote
    pop bc
    push bc
    ld a, c
    cp 3
    jr z, .drum
    add a, a
    ld e, a
    ld d, 0
    ld hl, .sfx
    add hl, de
    ld a, [hl+]
    ld h, [hl]
    ld l, a
    call SfxPlay
    pop bc
    ret
.drum:
    ld a, $61
    call SfxDrum
    pop bc
    ret
.sfx:
    dw SfxBell, SfxHorn, SfxHarp

; A: the unicorn sings, sparkles, and her mane changes colour.
BandSing:
    push bc
    xor a
    ld [gUbIdle], a
    ld hl, SfxSing
    call SfxPlay
    ld b, 64
    ld c, 80
    call Burst
    ld b, 48
    ld c, 92
    call BandNote
    ld a, [gUbMane]
    inc a
    and 3
    ld [gUbMane], a
    add a, a
    ld e, a
    ld d, 0
    ld hl, BandMane
    add hl, de
    ld a, [hl+]
    ld [wPalTarget + 12], a     ; palette 1, colour 2
    ld a, [hl]
    ld [wPalTarget + 13], a
    ld a, 1
    ld [wPalDirty], a
    pop bc
    ret

; A music note floats up from screen Y=B, X=C.
BandNote:
    ld a, [gUbNext]
    ld e, a
    inc a
    and UB_NOTES - 1
    ld [gUbNext], a
    ld d, 0
    ld hl, gUbNY
    add hl, de
    ld [hl], b
    ld hl, gUbNX
    add hl, de
    ld [hl], c
    ld hl, gUbNT
    add hl, de
    ld [hl], UB_NOTE_T
    ret

; Dots fill while R keeps playing.
BandTime:
    ld a, [gUbIdle]
    cp 255
    jr z, .idle
    inc a
    ld [gUbIdle], a
.idle:
    cp UB_ACTIVE
    ret nc
    ld a, [gUbDoneT]
    and a
    ret nz
    ld a, [gUbDots]
    ld b, a
    ld a, [gUbGoal]
    cp b
    ret z
    ld hl, gUbTick
    inc [hl]
    ld a, [hl]
    cp UB_DOT_T
    ret c
    ld [hl], 0
    ld a, [gUbDots]
    ld e, a
    inc a
    ld [gUbDots], a
    call DotFill
    ld a, [gUbDots]
    ld b, a
    ld a, [gUbGoal]
    cp b
    ret nz
    ld a, 90
    ld [gUbDoneT], a
    ret

BandDraw:
    ld hl, ShadowOAM
    ld c, 0
.inst:
    push bc
    push hl
    ld hl, gUbWig
    ld e, c
    ld d, 0
    add hl, de
    ld a, [hl]
    and a
    jr z, .still
    dec [hl]
.still:
    and 4
    rrca
    rrca                        ; 0 or 1
    ld b, a
    ld a, c
    add a, a
    ld e, a
    ld hl, BandSpots
    add hl, de
    ld a, [hl+]
    sub b
    sub b                       ; jumps up 2 px
    ld b, a
    ld a, [hl]
    ld e, c
    ld c, a
    ld d, 0
    ld hl, BandPalOf
    add hl, de
    ld a, [hl]
    ld hl, BandTilesOf
    add hl, de
    ld d, [hl]
    ld e, a
    pop hl
    ld a, 4
    ld [wObjCols], a
    ld a, 2
    ld [wObjRows], a
    call ObjPic
    pop bc
    inc c
    ld a, c
    cp 4
    jr nz, .inst
    ; the notes
    ld c, 0
.note:
    push hl
    ld hl, gUbNT
    ld e, c
    ld d, 0
    add hl, de
    ld a, [hl]
    and a
    jr z, .none
    dec [hl]
    ld hl, gUbNY
    add hl, de
    dec [hl]
    ld b, [hl]
    ld hl, gUbNX
    add hl, de
    ld a, [wFrame]
    add a, c
    add a, a
    and 31
    ld e, a
    ld d, 0
    push hl
    ld hl, WobbleTab
    srl e
    add hl, de
    ld a, [hl]
    pop hl
    add a, [hl]
    pop hl
    push af
    ld a, b
    add a, 16
    ld [hl+], a
    pop af
    add a, 8
    ld [hl+], a
    ld a, T_UB_NOTE
    ld [hl+], a
    ld a, 5
    ld [hl+], a
    jr .next
.none:
    pop hl
.next:
    inc c
    ld a, c
    cp UB_NOTES
    jr nz, .note
    ld a, 104
    ld [wHintX], a
    ld a, 26
    ld [wHintY], a
    jp HideFrom
