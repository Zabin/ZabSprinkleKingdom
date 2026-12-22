"""Shape Castle: a shape floats by; put it in the castle window with the same shape."""

import art
import cards
from art import rgb, INK
from games import pickgame

LABEL = 'ShapeCastle'
ASM = None
JINGLE = [(4, 0, 0xB1, 31), (4, 0, 0xB1, 35), (4, 0, 0xB1, 38), (10, 0, 0xB2, 43)]
TUNE = None

BG = rgb(26, 29, 31)


def build(defs):
    order = ['CIRCLE', 'SQUARE', 'TRIANGLE', 'STAR', 'HEART', 'DIAMOND']
    prompts = [cards.shape_card(k) for k in order]
    choices = [cards.window_card(k) for k in order]
    # level: (choices, shapes in play, questions in a round)
    levels = [(2, 3, 10), (3, 5, 10), (3, 6, 12)]
    stickers = [(cards.shape_card(k), [0, a, l, INK]) for k, (a, l) in
                zip(['STAR', 'HEART', 'DIAMOND', 'CIRCLE'], cards.SCHEMES[:4])]
    icon = (cards.window_card('STAR'), [art.HUB_SKY, cards.SCHEMES[4][0], cards.SCHEMES[4][1], INK])
    return pickgame.make(LABEL, 'shapes', BG, rgb(14, 18, 30), rgb(22, 26, 31), prompts, choices,
                         levels, stickers, icon)


bot = pickgame.bot
