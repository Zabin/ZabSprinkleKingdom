"""Unicorn Snacks: the sign shows how many apples the unicorn wants; pick the plate with that many."""

import art
import cards
from art import rgb, INK
from games import pickgame

LABEL = 'UnicornSnacks'
ASM = None
JINGLE = [(4, 0, 0xA1, 36), (4, 0, 0xA1, 38), (4, 0, 0xA1, 40), (10, 0, 0xA2, 43)]
TUNE = None
BG = rgb(24, 30, 31)
APPLE = [(rgb(28, 4, 6), rgb(31, 26, 20)), (rgb(10, 24, 6), rgb(28, 31, 22)), (rgb(31, 22, 2), rgb(31, 31, 22))]


def build(defs):
    ns = [1, 2, 3, 4, 5]
    prompts = [cards.dots_card(n) for n in ns]
    choices = [cards.apples_card(n) for n in ns]
    levels = [(2, 3, 10), (3, 4, 10), (3, 5, 12)]
    pals = [[BG, a, l, INK] for a, l in APPLE]
    stickers = [(cards.apples_card(n), [0, a, l, INK]) for n, (a, l) in zip([1, 2, 3, 5], APPLE + APPLE[:1])]
    icon = (cards.apples_card(3), [art.HUB_SKY, APPLE[0][0], APPLE[0][1], INK])
    return pickgame.make(LABEL, 'snacks', BG, rgb(8, 20, 28), rgb(20, 28, 31), prompts, choices,
                         levels, stickers, icon, palettes=pals)


bot = pickgame.bot
