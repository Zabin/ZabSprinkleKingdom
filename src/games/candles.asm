; candles.asm - Birthday Candles: put on as many candles as the sign's dots,
; then blow them out.
;
; A (or B) adds a candle, lit, with the next note up the scale. When the cake
; has as many as the sign, the flames dance until the next A, which blows
; them all out with a puff. There's no way to add too many: once the cake
; matches, A blows instead. Level 1-3: more cakes, bigger counts.

DEF BC_Y        EQU 70          ; top of the candles (screen)
DEF BC_GROW     EQU 8           ; a new candle rises out of the icing this far
DEF BC_CHEER_T  EQU 100
DEF BC_DONE_T   EQU 40

DEF BCS_ADD     EQU 0
DEF BCS_LIT     EQU 1
DEF BCS_CHEER   EQU 2
DEF BCS_DONE    EQU 3

; ---- variables in wGame ----
DEF gBcState    EQU wGame + 0
DEF gBcN        EQU wGame + 1
DEF gBcCount    EQU wGame + 2
DEF gBcGrow     EQU wGame + 3   ; the newest candle still rising (px left)
DEF gBcTimer    EQU wGame + 4
DEF gBcCakes    EQU wGame + 5
DEF gBcGoal     EQU wGame + 6
DEF gBcMin      EQU wGame + 7
DEF gBcRange    EQU wGame + 8
DEF gBcLast     EQU wGame + 9

BirthdayCandles:
    jp CandleEnter
    jp CandleUpdate
    db STK_FIRST_CANDLES, STK_COUNT_CANDLES
    db GAME_CANDLES
    ret
    nop
    nop

CandleEnter:
    ld hl, $8000
    ld de, CandleTiles
    ld bc, CandleTilesEnd - CandleTiles
    call LoadTiles
    ld hl, MAP0
    ld de, CandleMap
    ld b, 18
    ld c, 20
    call LoadMap
    ld de, CandleBgPals
    xor a
    ld b, 7
    call SetPals
    ld de, CandleObjPals
    ld a, 8 + 3
    ld b, 2
    call SetPals
    ld a, [wLevel]
    dec a
    ld e, a
    add a, a
    add a, e
    ld e, a
    ld d, 0
    ld hl, CandleLevels
    add hl, de
    ld a, [hl+]
    ld [gBcGoal], a
    ld a, [hl+]
    ld [gBcMin], a
    ld a, [hl]
    ld [gBcRange], a
    xor a
    ld [gBcState], a
    ld [gBcCakes], a
    ld [gBcCount], a
    ld [gBcGrow], a
    ld [wBurstT], a
    ld a, $FF
    ld [gBcLast], a
    ld a, [gBcGoal]
    call DotsInit
    call CandlePickN
    ld hl, MAP0 + 32 * 4 + 1
    call CandleSignD
    ld e, 2
    call PutCard
    ld hl, TuneBirthdayCandles
    jp MusicPlay

CandleLevels:                   ; cakes, smallest count, how many counts
    db 6, 1, 3
    db 7, 1, 5
    db 8, 2, 4

CandlePickN:
    ld a, [gBcRange]
    ld e, a
    call RandBelow
    ld b, a
    ld a, [gBcMin]
    add a, b
    ld b, a
    ld a, [gBcLast]
    cp b
    jr z, CandlePickN
    ld a, b
    ld [gBcN], a
    ld [gBcLast], a
    ret

CandleSignD:
    ld a, [gBcN]
    dec a
    swap a
    add a, T_BC_DOTS
    ld d, a
    ret

CandleUpdate:
    ld a, [gBcGrow]
    and a
    jr z, .grown
    dec a
    ld [gBcGrow], a
.grown:
    ld a, [gBcState]
    cp BCS_ADD
    jr z, CandleAdd
    cp BCS_LIT
    jr z, CandleLit
    cp BCS_CHEER
    jp z, CandleCheer
    ld hl, gBcTimer             ; done
    dec [hl]
    jp nz, CandleDraw
    ld a, 1
    ld [wGameDone], a
    jp CandleDraw

CandleAdd:
    ld a, [wJoyPressed]
    and PAD_A
    jp z, CandleDraw
    ld a, [gBcCount]
    ld e, a
    inc a
    ld [gBcCount], a
    ld d, 0
    ld hl, PopScale + 2
    add hl, de
    ld a, [hl]
    call SfxNote
    ld a, BC_GROW
    ld [gBcGrow], a
    ld a, [gBcCount]
    ld b, a
    ld a, [gBcN]
    cp b
    jp nz, CandleDraw
    ld a, BCS_LIT               ; all on: now blow
    ld [gBcState], a
    jp CandleDraw

CandleLit:
    ld a, [wJoyPressed]
    and PAD_A
    jp z, CandleDraw
    ld a, [gBcGrow]             ; not before the last one is up
    and a
    jp nz, CandleDraw
    ld hl, SfxPuff
    call SfxPlay
    ld a, $30
    call SfxDrum
    ld b, BC_Y
    ld c, 80
    call Burst
    ld a, [gBcCakes]
    ld e, a
    inc a
    ld [gBcCakes], a
    call DotFill
    ld a, BCS_CHEER
    ld [gBcState], a
    ld a, BC_CHEER_T
    ld [gBcTimer], a
    jp CandleDraw

CandleCheer:
    ld a, [wJoyPressed]
    and PAD_A
    jr z, .t
    ld hl, SfxClick
    call SfxPlay
.t:
    ld hl, gBcTimer
    dec [hl]
    jr nz, CandleDraw
    ld a, [gBcCakes]
    ld b, a
    ld a, [gBcGoal]
    cp b
    jr nz, .next
    ld a, BCS_DONE
    ld [gBcState], a
    ld a, BC_DONE_T
    ld [gBcTimer], a
    jr CandleDraw
.next:
    xor a
    ld [gBcCount], a
    ld [gBcState], a
    call CandlePickN
    call CandleSignD
    ld hl, wJobTiles
    ld b, 16
.t2:
    ld a, d
    ld [hl+], a
    inc d
    dec b
    jr nz, .t2
    ld b, 16
    ld a, 2
.a2:
    ld [hl+], a
    dec b
    jr nz, .a2
    ld hl, MAP0 + 32 * 4 + 1
    ld a, l
    ld [wJobDst], a
    ld a, h
    ld [wJobDst + 1], a
    ld a, 4
    ld [wJobW], a
    ld [wJobH], a
    ld a, 1
    ld [wJobOn], a
    ld hl, SfxTurn
    call SfxPlay
    ; fall through

; The candles (and their flames while lit), spaced for this cake's count.
CandleDraw:
    ld hl, ShadowOAM
    ld a, [gBcState]
    cp BCS_DONE
    jp z, .hint
    cp BCS_CHEER                ; the cake goes on showing its candles, out
    jr nz, .slots
    ld a, [gBcTimer]
    cp 30
    jp c, .hint                 ; ...then they're taken off for the next cake
.slots:
    ld a, [gBcCount]
    and a
    jp z, .hint
    ld c, 0
.one:
    push bc
    ; x: CandleXs[(N - 1) * 5 + C]
    ld a, [gBcN]
    dec a
    ld e, a
    add a, a
    add a, a
    add a, e
    add a, c
    ld e, a
    ld d, 0
    push hl
    ld hl, CandleXs
    add hl, de
    ld e, [hl]                  ; E = x
    pop hl
    ; y: the newest one may still be rising
    ld a, [gBcCount]
    dec a
    cp c
    ld a, BC_Y
    jr nz, .y
    ld a, [gBcGrow]
    add a, BC_Y
.y:
    ld b, a
    ; the candle
    add a, 16
    ld [hl+], a
    ld a, e
    add a, 8
    ld [hl+], a
    ld a, T_BC_CANDLE
    ld [hl+], a
    ld a, 3
    ld [hl+], a
    ; the flame (not once blown out)
    ld a, [gBcState]
    cp BCS_CHEER
    jr z, .noflame
    ld a, b
    ld [hl+], a                 ; 16 above the candle
    ld a, [wFrame]              ; a flicker
    add a, c
    and 8
    rrca
    rrca
    rrca
    ld d, a
    ld a, [gBcState]
    cp BCS_LIT                  ; lit and waiting: dancing harder
    ld a, d
    jr nz, .fx
    add a, a
.fx:
    add a, e
    add a, 7
    ld [hl+], a
    ld a, T_BC_FLAME
    ld [hl+], a
    ld a, 4
    ld [hl+], a
.noflame:
    pop bc
    inc c
    ld a, [gBcCount]
    cp c
    jr nz, .one
.hint:
    ld a, 72
    ld [wHintX], a
    ld a, 44
    ld [wHintY], a
    jp HideFrom
