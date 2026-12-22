; book.asm - the sticker book (bank 1).
;
; Six stickers to a page, 3 across and 2 down, in the order of the sticker
; table. A sticker R has shows in its colours, with "x2" and so on under it
; when there are more; one still to find shows as a grey shadow. The heart
; moves with the d-pad, and walking off the left or right edge turns the page.
; A on a sticker plays its sound and makes it sparkle. Hold Start to go back.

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
    ld b, 0
.sticker:
    ld a, b
    ld [wTmp + 5], a            ; k: place on the page
    call BookId
    jp c, .next
    ld [wTmp + 6], a            ; sticker id
    call StickerInfo            ; A = bank, HL = picture, DE = palette
    ld [wTmp + 7], a
    ld a, e
    ld [wTmp + 2], a
    ld a, d
    ld [wTmp + 3], a
    ; its picture into slot k of VRAM bank 1
    ld d, h
    ld e, l
    ld a, [wTmp + 5]
    swap a
    add a, STICKER_TILE0
    ld l, a
    ld h, 0
    add hl, hl
    add hl, hl
    add hl, hl
    add hl, hl
    ld bc, $8000
    add hl, bc
    ld a, 1
    ldh [rVBK], a
    ld bc, 256
    ld a, [wTmp + 7]
    call CopyFromBank
    xor a
    ldh [rVBK], a
    ; owned: its own colours on the page colour (palette k + 1); not yet: grey (7)
    ld a, [wTmp + 6]
    ld e, a
    ld d, 0
    ld hl, wStickers
    add hl, de
    ld a, [hl]
    and a
    ld a, 7
    jr z, .pal
    ld a, [wTmp + 5]
    inc a
    add a, a
    add a, a
    add a, a
    ld l, a
    ld h, 0
    ld de, wPalTarget
    add hl, de
    ld a, LOW(BOOK_BG)
    ld [hl+], a
    ld a, HIGH(BOOK_BG)
    ld [hl+], a
    ld a, [wTmp + 2]
    add a, 2
    ld e, a
    ld a, [wTmp + 3]
    adc a, 0
    ld d, a
    ld bc, 6
    ld a, [wTmp + 7]
    call CopyFromBank
    ld a, [wTmp + 5]
    inc a
.pal:
    ld [wTmp + 4], a
    ld a, [wTmp + 5]
    ld b, a
    call BookSpot               ; HL = its map address
    ld a, [wTmp + 5]
    swap a
    add a, STICKER_TILE0
    ld [wTmp + 1], a            ; its first tile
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
    ld a, [wTmp + 1]
    add a, e
    ld [hl], a
    ld a, 1
    ldh [rVBK], a
    ld a, [wTmp + 4]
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
    ld a, [wTmp + 6]
    ld e, a
    ld d, 0
    ld hl, wStickers
    add hl, de
    ld a, [hl]
    cp 2
    jr c, .next
    ld [wTmp + 4], a
    ld a, [wTmp + 5]
    ld b, a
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
.next:
    ld a, [wTmp + 5]
    inc a
    ld b, a
    cp BOOK_PER_PAGE
    jp nz, .sticker
    ld a, 1
    ld [wPalDirty], a
    xor a
    ld [wBookSpark], a
    ld hl, TuneTitle
    jp MusicPlay

; A = the sticker id at place B on this page; carry if there is none.
BookId:
    ld a, [wBookPage]
    ld c, a
    add a, a
    add a, c
    add a, a
    add a, b
    cp NUM_STICKERS_USED
    ccf
    ret

; Carry set if this page is the last.
BookLastPage:
    ld b, BOOK_PER_PAGE
    jp BookId

; HL = map address of place B's top-left tile.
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
    ld [wTmp], a
    ld a, [wBookSel]
    ld c, a
    ld a, [wTmp]
    bit 4, a
    jr z, .notright
    ld a, c
    cp 2
    jr z, .nextpage
    cp 5
    jr z, .nextpage
    inc a
    ld b, a
    push bc
    call BookId
    pop bc
    jr c, .notright
    ld c, b
    jr .notright
.nextpage:
    push bc
    call BookLastPage
    pop bc
    jr c, .notright
    ld hl, wBookPage
    inc [hl]
    ld a, c
    sub 2
    ld [wBookSel], a
    jr .turn
.notright:
    ld a, [wTmp]
    bit 5, a
    jr z, .notleft
    ld a, c
    and a
    jr z, .prevpage
    cp 3
    jr z, .prevpage
    dec c
    jr .notleft
.prevpage:
    ld a, [wBookPage]
    and a
    jr z, .notleft
    dec a
    ld [wBookPage], a
    ld a, c
    add a, 2
    ld [wBookSel], a
.turn:
    ld hl, SfxTurn
    call SfxPlay
    ld a, STATE_BOOK
    jp GoTo
.notleft:
    ld a, [wTmp]
    bit 7, a
    jr z, .notdown
    ld a, c
    cp BOOK_COLS
    jr nc, .notdown
    add a, BOOK_COLS
    ld b, a
    push bc
    call BookId
    pop bc
    jr c, .notdown
    ld c, b
.notdown:
    ld a, [wTmp]
    bit 6, a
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
    ld a, [wTmp]
    and PAD_A
    jr z, .draw
    ld a, [wBookSel]
    ld b, a
    call BookId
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
    rrca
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
    jr z, .arrows
    and 4
    jr z, .arrows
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
.arrows:
    ; arrows at the edges when there is another page that way
    ld a, [wFrame]
    and 16
    jr z, .done
    ld a, [wBookPage]
    and a
    jr z, .noleft
    ld a, 64 + 16
    ld [hl+], a
    ld a, 0 + 8
    ld [hl+], a
    ld a, T_ARROW_L
    ld [hl+], a
    ld a, OAM_BANK1 | 2
    ld [hl+], a
.noleft:
    push hl
    call BookLastPage
    pop hl
    jr c, .done
    ld a, 64 + 16
    ld [hl+], a
    ld a, 152 + 8
    ld [hl+], a
    ld a, T_ARROW_R
    ld [hl+], a
    ld a, OAM_BANK1 | 2
    ld [hl+], a
.done:
    jp HideFrom
