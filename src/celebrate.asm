; celebrate.asm - the end of every round: sprinkles, a fanfare and a sticker.
;
; The game's last picture stays behind. A burst of sprinkles flies out, the
; sticker drops in and bounces, then it goes in the book and the carousel
; comes back. The sticker is the one from the game's set R has fewest of.

DEF CELEB_ADD  EQU 60           ; frame the sticker is added and saved
DEF CELEB_SKIP EQU 100          ; from here A goes home early
DEF CELEB_END  EQU 200

; Called from StGame with the game's bank in place.
CelebStart:
    ld a, STATE_CELEB
    ld [wState], a
    xor a
    ld [wCelebT], a
    ld [wGameDone], a
    call MusicStop
    call ClearOam
    ; pick the sticker: fewest owned, ties from a random start
    ld a, [GAME_STK]
    ld [wTmp], a
    ld a, [GAME_STK + 1]
    ld [wTmp + 1], a
    ld e, a
    call RandBelow
    ld [wTmp + 2], a
    ld a, $FF
    ld [wTmp + 3], a
    ld b, 0
.pick:
    ld a, [wTmp + 2]
    add a, b
    ld c, a
    ld a, [wTmp + 1]
    ld e, a
    ld a, c
.mod:
    cp e
    jr c, .ok
    sub e
    jr .mod
.ok:
    ld c, a
    ld a, [wTmp]
    add a, c
    ld c, a                     ; sticker id
    ld e, a
    ld d, 0
    ld hl, wStickers
    add hl, de
    ld a, [wTmp + 3]
    ld d, a
    ld a, [hl]
    cp d
    jr nc, .next
    ld [wTmp + 3], a
    ld a, c
    ld [wCelebSticker], a
.next:
    inc b
    ld a, [wTmp + 1]
    cp b
    jr nz, .pick
    ; its palette into sprite palette 7
    ld a, [wCelebSticker]
    add a, a
    add a, a
    add a, a
    ld e, a
    ld d, 0
    ld hl, StickerPals
    add hl, de
    ld d, h
    ld e, l
    ld a, 8 + 7
    ld b, 1
    call SetPals
    ld hl, SfxFanfare
    jp SfxPlay

CelebUpdate:
    ld hl, wCelebT
    ld a, [hl]
    inc a
    jr z, .keep
    ld [hl], a
.keep:
    ld a, [hl]
    cp CELEB_ADD
    call z, .add
    ld a, [wCelebT]
    cp CELEB_END
    jr nc, .home
    cp CELEB_SKIP
    jr c, .draw
    ld a, [wJoyPressed]
    and PAD_A
    jr z, .draw
.home:
    ld a, STATE_HUB
    jp GoTo
.draw:
    ld hl, ShadowOAM
    ; the sticker drops in from frame 10
    ld a, [wCelebT]
    sub 10
    jr c, .nosticker
    cp DROP_LEN
    jr c, .drop
    ld a, DROP_LEN - 1
.drop:
    ld e, a
    ld d, 0
    push hl
    ld hl, DropTab
    add hl, de
    ld b, [hl]
    pop hl
    ld a, [wCelebSticker]
    swap a                      ; 16 tiles each
    add a, STICKER_TILE0
    ld d, a
    ld c, 64
    ld e, OAM_BANK1 | 7
    ld a, 4
    ld [wObjCols], a
    ld a, 2
    ld [wObjRows], a
    call ObjPic
    jr .confetti
.nosticker:
    ld b, 8
    xor a
.hide8:
    ld [hl+], a
    inc hl
    inc hl
    inc hl
    dec b
    jr nz, .hide8
.confetti:
    ; HL = sprite 8: 12 sprinkles for the first CONF_LEN frames
    ld a, [wCelebT]
    cp CONF_LEN
    jr nc, .sparkles
    ld e, a                     ; DE = t * 24
    ld d, 0
    push hl
    ld h, d
    ld l, e
    add hl, hl
    add hl, de
    add hl, hl
    add hl, hl
    add hl, hl
    ld de, ConfettiTab
    add hl, de
    ld d, h
    ld e, l
    pop hl
    ld b, 0
.conf:
    ld a, [de]
    inc de
    add a, 64 + 16              ; centre y 64, plus the sprite offset
    ld [hl+], a
    ld a, [de]
    inc de
    add a, 80 + 8 - 4
    ld [hl+], a
    ld a, b
    and 3
    cp 3
    jr nz, .k
    xor a
.k:
    add a, a
    add a, T_CONFETTI
    ld [hl+], a
    ld a, OAM_BANK1 | 6
    ld [hl+], a
    inc b
    ld a, b
    cp 12
    jr nz, .conf
    ret
.sparkles:
    ; four sparkles round the sticker, twinkling in turn
    ld de, SparkleSpots
    ld b, 0
.sp:
    ld a, [wFrame]
    rrca
    rrca
    rrca
    add a, b
    and 1
    jr z, .off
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
.off:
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
    jp HideFrom

; The sticker goes in the book, the round is counted, and it is all saved.
.add:
    ld a, [wCelebSticker]
    ld e, a
    ld d, 0
    ld hl, wStickers
    add hl, de
    ld a, [hl]
    cp 99
    jr nc, .full
    inc [hl]
.full:
    ld a, [wGameNum]
    ld e, a
    ld hl, wRounds
    add hl, de
    inc [hl]
    jr nz, .counted
    dec [hl]
.counted:
    ld hl, SfxSticker
    call SfxPlay
    jp SaveGame

SparkleSpots:                   ; y, x on screen round the sticker
    db 44, 56, 46, 100, 92, 58, 90, 98
