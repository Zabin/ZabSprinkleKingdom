; scoops.asm - Scoop Stack: the sign shows 1-5 dots; A adds a scoop to the cone
; until it matches. Each scoop plays the next note up the scale, so R hears the
; count climb. There is no way to put on too many: the cone is taken to the
; unicorn as soon as it matches, and every press after that is a soft click.
;
; Level 1-3: more cones in a round, and bigger counts (1-3, 1-5, then 2-5).

DEF SS_CONE_Y   EQU 88          ; top of the cone (screen)
DEF SS_X        EQU 72          ; left edge of the scoops (screen)
DEF SS_STEP     EQU 11          ; each scoop sits this far above the last
DEF SS_FALL     EQU 7           ; fall speed, px a frame
DEF SS_CHEER_T  EQU 150
DEF SS_EAT_T    EQU 80          ; the scoops slide to the unicorn from here
DEF SS_DONE_T   EQU 40

DEF SSS_ASK     EQU 0
DEF SSS_CHEER   EQU 1
DEF SSS_DONE    EQU 2

; ---- variables in wGame ----
DEF gSsState    EQU wGame + 0
DEF gSsN        EQU wGame + 1   ; scoops this cone wants
DEF gSsCount    EQU wGame + 2   ; scoops on it (the falling one counts)
DEF gSsFallY    EQU wGame + 3   ; y of the falling scoop (0 = none)
DEF gSsTimer    EQU wGame + 4
DEF gSsCones    EQU wGame + 5   ; cones finished
DEF gSsGoal     EQU wGame + 6
DEF gSsMin      EQU wGame + 7
DEF gSsRange    EQU wGame + 8
DEF gSsLast     EQU wGame + 9

ScoopStack:
    jp ScoopEnter
    jp ScoopUpdate
    db STK_FIRST_SCOOPS, STK_COUNT_SCOOPS
    db GAME_SCOOPS
    ret
    nop
    nop

ScoopEnter:
    ld hl, $8000
    ld de, ScoopTiles
    ld bc, ScoopTilesEnd - ScoopTiles
    call LoadTiles
    ld hl, MAP0
    ld de, ScoopMap
    ld b, 18
    ld c, 20
    call LoadMap
    ld de, ScoopBgPals
    xor a
    ld b, 5
    call SetPals
    ld de, ScoopObjPals
    ld a, 8 + 3
    ld b, 3
    call SetPals
    ld a, [wLevel]
    dec a
    ld e, a
    add a, a
    add a, e
    ld e, a
    ld d, 0
    ld hl, ScoopLevels
    add hl, de
    ld a, [hl+]
    ld [gSsGoal], a
    ld a, [hl+]
    ld [gSsMin], a
    ld a, [hl]
    ld [gSsRange], a
    xor a
    ld [gSsState], a
    ld [gSsCones], a
    ld [gSsCount], a
    ld [gSsFallY], a
    ld [wBurstT], a
    ld a, $FF
    ld [gSsLast], a
    ld a, [gSsGoal]
    call DotsInit
    call ScoopPickN
    ld hl, MAP0 + 32 * 4 + 2      ; the sign, straight in (LCD is off)
    call ScoopSignDE
    ld e, 2
    call PutCard
    ld hl, TuneScoopStack
    jp MusicPlay

ScoopLevels:                    ; cones, smallest count, how many counts
    db 6, 1, 3
    db 7, 1, 5
    db 8, 2, 4

; A new count for the next cone, never the same twice running.
ScoopPickN:
    ld a, [gSsRange]
    ld e, a
    call RandBelow
    ld b, a
    ld a, [gSsMin]
    add a, b
    ld b, a
    ld a, [gSsLast]
    cp b
    jr z, ScoopPickN
    ld a, b
    ld [gSsN], a
    ld [gSsLast], a
    ret

; D = first tile of the sign card for gSsN.
ScoopSignDE:
    ld a, [gSsN]
    dec a
    swap a
    add a, T_SS_DOTS
    ld d, a
    ret

ScoopUpdate:
    ld a, [gSsState]
    and a
    jr z, ScoopAsk
    dec a
    jr z, ScoopCheer
    ; done: a short pause, then the kernel's celebration
    ld hl, gSsTimer
    dec [hl]
    jp nz, ScoopDraw
    ld a, 1
    ld [wGameDone], a
    jp ScoopDraw

ScoopAsk:
    call ScoopFall
    ld a, [wJoyPressed]
    and PAD_A
    jp z, ScoopDraw
    ld a, [gSsCount]
    ld b, a
    ld a, [gSsN]
    cp b
    jr nz, .add
    ld hl, SfxClick             ; this cone is full: a click, nothing more
    call SfxPlay
    jp ScoopDraw
.add:
    ld a, [gSsFallY]            ; one already falling lands at once
    and a
    call nz, ScoopLand
    ld a, [gSsCount]
    ld e, a
    inc a
    ld [gSsCount], a
    ld d, 0
    ld hl, PopScale + 2
    add hl, de
    ld a, [hl]
    call SfxNote
    ld a, 8
    ld [gSsFallY], a
    jp ScoopDraw

ScoopCheer:
    ld a, [wJoyPressed]
    and PAD_A
    jr z, .t
    ld hl, SfxClick
    call SfxPlay
.t:
    ld hl, gSsTimer
    dec [hl]
    jp nz, ScoopDraw
    ld a, [gSsCones]
    ld b, a
    ld a, [gSsGoal]
    cp b
    jr nz, .next
    ld a, SSS_DONE
    ld [gSsState], a
    ld a, SS_DONE_T
    ld [gSsTimer], a
    jp ScoopDraw
.next:
    ; a fresh cone and a new count on the sign
    xor a
    ld [gSsCount], a
    ld [gSsState], a
    call ScoopPickN
    call ScoopSignDE
    ld hl, wJobTiles
    ld b, 16
.t2:
    ld a, d
    ld [hl+], a
    inc d
    dec b
    jr nz, .t2
    ld b, 16
    ld a, 2
.a2:
    ld [hl+], a
    dec b
    jr nz, .a2
    ld hl, MAP0 + 32 * 4 + 2
    ld a, l
    ld [wJobDst], a
    ld a, h
    ld [wJobDst + 1], a
    ld a, 4
    ld [wJobW], a
    ld [wJobH], a
    ld a, 1
    ld [wJobOn], a
    ld hl, SfxTurn
    call SfxPlay
    ; fall through

; Sprites: the stack, the falling scoop, and the hint above it.
ScoopDraw:
    ld hl, ShadowOAM
    ld a, [gSsState]
    cp SSS_DONE
    jp z, HideFrom              ; the cone has gone to the unicorn
    ld a, [gSsCount]
    ld b, a
    ld a, [gSsFallY]
    and a
    jr z, .n
    dec b                       ; the falling one is drawn on its own
.n:
    ld a, b
    and a
    jr z, .fall
    ld c, 0                     ; scoop number
.stack:
    push bc
    call ScoopY                 ; B = y of scoop C
    call ScoopStackX
    jr c, .gone

    ld e, a
    ld a, c
    call ScoopPal
    ld a, c
    ld c, e
    ld e, d
    ld d, T_SS_SCOOP
    call Obj16
    pop bc
    inc c
    ld a, c
    cp b
    jr nz, .stack
    jr .fall
.gone:
    pop bc
.fall:
    ld a, [gSsFallY]
    and a
    jr z, .hint
    ld b, a
    ld a, [gSsCount]
    dec a
    call ScoopPal
    ld e, d
    ld c, SS_X
    ld d, T_SS_SCOOP
    call Obj16
.hint:
    ld a, [gSsState]
    cp SSS_CHEER
    jr nz, .h2
    ld a, [gSsTimer]            ; a heart over the unicorn once it has them
    cp 40
    jr nc, .h2
    ld a, 80 + 16
    ld [hl+], a
    ld a, 124 + 8
    ld [hl+], a
    ld a, T_HEART
    ld [hl+], a
    ld a, OAM_BANK1 | 6
    ld [hl+], a
.h2:
    push hl
    ld a, [gSsCount]
    ld c, a
    call ScoopY
    ld a, b
    sub 20
    ld [wHintY], a
    ld a, SS_X
    ld [wHintX], a
    pop hl
    jp HideFrom

; A = x of the stack (it wiggles, then slides off to the unicorn); carry once it's gone.
ScoopStackX:
    ld a, [gSsState]
    cp SSS_CHEER
    jr z, .cheer
    ld a, SS_X
    and a
    ret
.cheer:
    ld a, [gSsTimer]
    cp SS_EAT_T
    jr nc, .wiggle
    ld e, a
    ld a, SS_EAT_T
    sub e                       ; 0 up to SS_EAT_T
    cp 44
    ccf
    ret c
    add a, SS_X
    ret
.wiggle:
    ld a, [wFrame]
    add a, c
    add a, c
    and 4
    rrca
    add a, SS_X - 1
    and a
    ret

; B = screen y of scoop C (0 at the bottom).
ScoopY:
    ld a, c
    add a, a
    ld b, a
    add a, a
    add a, a
    add a, b
    add a, c                    ; C * 11
    ld b, a
    ld a, SS_CONE_Y - 12
    sub b
    ld b, a
    ret

; D = sprite attributes for scoop A of this cone (the colours take turns).
ScoopPal:
    ld d, a
    ld a, [gSsCones]
    add a, d
.m:
    cp 3
    jr c, .ok
    sub 3
    jr .m
.ok:
    add a, 3
    ld d, a
    ret

; The falling scoop drops; when it lands, it joins the stack.
ScoopFall:
    ld a, [gSsFallY]
    and a
    ret z
    add a, SS_FALL
    ld [gSsFallY], a
    ld b, a
    ld a, [gSsCount]
    dec a
    ld c, a
    push bc
    call ScoopY
    ld a, b
    pop bc
    cp b
    ret nc
    ; fall through

ScoopLand:
    xor a
    ld [gSsFallY], a
    ld a, [gSsCount]
    dec a
    ld c, a
    call ScoopY
    ld a, b
    add a, 8
    ld b, a
    ld c, SS_X + 8
    call Burst
    ld a, [gSsCount]
    ld b, a
    ld a, [gSsN]
    cp b
    ret nz
    ; the cone matches the sign
    ld a, [gSsCones]
    ld e, a
    inc a
    ld [gSsCones], a
    call DotFill
    ld a, SSS_CHEER
    ld [gSsState], a
    ld a, SS_CHEER_T
    ld [gSsTimer], a
    ld hl, SfxTwinkle
    jp SfxPlay
