; hunt.asm - Shape Hunt: find every shape like the one in the corner.
;
; Things are hidden round the castle wall. The d-pad hops the magnifying glass
; from one to the next (Right/Down on, Left/Up back); A (or B) checks it. The
; right shape gets a heart and a dot; another shape gets a soft boing and the
; glass moves on by itself, so pressing only A still finds them all.

; ---- variables in wGame ----
DEF gShSel      EQU wGame + 0
DEF gShTarget   EQU wGame + 1
DEF gShN        EQU wGame + 2
DEF gShGoal     EQU wGame + 3
DEF gShFound    EQU wGame + 4
DEF gShDoneT    EQU wGame + 5
DEF gShLeft     EQU wGame + 47  ; walls still to search after this one (kept by HuntNewLayout)
DEF gShMask     EQU wGame + 8   ; 2: which things were found
DEF gShX        EQU wGame + 10
DEF gShY        EQU wGame + 11
DEF gShWig      EQU wGame + 12
DEF gShKinds    EQU wGame + 16  ; 10 each: kind, y, x of every thing
DEF gShYs       EQU wGame + 26
DEF gShXs       EQU wGame + 36

ShapeHunt:
    jp HuntEnter
    jp HuntUpdate
    db STK_FIRST_HUNT, STK_COUNT_HUNT
    db GAME_HUNT
    ret
    nop
    nop

HuntEnter:
    ld hl, $8000
    ld de, HuntTiles
    ld bc, HuntTilesEnd - HuntTiles
    call LoadTiles
    xor a
    ld [wBurstT], a
    ld a, 1                     ; two walls a round
    ld [gShLeft], a
    ld hl, TuneShapeHunt
    call MusicPlay
    ; fall through

; A new wall to search (LCD off).
HuntNewLayout:
    ld hl, wGame
    ld b, 46
    xor a
.clr:
    ld [hl+], a
    dec b
    jr nz, .clr
    ; a layout: random, not the last one
    ld a, [wHuntLast]
    ld b, a
.pick:
    ld e, 8
    call RandBelow
    cp b
    jr z, .pick
    ld [wHuntLast], a
    add a, a
    ld e, a
    ld d, 0
    ld hl, HuntLayouts
    add hl, de
    ld a, [hl+]
    ld h, [hl]
    ld l, a
    ld a, [hl+]
    ld [gShTarget], a
    ld a, [hl+]
    ld [gShN], a
    ld a, [hl+]
    ld [gShGoal], a
    ld c, 0
.thing:
    ld e, c
    ld d, 0
    push hl
    ld hl, gShYs
    add hl, de
    ld b, h
    ld a, l
    pop hl
    push de
    ld e, a
    ld d, b
    ld a, [hl+]
    ld [de], a                  ; y
    ld a, e
    add a, 10
    ld e, a
    ld a, [hl+]
    ld [de], a                  ; x
    ld a, e
    sub 20
    ld e, a
    ld a, [hl+]
    ld [de], a                  ; kind
    pop de
    inc c
    ld a, [gShN]
    cp c
    jr nz, .thing
    ld d, h
    ld e, l
    ld hl, MAP0
    ld b, 18
    ld c, 20
    call LoadMap
    ld de, HuntBgPals
    xor a
    ld b, 7
    call SetPals
    ld de, HuntObjPals
    ld a, 8 + 3
    ld b, 2
    call SetPals
    call HuntSpot
    ld a, b
    ld [gShY], a
    ld a, c
    ld [gShX], a
    ld a, [gShGoal]
    jp DotsInit

; B, C = where the glass sits on the chosen thing (screen).
HuntSpot:
    ld a, [gShSel]
    ld e, a
    ld d, 0
    ld hl, gShYs
    add hl, de
    ld b, [hl]
    ld hl, gShXs
    add hl, de
    ld c, [hl]
    ret

; Z if thing A has been found.
HuntIsFound:
    ld b, a
    ld a, [gShMask]
    ld l, a
    ld a, [gShMask + 1]
    ld h, a
    inc b
.sh:
    dec b
    jr z, .got
    srl h
    rr l
    jr .sh
.got:
    ld a, l
    cpl
    and 1                       ; Z: found
    ret

HuntUpdate:
    call HuntSpot
    ld hl, gShY
    ld a, b
    call HuntToward
    ld hl, gShX
    ld a, c
    call HuntToward
    ld a, [gShWig]
    and a
    jr z, .nw
    dec a
    ld [gShWig], a
.nw:
    ld a, [gShDoneT]
    and a
    jr z, .play
    dec a
    ld [gShDoneT], a
    jp nz, HuntDraw
    ld a, [gShLeft]
    and a
    jr nz, .another
    ld a, 1
    ld [wGameDone], a
    jp HuntDraw
.another:
    dec a
    ld [gShLeft], a
    call LcdOff
    call HuntNewLayout
    ld hl, SfxOpen
    call SfxPlay
    ld a, LCDC_ON
    ldh [rLCDC], a
    jp HuntDraw
.play:
    ld a, [wJoyPressed]
    ld b, a
    and %11110000
    jr z, .a
    ld a, b
    and %10010000               ; right or down: on
    jr z, .back
    call HuntNext
    jr .moved
.back:
    ld a, [gShSel]
    and a
    jr nz, .b2
    ld a, [gShN]
.b2:
    dec a
    ld [gShSel], a
.moved:
    ld hl, SfxTurn
    call SfxPlay
    jp HuntDraw
.a:
    ld a, b
    and PAD_A
    jp z, HuntDraw
    ld a, [gShSel]
    call HuntIsFound
    jr nz, .new
    ld hl, SfxTwinkle           ; found already: a happy twinkle, and on it goes
    call SfxPlay
    call HuntNext
    jp HuntDraw
.new:
    ld a, [gShSel]
    ld e, a
    ld d, 0
    ld hl, gShKinds
    add hl, de
    ld a, [gShTarget]
    cp [hl]
    jr z, .yes
    ; not this one: boing, and the glass moves on
    ld a, 12
    ld [gShWig], a
    ld hl, SfxBoing
    call SfxPlay
    call HuntNext
    jp HuntDraw
.yes:
    ; mark it found
    ld a, [gShSel]
    ld b, a
    ld hl, 1
    inc b
.m:
    dec b
    jr z, .mk
    add hl, hl
    jr .m
.mk:
    ld a, [gShMask]
    or l
    ld [gShMask], a
    ld a, [gShMask + 1]
    or h
    ld [gShMask + 1], a
    ld a, [gShFound]
    ld e, a
    inc a
    ld [gShFound], a
    push de
    add a, 4
    ld e, a
    ld d, 0
    ld hl, PopScale
    add hl, de
    ld a, [hl]
    call SfxNote
    pop de
    call DotFill
    call HuntSpot
    ld a, b
    add a, 8
    ld b, a
    ld a, c
    add a, 8
    ld c, a
    call Burst
    ld a, [gShFound]
    ld b, a
    ld a, [gShGoal]
    cp b
    jp nz, HuntDraw
    ld a, 100
    ld [gShDoneT], a
    jp HuntDraw

HuntNext:
    ld a, [gShN]
    ld b, a
    ld a, [gShSel]
    inc a
    cp b
    jr c, .ok
    xor a
.ok:
    ld [gShSel], a
    ret

; Move [HL] up to 4 px toward A.
HuntToward:
    sub [hl]
    ret z
    jr c, .neg
    cp 4
    jr c, .add
    ld a, 4
.add:
    add a, [hl]
    ld [hl], a
    ret
.neg:
    cpl
    inc a
    cp 4
    jr c, .sub
    ld a, 4
.sub:
    ld b, a
    ld a, [hl]
    sub b
    ld [hl], a
    ret

HuntDraw:
    ld hl, ShadowOAM
    ; the shape to find, in the corner
    ld a, [gShTarget]
    add a, a
    add a, a
    add a, T_SH_KINDS
    ld d, a
    ld b, 2
    ld c, 2
    ld e, 4
    call Obj16
    ; the glass
    ld a, [gShDoneT]
    and a
    jr nz, .found
    ld a, [gShWig]
    and 4
    rrca
    ld e, a
    ld a, [gShY]
    add a, 4
    ld b, a
    ld a, [gShX]
    add a, 4
    add a, e
    ld c, a
    ld d, T_SH_GLASS
    ld e, 3
    call Obj16
.found:
    ; a heart by each thing found
    ld c, 0
.f:
    push bc
    push hl
    ld a, c
    call HuntIsFound
    pop hl
    pop bc
    jr nz, .nf
    push bc
    ld e, c
    ld d, 0
    push hl
    ld hl, gShYs
    add hl, de
    ld b, [hl]
    ld hl, gShXs
    add hl, de
    ld a, [hl]
    pop hl
    add a, 12 + 8
    ld e, a
    ld a, b
    sub 6
    add a, 16
    ld [hl+], a
    ld a, e
    ld [hl+], a
    ld a, T_HEART
    ld [hl+], a
    ld a, OAM_BANK1 | 6
    ld [hl+], a
    pop bc
.nf:
    inc c
    ld a, [gShN]
    cp c
    jr nz, .f
    ld a, [gShX]
    add a, 18
    ld [wHintX], a
    ld a, [gShY]
    ld [wHintY], a
    jp HideFrom
