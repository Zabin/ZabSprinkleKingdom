"""Letter Ice Cream: a scoop with a letter; put it on the cone with the same letter."""

import art
import cards
from art import rgb, INK
from games import pickgame
from games.letters import ORDER

LABEL = 'LetterIceCream'
ASM = None
JINGLE = [(4, 0, 0xB1, 40), (4, 0, 0xB1, 43), (4, 0, 0xB1, 47), (10, 0, 0xB2, 52)]
TUNE = None
BG = rgb(31, 26, 29)


def build(defs):
    prompts = [cards.scoop_card(ch) for ch in ORDER]
    choices = [cards.cone_card(ch) for ch in ORDER]
    levels = [(2, 6, 10), (3, 13, 10), (3, 26, 12)]
    pals = [[BG, a, l, INK] for a, l in cards.SCHEMES]
    stickers = [(cards.scoop_card(ch), [0, a, l, INK]) for ch, (a, l) in zip('IDKS', cards.SCHEMES[1:5])]
    icon = (cards.scoop_card('A'), [art.HUB_SKY, cards.SCHEMES[0][0], cards.SCHEMES[0][1], INK])
    return pickgame.make(LABEL, 'letterscoop', BG, rgb(28, 12, 20), rgb(31, 20, 26), prompts, choices,
                         levels, stickers, icon, palettes=pals)


bot = pickgame.bot
