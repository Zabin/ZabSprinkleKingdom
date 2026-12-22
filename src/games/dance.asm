; dance.asm - Dance Party: dance with the unicorn.
;
; Over the unicorn is an arrow (or the A button). Any press makes everyone
; bounce to the beat and the lights flash; pressing the one shown adds a twirl
; (the unicorn's mane changes colour), sparkles and a dot, and a new one shows.
; Level 1-3: 12, 14 or 16 dots. After 4 other presses, any press twirls.

; ---- variables in wGame ----
DEF gDpWant     EQU wGame + 0   ; 0 up, 1 right, 2 down, 3 left, 4 A
DEF gDpCount    EQU wGame + 1
DEF gDpGoal     EQU wGame + 2
DEF gDpBounce   EQU wGame + 3
DEF gDpWait     EQU wGame + 4   ; frames before the next arrow shows
DEF gDpDoneT    EQU wGame + 5
DEF gDpMane     EQU wGame + 6
DEF gDpLight    EQU wGame + 7
DEF gDpMiss     EQU wGame + 8   ; other presses since this arrow showed
DEF DP_HELP     EQU 4           ; after this many, any press twirls

DanceParty:
    jp DanceEnter
    jp DanceUpdate
    db STK_FIRST_DANCE, STK_COUNT_DANCE
    db GAME_DANCE
    ret
    nop
    nop

DanceEnter:
    ld hl, $8000
    ld de, DanceTiles
    ld bc, DanceTilesEnd - DanceTiles
    call LoadTiles
    ld hl, MAP0
    ld de, DanceMap
    ld b, 18
    ld c, 20
    call LoadMap
    ld de, DanceBgPals
    xor a
    ld b, 5
    call SetPals
    ld de, DanceObjPals
    ld a, 8 + 3
    ld b, 1
    call SetPals
    ld hl, wGame
    ld b, 8
    xor a
.clr:
    ld [hl+], a
    dec b
    jr nz, .clr
    ld [wBurstT], a
    ld a, 4                     ; the first one is the A button
    ld [gDpWant], a
    ld a, [wLevel]
    add a, a
    add a, 10
    ld [gDpGoal], a
    call DotsInit
    ld hl, TuneDanceParty
    jp MusicPlay

DanceUpdate:
    ; the lights change on every beat (each 16 frames)
    ld a, [wFrame]
    and 15
    call z, DanceLightsStep
    ld a, [gDpBounce]
    and a
    jr z, .nb
    dec a
    ld [gDpBounce], a
.nb:
    ld a, [gDpBounce]           ; the whole floor bounces
    and 4
    rrca
    ld [wSCY], a
    ld a, [gDpWait]
    and a
    jr z, .nw
    dec a
    ld [gDpWait], a
.nw:
    ld a, [gDpDoneT]
    and a
    jr z, .play
    dec a
    ld [gDpDoneT], a
    jp nz, DanceDraw
    xor a
    ld [wSCY], a
    ld a, 1
    ld [wGameDone], a
    jp DanceDraw
.play:
    ld a, [wJoyPressed]
    and a
    jp z, DanceDraw
    ld b, a
    ld a, 8
    ld [gDpBounce], a
    ; which one was it?
    ld c, 0
    bit 6, b
    jr nz, .got
    inc c
    bit 4, b
    jr nz, .got
    inc c
    bit 7, b
    jr nz, .got
    inc c
    bit 5, b
    jr nz, .got
    inc c
    ld a, b
    and PAD_A
    jr nz, .got
    ld hl, SfxClick             ; Start or Select: just a click
    call SfxPlay
    jp DanceDraw
.got:
    ld a, [gDpWait]
    and a
    jr nz, .dance               ; between arrows: every press still dances
    ld a, [gDpWant]
    cp c
    jr z, .twirl
    ld hl, gDpMiss
    inc [hl]
    ld a, [hl]
    cp DP_HELP
    jr nc, .twirl
.dance:
    ld a, c
    add a, 24
    ld e, a
    ld a, $58
    call SfxDrum
    jp DanceDraw
.twirl:
    ld a, $40
    call SfxDrum
    ld a, [gDpCount]
    ld e, a
    add a, 2
    cp 16
    jr c, .nt
    sub 12
.nt:
    push de
    ld e, a
    ld d, 0
    ld hl, PopScale
    add hl, de
    ld a, [hl]
    call SfxNote
    pop de
    call DotFill
    ld b, 60
    ld c, 80
    call Burst
    ; a new mane colour
    ld a, [gDpMane]
    inc a
    and 3
    ld [gDpMane], a
    add a, a
    ld e, a
    ld d, 0
    ld hl, DanceMane
    add hl, de
    ld a, [hl+]
    ld [wPalTarget + 12], a
    ld a, [hl]
    ld [wPalTarget + 13], a
    ld a, 1
    ld [wPalDirty], a
    ; the next one: a direction most of the time, never the same twice
.pick:
    ld e, 5
    call RandBelow
    ld b, a
    ld a, [gDpWant]
    cp b
    jr z, .pick
    ld a, b
    ld [gDpWant], a
    xor a
    ld [gDpMiss], a
    ld a, 20
    ld [gDpWait], a
    ld hl, gDpCount
    inc [hl]
    ld a, [gDpGoal]
    cp [hl]
    jr nz, DanceDraw
    ld a, 100
    ld [gDpDoneT], a
    ; fall through

DanceDraw:
    ld hl, ShadowOAM
    ld a, [gDpWait]
    and a
    jr nz, .end
    ld a, [gDpDoneT]
    and a
    jr nz, .end
    ld a, [wFrame]
    and 16
    rrca
    rrca
    rrca
    ld e, a
    ld a, 18
    sub e
    ld b, a
    ld c, 72
    ld a, [gDpWant]
    cp 4
    jr z, .abtn
    add a, a
    add a, a
    add a, T_DP_ARROWS
    ld d, a
    ld e, 3
    call Obj16
    jr .end
.abtn:
    ld d, T_HINT_A
    ld e, OAM_BANK1 | 2
    call Obj16
.end:
    ld a, 104
    ld [wHintX], a
    ld a, 18
    ld [wHintY], a
    jp HideFrom

; The disco floor's two palettes swap their colours round.
DanceLightsStep:
    ld a, [gDpLight]
    inc a
    and 3
    ld [gDpLight], a
    add a, a
    ld e, a
    ld d, 0
    ld hl, DanceLights
    add hl, de
    ld de, wPalTarget + 3 * 8 + 2
    ld b, 2
.p:
    ld a, [hl+]
    ld [de], a
    inc de
    ld a, [hl+]
    ld [de], a
    inc de
    dec b
    jr nz, .p
    ld de, wPalTarget + 4 * 8 + 2
    ld b, 2
.q:
    ld a, [hl+]
    ld [de], a
    inc de
    ld a, [hl+]
    ld [de], a
    inc de
    dec b
    jr nz, .q
    ld a, 1
    ld [wPalDirty], a
    ret
