; title.asm - two seconds of name and sprinkles (bank 1), then the carousel
; (or the look picker, the very first time).

DEF TITLE_LEN  EQU 150          ; frames before it moves on by itself
DEF TITLE_SKIP EQU 40           ; from here A moves on early

TitleEnter:
    ld hl, $8010
    ld de, FontTiles
    ld bc, FontTilesEnd - FontTiles
    call LoadTiles
    ld hl, MAP0
    ld de, TitleMap
    ld b, 18
    ld c, 20
    call LoadMap
    ld de, TitlePals
    xor a
    ld b, 2
    call SetPals
    ld a, 1                     ; the crown, into sticker slot 0
    ldh [rVBK], a
    ld hl, $8000 + STICKER_TILE0 * 16
    ld de, TitleCrown
    ld bc, TitleCrownEnd - TitleCrown
    call MemCopy
    xor a
    ldh [rVBK], a
    xor a
    ld [wTitleT], a
    ld hl, TuneTitle
    jp MusicPlay

TitleUpdate:
    ld hl, wTitleT
    inc [hl]
    ld a, [hl]
    cp TITLE_LEN
    jr nc, .go
    cp TITLE_SKIP
    jr c, .draw
    ld a, [wJoyPressed]
    and PAD_A | PAD_START
    jr z, .draw
.go:
    ld a, [wFirstRun]
    and a
    ld a, STATE_HUB
    jr z, .to
    ld a, STATE_LOOK
.to:
    jp GoTo
.draw:
    ; eight sprinkles falling at different speeds
    ld hl, ShadowOAM
    ld b, 0
.s:
    ld a, [wTitleT]
    ld c, a
    ld a, b
    and 1
    jr z, .slow
    ld a, c
    add a, c
    ld c, a
.slow:
    ld a, b
    swap a
    add a, b
    add a, b                    ; b * 18: start heights spread out
    add a, c
    ld [hl+], a                 ; y (wraps round the screen)
    ld a, b
    swap a
    add a, b
    add a, b
    add a, b
    add a, 12                   ; x
    ld [hl+], a
    ld a, b
    and 1
    add a, a
    add a, T_CONFETTI
    ld [hl+], a
    ld a, OAM_BANK1 | 6
    ld [hl+], a
    inc b
    ld a, b
    cp 8
    jr nz, .s
    ret
