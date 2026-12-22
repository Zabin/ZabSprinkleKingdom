; carriage.asm - Royal Carriage Ride: ride along and visit friends.
;
; The carriage rolls along the road (the world scrolls under it); A (or B)
; rings its bell. At each fork, two places wait, one up the road and one
; down: Up or Down picks which to visit (after a while the horse picks one
; itself, so there's no getting stuck). The visit is a dot and a cheer.
; Level 1-3: 5, 6 or 7 visits.

DEF CR_X        EQU 16          ; the coach (screen)
DEF CR_Y        EQU 78
DEF CR_DRIVE_T  EQU 150
DEF CR_FORK_T   EQU 240
DEF CR_VISIT_T  EQU 110

DEF CRS_DRIVE   EQU 0
DEF CRS_FORK    EQU 1
DEF CRS_VISIT   EQU 2
DEF CRS_DONE    EQU 3

; ---- variables in wGame ----
DEF gCrState    EQU wGame + 0
DEF gCrTimer    EQU wGame + 1
DEF gCrUp       EQU wGame + 2   ; the place up the road
DEF gCrDown     EQU wGame + 3   ; and down it
DEF gCrPickY    EQU wGame + 4   ; where the chosen one started (y)
DEF gCrVisits   EQU wGame + 5
DEF gCrGoal     EQU wGame + 6
DEF gCrBell     EQU wGame + 7
DEF gCrPick     EQU wGame + 8   ; the chosen place

CarriageRide:
    jp CarriageEnter
    jp CarriageUpdate
    db STK_FIRST_CARRIAGE, STK_COUNT_CARRIAGE
    db GAME_CARRIAGE
    ret
    nop
    nop

CarriageEnter:
    ld hl, $8000
    ld de, CarriageTiles
    ld bc, CarriageTilesEnd - CarriageTiles
    call LoadTiles
    ld hl, MAP0
    ld de, CarriageMap
    ld b, 18
    ld c, 32
    call LoadMap
    ld de, CarriageBgPals
    xor a
    ld b, 4
    call SetPals
    ld de, CarriageObjPals
    ld a, 8 + 3
    ld b, 3
    call SetPals
    ld hl, wGame
    ld b, 10
    xor a
.clr:
    ld [hl+], a
    dec b
    jr nz, .clr
    ld [wBurstT], a
    ld a, CR_DRIVE_T / 2
    ld [gCrTimer], a
    ld a, [wLevel]
    add a, 4
    ld [gCrGoal], a
    call DotsInit
    ld a, 1
    ld [wSplit], a
    ld hl, TuneCarriageRide
    jp MusicPlay

CarriageUpdate:
    ld a, [gCrBell]
    and a
    jr z, .nb
    dec a
    ld [gCrBell], a
.nb:
    ld a, [wJoyPressed]         ; the bell, any time
    and PAD_A
    jr z, .state
    ld a, 16
    ld [gCrBell], a
    ld hl, SfxCoachBell
    call SfxPlay
.state:
    ld a, [gCrState]
    cp CRS_FORK
    jr z, .fork
    cp CRS_VISIT
    jp z, .visit
    cp CRS_DONE
    jp z, .done
    ; driving
    ld a, [wSCX]
    add a, 2
    ld [wSCX], a
    ld hl, gCrTimer
    dec [hl]
    jp nz, CarriageDraw
    ld a, CRS_FORK              ; a fork in the road: two places
    ld [gCrState], a
    ld a, CR_FORK_T
    ld [gCrTimer], a
    ld e, 6
    call RandBelow
    ld [gCrUp], a
    ld b, a
.other:
    push bc
    ld e, 6
    call RandBelow
    pop bc
    cp b
    jr z, .other
    ld [gCrDown], a
    ld hl, SfxTurn
    call SfxPlay
    jp CarriageDraw
.fork:
    ld a, [wSCX]                ; slowly now
    inc a
    ld [wSCX], a
    ld a, [wJoyPressed]
    ld b, a
    bit 6, b
    jr nz, .up
    bit 7, b
    jr nz, .down
    ld hl, gCrTimer
    dec [hl]
    jp nz, CarriageDraw
    ld a, [wFrame]              ; nobody chose: the horse does
    and 1
    jr z, .up
.down:
    ld a, [gCrDown]
    ld b, 112
    jr .chose
.up:
    ld a, [gCrUp]
    ld b, 24
.chose:
    ld [gCrPick], a
    ld a, b
    ld [gCrPickY], a
    ld a, CRS_VISIT
    ld [gCrState], a
    ld a, CR_VISIT_T
    ld [gCrTimer], a
    ld hl, SfxOpen
    call SfxPlay
    jp CarriageDraw
.visit:
    ld hl, gCrTimer
    dec [hl]
    ld a, [hl]
    cp CR_VISIT_T - 40          ; it arrives: a dot
    jr nz, .v2
    ld a, [gCrVisits]
    ld e, a
    inc a
    ld [gCrVisits], a
    push de
    add a, 4
    ld e, a
    ld d, 0
    ld hl, PopScale
    add hl, de
    ld a, [hl]
    call SfxNote
    pop de
    call DotFill
    ld b, CR_Y + 4
    ld c, 72
    call Burst
    jp CarriageDraw
.v2:
    and a
    jp nz, CarriageDraw
    ld a, [gCrVisits]
    ld b, a
    ld a, [gCrGoal]
    cp b
    jr z, .last
    xor a
    ld [gCrState], a
    ld a, CR_DRIVE_T
    ld [gCrTimer], a
    jp CarriageDraw
.last:
    ld a, CRS_DONE
    ld [gCrState], a
    ld a, 60
    ld [gCrTimer], a
    jp CarriageDraw
.done:
    ld hl, gCrTimer
    dec [hl]
    jp nz, CarriageDraw
    xor a
    ld [wSCX], a
    ld [wSplit], a
    ld a, 1
    ld [wGameDone], a
    ; fall through

CarriageDraw:
    ld hl, ShadowOAM
    ; the coach: it bumps along, and shakes when the bell rings
    ld a, [wFrame]
    and 8
    rrca
    rrca
    rrca
    ld e, a
    ld a, CR_Y
    sub e
    ld b, a
    ld a, [gCrBell]
    and 2
    add a, CR_X
    ld c, a
    ld d, T_CR_COACH
    ld e, 3
    ld a, 4
    ld [wObjCols], a
    ld a, 2
    ld [wObjRows], a
    call ObjPic
    ld a, [gCrState]
    cp CRS_FORK
    jr z, .fork
    cp CRS_VISIT
    jr z, .visit
    xor a
    ld [wHintX], a
    jp HideFrom
.fork:
    ld a, [gCrUp]
    ld b, 24
    call .place
    ld a, [gCrDown]
    ld b, 112
    call .place
    ld a, [wFrame]              ; arrows by each
    and 16
    rrca
    rrca
    rrca
    ld e, a
    ld a, 32
    sub e
    add a, 16
    ld [hl+], a
    ld a, 104
    ld [hl+], a
    ld a, T_CR_UP
    ld [hl+], a
    ld a, 5
    ld [hl+], a
    ld a, 120
    add a, e
    add a, 16
    ld [hl+], a
    ld a, 104
    ld [hl+], a
    ld a, T_CR_DOWN
    ld [hl+], a
    ld a, 5
    ld [hl+], a
    xor a
    ld [wHintX], a
    jp HideFrom
.visit:
    ; the chosen place comes to meet the coach
    ld a, [gCrTimer]
    sub CR_VISIT_T - 40
    jr nc, .moving
    xor a
.moving:                        ; A = 40 .. 0 frames still to go
    ld c, a
    ld a, [gCrPickY]
    ld b, a
    ld a, CR_Y
    sub b                       ; distance (signed)
    sra a
    sra a
    sra a                       ; / 8 per 5 frames
    ld d, a
    ld a, c
    ld e, 0
.f:
    cp 5
    jr c, .fd
    sub 5
    inc e
    jr .f
.fd:                            ; E = steps left (0-8)
    ld a, 8
    sub e                       ; steps done
    ld e, a
    ld a, b
.st:
    ld b, a
    ld a, e
    and a
    ld a, b
    jr z, .sd
    add a, d
    dec e
    jr .st
.sd:
    ld b, a
    ld a, c
    add a, a
    add a, 64                   ; and closer in from the right
    ld c, a
    ld a, [gCrPick]
    push hl
    call .tile
    pop hl
    call ObjPic
    xor a
    ld [wHintX], a
    jp HideFrom
; Place A at y B, x 116 (32x32).
.place:
    push bc
    call .tile
    pop bc
    ld c, 116
    jp ObjPic
; D = tiles, E = palette of place A.
.tile:
    ld e, a
    swap a
    add a, T_CR_FRIENDS
    ld d, a
    ld a, e
    and 1
    add a, 4
    ld e, a
    ret
