; rainbow.asm - Rainbow Countdown: count down, then fly over the rainbow.
;
; A big 5 is on the sign. A (or B) counts down: 4, 3, 2, 1, each a note lower,
; and the next A blasts the unicorn off over the rainbow. Up/Down steers her
; to catch the stars that come; stars near her drift toward her, so even with
; no steering they get caught in the end. Each star is a dot. After a few
; stars she lands and the countdown starts again (2, 2 or 3 flights a round).

DEF RC_UX       EQU 20          ; the unicorn's x while flying
DEF RC_STARS    EQU 3
DEF RC_PER      EQU 5           ; stars per flight
DEF RC_SPAWN_T  EQU 50

DEF RCS_COUNT   EQU 0
DEF RCS_FLY     EQU 1
DEF RCS_LAND    EQU 2

; ---- variables in wGame ----
DEF gRcState    EQU wGame + 0
DEF gRcNum      EQU wGame + 1   ; the number on the sign (5 .. 1)
DEF gRcFlights  EQU wGame + 2   ; flights left after this one
DEF gRcUY       EQU wGame + 3
DEF gRcCaught   EQU wGame + 4
DEF gRcDots     EQU wGame + 5
DEF gRcSpawn    EQU wGame + 7
DEF gRcTimer    EQU wGame + 8
DEF gRcStarOn   EQU wGame + 16  ; RC_STARS each: on, y, x
DEF gRcStarY    EQU wGame + 19
DEF gRcStarX    EQU wGame + 22

RainbowCountdown:
    jp RainbowEnter
    jp RainbowUpdate
    db STK_FIRST_RAINBOW, STK_COUNT_RAINBOW
    db GAME_RAINBOW
    ret
    nop
    nop

RainbowEnter:
    ld hl, $8000
    ld de, RainbowTiles
    ld bc, RainbowTilesEnd - RainbowTiles
    call LoadTiles
    ld hl, MAP0
    ld de, RainbowMap
    ld b, 18
    ld c, 32
    call LoadMap
    ld de, RainbowBgPals
    xor a
    ld b, 7
    call SetPals
    ld de, RainbowObjPals
    ld a, 8 + 3
    ld b, 3
    call SetPals
    ld hl, wGame
    ld b, 26
    xor a
.clr:
    ld [hl+], a
    dec b
    jr nz, .clr
    ld [wBurstT], a
    ld a, 5
    ld [gRcNum], a
    ld a, 72
    ld [gRcUY], a
    ld a, [wLevel]
    inc a
    srl a
    ld [gRcFlights], a
    inc a                       ; dots: 5 a flight
    ld b, a
    xor a
.d:
    add a, RC_PER
    dec b
    jr nz, .d
    call DotsInit
    ld a, 1                     ; the dots stay put while the sky scrolls
    ld [wSplit], a
    ld hl, TuneRainbowCountdown
    jp MusicPlay

RainbowUpdate:
    ld a, [gRcState]
    cp RCS_FLY
    jp z, RainbowFly
    cp RCS_LAND
    jp z, RainbowLand
    ; counting down
    ld a, [wJoyPressed]
    and PAD_A
    jp z, RainbowDraw
    ld a, [gRcNum]
    cp 1
    jr z, .blast
    dec a
    ld [gRcNum], a
    add a, 6
    ld e, a
    ld d, 0
    ld hl, PopScale
    add hl, de
    ld a, [hl]
    call SfxNote
    jp RainbowDraw
.blast:
    ld hl, SfxBlast
    call SfxPlay
    ld b, 72
    ld c, RC_UX + 16
    call Burst
    ld a, RCS_FLY
    ld [gRcState], a
    xor a
    ld [gRcCaught], a
    ld a, 20
    ld [gRcSpawn], a
    jp RainbowDraw

RainbowFly:
    ld a, [wSCX]                ; the sky rushes by
    add a, 2
    ld [wSCX], a
    ld a, [wJoyPressed]
    and PAD_A
    jr z, .steer
    ld hl, SfxClick
    call SfxPlay
.steer:
    ld a, [wJoyHeld]
    ld b, a
    ld hl, gRcUY
    bit 6, b
    jr z, .dn
    ld a, [hl]
    cp 20
    jr c, .dn
    sub 2
    ld [hl], a
.dn:
    bit 7, b
    jr z, .spawn
    ld a, [hl]
    cp 108
    jr nc, .spawn
    add a, 2
    ld [hl], a
.spawn:
    ld hl, gRcSpawn
    dec [hl]
    jr nz, .move
    ld [hl], RC_SPAWN_T
    ld c, 0
.free:
    ld e, c
    ld d, 0
    ld hl, gRcStarOn
    add hl, de
    ld a, [hl]
    and a
    jr z, .new
    inc c
    ld a, c
    cp RC_STARS
    jr nz, .free
    jr .move
.new:
    ld [hl], 1
    ld hl, gRcStarX
    add hl, de
    ld [hl], 168
    push de
    ld e, 88
    call RandBelow
    pop de
    add a, 20
    ld hl, gRcStarY
    add hl, de
    ld [hl], a
.move:
    ld c, 0
.star:
    ld e, c
    ld d, 0
    ld hl, gRcStarOn
    add hl, de
    ld a, [hl]
    and a
    jp z, .next
    ld hl, gRcStarX
    add hl, de
    dec [hl]
    dec [hl]
    ld a, [hl]
    cp 4
    jr nc, .in
    ld hl, gRcStarOn            ; flew past: gone, nothing lost
    add hl, de
    ld [hl], 0
    jp .next
.in:
    ld b, a                     ; B = x
    ; near her, it drifts toward her
    cp 120
    jr nc, .nomag
    ld a, [wFrame]
    and 1
    jr nz, .nomag
    ld hl, gRcStarY
    add hl, de
    ld a, [gRcUY]
    add a, 8
    cp [hl]
    jr z, .nomag
    jr c, .up
    inc [hl]
    jr .nomag
.up:
    dec [hl]
.nomag:
    ; caught?
    ld a, b
    cp RC_UX + 36
    jr nc, .next
    cp RC_UX - 8
    jr c, .next
    ld hl, gRcStarY
    add hl, de
    ld a, [gRcUY]
    add a, 8
    sub [hl]
    jr nc, .pos
    cpl
    inc a
.pos:
    cp 14
    jr nc, .next
    ; yes
    ld hl, gRcStarOn
    add hl, de
    ld [hl], 0
    push bc
    ld hl, gRcStarY
    add hl, de
    ld b, [hl]
    ld c, RC_UX + 24
    call Burst
    ld a, [gRcDots]
    ld e, a
    inc a
    ld [gRcDots], a
    push de
    add a, 2
    cp 16
    jr c, .nt
    sub 8
.nt:
    ld e, a
    ld d, 0
    ld hl, PopScale
    add hl, de
    ld a, [hl]
    call SfxNote
    pop de
    call DotFill
    pop bc
    ld hl, gRcCaught
    inc [hl]
    ld a, [hl]
    cp RC_PER
    jr nz, .next
    ld a, RCS_LAND              ; enough stars: down she comes
    ld [gRcState], a
    ld a, 90
    ld [gRcTimer], a
    ld hl, SfxTwinkle
    call SfxPlay
.next:
    inc c
    ld a, c
    cp RC_STARS
    jp nz, .star
    jp RainbowDraw

RainbowLand:
    ld a, [wSCX]                ; slowing down
    inc a
    ld [wSCX], a
    ld a, [wJoyPressed]
    and a
    jr z, .t
    ld hl, SfxClick
    call SfxPlay
.t:
    ld hl, gRcTimer
    dec [hl]
    jr nz, RainbowDraw
    ld a, [gRcFlights]
    and a
    jr nz, .again
    xor a
    ld [wSCX], a
    ld [wSplit], a
    ld a, 1
    ld [wGameDone], a
    jr RainbowDraw
.again:
    dec a
    ld [gRcFlights], a
    xor a
    ld [gRcState], a
    ld [gRcStarOn], a
    ld [gRcStarOn + 1], a
    ld [gRcStarOn + 2], a
    ld a, 5
    ld [gRcNum], a
    ; fall through

RainbowDraw:
    ld hl, ShadowOAM
    ; the unicorn (kernel sprite), bobbing
    ld a, [wFrame]
    and 16
    rrca
    rrca
    rrca
    ld e, a
    ld a, [gRcUY]
    sub e
    ld b, a
    ld c, RC_UX
    ld d, T_UNICORN
    ld e, OAM_BANK1 | 5
    ld a, 4
    ld [wObjCols], a
    ld a, 2
    ld [wObjRows], a
    call ObjPic
    ld a, [gRcState]
    and a
    jr nz, .stars
    ; the countdown sign
    ld a, [gRcNum]
    cpl
    add a, 6                    ; 5 - num
    swap a
    add a, T_RC_DIGITS
    ld d, a
    ld b, 36
    ld c, 64
    ld e, 3
    call ObjPic
    ld a, 104
    ld [wHintX], a
    ld a, 40
    ld [wHintY], a
    jp HideFrom
.stars:
    xor a
    ld [wHintX], a
    ld c, 0
.s:
    ld e, c
    ld d, 0
    push hl
    ld hl, gRcStarOn
    add hl, de
    ld a, [hl]
    and a
    jr z, .no
    ld hl, gRcStarY
    add hl, de
    ld b, [hl]
    ld hl, gRcStarX
    add hl, de
    ld a, [hl]
    pop hl
    push bc
    ld c, a
    ld d, T_RC_STAR
    ld e, 4
    call Obj16
    pop bc
    jr .nx
.no:
    pop hl
.nx:
    inc c
    ld a, c
    cp RC_STARS
    jr nz, .s
    jp HideFrom
