"""Magic Shape Box: which hole in the magic box does this shape fit?"""

import art
import cards
from art import rgb, INK
from games import pickgame

LABEL = 'MagicShapeBox'
ASM = None
JINGLE = [(3, 0, 0xB1, 48), (3, 0, 0xB1, 43), (3, 0, 0xB1, 40), (10, 0, 0xB2, 36)]
TUNE = None
BG = rgb(14, 10, 24)
BOX = [(rgb(20, 10, 31), rgb(28, 24, 31)), (rgb(31, 10, 20), rgb(31, 24, 28)),
       (rgb(8, 18, 31), rgb(22, 28, 31)), (rgb(31, 22, 2), rgb(31, 31, 20))]


def build(defs):
    order = cards.SHAPES
    prompts = [cards.shape_card(k) for k in order]
    choices = [cards.hole_card(k) for k in order]
    levels = [(2, 4, 10), (3, 5, 10), (3, 6, 12)]
    pals = [[BG, a, l, INK] for a, l in BOX]
    stickers = [(cards.hole_card(k), [0, a, l, INK]) for k, (a, l) in zip(['STAR', 'HEART', 'CIRCLE', 'TRIANGLE'], BOX)]
    icon = (cards.hole_card('STAR'), [art.HUB_SKY, BOX[0][0], BOX[0][1], INK])
    return pickgame.make(LABEL, 'magicbox', BG, rgb(24, 18, 31), rgb(30, 28, 31), prompts, choices,
                         levels, stickers, icon, palettes=pals)


bot = pickgame.bot
