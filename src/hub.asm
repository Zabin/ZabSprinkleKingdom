; hub.asm - the unicorn carousel (bank 1).
;
; The background map is 32 tiles (256 px) wide and wraps, so it is a ring of
; four slots, 64 px apart, each with an icon on a pole. The ring position
; wHubPos picks the slot in front (pos & 3) and SCX centres it. The item list
; can be any length: the slot just off screen is redrawn with the next item
; before it scrolls into view. Left/Right turns the carousel; A opens the item
; in front. The unicorn (with the princess riding) bobs in front.

DEF KIND_BOOK    EQU 0
DEF KIND_LOOK    EQU 1
DEF KIND_GAME    EQU 2
DEF KIND_WRAPPED EQU 3

DEF HUB_TURN     EQU 16         ; frames per turn (4 px a frame)
DEF HUB_ARROWS   EQU 240        ; idle frames before the arrows blink

; HubItems (gen/hubitems.inc, made by build.py): 8 bytes each:
; kind, game bank, jingle, icon bank, icon picture (dw), icon palette (dw)
DEF HUB_ITEM EQU 8

HubEnter:
    ld hl, $8000
    ld de, HubTiles
    ld bc, HubTilesEnd - HubTiles
    call LoadTiles
    ld hl, MAP0
    ld de, HubMap
    ld b, 18
    ld c, 32
    call LoadMap
    ld de, HubBgPals
    xor a
    ld b, 8
    call SetPals
    ld de, PalUnicorn
    ld a, 8 + 3
    ld b, 1
    call SetPals
    ld a, [wLastItem]
    cp NUM_ITEMS
    jr c, .sel
    ld a, FIRST_ITEM
.sel:
    ld [wHubSel], a
    ld a, 128
    ld [wHubPos], a
    xor a
    ld [wHubMoveT], a
    ld [wHubDelay], a
    ld [wHubShake], a
    ld a, $FF
    ld [wHubQueue], a
    ld b, 0                     ; each slot's map: its own 16 tiles, palette 1 + slot
.slotmap:
    ld a, b
    add a, a
    add a, a
    add a, a
    add a, 4 * 32 + 2
    ld l, a
    ld h, HIGH(MAP0)
    ld a, b
    swap a
    add a, ICON_TILE0
    ld c, a
    ld e, 4
.srow:
    push hl
    ld d, 4
.scol:
    ld a, c
    ld [hl], a
    inc c
    ld a, 1
    ldh [rVBK], a
    ld a, b
    inc a
    ld [hl+], a
    xor a
    ldh [rVBK], a
    dec d
    jr nz, .scol
    pop hl
    ld a, l
    add a, 32
    ld l, a
    ld a, h
    adc a, 0
    ld h, a
    dec e
    jr nz, .srow
    inc b
    ld a, b
    cp 4
    jr nz, .slotmap
    ld c, -1                    ; the four slots' pictures: offsets -1 to 2
.slots:
    push bc
    ld a, c
    call HubItemAt
    ld b, a
    ld a, [wHubPos]
    add a, c
    and 3
    ld c, a
    ld a, b
    ld b, c
    call HubSlotPrep
    pop bc
    inc c
    ld a, c
    cp 3
    jr nz, .slots
    call DmaFlush
    call HubScx
    ld a, [wSCX]
    ldh [rSCX], a
    ld hl, TuneHub
    jp MusicPlay

; A = the item at offset A (-2..2) from the one in front.
HubItemAt:
    ld b, a
    ld a, [wHubSel]
    add a, b
    add a, NUM_ITEMS * 2        ; keep it positive
.mod:
    cp NUM_ITEMS
    ret c
    sub NUM_ITEMS
    jr .mod

; SCX that centres the front slot.
HubScx:
    ld a, [wHubPos]
    and 3
    swap a
    add a, a
    add a, a                    ; slot * 64
    sub 48
    ld [wSCX], a
    ret

; Item A into slot B (0-3): queue its picture into the slot's tiles and set
; the slot's palette (1 + slot).
HubSlotPrep:
    ld [wTmp + 6], a
    ld a, b
    ld [wTmp + 5], a
    ld a, [wTmp + 6]
    add a, a
    add a, a
    add a, a
    ld e, a
    ld d, 0
    ld hl, HubItems + 3
    add hl, de
    ld a, [hl+]
    ld [wTmp + 4], a            ; icon bank
    ld a, [hl+]
    ld e, a
    ld a, [hl+]
    ld d, a
    push de                     ; picture
    ld a, [hl+]
    ld e, a
    ld d, [hl]                  ; palette
    ld a, [wTmp + 5]
    inc a
    ld c, a
    ld b, 1
    ld a, [wTmp + 4]
    call SetPalsFromBank
    pop hl
    ld a, [wTmp + 5]
    swap a
    add a, ICON_TILE0
    ld e, a
    ld d, 0
    sla e
    rl d
    sla e
    rl d
    sla e
    rl d
    sla e
    rl d
    ld a, d
    add a, $80
    ld d, a
    ld b, 15
    ld c, 0
    ld a, [wTmp + 4]
    jp QueueDma

; HL = the record of the item in front.
HubFront:
    ld a, [wHubSel]
    add a, a
    add a, a
    add a, a
    ld e, a
    ld d, 0
    ld hl, HubItems
    add hl, de
    ret

HubUpdate:
    call HubDraw
    ld a, [wHubMoveT]
    and a
    jr nz, .moving
    ld a, [wHubDelay]
    and a
    jr z, .input
    dec a
    ld [wHubDelay], a
    ret nz
    ld a, -4                    ; the new item is drawn: turn left now
    ld [wHubDir], a
    ld a, HUB_TURN
    ld [wHubMoveT], a
    ret
.input:
    ld a, [wHubShake]
    and a
    jr z, .noshake
    dec a
    ld [wHubShake], a
.noshake:
    ld a, [wJoyHeld]
    bit 4, a                    ; PAD_RIGHT
    jr nz, .right
    bit 5, a                    ; PAD_LEFT
    jr nz, .left
    ld a, [wJoyPressed]
    and PAD_A
    jp nz, .open
    ret
.right:
    ld hl, wHubPos
    inc [hl]
    ld a, 1
    call HubItemAt
    ld [wHubSel], a
    ld a, 4
    ld [wHubDir], a
    ld a, HUB_TURN
    ld [wHubMoveT], a
    ld hl, SfxTurn
    jp SfxPlay
.left:
    ld a, -2                    ; the item two to the left goes in the slot that will come in
    call HubItemAt
    ld b, a
    ld a, [wHubPos]
    sub 2
    and 3
    ld c, a
    ld a, b
    ld b, c
    call HubSlotPrep
    ld hl, wHubPos
    dec [hl]
    ld a, -1
    call HubItemAt
    ld [wHubSel], a
    ld a, 3
    ld [wHubDelay], a
    ld hl, SfxTurn
    jp SfxPlay
.moving:
    ld a, [wHubDir]
    ld b, a
    ld a, [wSCX]
    add a, b
    ld [wSCX], a
    ld hl, wHubMoveT
    dec [hl]
    ret nz
    call HubScx                 ; land exactly
    ld a, [wHubSel]
    ld [wLastItem], a
    ld a, [wHubDir]
    bit 7, a
    jr nz, .jingle
    ld a, 2                     ; turned right: the next item goes in on the right
    call HubItemAt
    ld b, a
    ld a, [wHubPos]
    add a, 2
    and 3
    ld c, a
    ld a, b
    ld b, c
    call HubSlotPrep
.jingle:
    call HubFront
    inc hl
    inc hl
    ld a, [hl]
    add a, a
    ld e, a
    ld d, 0
    ld hl, Jingles
    add hl, de
    ld a, [hl+]
    ld h, [hl]
    ld l, a
    jp SfxPlay
.open:
    call HubFront
    ld a, [hl+]
    cp KIND_WRAPPED
    jr z, .wrapped
    ld b, a
    ld a, [hl]
    ld c, a                     ; bank
    push bc
    ld a, [wHubSel]
    ld [wLastItem], a
    call SaveGame
    ld hl, SfxOpen
    call SfxPlay
    pop bc
    ld a, b
    cp KIND_BOOK
    jr nz, .notbook
    xor a
    ld [wBookPage], a
    ld [wBookSel], a
    ld a, STATE_BOOK
    jp GoTo
.notbook:
    ld a, b
    cp KIND_LOOK
    ld a, STATE_LOOK
    jp z, GoTo
    ld a, c
    jp StartGame
.wrapped:
    ld a, 24                    ; not yet: the unicorn shakes its head
    ld [wHubShake], a
    ld hl, SfxNope
    jp SfxPlay

; The princess on the unicorn, the sparkles round the front icon, and the arrows.
HubDraw:
    ld a, [wFrame]
    ld b, a
    ld a, [wHubMoveT]
    and a
    ld a, b
    jr nz, .fast
    srl a
.fast:
    srl a
    and 15
    ld e, a
    ld d, 0
    ld hl, BobTab
    add hl, de
    ld a, [hl]
    ld [wTmp], a                ; bob 0-3
    ld c, 0                     ; shake: +-2 px
    ld a, [wHubShake]
    and a
    jr z, .still
    and 4
    ld c, 2
    jr z, .still
    ld c, -2
.still:
    ld a, c
    ld [wTmp + 1], a
    ld hl, ShadowOAM
    ld a, [wTmp]
    add a, 63
    ld b, a
    ld a, [wTmp + 1]
    add a, 71
    ld c, a
    call DrawPrincess
    ld a, [wTmp]
    add a, 76
    ld b, a
    ld a, [wTmp + 1]
    add a, 64
    ld c, a
    ld d, T_UNICORN
    ld e, OAM_BANK1 | 3
    ld a, 4
    ld [wObjCols], a
    ld a, 2
    ld [wObjRows], a
    call ObjPic
    ; sparkles round the front icon (sprites 14-17)
    ld de, HubSparks
    ld b, 0
.sp:
    ld a, [wFrame]
    swap a
    add a, b
    and 1
    jr z, .spoff
    ld a, [de]
    add a, 16
    ld [hl+], a
    inc de
    ld a, [de]
    add a, 8
    ld [hl+], a
    inc de
    ld a, T_SPARKLE
    ld [hl+], a
    ld a, OAM_BANK1 | 2
    ld [hl+], a
    jr .spn
.spoff:
    xor a
    ld [hl+], a
    inc hl
    inc hl
    inc hl
    inc de
    inc de
.spn:
    inc b
    ld a, b
    cp 4
    jr nz, .sp
    ; the arrows blink after a while with nothing pressed (sprites 18-19)
    ld a, [wHubMoveT]
    and a
    jr nz, .noarrows
    ld a, [wIdle + 1]
    and a
    jr nz, .arrows
    ld a, [wIdle]
    cp HUB_ARROWS
    jr c, .noarrows
.arrows:
    ld a, [wFrame]
    and 16
    jr z, .noarrows
    ld a, 40 + 16
    ld [hl+], a
    ld a, 44 + 8
    ld [hl+], a
    ld a, T_ARROW_L
    ld [hl+], a
    ld a, OAM_BANK1 | 2
    ld [hl+], a
    ld a, 40 + 16
    ld [hl+], a
    ld a, 108 + 8
    ld [hl+], a
    ld a, T_ARROW_R
    ld [hl+], a
    ld a, OAM_BANK1 | 2
    ld [hl+], a
.noarrows:
    jp HideFrom

HubSparks:                      ; y, x on screen round the front icon
    db 26, 58, 26, 98, 62, 98, 62, 58
