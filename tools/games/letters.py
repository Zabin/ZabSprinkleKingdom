"""Letter Garden: the unicorn's sign shows a letter; find the flower with the same letter."""

import art
import cards
from art import rgb, INK
from games import pickgame

LABEL = 'LetterGarden'
ASM = None
JINGLE = [(4, 0, 0xA1, 36), (4, 0, 0xA1, 40), (4, 0, 0xA1, 43), (4, 0, 0xA1, 40), (10, 0, 0xA2, 48)]
TUNE = None

BG = rgb(24, 31, 24)
# capitals, easiest first: level 1 picks from the first 6, level 2 the first 13, level 3 all
ORDER = 'AOSTMBCDEHILNPRUFGJKQVWXYZ'


def build(defs):
    prompts = [cards.sign_card(ch) for ch in ORDER]
    choices = [cards.flower_card(ch) for ch in ORDER]
    levels = [(2, 6, 10), (3, 13, 10), (3, 26, 12)]
    stickers = [(cards.flower_card(ch), [0, a, l, INK]) for ch, (a, l) in zip('ABCR', cards.SCHEMES[:4])]
    icon = (cards.flower_card('A'), [art.HUB_SKY, cards.SCHEMES[0][0], cards.SCHEMES[0][1], INK])
    return pickgame.make(LABEL, 'letters', BG, rgb(10, 22, 8), rgb(20, 30, 18), prompts, choices,
                         levels, stickers, icon)


bot = pickgame.bot
