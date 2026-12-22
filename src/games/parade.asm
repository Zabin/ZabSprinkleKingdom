; parade.asm - Alphabet Parade: the letters ride by on floats.
;
; The unicorn pulls each letter in on a float from the left. When it stops in
; the middle it sings the letter's note and a dot fills; A (or B) sends it on
; and brings the next one. A round is a third of the alphabet in order
; (A-I, J-R, S-Z), taking turns round by round, so the whole alphabet comes
; by every three rounds. Nothing to get wrong.

DEF AP_STOP     EQU 104         ; where a float stops (in "w": screen x + 40)
DEF AP_GONE     EQU 214
DEF AP_IN_SPEED EQU 2
DEF AP_OUT_SPEED EQU 3
DEF AP_LETTER_Y EQU 68
DEF AP_CART_Y   EQU 100
DEF AP_UNI_Y    EQU 85

DEF APS_IN      EQU 0
DEF APS_WAIT    EQU 1
DEF APS_OUT     EQU 2
DEF APS_DONE    EQU 3

; ---- variables in wGame ----
DEF gApState    EQU wGame + 0
DEF gApW        EQU wGame + 1   ; the float's left edge, screen x + 40
DEF gApFirst    EQU wGame + 2   ; first letter of this round (0 = A)
DEF gApN        EQU wGame + 3   ; letters this round
DEF gApK        EQU wGame + 4   ; letters shown so far
DEF gApTimer    EQU wGame + 5

AlphabetParade:
    jp ParadeEnter
    jp ParadeUpdate
    db STK_FIRST_PARADE, STK_COUNT_PARADE
    db GAME_PARADE
    ret
    nop
    nop

ParadeEnter:
    ld hl, $8000
    ld de, ParadeTiles
    ld bc, ParadeTilesEnd - ParadeTiles
    call LoadTiles
    ld hl, MAP0
    ld de, ParadeMap
    ld b, 18
    ld c, 20
    call LoadMap
    ld de, ParadeBgPals
    xor a
    ld b, 4
    call SetPals
    ld de, ParadeObjPals
    ld a, 8 + 3
    ld b, 3
    call SetPals
    ; which third of the alphabet: by rounds played
    ld a, [wGameNum]
    ld e, a
    ld d, 0
    ld hl, wRounds
    add hl, de
    ld a, [hl]
.m3:
    cp 3
    jr c, .third
    sub 3
    jr .m3
.third:
    ld b, a
    add a, a
    add a, a
    add a, a
    add a, b                    ; * 9
    ld [gApFirst], a
    ld a, b
    cp 2
    ld a, 9
    jr nz, .n
    dec a                       ; S-Z: 8
.n:
    ld [gApN], a
    call DotsInit
    xor a
    ld [gApK], a
    ld [gApState], a
    ld [gApW], a
    ld [wBurstT], a
    ; the first letter's picture, straight in (LCD off)
    call ParadeLetterSrc
    ld d, h
    ld e, l
    ld hl, $8000 + 16 * T_AP_LETTER
    ld bc, 256
    call MemCopy
    call ParadeFloatPal
    ld hl, TuneAlphabetParade
    jp MusicPlay

; HL = the tiles of letter gApFirst + gApK.
ParadeLetterSrc:
    ld a, [gApFirst]
    ld b, a
    ld a, [gApK]
    add a, b
    add a, a
    ld e, a
    ld d, 0
    ld hl, ParadeLetters
    add hl, de
    ld a, [hl+]
    ld h, [hl]
    ld l, a
    ret

; The float's colours change letter by letter (sprite palette 3).
ParadeFloatPal:
    ld a, [gApK]
    and 3
    add a, a
    add a, a
    add a, a
    ld e, a
    ld d, 0
    ld hl, ParadeFloatPals
    add hl, de
    ld d, h
    ld e, l
    ld a, 8 + 3
    ld b, 1
    jp SetPals

ParadeUpdate:
    ld a, [gApState]
    cp APS_IN
    jr z, .in
    cp APS_WAIT
    jr z, .wait
    cp APS_OUT
    jr z, .out
    ld hl, gApTimer             ; done
    dec [hl]
    jp nz, ParadeDraw
    ld a, 1
    ld [wGameDone], a
    jp ParadeDraw
.in:
    call ParadeClick
    ld hl, gApW
    ld a, [hl]
    add a, AP_IN_SPEED
    ld [hl], a
    cp AP_STOP
    jp c, ParadeDraw
    ld [hl], AP_STOP
    ; here: the letter sings, a dot fills
    ld a, [gApK]
    ld e, a
    call DotFill
    ld a, [gApFirst]
    ld b, a
    ld a, [gApK]
    add a, b
.m:
    cp 16
    jr c, .note
    sub 16
    jr .m
.note:
    ld e, a
    ld d, 0
    ld hl, PopScale
    add hl, de
    ld a, [hl]
    call SfxNote
    ld b, AP_LETTER_Y + 4
    ld c, AP_STOP - 40 + 16
    call Burst
    ld hl, gApK
    inc [hl]
    ld a, [gApN]
    cp [hl]
    ld a, APS_WAIT
    jr nz, .set
    ld a, 150                   ; the last one: a moment to look, then the celebration
    ld [gApTimer], a
    ld a, APS_DONE
.set:
    ld [gApState], a
    jp ParadeDraw
.wait:
    ld a, [wJoyPressed]
    and PAD_A
    jp z, ParadeDraw
    ld hl, SfxTwinkle
    call SfxPlay
    ld a, APS_OUT
    ld [gApState], a
    jp ParadeDraw
.out:
    call ParadeClick
    ld hl, gApW
    ld a, [hl]
    add a, AP_OUT_SPEED
    ld [hl], a
    cp AP_GONE
    jp c, ParadeDraw
    ; gone: the next letter's picture, and in it comes
    xor a
    ld [hl], a
    ld [gApState], a
    call ParadeLetterSrc
    ld a, [wCurBank]
    ld de, $8000 + 16 * T_AP_LETTER
    ld b, 15
    ld c, 0
    call QueueDma
    call ParadeFloatPal
    jp ParadeDraw

; A press while a float is moving still makes a sound.
ParadeClick:
    ld a, [wJoyPressed]
    and PAD_A
    ret z
    push hl
    ld hl, SfxClick
    call SfxPlay
    pop hl
    ret

ParadeDraw:
    ld hl, ShadowOAM
    ld a, [wFrame]
    and 8
    rrca
    rrca
    rrca
    ld e, a                     ; E = a little bounce
    ; the letter: 4 columns x 2 rows of 8x16
    ld a, AP_LETTER_Y
    sub e
    ld b, a
    ld c, 0
    ld d, T_AP_LETTER
    ld a, 3
    call ParadeBlock
    ld a, AP_LETTER_Y + 16
    sub e
    ld b, a
    ld c, 0
    ld d, T_AP_LETTER + 8
    ld a, 3
    call ParadeBlock
    ; the cart
    ld b, AP_CART_Y
    ld c, 0
    ld d, T_AP_CART
    ld a, 4
    call ParadeBlock
    ; the unicorn pulling it (kernel sprite, VRAM bank 1)
    ld a, AP_UNI_Y
    sub e
    ld b, a
    ld c, 36
    ld d, T_UNICORN
    ld a, OAM_BANK1 | 5
    call ParadeBlock
    ld a, AP_UNI_Y + 16
    sub e
    ld b, a
    ld c, 36
    ld d, T_UNICORN + 8
    ld a, OAM_BANK1 | 5
    call ParadeBlock
    ld a, AP_STOP - 40 + 8
    ld [wHintX], a
    ld a, AP_LETTER_Y - 20
    ld [wHintY], a
    jp HideFrom

; One row of 4 sprites (8x16) at y B, gApW + C, tiles from D, attributes A.
; Columns off either side of the screen are left out. Keeps E.
ParadeBlock:
    ld [wTmp + 4], a
    ld a, [gApW]
    add a, c
    jr c, .gone                 ; past the right edge
    ld c, a
    ld a, 4
.col:
    push af
    ld a, c
    cp 32                       ; still off the left
    jr c, .skip
    cp 200
    jr nc, .skip
    ld a, b
    add a, 16
    ld [hl+], a
    ld a, c
    sub 32
    ld [hl+], a
    ld a, d
    ld [hl+], a
    ld a, [wTmp + 4]
    ld [hl+], a
.skip:
    inc d
    inc d
    ld a, c
    add a, 8
    ld c, a
    jr c, .over
    pop af
    dec a
    jr nz, .col
    ret
.over:
    pop af
.gone:
    ret
