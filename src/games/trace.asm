; trace.asm - Letter Trace: draw a big letter, stroke by stroke (from Star Connect).
;
; Stars mark the letter's corners; an arrow shows which way the next line
; goes. Pressing that way sends a spark along it and the line lights up (each
; line is drawn in the background in its own palette, night-blue until then).
; Three presses another way and it draws anyway, with a soft boing for each,
; so nobody gets stuck. 3, 4 or 4 letters a round.

DEF LT_CHEER_T  EQU 110

; ---- variables in wGame ----
DEF gLtPic      EQU wGame + 0
DEF gLtN        EQU wGame + 1   ; lines (and stars) in this picture
DEF gLtSeg      EQU wGame + 2   ; lines drawn so far
DEF gLtTimer    EQU wGame + 3   ; > 0: picture done, cheering
DEF gLtLeft     EQU wGame + 4   ; pictures still to come after this one
DEF gLtPts      EQU wGame + 5   ; 2: the stars (y, x each)
DEF gLtLast     EQU wGame + 7
DEF gLtTrav     EQU wGame + 8   ; > 0: a spark is flying to the next star (frames left)
DEF gLtPath     EQU wGame + 9   ; 2: 8 points along each line
DEF gLtWant     EQU wGame + 11  ; the way the next line goes (0 up, 1 right, 2 down, 3 left)
DEF gLtDirs     EQU wGame + 12  ; 2: each line's way
DEF gLtMiss     EQU wGame + 14  ; presses another way
DEF LT_TRAV_T   EQU 32

LetterTrace:
    jp TraceEnter
    jp TraceUpdate
    db STK_FIRST_TRACE, STK_COUNT_TRACE
    db GAME_TRACE
    ret
    nop
    nop

TraceEnter:
    ld a, [wLevel]              ; letters in a round: 3, 4, 4
    srl a
    add a, 2
    ld [gLtLeft], a
    ld a, $FF
    ld [gLtLast], a
    xor a
    ld [wBurstT], a
    ld de, TraceObjPals
    ld a, 8 + 3
    ld b, 2
    call SetPals
    ld hl, TuneLetterTrace
    call MusicPlay
    ; fall through

; A new picture (LCD off).
TraceNewPicture:
    ld hl, $8000 + 16 * T_LT_STAR
    ld de, TraceObjTiles
    ld bc, TraceObjTilesEnd - TraceObjTiles
    call MemCopy
.pick:
    ld e, 8
    call RandBelow
    ld b, a
    ld a, [gLtLast]
    cp b
    jr z, .pick
    ld a, b
    ld [gLtLast], a
    ld [gLtPic], a
    add a, a
    ld e, a
    ld d, 0
    ld hl, TracePaths
    add hl, de
    ld a, [hl+]
    ld [gLtPath], a
    ld a, [hl]
    ld [gLtPath + 1], a
    ld hl, TraceDirTab
    add hl, de
    ld a, [hl+]
    ld [gLtDirs], a
    ld a, [hl]
    ld [gLtDirs + 1], a
    ld a, b
    ld e, a
    ld hl, TraceSegs
    add hl, de
    ld a, [hl]
    ld [gLtN], a
    ld a, b
    add a, a
    add a, a
    add a, a
    ld e, a
    ld hl, TracePics
    add hl, de
    ld e, [hl]                  ; tiles
    inc hl
    ld d, [hl]
    inc hl
    ld c, [hl]                  ; their size
    inc hl
    ld b, [hl]
    inc hl
    push hl
    ld hl, $8000
    call LoadTiles
    pop hl
    ld e, [hl]                  ; map
    inc hl
    ld d, [hl]
    inc hl
    ld a, [hl+]                 ; stars
    ld [gLtPts], a
    ld a, [hl]
    ld [gLtPts + 1], a
    ld hl, MAP0
    ld b, 18
    ld c, 20
    call LoadMap
    ld de, TraceBgPals
    xor a
    ld b, 8
    call SetPals
    xor a
    ld [gLtSeg], a
    ld [gLtTimer], a
    ld [gLtTrav], a
    call TraceWantNext
    ld a, [gLtN]
    jp DotsInit

; The next line's way into gLtWant.
TraceWantNext:
    xor a
    ld [gLtMiss], a
    ld a, [gLtDirs]
    ld l, a
    ld a, [gLtDirs + 1]
    ld h, a
    ld a, [gLtSeg]
    ld e, a
    ld d, 0
    add hl, de
    ld a, [hl]
    and 3                       ; (after the last line it reads past: harmless)
    ld [gLtWant], a
    ret

TraceUpdate:
    ld a, [gLtTimer]
    and a
    jp nz, .cheer
    ld a, [gLtTrav]
    and a
    jr z, .ready
    ld a, [wJoyPressed]         ; a spark is on its way: presses just click
    and PAD_A
    jr z, .fly
    ld hl, SfxClick
    call SfxPlay
.fly:
    ld hl, gLtTrav
    dec [hl]
    jp nz, TraceDraw
    jr .arrive
.ready:
    ld a, [wJoyPressed]
    and a
    jp z, TraceDraw
    ld b, a
    ld c, 0                     ; which way was pressed
    bit 6, b
    jr nz, .way
    inc c
    bit 4, b
    jr nz, .way
    inc c
    bit 7, b
    jr nz, .way
    inc c
    bit 5, b
    jr nz, .way
    inc c                       ; A or B: not a way
.way:
    ld a, [gLtWant]
    cp c
    jr z, .go
    ld hl, gLtMiss
    inc [hl]
    ld a, [hl]
    cp 3
    jr nc, .go                  ; after three, it draws anyway
    ld hl, SfxBoing
    call SfxPlay
    jp TraceDraw
.go:
    ld a, LT_TRAV_T
    ld [gLtTrav], a
    ld hl, SfxZap
    call SfxPlay
    jp TraceDraw
.arrive:
    ; a line of light to the next star
    ld a, [gLtSeg]
    ld c, a
    inc a
    ld [gLtSeg], a
    add a, a
    add a, a
    add a, a
    add a, 2
    ld e, a
    ld d, 0
    ld hl, wPalTarget
    add hl, de                  ; palette seg+1, colour 1
    ld a, [TraceGlow]
    ld [hl+], a
    ld a, [TraceGlow + 1]
    ld [hl+], a
    ld a, [TraceGlow]
    ld [hl+], a
    ld a, [TraceGlow + 1]
    ld [hl], a
    ld a, 1
    ld [wPalDirty], a
    ld e, c
    push bc
    call DotFill
    pop bc
    ld e, c
    ld d, 0
    ld hl, PopScale + 4
    add hl, de
    ld a, [hl]
    call SfxNote
    ; sparkles on the star just reached
    ld a, [gLtSeg]
    call TraceYX
    ld a, b
    add a, 4
    ld b, a
    ld a, c
    add a, 4
    ld c, a
    call Burst
    call TraceWantNext
    ld a, [gLtSeg]
    ld b, a
    ld a, [gLtN]
    cp b
    jp nz, TraceDraw
    ld a, LT_CHEER_T            ; the picture is done
    ld [gLtTimer], a
    ld hl, SfxTwinkle
    call SfxPlay
    jr TraceDraw
.cheer:
    ld a, [wJoyPressed]
    and PAD_A
    jr z, .t
    ld hl, SfxClick
    call SfxPlay
.t:
    ld hl, gLtTimer
    dec [hl]
    jr nz, TraceDraw
    ld a, [gLtLeft]
    and a
    jr nz, .another
    ld a, 1
    ld [wGameDone], a
    jr TraceDraw
.another:
    dec a
    ld [gLtLeft], a
    call LcdOff
    call TraceNewPicture
    ld hl, SfxOpen
    call SfxPlay
    ld a, LCDC_ON
    ldh [rLCDC], a
    ; fall through

TraceDraw:
    ld hl, ShadowOAM
    ld c, 0
.star:
    push bc
    push hl
    ld a, c
    call TraceYX                 ; B = y, C = x
    pop hl
    pop de                      ; E = star number
    push de
    ld a, [gLtSeg]
    cp e
    jr nc, .lit                 ; reached already
    ; not yet: the next one twinkles
    inc a
    cp e
    ld d, T_LT_STAR
    ld a, 3
    jr nz, .put
    ld d, T_LT_BIG
    ld a, [wFrame]
    and 16
    ld a, 3
    jr z, .put
    inc a
    jr .put
.lit:
    ld d, T_LT_BIG
    ld a, 4
.put:
    push af
    ld a, b
    add a, 16
    ld [hl+], a
    ld a, c
    add a, 8
    ld [hl+], a
    ld a, d
    ld [hl+], a
    pop af
    ld [hl+], a
    pop bc
    inc c
    ld a, [gLtN]
    inc a
    cp c
    jr nz, .star
    ; the spark in flight
    ld a, [gLtTrav]
    and a
    jr z, .nospark
    cpl
    add a, LT_TRAV_T + 1        ; frames flown, 0-31
    and %00011100
    rrca                        ; point (0-7) * 2
    ld c, a
    ld a, [gLtSeg]
    add a, a
    add a, a
    add a, a
    add a, a
    add a, c
    ld e, a
    ld d, 0
    push hl
    ld a, [gLtPath]
    ld l, a
    ld a, [gLtPath + 1]
    ld h, a
    add hl, de
    ld b, [hl]
    inc hl
    ld c, [hl]
    pop hl
    ld a, b
    add a, 16
    ld [hl+], a
    ld a, c
    add a, 8
    ld [hl+], a
    ld a, T_LT_BIG
    ld [hl+], a
    ld a, 4
    ld [hl+], a
.nospark:
    ; the arrow: by the star the next line starts from, pointing its way
    xor a
    ld [wHintX], a
    ld a, [gLtTimer]
    and a
    jr nz, .end
    ld a, [gLtTrav]
    and a
    jr nz, .end
    push hl
    ld a, [gLtSeg]
    call TraceYX
    pop hl
    ld a, [gLtWant]
    and a
    jr nz, .r
    ld a, b                     ; up
    sub 18
    ld b, a
    ld a, c
    sub 4
    ld c, a
    jr .put2
.r:
    cp 1
    jr nz, .d
    ld a, c
    add a, 10
    ld c, a
    ld a, b
    sub 4
    ld b, a
    jr .put2
.d:
    cp 2
    jr nz, .l
    ld a, b
    add a, 10
    ld b, a
    ld a, c
    sub 4
    ld c, a
    jr .put2
.l:
    ld a, c
    sub 18
    ld c, a
    ld a, b
    sub 4
    ld b, a
.put2:
    ld a, [wFrame]
    and 16
    jr z, .end
    ld a, [gLtWant]
    add a, a
    add a, a
    add a, T_LT_ARROWS
    ld d, a
    ld e, 4
    call Obj16
.end:
    jp HideFrom

; Star A of this picture: B = y, C = x (screen, top left of its 8x8). Wraps at N.
TraceYX:
    ld b, a
    ld a, [gLtN]
    inc a
    ld c, a
    ld a, b
    cp c
    jr c, .ok
    sub c
.ok:
    add a, a
    ld e, a
    ld d, 0
    ld a, [gLtPts]
    ld l, a
    ld a, [gLtPts + 1]
    ld h, a
    add hl, de
    ld b, [hl]
    inc hl
    ld c, [hl]
    ret
