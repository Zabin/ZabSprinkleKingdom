"""Cookie Cutter: match the cutter to the outline in the dough."""

import art
import cards
from art import rgb, INK
from games import pickgame

LABEL = 'CookieCutter'
ASM = None
JINGLE = [(4, 0, 0xC1, 31), (4, 0, 0xC1, 38), (10, 0, 0xC2, 43)]
TUNE = None
BG = rgb(31, 29, 24)
DOUGH = (rgb(26, 16, 8), rgb(31, 25, 16))
METAL = [(rgb(14, 16, 22), rgb(26, 28, 31)), (rgb(31, 10, 20), rgb(31, 24, 28)),
         (rgb(8, 18, 31), rgb(22, 28, 31)), (rgb(6, 24, 10), rgb(22, 31, 22))]


def build(defs):
    order = cards.SHAPES
    prompts = [cards.dough_card(k) for k in order]
    choices = [cards.cutter_card(k) for k in order]
    levels = [(2, 3, 10), (3, 5, 10), (3, 6, 12)]
    pals = [[BG, a, l, INK] for a, l in METAL]
    # the dough is always dough-coloured: palette 0 of the prompt is the same for every item
    stickers = [(cards.cutter_card(k), [0, a, l, INK]) for k, (a, l) in zip(['STAR', 'HEART', 'CIRCLE', 'DIAMOND'], METAL)]
    icon = (cards.dough_card('STAR'), [art.HUB_SKY, DOUGH[0], DOUGH[1], INK])
    return pickgame.make(LABEL, 'cookies', BG, rgb(26, 16, 8), rgb(31, 25, 16), prompts, choices,
                         levels, stickers, icon, palettes=pals)


bot = pickgame.bot
