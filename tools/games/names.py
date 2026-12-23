"""Name Parade: the unicorns spell R's name (from the grown-ups' menu), with
one letter missing; pick the letter that goes back in. With no name set yet,
they spell UNICORN."""

import art
import cards
from art import rgb, INK
from games import pickgame

LABEL = 'NameParade'
ASM = None
JINGLE = [(4, 0, 0xC1, 43), (4, 0, 0xC1, 40), (4, 0, 0xC1, 43), (4, 0, 0xC1, 47), (10, 0, 0xC2, 48)]
TUNE = None
BG = rgb(30, 28, 31)
ABC = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'
DEFAULT = 'UNICORN'

ENTER = f'''
    ; the name: R's if it has 2 letters or more, else UNICORN
    ld hl, wName
    ld b, 0
.len:
    ld a, [hl+]
    and a
    jr z, .lend
    inc b
    ld a, b
    cp 8
    jr nz, .len
.lend:
    ld a, b
    cp 2
    ld hl, wName
    jr nc, .copy
    ld hl, NameParadeDefault
    ld b, {len(DEFAULT)}
.copy:
    ld a, b
    ld [wGame + 8], a
    ld de, wGame
.cp:
    ld a, [hl+]
    ld [de], a
    inc de
    dec b
    jr nz, .cp
    ; as many letters show as fit: up to 4
    ld a, [wGame + 8]
    cp 4
    jr c, .w
    ld a, 4
.w:
    ld [wPkN], a
    ld a, 26
    ld [wPmK], a
    ld a, $FF
    ld [wGame + 9], a
'''

QUESTION = f'''    ld hl, NameParadePrompts
    ld a, l
    ld [wPmP], a
    ld a, h
    ld [wPmP + 1], a
    ld hl, NameParadeChoices
    ld a, l
    ld [wPmC], a
    ld a, h
    ld [wPmC + 1], a
    ld hl, NameParadePals
    ld a, l
    ld [wPmPal], a
    ld a, h
    ld [wPmPal + 1], a
    ld a, 6
    ld [wPmPalN], a
    ; which letter goes missing (not the same twice running)
.miss:
    ld a, [wGame + 8]
    ld e, a
    call RandBelow
    ld b, a
    ld a, [wGame + 9]
    cp b
    jr z, .miss
    ld a, b
    ld [wGame + 9], a
    ; the choices: that letter and others
    ld e, b
    ld d, 0
    ld hl, wGame
    add hl, de
    ld a, [hl]
    dec a
    ld b, a
    call PickMatchItem
    ; where the shown letters start: the missing one somewhere in them
    ld a, [wPkN]
    ld e, a
    call RandBelow
    ld c, a
    ld a, [wGame + 9]
    sub c
    jr nc, .s1
    xor a
.s1:
    ld d, a
    ld a, [wPkN]
    ld c, a
    ld a, [wGame + 8]
    sub c                       ; the furthest it can start
    cp d
    jr nc, .s2
    ld d, a
.s2:
    ld a, d
    ld [wGame + 10], a
    ; the prompt cards: the letters, with a gap where the missing one was
    ld c, 0
.p:
    ld a, [wGame + 10]
    add a, c
    ld e, a
    ld a, [wGame + 9]
    cp e
    ld a, 26                    ; the gap
    jr z, .item
    ld d, 0
    ld hl, wGame
    add hl, de
    ld a, [hl]
    dec a
.item:
    ld b, a
    push bc
    ld hl, wPmP
    call PmWord
    pop bc
    ld a, c
    add a, a
    add a, a
    ld l, a
    ld h, 0
    push de
    ld de, wPkPics
    add hl, de
    pop de
    push bc
    call PmPic
    pop bc
    inc c
    ld a, [wPkN]
    cp c
    jr nz, .p
    ret

NameParadeDefault:
    db {", ".join(str(ABC.index(ch) + 1) for ch in DEFAULT)}
'''


def build(defs):
    prompts = [cards.sign_card(ch) for ch in ABC] + [cards.blank_card()]
    choices = [cards.flower_card(ch) for ch in ABC]
    levels = [(2, 26, 11), (3, 26, 10), (3, 26, 12)]   # 8 at level 1 was under 30 s
    stickers = [(cards.sign_card(ch), [0, a, l, INK]) for ch, (a, l) in zip('NAME', cards.SCHEMES[1:5])]
    icon = (cards.sign_card('N'), [art.HUB_SKY, cards.SCHEMES[4][0], cards.SCHEMES[4][1], INK])
    return pickgame.make(LABEL, 'names', BG, rgb(20, 10, 28), rgb(28, 24, 31), prompts, choices,
                         levels, stickers, icon, question=QUESTION, enter_extra=ENTER)


bot = pickgame.bot
