; garden.asm - Garden Grow: water four flower pots until they all bloom.
;
; Left/Right moves the watering can along the pots, A (or B) waters the one
; it's over: drops fall, then the plant grows a stage (seed, sprout, leaves,
; bud, flower). Each pot's flower colour is a surprise each round. Watering a
; flower that's already out makes it giggle; after a few of those the can
; moves on by itself to a pot that still needs water.

DEF GG_POTS     EQU 4
DEF GG_BLOOM    EQU 4           ; the last stage
DEF GG_WATER_T  EQU 30
DEF GG_CAN_Y    EQU 24
DEF GG_HOP      EQU 3

; ---- variables in wGame ----
DEF gGgSel      EQU wGame + 0
DEF gGgStage    EQU wGame + 1   ; 4
DEF gGgWater    EQU wGame + 5   ; > 0: drops falling (frames left)
DEF gGgBloom    EQU wGame + 6
DEF gGgHits     EQU wGame + 7
DEF gGgDoneT    EQU wGame + 8
DEF gGgCanX     EQU wGame + 9

GardenGrow:
    jp GardenEnter
    jp GardenUpdate
    db STK_FIRST_GARDEN, STK_COUNT_GARDEN
    db GAME_GARDEN
    ret
    nop
    nop

GardenEnter:
    ld hl, $8000
    ld de, GardenTiles
    ld bc, GardenTilesEnd - GardenTiles
    call LoadTiles
    ld hl, MAP0
    ld de, GardenMap
    ld b, 18
    ld c, 20
    call LoadMap
    ld de, GardenBgPals
    xor a
    ld b, 8
    call SetPals
    ld de, GardenObjPals
    ld a, 8 + 3
    ld b, 2
    call SetPals
    ld hl, wGame
    ld b, 12
    xor a
.clr:
    ld [hl+], a
    dec b
    jr nz, .clr
    ld [wBurstT], a
    ; a surprise colour for each flower
    ld c, 0
.col:
    push bc
    ld e, 6
    call RandBelow
    add a, a
    ld e, a
    ld d, 0
    ld hl, GardenFlowerCols
    add hl, de
    ld a, c
    inc a
    add a, a
    add a, a
    add a, a
    add a, 2                    ; palette c+1, colour 1
    ld e, a
    push hl
    ld hl, wPalTarget
    add hl, de
    pop de
    ld a, [de]
    ld [hl+], a
    inc de
    ld a, [de]
    ld [hl], a
    pop bc
    inc c
    ld a, c
    cp GG_POTS
    jr nz, .col
    call GardenCanTarget
    ld [gGgCanX], a
    ld a, GG_POTS
    call DotsInit
    ld hl, TuneGardenGrow
    jp MusicPlay

; A = the can's x over the chosen pot.
GardenCanTarget:
    ld a, [gGgSel]
    ld e, a
    ld d, 0
    ld hl, GardenPotCols
    add hl, de
    ld a, [hl]
    add a, a
    add a, a
    add a, a
    add a, 12
    ret

GardenUpdate:
    ; the can glides to its pot
    call GardenCanTarget
    ld b, a
    ld a, [gGgCanX]
    cp b
    jr z, .there
    jr c, .r
    sub 4
    jr .set
.r:
    add a, 4
.set:
    ld [gGgCanX], a
.there:
    ld a, [gGgDoneT]
    and a
    jr z, .play
    dec a
    ld [gGgDoneT], a
    jr nz, .draw
    ld a, 1
    ld [wGameDone], a
    jr .draw
.play:
    ld a, [gGgWater]
    and a
    jr z, .input
    dec a
    ld [gGgWater], a
    call z, GardenGrowIt
    ld a, [wJoyPressed]
    and a
    jr z, .draw
    ld hl, SfxClick
    call SfxPlay
    jr .draw
.input:
    ld a, [wJoyPressed]
    ld b, a
    and %00110000
    jr z, .a
    ld a, [gGgSel]
    bit 4, b
    jr z, .left
    inc a
    cp GG_POTS
    jr c, .move
    xor a
    jr .move
.left:
    and a
    jr nz, .l2
    ld a, GG_POTS
.l2:
    dec a
.move:
    ld [gGgSel], a
    xor a
    ld [gGgHits], a
    ld hl, SfxTurn
    call SfxPlay
    jr .draw
.a:
    ld a, b
    and PAD_A
    jr z, .draw
    call GardenStageHL
    ld a, [hl]
    cp GG_BLOOM
    jr nc, .giggle
    ld a, GG_WATER_T
    ld [gGgWater], a
    ld hl, SfxWater
    call SfxPlay
    jr .draw
.giggle:
    ld hl, SfxTwinkle
    call SfxPlay
    call GardenFlowerYX
    call Burst
    ld hl, gGgHits
    inc [hl]
    ld a, [hl]
    cp GG_HOP
    call nc, GardenHop
.draw:
    jp GardenDraw

; HL = the chosen pot's stage.
GardenStageHL:
    ld a, [gGgSel]
    ld e, a
    ld d, 0
    ld hl, gGgStage
    add hl, de
    ret

; B, C = the middle of the chosen pot's flower (screen).
GardenFlowerYX:
    call GardenCanTarget
    add a, 4
    ld c, a
    ld b, 58
    ret

; The water has soaked in: the plant grows a stage.
GardenGrowIt:
    call GardenStageHL
    inc [hl]
    ld a, [hl]
    ld b, a
    ; its new picture: a 4x4 job at the pot's card
    swap a
    add a, T_GG_STAGE0
    ld d, a
    ld hl, wJobTiles
    ld c, 16
.t:
    ld a, d
    ld [hl+], a
    inc d
    dec c
    jr nz, .t
    ld a, [gGgSel]
    inc a
    ld c, 16
.at:
    ld [hl+], a
    dec c
    jr nz, .at
    ld a, [gGgSel]
    ld e, a
    ld d, 0
    ld hl, GardenPotCols
    add hl, de
    ld a, [hl]
    add a, LOW(MAP0 + 32 * 6)
    ld [wJobDst], a
    ld a, HIGH(MAP0 + 32 * 6)
    ld [wJobDst + 1], a
    ld a, 4
    ld [wJobW], a
    ld [wJobH], a
    ld a, 1
    ld [wJobOn], a
    ; a note that climbs as it grows
    ld a, b
    add a, a
    add a, 2
    ld e, a
    ld d, 0
    ld hl, PopScale
    add hl, de
    ld a, [hl]
    push bc
    call SfxNote
    pop bc
    ld a, b
    cp GG_BLOOM
    ret nz
    ; it bloomed
    call GardenFlowerYX
    call Burst
    ld a, [gGgBloom]
    ld e, a
    inc a
    ld [gGgBloom], a
    call DotFill
    xor a
    ld [gGgHits], a
    ld a, [gGgBloom]
    cp GG_POTS
    ret nz
    ld a, 110
    ld [gGgDoneT], a
    ret

; Move the can to the next pot that hasn't bloomed.
GardenHop:
    ld a, [gGgBloom]
    cp GG_POTS
    ret z
    ld a, [gGgSel]
.next:
    inc a
    cp GG_POTS
    jr c, .ok
    xor a
.ok:
    ld e, a
    ld d, 0
    ld hl, gGgStage
    add hl, de
    ld b, a
    ld a, [hl]
    cp GG_BLOOM
    ld a, b
    jr nc, .next
    ld [gGgSel], a
    xor a
    ld [gGgHits], a
    ret

GardenDraw:
    ld hl, ShadowOAM
    ld a, [gGgDoneT]
    and a
    jr nz, .hint
    ld b, GG_CAN_Y
    ld a, [gGgWater]
    and a
    jr z, .upright
    ld b, GG_CAN_Y + 2          ; tipped a little while pouring
.upright:
    ld a, [gGgCanX]
    ld c, a
    ld d, T_GG_CAN
    ld e, 3
    call Obj16
    ld a, [gGgWater]
    and a
    jr z, .hint
    ; drops: they fall from the spout
    cpl
    add a, GG_WATER_T + 1       ; 0 .. GG_WATER_T
    add a, a
    add a, GG_CAN_Y + 6
    add a, 16
    ld [hl+], a
    ld a, [gGgCanX]
    add a, 8 - 2
    ld [hl+], a
    ld a, T_GG_DROP
    ld [hl+], a
    ld a, 4
    ld [hl+], a
.hint:
    ld a, [gGgCanX]
    add a, 18
    ld [wHintX], a
    ld a, GG_CAN_Y
    ld [wHintY], a
    jp HideFrom
