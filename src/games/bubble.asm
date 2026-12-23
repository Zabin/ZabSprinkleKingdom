; bubble.asm - Bubble Wand (bank 2): pop the bubbles floating up the garden.
;
; Left/Right walks the princess; A (or B, or holding either) sends a sparkle
; up from her wand and it pops the first bubble it touches. Bubbles that get
; away just float off the top: nothing is ever lost. Each pop plays the next
; note up the scale and fills a dot at the top; when every dot is full the
; round is over and the kernel's celebration takes over.
;
; Level 1-3 (from the kernel): more bubbles to pop, coming from further
; away, a little faster.

DEF MAX_BUB   EQU 5
DEF MAX_SHOT  EQU 3
DEF PRIN_Y    EQU 98            ; top of the princess's head (screen)
DEF SHOT_SPEED EQU 6
DEF FIRE_REPEAT EQU 10          ; holding A fires every this many frames
DEF HIT_X     EQU 13
DEF HIT_Y     EQU 14
DEF BUB_TOP   EQU 12            ; bubbles floating above this are gone
DEF DOT_ROW   EQU 1             ; the row of dots at the top

; ---- variables in wGame ----
DEF gPX       EQU wGame + 0     ; princess x (screen, left edge)
DEF gCount    EQU wGame + 1     ; bubbles popped
DEF gTarget   EQU wGame + 2
DEF gSpawnT   EQU wGame + 3
DEF gFireT    EQU wGame + 4
DEF gDoneT    EQU wGame + 5
DEF gSpeed    EQU wGame + 6     ; rise per frame, in 1/256 px
DEF gRange    EQU wGame + 7     ; bubbles start within this of the princess
DEF gSpawnGap EQU wGame + 8
DEF gDotX     EQU wGame + 9     ; map column of the first dot
DEF gFirst    EQU wGame + 10    ; the first bubble comes right above her
DEF gStep     EQU wGame + 11    ; the princess's walk bob
DEF gShotY    EQU wGame + 16    ; MAX_SHOT each (0 = none)
DEF gShotX    EQU wGame + 20
DEF gBubY     EQU wGame + 24    ; MAX_BUB each: y (screen)
DEF gBubYF    EQU wGame + 32    ;   y fraction
DEF gBubX     EQU wGame + 40    ;   x (before the wobble)
DEF gBubPh    EQU wGame + 48    ;   wobble phase
DEF gBubCol   EQU wGame + 56    ;   colour 0-2
DEF gBubSt    EQU wGame + 64    ;   0 none, 1 floating, 2+ popping (frames left + 1)

BubbleWand:
    jp BubbleEnter
    jp BubbleUpdate
    db STK_FIRST_BUBBLE, STK_COUNT_BUBBLE
    db GAME_BUBBLE
    ret                         ; (no questions: not a pick game)
    nop
    nop

BubbleEnter:
    ld hl, $8000
    ld de, BubbleTiles
    ld bc, BubbleTilesEnd - BubbleTiles
    call LoadTiles
    ld hl, MAP0
    ld de, BubbleMap
    ld b, 18
    ld c, 20
    call LoadMap
    ld de, BubbleBgPals
    xor a
    ld b, 4
    call SetPals
    ld de, BubbleObjPals
    ld a, 8 + 3
    ld b, 3
    call SetPals
    ; the level's numbers
    ld a, [wLevel]
    dec a
    ld e, a
    add a, a
    add a, a
    add a, e                    ; level * 5
    ld e, a
    ld d, 0
    ld hl, BubbleLevels
    add hl, de
    ld a, [hl+]
    ld [gTarget], a
    ld a, [hl+]
    ld [gRange], a
    ld a, [hl+]
    ld [gSpeed], a
    ld a, [hl+]
    ld [gSpawnGap], a
    ld a, 72
    ld [gPX], a
    ld a, 30
    ld [gSpawnT], a
    ld a, 1
    ld [gFirst], a
    ; the dots, centred on the row
    ld a, [gTarget]
    ld b, a
    ld a, 20
    sub b
    srl a
    ld [gDotX], a
    ld e, a
    ld d, 0
    ld hl, MAP0 + 32 * DOT_ROW
    add hl, de
    ld a, T_BW_DOT
.dots:
    ld [hl+], a
    dec b
    jr nz, .dots
    ld hl, TuneBubble
    jp MusicPlay

BubbleLevels:                   ; to pop, start range, rise speed, gap between bubbles, (spare)
    db 11, 48, $60, 170, 0      ; a new bubble every ~3 s: two or three on screen
    db 11, 80, $70, 150, 0      ; (8 and 10 were under 30 s at level 1)
    db 12, 136, $80, 130, 0

BubbleUpdate:
    call BubbleMove
    call BubbleFire
    call BubbleShots
    call BubbleFloat
    call BubbleSpawn
    call BubbleDraw
    ; the hint sits over the princess
    ld a, [gPX]
    ld [wHintX], a
    ld a, PRIN_Y - 22
    ld [wHintY], a
    ld a, [gDoneT]
    and a
    ret z
    dec a
    ld [gDoneT], a
    ret nz
    ld a, 1
    ld [wGameDone], a
    ret

BubbleMove:
    ld a, [wJoyHeld]
    ld b, a
    ld a, [gPX]
    bit 5, b                    ; left
    jr z, .r
    cp 10
    jr c, .r
    sub 2
.r:
    bit 4, b                    ; right
    jr z, .set
    cp 134
    jr nc, .set
    add a, 2
.set:
    ld [gPX], a
    ld a, b
    and %00110000
    ret z
    ld hl, gStep
    inc [hl]
    ret

BubbleFire:
    ld a, [wJoyPressed]
    and PAD_A
    jr nz, .fire
    ld a, [wJoyHeld]
    and PAD_A
    ret z
    ld hl, gFireT
    dec [hl]
    ret nz
.fire:
    ld a, FIRE_REPEAT
    ld [gFireT], a
    ld hl, SfxZap
    call SfxPlay
    ld hl, gShotY
    ld b, MAX_SHOT
.find:
    ld a, [hl]
    and a
    jr z, .free
    inc hl
    dec b
    jr nz, .find
    ret                         ; all three in the air: the zap still sounds
.free:
    ld a, PRIN_Y - 6
    ld [hl], a
    ld de, gShotX - gShotY
    add hl, de
    ld a, [gPX]
    add a, 10
    ld [hl], a
    ret

; Shots fly up and pop the first floating bubble they touch.
BubbleShots:
    ld c, 0
.shot:
    ld hl, gShotY
    ld b, 0
    add hl, bc
    ld a, [hl]
    and a
    jr z, .next
    sub SHOT_SPEED
    jr c, .gone
    cp 8
    jr c, .gone
    ld [hl], a
    ld [wTmp], a                ; shot y
    ld hl, gShotX
    add hl, bc
    ld a, [hl]
    ld [wTmp + 1], a            ; shot x
    call .hit
    jr nc, .next
.gone:
    ld hl, gShotY
    ld b, 0
    add hl, bc
    xor a
    ld [hl], a
.next:
    inc c
    ld a, c
    cp MAX_SHOT
    jr nz, .shot
    ret
; Carry set if the shot at wTmp hit a bubble (which starts popping).
.hit:
    push bc
    ld c, 0
.b:
    ld hl, gBubSt
    ld b, 0
    add hl, bc
    ld a, [hl]
    cp 1
    jr nz, .bn
    ; |shot x + 4 - (bubble x + wobble + 8)| < HIT_X
    call BubbleX
    add a, 4
    ld d, a
    ld a, [wTmp + 1]
    sub d
    jr nc, .px
    cpl
    inc a
.px:
    cp HIT_X
    jr nc, .bn
    ld hl, gBubY
    add hl, bc
    ld a, [hl]
    ld d, a
    ld a, [wTmp]
    add a, 0
    sub d
    jr nc, .py
    cpl
    inc a
.py:
    cp HIT_Y
    jr nc, .bn
    ; pop!
    ld hl, gBubSt
    add hl, bc
    ld a, 13
    ld [hl], a
    call BubblePopped
    pop bc
    scf
    ret
.bn:
    inc c
    ld a, c
    cp MAX_BUB
    jr nz, .b
    pop bc
    and a
    ret

; A = bubble C's x with its wobble (screen).
BubbleX:
    ld hl, gBubPh
    ld b, 0
    add hl, bc
    ld a, [hl]
    srl a
    srl a
    and 15
    ld e, a
    ld d, 0
    push hl
    ld hl, WobbleTab
    add hl, de
    ld d, [hl]
    pop hl
    ld hl, gBubX
    add hl, bc
    ld a, [hl]
    add a, d
    ret

; One more popped: the next note up, a dot filled, and maybe the end.
BubblePopped:
    ld hl, gCount
    ld a, [gTarget]
    ld b, a
    ld a, [hl]
    cp b
    jr c, .counts
    ld a, b                     ; the round is already won: just the top note
    dec a
    ld e, a
    ld d, 0
    ld hl, PopScale
    add hl, de
    ld a, [hl]
    jp SfxNote
.counts:
    inc [hl]
    ld e, a
    ld d, 0
    ld hl, PopScale
    add hl, de
    ld a, [hl]
    push de
    call SfxNote
    pop de
    ; fill dot e
    ld a, [gDotX]
    add a, e
    add a, LOW(MAP0 + 32 * DOT_ROW)
    ld [wJobDst], a
    ld a, HIGH(MAP0 + 32 * DOT_ROW)
    ld [wJobDst + 1], a
    ld a, 1
    ld [wJobW], a
    ld [wJobH], a
    ld a, T_BW_DOT_FULL
    ld [wJobTiles], a
    ld a, 3
    ld [wJobAttrs], a
    ld a, 1
    ld [wJobOn], a
    ld a, [gCount]
    ld b, a
    ld a, [gTarget]
    cp b
    ret nz
    ld a, 50                    ; a moment to see the last pop
    ld [gDoneT], a
    ret

; Bubbles rise and wobble; popping ones count down.
BubbleFloat:
    ld c, 0
.b:
    ld hl, gBubSt
    ld b, 0
    add hl, bc
    ld a, [hl]
    and a
    jr z, .next
    cp 1
    jr z, .float
    dec [hl]                    ; popping
    ld a, [hl]
    cp 1
    jr nz, .next
    xor a
    ld [hl], a
    jr .next
.float:
    ld hl, gBubPh
    add hl, bc
    inc [hl]
    ld hl, gBubYF
    add hl, bc
    ld a, [gSpeed]
    ld d, a
    ld a, [hl]
    sub d
    ld [hl], a
    ld d, 0                     ; the borrow, kept past "add hl"
    jr nc, .nb
    inc d
.nb:
    ld hl, gBubY
    add hl, bc
    ld a, [hl]
    sub d
    ld [hl], a
    cp BUB_TOP
    jr nc, .next
    ld hl, gBubSt               ; floated away
    add hl, bc
    xor a
    ld [hl], a
.next:
    inc c
    ld a, c
    cp MAX_BUB
    jr nz, .b
    ret

BubbleSpawn:
    ld a, [gDoneT]
    and a
    ret nz
    ld hl, gSpawnT
    dec [hl]
    ret nz
    ld a, [gSpawnGap]
    ld [hl], a
    ld hl, gBubSt
    ld c, 0
.find:
    ld a, [hl]
    and a
    jr z, .free
    inc hl
    inc c
    ld a, c
    cp MAX_BUB
    jr nz, .find
    ret
.free:
    ld b, 0
    ld a, 1
    ld [hl], a
    ld hl, gBubY
    add hl, bc
    ld a, 144
    ld [hl], a
    ld hl, gBubYF
    add hl, bc
    xor a
    ld [hl], a
    ld a, [gRange]
    ld e, a
    call RandBelow
    ld d, a
    ld a, [gRange]
    srl a
    ld e, a
    ld a, [gPX]
    sub e
    jr nc, .l
    xor a
.l:
    add a, d
    jr nc, .clamp
    ld a, 255
.clamp:
    ld d, a
    ld a, [gFirst]              ; the first one comes right above her
    and a
    jr z, .notfirst
    xor a
    ld [gFirst], a
    ld a, [gPX]
    ld d, a
.notfirst:
    ld a, d
    cp 8
    jr nc, .lo
    ld a, 8
.lo:
    cp 136
    jr c, .hi
    ld a, 136
.hi:
    ld hl, gBubX
    add hl, bc
    ld [hl], a
    call Rand
    ld hl, gBubPh
    add hl, bc
    ld [hl], a
    ld e, 3
    call RandBelow
    ld hl, gBubCol
    add hl, bc
    ld [hl], a
    ret

BubbleDraw:
    ld hl, ShadowOAM
    ; the princess (sprites 0-5), a little bob when she walks
    ld a, [gStep]
    and 4
    rrca
    rrca
    ld b, a
    ld a, PRIN_Y
    sub b
    ld b, a
    ld a, [gPX]
    ld c, a
    push bc
    call DrawPrincess
    pop bc
    ; her wand (sprite 6)
    ld a, b
    add a, 12
    add a, 16
    ld [hl+], a
    ld a, c
    add a, 13 + 8
    ld [hl+], a
    ld a, T_WAND
    ld [hl+], a
    ld a, OAM_BANK1 | 2
    ld [hl+], a
    ; shots (sprites 7-9)
    ld c, 0
.shot:
    push hl
    ld hl, gShotY
    ld b, 0
    add hl, bc
    ld a, [hl]
    ld d, a
    ld hl, gShotX
    add hl, bc
    ld e, [hl]
    pop hl
    ld a, d
    and a
    jr z, .noshot
    add a, 16
    ld [hl+], a
    ld a, e
    add a, 8
    ld [hl+], a
    ld a, T_SPARKLE
    ld [hl+], a
    ld a, OAM_BANK1 | 2
    ld [hl+], a
    jr .shotn
.noshot:
    xor a
    ld [hl+], a
    inc hl
    inc hl
    inc hl
.shotn:
    inc c
    ld a, c
    cp MAX_SHOT
    jr nz, .shot
    ; bubbles (sprites 10-19)
    ld c, 0
.bub:
    push hl
    ld hl, gBubSt
    ld b, 0
    add hl, bc
    ld a, [hl]
    pop hl
    and a
    jr z, .nobub
    ld [wTmp + 2], a
    push hl
    call BubbleX
    ld [wTmp + 3], a
    ld hl, gBubY
    add hl, bc
    ld a, [hl]
    ld [wTmp + 4], a
    ld hl, gBubCol
    add hl, bc
    ld a, [hl]
    add a, 3                    ; sprite palettes 3-5
    ld e, a
    pop hl
    ld d, T_BW_BUBBLE
    ld a, [wTmp + 2]
    cp 1
    jr z, .whole
    ld d, T_BW_POP
.whole:
    push bc
    ld a, [wTmp + 4]
    ld b, a
    ld a, [wTmp + 3]
    ld c, a
    call Obj16
    pop bc
    jr .bubn
.nobub:
    xor a
    ld [hl+], a
    inc hl
    inc hl
    inc hl
    ld [hl+], a
    inc hl
    inc hl
    inc hl
.bubn:
    inc c
    ld a, c
    cp MAX_BUB
    jr nz, .bub
    jp HideFrom
