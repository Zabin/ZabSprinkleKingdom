; bath.asm - Unicorn Bath: scrub the mud off the unicorn.
;
; The sponge goes to a mud spot; any button (d-pad wiggles or A) scrubs it:
; bubbles fly, and every few scrubs the spot gets smaller until it's gone.
; Then the sponge moves to the next spot. Every press counts, so there's
; nothing to get wrong. Level 1-3: 5, 6 or 8 spots.

DEF BA_SCRUBS   EQU 2           ; scrubs per mud stage (3 stages)

; ---- variables in wGame ----
DEF gBaN        EQU wGame + 0   ; spots this round
DEF gBaCur      EQU wGame + 1   ; the spot being scrubbed
DEF gBaStage    EQU wGame + 2   ; its stage (0 big .. 2 small, 3 gone)
DEF gBaRub      EQU wGame + 3   ; scrubs on this stage
DEF gBaX        EQU wGame + 4   ; the sponge
DEF gBaY        EQU wGame + 5
DEF gBaDoneT    EQU wGame + 6
DEF gBaWig      EQU wGame + 7
DEF gBaBubT     EQU wGame + 8   ; bubbles rising (frames left)

UnicornBath:
    jp BathEnter
    jp BathUpdate
    db STK_FIRST_BATH, STK_COUNT_BATH
    db GAME_BATH
    ret
    nop
    nop

BathEnter:
    ld hl, $8000
    ld de, BathTiles
    ld bc, BathTilesEnd - BathTiles
    call LoadTiles
    ld hl, MAP0
    ld de, BathMap
    ld b, 18
    ld c, 20
    call LoadMap
    ld de, BathBgPals
    xor a
    ld b, 3
    call SetPals
    ld de, BathObjPals
    ld a, 8 + 3
    ld b, 3
    call SetPals
    ld hl, wGame
    ld b, 10
    xor a
.clr:
    ld [hl+], a
    dec b
    jr nz, .clr
    ld [wBurstT], a
    ld a, [wLevel]
    cp 3
    ld a, 8
    jr z, .n
    ld a, [wLevel]
    add a, 4                    ; 5, 6
.n:
    ld [gBaN], a
    call DotsInit
    call BathSpotYX
    ld a, b
    ld [gBaY], a
    ld a, c
    ld [gBaX], a
    ld hl, TuneUnicornBath
    jp MusicPlay

; B, C = the current spot (screen, top left).
BathSpotYX:
    ld a, [gBaCur]
    add a, a
    ld e, a
    ld d, 0
    ld hl, BathSpots
    add hl, de
    ld b, [hl]
    inc hl
    ld c, [hl]
    ret

BathUpdate:
    ; the sponge glides to its spot
    call BathSpotYX
    ld hl, gBaY
    ld a, b
    call .toward
    ld hl, gBaX
    ld a, c
    call .toward
    ld a, [gBaBubT]
    and a
    jr z, .nb
    dec a
    ld [gBaBubT], a
.nb:
    ld a, [gBaWig]
    and a
    jr z, .nw
    dec a
    ld [gBaWig], a
.nw:
    ld a, [gBaDoneT]
    and a
    jr z, .play
    dec a
    ld [gBaDoneT], a
    jp nz, BathDraw
    ld a, 1
    ld [wGameDone], a
    jp BathDraw
.play:
    ld a, [wJoyPressed]
    and a
    jp z, BathDraw
    ; a scrub
    ld a, 10
    ld [gBaWig], a
    ld a, 20
    ld [gBaBubT], a
    ld a, [gBaRub]
    and 1
    ld hl, SfxScrub
    jr z, .s
    ld hl, SfxScrub2
.s:
    call SfxPlay
    ld hl, gBaRub
    inc [hl]
    ld a, [hl]
    cp BA_SCRUBS
    jp c, BathDraw
    ld [hl], 0
    ld hl, gBaStage
    inc [hl]
    ld a, [hl]
    cp 3
    jp c, BathDraw
    ; this spot is clean
    call BathSpotYX
    ld a, b
    add a, 8
    ld b, a
    ld a, c
    add a, 8
    ld c, a
    call Burst
    ld a, [gBaCur]
    ld e, a
    add a, 4
    ld d, 0
    push de
    ld e, a
    ld hl, PopScale
    add hl, de
    ld a, [hl]
    call SfxNote
    pop de
    call DotFill
    xor a
    ld [gBaStage], a
    ld hl, gBaCur
    inc [hl]
    ld a, [gBaN]
    cp [hl]
    jp nz, BathDraw
    dec [hl]                    ; (stays on the last, which is now clean)
    ld a, 3
    ld [gBaStage], a
    ld a, 120
    ld [gBaDoneT], a
    ld hl, SfxTwinkle
    call SfxPlay
    jp BathDraw
; Move [HL] up to 4 px toward A.
.toward:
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

BathDraw:
    ld hl, ShadowOAM
    ; the sponge on top, wiggling while it scrubs
    ld a, [gBaDoneT]
    and a
    jr nz, .mud
    ld a, [gBaWig]
    and 4
    rrca
    ld e, a                     ; 0 / 2
    ld a, [gBaY]
    sub 4
    ld b, a
    ld a, [gBaX]
    add a, e
    sub 1
    ld c, a
    ld d, T_UB_SPONGE
    ld e, 4
    call Obj16
    ; bubbles while scrubbing
    ld a, [gBaBubT]
    and a
    jr z, .mud
    ld c, a
    ld a, [gBaY]
    sub 12
    add a, c
    add a, 16
    ld [hl+], a
    ld a, [gBaX]
    add a, 8 + 14
    ld [hl+], a
    ld a, T_UB_BUBBLE
    ld [hl+], a
    ld a, 5
    ld [hl+], a
    ld a, [gBaY]
    sub 16
    add a, c
    add a, c
    add a, 16
    ld [hl+], a
    ld a, [gBaX]
    add a, 8 - 6
    ld [hl+], a
    ld a, T_UB_BUBBLE
    ld [hl+], a
    ld a, 5
    ld [hl+], a
.mud:
    ; the spots not yet clean: the current one at its stage, the rest big
    ld a, [gBaCur]
    ld c, a
.spot:
    ld a, [gBaN]
    cp c
    jr z, .hint
    push bc
    ld a, [gBaCur]
    cp c
    ld a, 0
    jr nz, .st
    ld a, [gBaStage]
    cp 3
    jr nc, .skip
.st:
    add a, a
    add a, a
    add a, T_UB_MUD
    ld d, a
    push de
    ld a, c
    add a, a
    ld e, a
    ld d, 0
    push hl
    ld hl, BathSpots
    add hl, de
    ld b, [hl]
    inc hl
    ld c, [hl]
    pop hl
    pop de
    ld e, 3
    call Obj16
.skip:
    pop bc
    inc c
    jr .spot
.hint:
    ld a, [gBaX]
    add a, 18
    ld [wHintX], a
    ld a, [gBaY]
    ld [wHintY], a
    jp HideFrom
