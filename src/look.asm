; look.asm - the mirror: pick the princess's hair, skin and dress (bank 1).
;
; A big princess on the left and three rows on the right, each a little
; picture in the colour chosen now. Up/Down picks a row, Left/Right changes
; it, A is done. The colours change everywhere at once (they are palettes).

DEF LOOK_ROWS EQU 3

LookEnter:
    ld hl, $8010
    ld de, LookTiles
    ld bc, LookTilesEnd - LookTiles
    call LoadTiles
    ld hl, MAP0
    ld de, LookMap
    ld b, 18
    ld c, 20
    call LoadMap
    ld de, LookBgPal
    xor a
    ld b, 1
    call SetPals
    call LookPals
    xor a
    ld [wLookRow], a
    ld a, 140                   ; the hint points at the first row's arrows
    ld [wHintX], a
    ld hl, TuneTitle
    jp MusicPlay

; Background palettes 1-3 from the choices, and the princess sprites too.
LookPals:
    ld hl, wPalTarget + 8       ; 1: crown rows: gold, hair
    call LookBg
    ld de, PalGold + 2
    ld a, [de]
    ld [hl+], a
    inc de
    ld a, [de]
    ld [hl+], a
    call HairColour
    call InkColour
    call LookBg                 ; 2: face: skin, hair
    call SkinColour
    call HairColour
    call InkColour
    call LookBg                 ; 3: dress
    call DressColours
    call InkColour
    jp PrincessObjPals
LookBg:
    ld a, LOW(LOOK_BG)
    ld [hl+], a
    ld a, HIGH(LOOK_BG)
    ld [hl+], a
    ret

LookUpdate:
    ld a, [wJoyPressed]
    ld b, a
    and PAD_A
    jr nz, .done
    bit 6, b                    ; up
    jr nz, .up
    bit 7, b                    ; down
    jr nz, .down
    bit 4, b                    ; right
    jr nz, .right
    bit 5, b                    ; left
    jr nz, .left
    jr .draw
.up:
    ld a, [wLookRow]
    and a
    jr z, .draw
    dec a
    jr .row
.down:
    ld a, [wLookRow]
    cp LOOK_ROWS - 1
    jr z, .draw
    inc a
.row:
    ld [wLookRow], a
    ld hl, SfxClick
    call SfxPlay
    jr .draw
.right:
    ld c, 1
    jr .change
.left:
    ld c, -1
.change:
    ld a, [wLookRow]
    ld e, a
    ld d, 0
    ld hl, LookCounts
    add hl, de
    ld b, [hl]                  ; how many choices
    ld hl, wLookHair
    add hl, de
    ld a, [hl]
    add a, c
    cp b
    jr c, .ok
    ld a, b                     ; wrapped below 0 ($FF) or past the end
    dec a
    bit 7, c
    jr nz, .ok
    xor a
.ok:
    ld [hl], a
    call LookPals
    ld hl, SfxTwinkle
    call SfxPlay
    jr .draw
.done:
    xor a
    ld [wFirstRun], a
    call SaveGame
    ld hl, SfxOpen
    call SfxPlay
    ld a, STATE_HUB
    jp GoTo
.draw:
    ; the heart beside the row, and its arrows
    ld a, [wLookRow]
    ld e, a
    ld d, 0
    ld hl, LookRowY
    add hl, de
    ld a, [hl]
    ld [wHintY], a
    ld c, a                     ; row y
    ld hl, ShadowOAM
    add a, 16
    ld [hl+], a
    ld a, 74 + 8
    ld [hl+], a
    ld a, T_HEART
    ld [hl+], a
    ld a, OAM_BANK1 | 6
    ld [hl+], a
    ld a, [wFrame]
    and 16
    jr z, .hide
    ld a, c
    add a, 16
    ld [hl+], a
    ld a, 86 + 8
    ld [hl+], a
    ld a, T_ARROW_L
    ld [hl+], a
    ld a, OAM_BANK1 | 2
    ld [hl+], a
    ld a, c
    add a, 16
    ld [hl+], a
    ld a, 118 + 8
    ld [hl+], a
    ld a, T_ARROW_R
    ld [hl+], a
    ld a, OAM_BANK1 | 2
    ld [hl+], a
.hide:
    call HideFrom
    jp HintDraw

LookCounts:
    db NUM_HAIR, NUM_SKIN, NUM_DRESS
LookRowY:                       ; screen y of each row's picture
    db 3 * 8, 8 * 8, 13 * 8
