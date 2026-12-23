; parent.asm - bank 1: the grown-ups' menu (hold Select and B for 3 seconds on
; the carousel). The only screen with words. For now it holds R's name (up to
; 8 letters), which Name Parade spells. Start saves and goes back.

DEF PM_ROW      EQU 8           ; the name's map row
DEF PM_COL      EQU 6
DEF T_PM_LINE   EQU 60          ; an empty letter: a line

ParentEnter:
    ld hl, $8010                ; the font from tile 1
    ld de, FontTiles
    ld bc, FontTilesEnd - FontTiles
    call MemCopy
    ld hl, $8000 + 16 * T_PM_LINE
    ld de, .line
    ld bc, 16
    call MemCopy
    ld hl, MAP0 + 32 * 2 + 3
    ld de, TxtParent1
    call PutText
    ld hl, MAP0 + 32 * 6 + 8
    ld de, TxtParent2
    call PutText
    ld hl, MAP0 + 32 * 12 + 2
    ld de, TxtParent3
    call PutText
    ld hl, MAP0 + 32 * 14 + 2
    ld de, TxtParent4
    call PutText
    ld hl, MAP0 + 32 * 16 + 2
    ld de, TxtParent5
    call PutText
    ld c, 0
.slot:
    push bc
    call ParentSlot             ; HL = map, A = tile
    ld [hl], a
    pop bc
    inc c
    ld a, c
    cp 8
    jr nz, .slot
    xor a
    ld [wParentSel], a
    ld de, ParentPal
    xor a
    ld b, 1
    jp SetPals
.line:
    db 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, $FF, $FF

ParentPal:
    dw $5B9F, $4C7F, $7FFF, $2886

; Letter C of the name: HL = its map address, A = its tile.
ParentSlot:
    ld a, c
    add a, LOW(MAP0 + 32 * PM_ROW + PM_COL)
    ld l, a
    ld a, HIGH(MAP0 + 32 * PM_ROW + PM_COL)
    adc a, 0
    ld h, a
    push hl
    ld hl, wName
    ld b, 0
    add hl, bc
    ld a, [hl]
    pop hl
    and a
    jr nz, .letter
    ld a, T_PM_LINE
    ret
.letter:
    add a, FONT_0 + 10 - 1      ; A is the font's 11th character
    ret

ParentUpdate:
    ld a, [wJoyPressed]
    ld b, a
    bit 3, b                    ; Start: keep it and go back
    jr nz, .done
    ld a, b
    and %00110000
    jr z, .ud
    ld a, [wParentSel]
    bit 4, b
    jr z, .left
    cp 7
    jr nc, .ud
    inc a
    jr .moved
.left:
    and a
    jr z, .ud
    dec a
.moved:
    ld [wParentSel], a
    ld hl, SfxTurn
    call SfxPlay
.ud:
    ld a, b
    and %11000000
    jp z, ParentDraw
    ld a, [wParentSel]
    ld e, a
    ld d, 0
    ld hl, wName
    add hl, de
    ld a, [hl]
    bit 6, b
    jr z, .down
    inc a                       ; up: the next letter (after Z, none)
    cp 27
    jr c, .set
    xor a
    jr .set
.down:
    and a
    jr nz, .d2
    ld a, 27
.d2:
    dec a
.set:
    ld [hl], a
    ld a, [wParentSel]
    ld c, a
    call ParentSlot
    ld [wJobTiles], a
    ld a, l
    ld [wJobDst], a
    ld a, h
    ld [wJobDst + 1], a
    xor a
    ld [wJobAttrs], a
    inc a
    ld [wJobW], a
    ld [wJobH], a
    ld [wJobOn], a
    ld hl, SfxClick
    call SfxPlay
    jr ParentDraw
.done:
    ; close up any gaps, so the name is the letters in order
    ld hl, wName
    ld de, wName
    ld b, 8
.c:
    ld a, [hl+]
    and a
    jr z, .skip
    ld [de], a
    inc de
.skip:
    dec b
    jr nz, .c
.z:
    ld a, e
    cp LOW(wName + 8)
    jr z, .saved
    xor a
    ld [de], a
    inc de
    jr .z
.saved:
    call SaveGame
    ld hl, SfxSticker
    call SfxPlay
    ld a, STATE_HUB
    jp GoTo

; The heart under the letter being changed.
ParentDraw:
    ld hl, ShadowOAM
    ld a, [wParentSel]
    add a, PM_COL
    add a, a
    add a, a
    add a, a
    add a, 8
    ld c, a
    ld a, [wFrame]
    and 16
    rrca
    rrca
    rrca
    rrca
    add a, PM_ROW * 8 + 10 + 16
    ld [hl+], a
    ld a, c
    ld [hl+], a
    ld a, T_HEART
    ld [hl+], a
    ld a, OAM_BANK1 | 6
    ld [hl+], a
    jp HideFrom
