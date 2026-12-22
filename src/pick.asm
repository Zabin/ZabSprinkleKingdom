; pick.asm - the "pick the one that matches" engine (bank 0), shared by games.
;
; The screen: a row of dots at the top (one per question in the round), a row
; of 1-4 prompt cards, and 2-3 choice cards below them. In row mode the
; princess walks under the choice cards (Left/Right) and A picks the one above
; her. In diamond mode the choices sit up, left, right and down round one
; prompt card in the middle, and pressing a direction picks that card.
; A right pick: a rising note, sparkles and a dot. A wrong one: a soft boing
; and another go. Nothing is ever lost.
;
; A game using it: in Enter set wPkMode, wPkN (prompts), wPkC (choices) and
; wPkGoal, load its own background (tile 0 blank, palette 0 = background,
; accent, light, ink), then call PickEnter. Every frame call PickUpdate. Its
; header's GAME_QUESTION entry fills wPkPics (pictures 0-3 prompts, 4-6
; choices: picture address, palette address, both in the game's bank) and
; wPkRight (0-2, or 0-3 in diamond mode).
;
; Card pictures are 32x32 in background tile order, 16-aligned for DMA.

DEF PK_ROW     EQU 0
DEF PK_DIAMOND EQU 1
DEF PK_PROMPT_TILES EQU $40     ; prompt card k: tiles $40 + 16k
DEF PK_CHOICE_TILES EQU $80     ; choice card j: tiles $80 + 16j (diamond: 4 choices from $80)
DEF PK_PRINCESS_Y EQU 112
DEF PK_RIGHT_T EQU 50
DEF PK_WRONG_T EQU 24
DEF PK_DONE_T  EQU 50
DEF PK_HELP_AFTER EQU 3        ; misses on one question before the princess shows the way

DEF PKS_NEW    EQU 0
DEF PKS_LOAD   EQU 1
DEF PKS_ASK    EQU 2
DEF PKS_RIGHT  EQU 3
DEF PKS_WRONG  EQU 4
DEF PKS_DONE   EQU 5

PickEnter:
    xor a
    ld [wPkState], a
    ld [wPkSel], a
    ld [wPkCount], a
    ld [wBurstT], a
    ; prompt cards
    ld a, [wPkMode]
    and a
    jr nz, .diamond
    ld a, [wPkN]
    dec a
    add a, a
    add a, a
    ld e, a
    ld d, 0
    ld hl, PkPromptCols
    add hl, de
    ld b, 0
.prompt:
    push hl
    ld a, [hl]
    add a, LOW(MAP0 + 32 * 3)
    ld l, a
    ld a, HIGH(MAP0 + 32 * 3)
    adc a, 0
    ld h, a
    ld a, b
    swap a
    add a, PK_PROMPT_TILES
    ld d, a
    ld a, b
    inc a
    ld e, a
    call PutCard
    pop hl
    inc hl
    inc b
    ld a, [wPkN]
    cp b
    jr nz, .prompt
    ; choice cards
    ld a, [wPkC]
    sub 2
    ld e, a
    add a, a
    add a, e                    ; * 3
    ld e, a
    ld d, 0
    ld hl, PkChoiceCols
    add hl, de
    ld b, 0
.choice:
    push hl
    ld a, [hl]
    add a, LOW(MAP0 + 32 * 10)
    ld l, a
    ld a, HIGH(MAP0 + 32 * 10)
    adc a, 0
    ld h, a
    ld a, b
    swap a
    add a, PK_CHOICE_TILES
    ld d, a
    ld a, b
    add a, 5
    ld e, a
    call PutCard
    pop hl
    inc hl
    inc b
    ld a, [wPkC]
    cp b
    jr nz, .choice
    call PkCardX
    ld [wPkX], a
    jr .dots
.diamond:
    ld hl, MAP0 + 32 * 7 + 8    ; the prompt in the middle
    ld d, PK_PROMPT_TILES
    ld e, 1
    call PutCard
    ld b, 0
.dcard:
    ld a, b
    add a, a
    ld e, a
    ld d, 0
    ld hl, PkDiamondSpots
    add hl, de
    ld a, [hl+]
    ld h, [hl]
    ld l, a
    ld a, b
    swap a
    add a, PK_CHOICE_TILES
    ld d, a
    ld a, b
    add a, 4                    ; palettes 4-7
    ld e, a
    call PutCard
    inc b
    ld a, b
    cp 4
    jr nz, .dcard
.dots:
    ld a, [wPkGoal]
    jp DotsInit

; A 4x4 card at map HL: tiles from D (row by row), palette E (LCD off).
PutCard:
    push bc
    ld c, 4
.row:
    push hl
    ld b, 4
.col:
    ld a, d
    ld [hl], a
    inc d
    ld a, 1
    ldh [rVBK], a
    ld a, e
    ld [hl+], a
    xor a
    ldh [rVBK], a
    dec b
    jr nz, .col
    pop hl
    ld a, l
    add a, 32
    ld l, a
    ld a, h
    adc a, 0
    ld h, a
    dec c
    jr nz, .row
    pop bc
    ret

; A = screen x of the left edge of choice card wPkSel (row mode).
PkCardX:                        ; A = pixel x of the selected choice card (keeps HL)
    push hl
    ld a, [wPkC]
    sub 2
    ld e, a
    add a, a
    add a, e
    ld e, a
    ld a, [wPkSel]
    add a, e
    ld e, a
    ld d, 0
    ld hl, PkChoiceCols
    add hl, de
    ld a, [hl]
    pop hl
    add a, a
    add a, a
    add a, a
    ret

PkPromptCols:                   ; by count 1-4: map columns of each card
    db 8, 0, 0, 0
    db 5, 11, 0, 0
    db 2, 8, 14, 0
    db 0, 5, 10, 15
PkChoiceCols:                   ; by count 2-3
    db 4, 12, 0
    db 2, 8, 14
PkDiamondSpots:                 ; up, right, down, left (the d-pad bits 6, 4, 7, 5)
    dw MAP0 + 32 * 2 + 8, MAP0 + 32 * 7 + 14, MAP0 + 32 * 12 + 8, MAP0 + 32 * 7 + 2

PickUpdate:
    ld a, [wPkState]
    add a, a
    ld e, a
    ld d, 0
    ld hl, .table
    add hl, de
    ld a, [hl+]
    ld h, [hl]
    ld l, a
    call .jump
    jp PkDraw
.jump:
    jp hl
.table:
    dw PkNew, PkLoad, PkAsk, PkRight, PkWrong, PkDone

; A new question: hide the cards, ask the game, copy the pictures in.
PkNew:
    xor a
    ld [wPkMiss], a
    call PkHide
    call GAME_QUESTION
    jr PkNewPics

; Palettes 1-7 all the background colour, so the cards vanish.
PkHide:
    ld hl, wPalTarget + 8
    ld b, 7 * 4
.hide:
    ld a, [wPalTarget]
    ld [hl+], a
    ld a, [wPalTarget + 1]
    ld [hl+], a
    dec b
    jr nz, .hide
    ld a, 1
    ld [wPalDirty], a
    ret

PkNewPics:
    ld b, 0
.pic:
    call PkSlot                 ; DE = VRAM address of picture B, or carry if unused
    jr c, .skip
    push bc
    ld a, b
    add a, a
    add a, a
    ld l, a
    ld h, 0
    push de
    ld de, wPkPics
    add hl, de
    pop de
    ld a, [hl+]
    ld h, [hl]
    ld l, a
    ld a, [wCurBank]
    ld b, 15
    ld c, 0
    call QueueDma
    pop bc
.skip:
    inc b
    ld a, b
    cp 8
    jr nz, .pic
    ld a, PKS_LOAD
    ld [wPkState], a
    ret

; Picture slot B (0-3 prompts, 4-7 choices): DE = its tiles' VRAM address; carry if not used.
PkSlot:
    ld a, b
    cp 4
    jr nc, .choice
    ld a, [wPkMode]
    and a
    ld a, 1                     ; diamond: one prompt
    jr nz, .np
    ld a, [wPkN]
.np:
    ld c, a
    ld a, b
    cp c
    ccf
    ret c
    swap a
    add a, PK_PROMPT_TILES
    jr .addr
.choice:
    ld a, [wPkMode]
    and a
    ld a, 4
    jr nz, .nc
    ld a, [wPkC]
.nc:
    add a, 4
    ld c, a
    ld a, b
    cp c
    ccf
    ret c
    sub 4
    swap a
    add a, PK_CHOICE_TILES
.addr:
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
    and a
    ret

; Wait for the pictures, then show them.
PkLoad:
    ld a, [wDmaTail]
    and a
    ret nz
    ld b, 0
.pal:
    push bc
    call PkSlot
    pop bc
    jr c, .next
    push bc
    ld a, b
    add a, a
    add a, a
    add a, 2
    ld l, a
    ld h, 0
    ld de, wPkPics
    add hl, de
    ld a, [hl+]
    ld e, a
    ld d, [hl]
    ; palette: slot + 1, but diamond choices use their slot number (4-7)
    ld a, b
    inc a
    ld c, a
    ld a, b
    cp 4
    jr c, .pp
    ld a, [wPkMode]
    and a
    jr z, .pp
    ld c, b
.pp:
    ld a, c
    ld b, 1
    call SetPals
    pop bc
.next:
    inc b
    ld a, b
    cp 8
    jr nz, .pal
    ld hl, SfxTwinkle
    call SfxPlay
    ld a, PKS_ASK
    ld [wPkState], a
    ret

PkAsk:
    ld a, [wJoyPressed]
    ld b, a
    ld a, [wPkMode]
    and a
    jr nz, .diamond
    ld a, [wPkSel]
    bit 5, b                    ; left
    jr z, .r
    and a
    jr z, .r
    dec a
    ld [wPkSel], a
    call .moved
.r:
    ld a, [wPkSel]
    bit 4, b                    ; right
    jr z, .a
    inc a
    ld c, a
    ld a, [wPkC]
    cp c
    jr z, .a
    ld a, c
    ld [wPkSel], a
    call .moved
.a:
    ld a, b
    and PAD_A
    ret z
    jr .pick
.moved:
    push bc
    ld hl, SfxClick
    call SfxPlay
    pop bc
    ret
.diamond:
    ld c, 0                     ; up, right, down, left
    bit 6, b
    jr nz, .dpick
    inc c
    bit 4, b
    jr nz, .dpick
    inc c
    bit 7, b
    jr nz, .dpick
    inc c
    bit 5, b
    jr nz, .dpick
    ld a, b
    and PAD_A
    ret z
    call PkMissed               ; A alone: after a few, A picks the right box
    jr nc, .pick
    ld hl, SfxClick             ; until then a little sound (the d-pad hint shows)
    jp SfxPlay
.dpick:
    ld a, c
    ld [wPkSel], a
.pick:
    ld a, [wPkRight]
    ld b, a
    ld a, [wPkSel]
    cp b
    jr nz, .wrong
    ld a, PKS_RIGHT
    ld [wPkState], a
    ld a, PK_RIGHT_T
    ld [wPkTimer], a
    ld a, [wPkCount]
    ld e, a
    inc a
    ld [wPkCount], a
    push de
    call DotFill
    pop de
    ld d, 0
    ld hl, PopScale
    add hl, de
    ld a, [hl]
    call SfxNote
    call PkSelXY
    jp Burst
.wrong:
    call PkMissed
    ld a, PKS_WRONG
    ld [wPkState], a
    ld a, PK_WRONG_T
    ld [wPkTimer], a
    ld hl, SfxBoing
    jp SfxPlay

; B = y, C = x (screen) of the middle of the chosen card.
PkSelXY:
    ld a, [wPkMode]
    and a
    jr nz, .d
    call PkCardX
    add a, 16
    ld c, a
    ld b, 80 + 16
    ret
.d:
    ld a, [wPkSel]
    add a, a
    ld e, a
    ld d, 0
    ld hl, PkDiamondXY
    add hl, de
    ld b, [hl]
    inc hl
    ld c, [hl]
    ret
PkDiamondXY:                    ; y, x of each card's middle
    db 32, 80, 72, 128, 112, 80, 72, 32

PkRight:
    ld hl, wPkTimer
    dec [hl]
    ret nz
    ld a, [wPkCount]
    ld b, a
    ld a, [wPkGoal]
    cp b
    ld a, PKS_NEW
    jr nz, .set
    ld a, PK_DONE_T
    ld [wPkTimer], a
    call PkHide                 ; clear the stage for the sticker
    ld a, PKS_DONE
.set:
    ld [wPkState], a
    ret

; Another miss on this question. After PK_HELP_AFTER, the princess goes to the
; right card by herself (in a diamond, A picks it), so nobody is stuck: carry
; clear once that help is on.
PkMissed:
    ld hl, wPkMiss
    inc [hl]
    ld a, [hl]
    cp PK_HELP_AFTER
    ret c
    ld a, [wPkRight]
    ld [wPkSel], a
    and a
    ret

PkWrong:
    ld hl, wPkTimer
    dec [hl]
    ret nz
    ld a, PKS_ASK
    ld [wPkState], a
    ret

PkDone:
    ld hl, wPkTimer
    dec [hl]
    ret nz
    ld a, 1
    ld [wGameDone], a
    ret

; The princess under the chosen card (row mode) and a heart over it.
PkDraw:
    ld hl, ShadowOAM
    ld a, [wPkMode]
    and a
    jr nz, .heart
    call PkCardX
    add a, 8
    ld b, a
    ld a, [wPkX]                ; walk toward it, 4 px a frame
    cp b
    jr z, .there
    jr c, .right
    sub 4
    jr .walk
.right:
    add a, 4
.walk:
    ld [wPkX], a
.there:
    ld c, a
    ld a, [wPkState]
    cp PKS_WRONG
    jr nz, .still
    ld a, [wPkTimer]            ; a little shake for "not that one"
    and 4
    ld a, c
    jr z, .sl
    add a, 2
    jr .sh
.sl:
    sub 2
.sh:
    ld c, a
.still:
    ld a, c
    ld [wHintX], a
    ld b, PK_PRINCESS_Y
    ld a, PK_PRINCESS_Y - 20
    ld [wHintY], a
    call DrawPrincess
.heart:
    ld a, [wPkState]
    cp PKS_ASK
    jr nz, .noheart
    ld a, [wPkMode]
    and a
    jr nz, .noheart
    call PkCardX
    add a, 12
    ld c, a
    ld a, [wFrame]
    and 16
    rrca
    rrca
    rrca
    rrca
    ld b, a
    ld a, 66
    sub b
    ld b, a
    ld a, b
    add a, 16
    ld [hl+], a
    ld a, c
    add a, 8
    ld [hl+], a
    ld a, T_HEART
    ld [hl+], a
    ld a, OAM_BANK1 | 6
    ld [hl+], a
.noheart:
    ld a, [wPkMode]
    and a
    jr z, .end
    ld a, 72                    ; diamond: the hint sits on the middle card
    ld [wHintX], a
    ld a, 80
    ld [wHintY], a
.end:
    jp HideFrom

; ---------------------------------------------------------------- dots and sparkles (any game)
; A row of A dots, centred on map row 1 (kernel tiles in VRAM bank 1, palette 0).
DotsInit:
    ld b, a
    ld [wDotN], a
    xor a
    ld [wDotPend], a
    ld a, 20
    sub b
    srl a
    ld [wDotX], a
    ld e, a
    ld d, 0
    ld hl, MAP0 + 32
    add hl, de
.d:
    ld a, T_DOT_EMPTY
    ld [hl], a
    ld a, 1
    ldh [rVBK], a
    ld a, OAM_BANK1
    ld [hl+], a
    xor a
    ldh [rVBK], a
    dec b
    jr nz, .d
    ret

; Fill dot E (from 0) by a VBlank job. If the job buffer is busy this frame,
; it waits in wDotPend and the kernel tries again next frame (DotRetry).
DotFill:
    ld a, [wDotN]
    cp e
    ret c
    ret z
    ld a, [wJobOn]
    and a
    jr z, .free
    ld a, e
    inc a
    ld [wDotPend], a
    ret
.free:
    ld a, [wDotX]
    add a, e
    add a, LOW(MAP0 + 32)
    ld [wJobDst], a
    ld a, HIGH(MAP0 + 32)
    ld [wJobDst + 1], a
    ld a, 1
    ld [wJobW], a
    ld [wJobH], a
    ld a, T_DOT_FULL
    ld [wJobTiles], a
    ld a, OAM_BANK1
    ld [wJobAttrs], a
    ld a, 1
    ld [wJobOn], a
    ret

; Called by the kernel every game frame: a dot that had to wait goes in now.
DotRetry:
    ld a, [wDotPend]
    and a
    ret z
    ld a, [wJobOn]
    and a
    ret nz
    ld a, [wDotPend]
    dec a
    ld e, a
    xor a
    ld [wDotPend], a
    jp DotFill

; Start a burst of sparkles centred at screen Y=B, X=C (drawn by the kernel, sprites 30-35).
Burst:
    ld a, b
    ld [wBurstY], a
    ld a, c
    ld [wBurstX], a
    ld a, 20
    ld [wBurstT], a
    ret

BurstDraw:
    ld hl, ShadowOAM + OAM_BURST
    ld a, [wBurstT]
    and a
    jr z, .hide
    dec a
    ld [wBurstT], a
    ld c, a                     ; frame 0-19 = 19 - timer
    ld a, 19
    sub c
    ld c, a
    add a, a
    add a, c
    add a, a
    add a, a                    ; * 12
    ld e, a
    ld d, 0
    push hl
    ld hl, BurstTab
    add hl, de
    ld d, h
    ld e, l
    pop hl
    ld b, 6
.s:
    ld a, [de]
    inc de
    ld c, a
    ld a, [wBurstY]
    add a, c
    add a, 16 - 8
    ld [hl+], a
    ld a, [de]
    inc de
    ld c, a
    ld a, [wBurstX]
    add a, c
    add a, 8 - 4
    ld [hl+], a
    ld a, T_SPARKLE
    ld [hl+], a
    ld a, OAM_BANK1 | 2
    ld [hl+], a
    dec b
    jr nz, .s
    ret
.hide:
    ld b, 6
    xor a
.h:
    ld [hl+], a
    inc hl
    inc hl
    inc hl
    dec b
    jr nz, .h
    ret

; ---------------------------------------------------------------- a matching question
; The usual question: one item for the prompt card, the same item and some
; others for the choice cards. Set first (pointers into the game's bank):
;   wPmP = prompt pictures (dw per item), wPmC = choice pictures (dw per item),
;   wPmPal = palettes (dw each), wPmK = items to pick from, wPmPalN = palettes.
PickMatch:
    ld a, [wPmK]
    ld e, a
    call RandBelow
    ld b, a
    ld a, [wPmLast]
    cp b
    jr nz, .new
    ld a, b                     ; not the same item twice running
    inc a
    ld b, a
    ld a, [wPmK]
    cp b
    jr nz, .new
    ld b, 0
.new:
    ld a, b
    ld [wPmLast], a
    ; fall through
; The same, with the right item given: B (from 0).
PickMatchItem:
    ld a, b
    ld [wTmp + 1], a            ; the right item
    ld a, [wPkMode]
    and a
    ld a, 4
    jr nz, .cc
    ld a, [wPkC]
.cc:
    ld [wTmp], a                ; how many choices
    ld e, a
    call RandBelow
    ld [wPkRight], a
    ; the items on the choice cards, all different
    ld c, 0
.item:
    ld a, [wPkRight]
    cp c
    jr nz, .other
    ld a, [wTmp + 1]
    jr .put
.other:
    ld a, [wPmK]
    ld e, a
    call RandBelow
    ld b, a
    ld a, [wTmp + 1]
    cp b
    jr z, .other
    ld hl, wPmItems             ; not one already on a card
    ld d, c
.chk:
    ld a, d
    and a
    jr z, .fresh
    ld a, [hl+]
    cp b
    jr z, .other
    dec d
    jr .chk
.fresh:
    ld a, b
.put:
    ld e, c
    ld d, 0
    ld hl, wPmItems
    add hl, de
    ld [hl], a
    inc c
    ld a, [wTmp]
    cp c
    jr nz, .item
    ; the prompt card
    ld a, [wTmp + 1]
    ld b, a
    ld hl, wPmP
    call PmWord
    ld hl, wPkPics
    call PmPic
    ; the choice cards
    ld c, 0
.card:
    ld e, c
    ld d, 0
    ld hl, wPmItems
    add hl, de
    ld a, [hl]
    ld b, a
    ld hl, wPmC
    call PmWord
    ld a, c
    add a, 4
    add a, a
    add a, a
    ld l, a
    ld h, 0
    push de
    ld de, wPkPics
    add hl, de
    pop de
    call PmPic
    inc c
    ld a, [wTmp]
    cp c
    jr nz, .card
    ret

; DE = word A of the table whose address is stored at HL.
PmWord:
    push bc
    ld b, a
    ld a, [hl+]
    ld h, [hl]
    ld l, a
    ld a, b
    add a, a
    add a, l
    ld l, a
    ld a, h
    adc a, 0
    ld h, a
    ld e, [hl]
    inc hl
    ld d, [hl]
    pop bc
    ret
; Picture DE and a palette into the wPkPics entry at HL: random, or the
; item's own (B = item) when wPmFixPal is set.
PmPic:
    ld a, e
    ld [hl+], a
    ld a, d
    ld [hl+], a
    push hl
    push bc
    ld a, [wPmPalN]
    ld e, a
    ld a, [wPmFixPal]
    and a
    jr z, .rnd
    ld a, b
.mod:
    cp e
    jr c, .got
    sub e
    jr .mod
.rnd:
    call RandBelow
.got:
    ld hl, wPmPal
    call PmWord
    pop bc
    pop hl
    ld a, e
    ld [hl+], a
    ld [hl], d
    ret

; ---------------------------------------------------------------- a question from a table
; For games whose questions are made by the build (patterns, which-has-more,
; missing letters). wPtQ points at this level's table: db count, then count
; questions of 10 bytes: prompt items 0-3, choice items 0-3, right choice, 0.
PickTable:
    ld a, [wPtQ]
    ld l, a
    ld a, [wPtQ + 1]
    ld h, a
    ld e, [hl]
    inc hl
    push hl
.again:
    call RandBelow
    ld b, a
    ld a, [wPmLast]
    cp b
    jr z, .again
    ld a, b
    ld [wPmLast], a
    pop hl
    ld e, b
    ld d, 0
    sla e
    rl d                        ; * 2
    add hl, de
    sla e
    rl d
    sla e
    rl d                        ; * 8
    add hl, de
    ld a, l
    ld [wTmp + 2], a
    ld a, h
    ld [wTmp + 3], a
    ld c, 0
.prompt:
    ld a, [wPkN]
    cp c
    jr z, .choices
    call .item
    ld hl, wPmP
    call PmWord
    ld a, c
    add a, a
    add a, a
    ld l, a
    ld h, 0
    push de
    ld de, wPkPics
    add hl, de
    pop de
    call PmPic
    inc c
    jr .prompt
.choices:
    ld c, 4
.choice:
    ld a, [wPkMode]
    and a
    ld a, 4 + 4                 ; diamond: always 4
    jr nz, .cmax
    ld a, [wPkC]
    add a, 4
.cmax:
    cp c
    jr z, .right
    call .item
    ld hl, wPmC
    call PmWord
    ld a, c
    add a, a
    add a, a
    ld l, a
    ld h, 0
    push de
    ld de, wPkPics
    add hl, de
    pop de
    call PmPic
    inc c
    jr .choice
.right:
    ld c, 8
    call .item
    ld [wPkRight], a
    ret
; A = B = byte C of the question.
.item:
    ld a, [wTmp + 2]
    add a, c
    ld l, a
    ld a, [wTmp + 3]
    adc a, 0
    ld h, a
    ld a, [hl]
    ld b, a
    ret
