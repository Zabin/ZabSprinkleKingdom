"""Peekaboo Letters: the letter on the sign is hiding in one of four boxes; press its direction."""

import art
import cards
from art import rgb, INK
from games import pickgame
from games.letters import ORDER

LABEL = 'PeekabooLetters'
ASM = None
JINGLE = [(3, 0, 0xB1, 43), (3, 0, 0x00, 43), (3, 0, 0xB1, 43), (10, 0, 0xB2, 50)]
TUNE = None
BG = rgb(28, 31, 26)


def build(defs):
    prompts = [cards.sign_card(ch) for ch in ORDER]
    choices = [cards.gift_card(ch) for ch in ORDER]
    levels = [(4, 6, 15), (4, 13, 15), (4, 26, 16)]   # 10-12 was under 30 s
    stickers = [(cards.gift_card(ch), [0, a, l, INK]) for ch, (a, l) in zip('PEKB', cards.SCHEMES[2:6])]
    icon = (cards.gift_card('P'), [art.HUB_SKY, cards.SCHEMES[1][0], cards.SCHEMES[1][1], INK])
    return pickgame.make(LABEL, 'peekaboo', BG, rgb(14, 24, 10), rgb(24, 31, 20), prompts, choices,
                         levels, stickers, icon, mode='diamond')


bot = pickgame.bot
