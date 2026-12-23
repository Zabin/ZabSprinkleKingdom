; stars.asm - Star Connect: join the stars and they make a picture.
;
; The stars of a picture are dim; the next one to reach twinkles. A (or B)
; shoots a line of light to it: the line is already drawn in the background,
; in its own palette, and only turns from night-blue to gold. When the last
; line closes the shape, the round's next picture comes (2, 2 or 3 a round).

DEF SC_CHEER_T  EQU 110

; ---- variables in wGame ----
DEF gScPic      EQU wGame + 0
DEF gScN        EQU wGame + 1   ; lines (and stars) in this picture
DEF gScSeg      EQU wGame + 2   ; lines drawn so far
DEF gScTimer    EQU wGame + 3   ; > 0: picture done, cheering
DEF gScLeft     EQU wGame + 4   ; pictures still to come after this one
DEF gScPts      EQU wGame + 5   ; 2: the stars (y, x each)
DEF gScLast     EQU wGame + 7
DEF gScTrav     EQU wGame + 8   ; > 0: a spark is flying to the next star (frames left)
DEF gScPath     EQU wGame + 9   ; 2: 8 points along each line
DEF SC_TRAV_T   EQU 32

StarConnect:
    jp StarEnter
    jp StarUpdate
    db STK_FIRST_STARS, STK_COUNT_STARS
    db GAME_STARS
    ret
    nop
    nop

StarEnter:
    ld a, [wLevel]              ; pictures in a round: 3, 3, 4 (2 was under 30 s)
    dec a
    srl a
    add a, 2
    ld [gScLeft], a
    ld a, $FF
    ld [gScLast], a
    xor a
    ld [wBurstT], a
    ld de, StarObjPals
    ld a, 8 + 3
    ld b, 2
    call SetPals
    ld hl, TuneStarConnect
    call MusicPlay
    ; fall through

; A new picture (LCD off).
StarNewPicture:
    ld hl, $8000 + 16 * T_SC_STAR
    ld de, StarObjTiles
    ld bc, StarObjTilesEnd - StarObjTiles
    call MemCopy
.pick:
    ld e, 4
    call RandBelow
    ld b, a
    ld a, [gScLast]
    cp b
    jr z, .pick
    ld a, b
    ld [gScLast], a
    ld [gScPic], a
    add a, a
    ld e, a
    ld d, 0
    ld hl, StarPaths
    add hl, de
    ld a, [hl+]
    ld [gScPath], a
    ld a, [hl]
    ld [gScPath + 1], a
    ld a, b
    ld e, a
    ld hl, StarSegs
    add hl, de
    ld a, [hl]
    ld [gScN], a
    ld a, b
    add a, a
    add a, a
    add a, a
    ld e, a
    ld hl, StarPics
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
    ld [gScPts], a
    ld a, [hl]
    ld [gScPts + 1], a
    ld hl, MAP0
    ld b, 18
    ld c, 20
    call LoadMap
    ld de, StarBgPals
    xor a
    ld b, 8
    call SetPals
    xor a
    ld [gScSeg], a
    ld [gScTimer], a
    ld [gScTrav], a
    ld a, [gScN]
    jp DotsInit

StarUpdate:
    ld a, [gScTimer]
    and a
    jp nz, .cheer
    ld a, [gScTrav]
    and a
    jr z, .ready
    ld a, [wJoyPressed]         ; a spark is on its way: presses just click
    and PAD_A
    jr z, .fly
    ld hl, SfxClick
    call SfxPlay
.fly:
    ld hl, gScTrav
    dec [hl]
    jp nz, StarDraw
    jr .arrive
.ready:
    ld a, [wJoyPressed]
    and PAD_A
    jp z, StarDraw
    ld a, SC_TRAV_T
    ld [gScTrav], a
    ld hl, SfxZap
    call SfxPlay
    jp StarDraw
.arrive:
    ; a line of light to the next star
    ld a, [gScSeg]
    ld c, a
    inc a
    ld [gScSeg], a
    add a, a
    add a, a
    add a, a
    add a, 2
    ld e, a
    ld d, 0
    ld hl, wPalTarget
    add hl, de                  ; palette seg+1, colour 1
    ld a, [StarGlow]
    ld [hl+], a
    ld a, [StarGlow + 1]
    ld [hl+], a
    ld a, [StarGlow]
    ld [hl+], a
    ld a, [StarGlow + 1]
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
    ld a, [gScSeg]
    ld b, a
    ld a, [gScN]
    cp b
    ld a, b
    jr nz, .at
    xor a                       ; the last line comes home to the first star
.at:
    call StarYX
    ld a, b
    add a, 4
    ld b, a
    ld a, c
    add a, 4
    ld c, a
    call Burst
    ld a, [gScSeg]
    ld b, a
    ld a, [gScN]
    cp b
    jp nz, StarDraw
    ld a, SC_CHEER_T            ; the picture is done
    ld [gScTimer], a
    ld hl, SfxTwinkle
    call SfxPlay
    jr StarDraw
.cheer:
    ld a, [wJoyPressed]
    and PAD_A
    jr z, .t
    ld hl, SfxClick
    call SfxPlay
.t:
    ld hl, gScTimer
    dec [hl]
    jr nz, StarDraw
    ld a, [gScLeft]
    and a
    jr nz, .another
    ld a, 1
    ld [wGameDone], a
    jr StarDraw
.another:
    dec a
    ld [gScLeft], a
    call LcdOff
    call StarNewPicture
    ld hl, SfxOpen
    call SfxPlay
    ld a, LCDC_ON
    ldh [rLCDC], a
    ; fall through

StarDraw:
    ld hl, ShadowOAM
    ld c, 0
.star:
    push bc
    push hl
    ld a, c
    call StarYX                 ; B = y, C = x
    pop hl
    pop de                      ; E = star number
    push de
    ld a, [gScSeg]
    cp e
    jr nc, .lit                 ; reached already
    ; not yet: the next one twinkles
    inc a
    cp e
    ld d, T_SC_STAR
    ld a, 3
    jr nz, .put
    ld d, T_SC_BIG
    ld a, [wFrame]
    and 16
    ld a, 3
    jr z, .put
    inc a
    jr .put
.lit:
    ld d, T_SC_BIG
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
    ld a, [gScN]
    cp c
    jr nz, .star
    ; the spark in flight
    ld a, [gScTrav]
    and a
    jr z, .nospark
    cpl
    add a, SC_TRAV_T + 1        ; frames flown, 0-31
    and %00011100
    rrca                        ; point (0-7) * 2
    ld c, a
    ld a, [gScSeg]
    add a, a
    add a, a
    add a, a
    add a, a
    add a, c
    ld e, a
    ld d, 0
    push hl
    ld a, [gScPath]
    ld l, a
    ld a, [gScPath + 1]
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
    ld a, T_SC_BIG
    ld [hl+], a
    ld a, 4
    ld [hl+], a
.nospark:
    ; the hint: by the next star
    ld a, [gScSeg]
    ld b, a
    ld a, [gScN]
    cp b
    jr z, .end
    ld a, b
    inc a
    push hl
    call StarYX
    pop hl
    ld a, b
    sub 18
    ld [wHintY], a
    ld a, c
    ld [wHintX], a
.end:
    jp HideFrom

; Star A of this picture: B = y, C = x (screen, top left of its 8x8). Wraps at N.
StarYX:
    ld b, a
    ld a, [gScN]
    ld c, a
    ld a, b
    cp c
    jr c, .ok
    sub c
.ok:
    add a, a
    ld e, a
    ld d, 0
    ld a, [gScPts]
    ld l, a
    ld a, [gScPts + 1]
    ld h, a
    add hl, de
    ld b, [hl]
    inc hl
    ld c, [hl]
    ret
