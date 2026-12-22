; ram.asm - every variable. Work RAM $C000-$CFFF, high RAM $FF8A+.

DEF STATE_TITLE   EQU 0
DEF STATE_HUB     EQU 1
DEF STATE_LOOK    EQU 2
DEF STATE_BOOK    EQU 3
DEF STATE_GAME    EQU 4
DEF STATE_CELEB   EQU 5
DEF STATE_FADEOUT EQU 6
DEF STATE_FADEIN  EQU 7
DEF STATE_DMG     EQU 8
DEF STATE_PARENT  EQU 9

DEF NUM_STICKERS  EQU 160       ; room in the save for this many stickers
DEF NUM_GAMES     EQU 32
DEF HOME_HOLD     EQU 120       ; frames of Start held to go home (2 s)
DEF IDLE_HINT     EQU 900       ; frames with no press before a hint (15 s)
DEF OAM_BURST     EQU 30 * 4    ; sprites 30-35: the kernel's sparkle burst
DEF OAM_HINT      EQU 36 * 4    ; sprites 36-37: the kernel's hint
DEF OAM_METER     EQU 38 * 4    ; sprites 38-39: the kernel's home meter
DEF GAME_RAM_SIZE EQU 128

SECTION "Shadow OAM", WRAM0[$C000]
ShadowOAM:: ds 160

SECTION "Variables", WRAM0[$C100]
wIsCGB:: ds 1
wFrame:: ds 1
wJoyHeld:: ds 1
wJoyPressed:: ds 1
wIdle:: ds 2                    ; frames since the last press
wState:: ds 1
wNextState:: ds 1               ; where a fade is going
wCurBank:: ds 1                 ; the switchable ROM bank now in place
wRand:: ds 2
wTmp:: ds 8

; palettes: the screen's own (target), and what is shown after the fade
wPalTarget:: ds 128             ; 8 background then 8 sprite palettes, 4 colours each
wPalOut:: ds 128
wFade:: ds 1                    ; 0 = full colour .. 8 = white
wFadeT:: ds 1
wPalDirty:: ds 1                ; recompute wPalOut
wPalUpload:: ds 1               ; bit 0 background, bit 1 sprites: copy in VBlank
wRowLo:: ds 1
wRowHi:: ds 1
wTmpR:: ds 1
wTmpG:: ds 1

; a block of map tiles to write in VBlank (up to 4x4)
wJobOn:: ds 1
wJobDst:: ds 2
wJobW:: ds 1
wJobH:: ds 1
wJobTiles:: ds 16
wJobAttrs:: ds 16

; VRAM copies waiting for VBlank (see QueueDma)
wDmaQ:: ds 7 * 8
wDmaHead:: ds 1
wDmaTail:: ds 1
wBookPage:: ds 1

; the pick engine (pick.asm), dots and sparkles
wPkMode:: ds 1
wPkN:: ds 1
wPkC:: ds 1
wPkGoal:: ds 1
wPkState:: ds 1
wPkSel:: ds 1
wPkRight:: ds 1
wPkCount:: ds 1
wPkTimer:: ds 1
wPkX:: ds 1
wPkPics:: ds 8 * 4
wPkMiss:: ds 1                  ; misses on this question
wPmP:: ds 2
wPmC:: ds 2
wPmPal:: ds 2
wPmK:: ds 1
wPmPalN:: ds 1
wPmLast:: ds 1
wPmItems:: ds 4
wPmFixPal:: ds 1                ; each item keeps its own colours (pick games)
wPtQ:: ds 2                     ; this level's question table (PickTable)
wDrData:: ds 2                  ; dress-up: the parts (in the game's bank)
wDrGoal:: ds 1                  ; dress-up: shows in a round
wDrFlash:: ds 1
wDotPend:: ds 1                 ; a dot waiting for the job buffer (+1)                 ; dress-up: 1 = a camera flash when showing off
wDotN:: ds 1
wDotX:: ds 1
wBurstT:: ds 1
wBurstY:: ds 1
wBurstX:: ds 1
wPaintLast:: ds 1
wHuntLast:: ds 1
wSplit:: ds 1
wParentHold:: ds 1              ; frames of Select+B held on the carousel
wParentSel:: ds 1               ; the name letter being changed                   ; 1: rows 0-1 don't scroll (see the STAT interrupt)                ; Shape Hunt: the layout last time               ; Paint the Unicorn: the picture last time

wSCX:: ds 1
wSCY:: ds 1

; sound
wSfxPtrLo:: ds 1
wSfxPtrHi:: ds 1
wSfxTimer:: ds 1
wSfxBuf:: ds 16
wMusPtr:: ds 2
wMusStart:: ds 2
wMusTimer:: ds 1
wMusOn:: ds 1

; the game now running
wGameBank:: ds 1
wGameNum:: ds 1
wLevel:: ds 1                   ; 1-3, from the rounds finished
wGameDone:: ds 1                ; the game sets 1 when a round is over
wHomeHold:: ds 1
wHintX:: ds 1                   ; where the game wants the "press A" hint (0 = none)
wHintY:: ds 1
wFirstRun:: ds 1                ; no save found: show the look picker first

; the celebration
wCelebT:: ds 1
wCelebSticker:: ds 1

; drawing helpers
wObjCols:: ds 1
wObjRows:: ds 1

; the carousel, look picker and sticker book
wHubPos:: ds 1                  ; position round the ring (slot = pos & 3)
wHubSel:: ds 1                  ; the item in front
wHubDir:: ds 1                  ; +4 / -4 while turning
wHubMoveT:: ds 1
wHubDelay:: ds 1                ; frames to wait before a left turn starts
wHubShake:: ds 1
wHubQueue:: ds 1                ; item to draw at the right after a turn ($FF none)
wLookRow:: ds 1
wBookSel:: ds 1
wBookSpark:: ds 1
wTitleT:: ds 1

; ---- the save block (copied to and from battery RAM) ----
wSave::
wMagic:: ds 4                   ; "SK3!"
wStickers:: ds NUM_STICKERS     ; how many of each sticker
wLookHair:: ds 1
wLookSkin:: ds 1
wLookDress:: ds 1
wLastItem:: ds 1                ; the carousel item in front last time
wRounds:: ds NUM_GAMES          ; rounds finished per game (to 255)
wName:: ds 8                    ; R's name from the grown-ups' menu: 1-26 = A-Z, 0 = none
wSaveEnd::
DEF SAVE_LEN EQU wSaveEnd - wSave

; each game's own variables, cleared when it starts
wGame:: ds GAME_RAM_SIZE

SECTION "HRAM", HRAM[$FF8A]
hVBlank:: ds 1
