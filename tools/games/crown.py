"""Jewel Crown: how many jewels are in the crown? Pick the card with that many dots."""

import art
import cards
from art import rgb, INK
from games import pickgame

LABEL = 'JewelCrown'
ASM = None
JINGLE = [(3, 0, 0xD1, 48), (3, 0, 0xD1, 52), (3, 0, 0xD1, 55), (12, 0, 0xD2, 60)]
TUNE = None
BG = rgb(30, 28, 31)
GEMS = [(rgb(28, 4, 12), rgb(31, 28, 8)), (rgb(4, 14, 31), rgb(31, 28, 8)),
        (rgb(4, 24, 10), rgb(31, 28, 8)), (rgb(20, 4, 28), rgb(31, 28, 8))]


def build(defs):
    ns = [1, 2, 3, 4, 5]
    prompts = [cards.crown_card(n) for n in ns]
    choices = [cards.dots_card(n) for n in ns]
    levels = [(2, 3, 10), (3, 4, 10), (3, 5, 12)]
    pals = [[BG, a, l, INK] for a, l in GEMS]
    stickers = [(cards.crown_card(n), [0, a, l, INK]) for n, (a, l) in zip([1, 3, 4, 5], GEMS)]
    icon = (cards.crown_card(3), [art.HUB_SKY, GEMS[0][0], GEMS[0][1], INK])
    return pickgame.make(LABEL, 'crown', BG, rgb(24, 18, 28), rgb(30, 26, 31), prompts, choices,
                         levels, stickers, icon, palettes=pals)


bot = pickgame.bot
