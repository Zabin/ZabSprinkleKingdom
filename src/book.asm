; book.asm - the sticker book (bank 1).
;
; Six stickers to a page, 3 across and 2 down. A sticker R has shows in its
; colours with "x2" and so on under it when there are more; one still to
; find shows as a grey shadow. The heart moves with the d-pad; A on a sticker
; plays its sound and makes it sparkle. Hold Start to go back.

DEF BOOK_COLS EQU 3
DEF BOOK_PER_PAGE EQU 6

BookEnter:
    ld hl, $8010
    ld de, FontTiles
    ld bc, FontTilesEnd - FontTiles
    call LoadTiles
    ld de, BookPal0
    xor a
    ld b, 1
    call SetPals
    ld de, BookPalGrey
    ld a, 7
    ld b, 1
    call SetPals
    ld b, 0                     ; sticker k on this page
.sticker:
    push bc
    ; its palette: the sticker's colours on the page colour, or grey
    ld a, b
    ld e, a
    ld d, 0
    ld hl, wStickers
    add hl, de
    ld a, [hl]
    and a
    jr z, .grey
    ld a, b
    add a, a
    add a, a
    add a, a
    ld e, a
    ld d, 0
    ld hl, StickerPals + 2
    add hl, de
    ld d, h
    ld e, l
    ld a, b
    inc a
    add a, a
    add a, a
    add a, a
    ld l, a
    ld h, 0
    push de
    ld de, wPalTarget
    add hl, de
    pop de
    ld a, LOW(BOOK_BG)
    ld [hl+], a
    ld a, HIGH(BOOK_BG)
    ld [hl+], a
    ld bc, 6
    call MemCopy
    pop bc
    push bc
    ld a, b
    inc a
    jr .pal
.grey:
    ld a, 7
.pal:
    ld [wTmp + 2], a            ; palette for this sticker
    pop bc
    push bc
    call BookSpot                ; HL = its map address
    ld a, b
    swap a
    add a, STICKER_TILE0
    ld [wTmp + 3], a            ; first tile
    ld c, 0                     ; tile row 0-3
.trow:
    push hl
    ld b, 0                     ; tile column 0-3
.tcol:
    ; tile = first + ((row / 2) * 4 + col) * 2 + row % 2
    ld a, c
    srl a
    add a, a
    add a, a
    add a, b
    add a, a
    ld e, a
    ld a, c
    and 1
    add a, e
    ld e, a
    ld a, [wTmp + 3]
    add a, e
    ld [hl], a
    ld a, 1
    ldh [rVBK], a
    ld a, [wTmp + 2]
    or OAM_BANK1                ; the same bit picks VRAM bank 1 for tiles
    ld [hl+], a
    xor a
    ldh [rVBK], a
    inc b
    ld a, b
    cp 4
    jr nz, .tcol
    pop hl
    ld de, 32
    add hl, de
    inc c
    ld a, c
    cp 4
    jr nz, .trow
    ; the count under it, from 2 on: "x2"
    pop bc
    push bc
    ld a, b
    ld e, a
    ld d, 0
    ld hl, wStickers
    add hl, de
    ld a, [hl]
    cp 2
    jr c, .nocount
    ld [wTmp + 4], a
    call BookSpot
    ld de, 32 * 4 + 1
    add hl, de
    ld a, FONT_X
    ld [hl+], a
    ld a, [wTmp + 4]
    ld c, 0
.tens:
    cp 10
    jr c, .units
    sub 10
    inc c
    jr .tens
.units:
    ld b, a
    ld a, c
    and a
    jr z, .one
    add a, FONT_0
    ld [hl+], a
.one:
    ld a, b
    add a, FONT_0
    ld [hl], a
.nocount:
    pop bc
    inc b
    ld a, b
    cp BOOK_PER_PAGE
    jp nz, .sticker
    ld a, 1
    ld [wPalDirty], a
    xor a
    ld [wBookSel], a
    ld [wBookSpark], a
    ld hl, TuneTitle
    jp MusicPlay

; HL = map address of sticker B's top-left tile.
BookSpot:
    ld a, b
    ld hl, MAP0 + 32 * 3 + 2
    cp BOOK_COLS
    jr c, .row
    ld hl, MAP0 + 32 * 10 + 2
    sub BOOK_COLS
.row:
    ld e, a                     ; column * 6
    add a, a
    add a, e
    add a, a
    ld e, a
    ld d, 0
    add hl, de
    ret

BookUpdate:
    ld a, [wJoyPressed]
    ld b, a
    ld a, [wBookSel]
    ld c, a
    bit 4, b
    jr z, .notright
    ld a, c
    cp BOOK_PER_PAGE - 1
    jr z, .notright
    inc c
.notright:
    bit 5, b
    jr z, .notleft
    ld a, c
    and a
    jr z, .notleft
    dec c
.notleft:
    bit 7, b
    jr z, .notdown
    ld a, c
    cp BOOK_COLS
    jr nc, .notdown
    add a, BOOK_COLS
    ld c, a
.notdown:
    bit 6, b
    jr z, .notup
    ld a, c
    cp BOOK_COLS
    jr c, .notup
    sub BOOK_COLS
    ld c, a
.notup:
    ld a, [wBookSel]
    cp c
    jr z, .same
    ld a, c
    ld [wBookSel], a
    xor a
    ld [wBookSpark], a
    ld hl, SfxClick
    call SfxPlay
.same:
    ld a, b
    and PAD_A
    jr z, .draw
    ld a, [wBookSel]
    ld e, a
    ld d, 0
    ld hl, wStickers
    add hl, de
    ld a, [hl]
    and a
    ld hl, SfxNope
    jr z, .snd
    ld a, 40
    ld [wBookSpark], a
    ld hl, SfxSticker
.snd:
    call SfxPlay
.draw:
    ld a, [wBookSpark]
    and a
    jr z, .nospark
    dec a
    ld [wBookSpark], a
.nospark:
    ; the sticker's top-left on screen: x = 16 + col * 48, y = 24 or 80
    ld a, [wBookSel]
    ld b, 24
    cp BOOK_COLS
    jr c, .r0
    ld b, 80
    sub BOOK_COLS
.r0:
    ld c, a
    add a, a
    add a, c
    swap a                      ; col * 48
    add a, 16
    ld c, a
    ld hl, ShadowOAM
    ld a, [wFrame]
    and 8
    rrca
    rrca
    rrca                        ; bob 0/1
    ld d, a
    ld a, b
    sub 12
    sub d
    add a, 16
    ld [hl+], a
    ld a, c
    add a, 12 + 8
    ld [hl+], a
    ld a, T_HEART
    ld [hl+], a
    ld a, OAM_BANK1 | 6
    ld [hl+], a
    ld a, [wBookSpark]
    and a
    jr z, .done
    and 4
    jr z, .done
    ; sparkles at the corners
    ld a, b
    add a, 16 - 6
    ld [hl+], a
    ld a, c
    add a, 8 - 6
    ld [hl+], a
    ld a, T_SPARKLE
    ld [hl+], a
    ld a, OAM_BANK1 | 2
    ld [hl+], a
    ld a, b
    add a, 16 + 24
    ld [hl+], a
    ld a, c
    add a, 8 + 30
    ld [hl+], a
    ld a, T_SPARKLE
    ld [hl+], a
    ld a, OAM_BANK1 | 2
    ld [hl+], a
.done:
    jp HideFrom
