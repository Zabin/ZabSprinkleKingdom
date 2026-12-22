"""Pattern Parade: star, heart, star, ...? Pick who comes next (or who's missing)."""

import random

import art
import cards
from art import rgb, INK
from games import pickgame

LABEL = 'PatternParade'
ASM = None
JINGLE = [(4, 0, 0xC1, 36), (4, 0, 0xC1, 43), (4, 0, 0xC1, 36), (10, 0, 0xC2, 43)]
TUNE = None
BG = rgb(26, 30, 31)
BLANK = 6


def questions(shapes, choices, rng, n=30):
    out = []
    while len(out) < n:
        a, b = rng.sample(range(shapes), 2)
        row = [a, b, a, b]
        gap = rng.choice([3, 3, 2, 1, 0]) if choices == 3 else 3
        right_item = row[gap]
        row[gap] = BLANK
        others = [x for x in range(shapes) if x != right_item]
        cs = [right_item] + rng.sample(others, choices - 1)
        rng.shuffle(cs)
        q = (row, cs, cs.index(right_item))
        if q not in out:
            out.append(q)
    return out


def build(defs):
    rng = random.Random(4)
    prompts = [cards.shape_card(k) for k in cards.SHAPES] + [cards.blank_card()]
    choices = [cards.shape_card(k) for k in cards.SHAPES]
    levels = [(2, 3, 10), (3, 4, 10), (3, 6, 12)]
    qs = [questions(3, 2, rng, 12), questions(4, 3, rng, 30), questions(6, 3, rng, 31)]
    pals = cards.scheme_pals(BG)
    stickers = [(cards.shape_card(k), [0, a, l, INK]) for k, (a, l) in zip(['TRIANGLE', 'SQUARE', 'STAR', 'HEART'], cards.SCHEMES[2:6])]
    icon = (cards.blank_card(), [art.HUB_SKY, cards.SCHEMES[3][0], cards.SCHEMES[3][1], INK])
    return pickgame.make(LABEL, 'pattern', BG, rgb(12, 20, 28), rgb(22, 28, 31), prompts, choices,
                         levels, stickers, icon, prompt_count=4, questions=qs, fixpal=True)


bot = pickgame.bot
