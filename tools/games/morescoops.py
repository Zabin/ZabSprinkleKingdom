"""More Scoops?: the hungry unicorn wants the bowl with more scoops."""

import random

import art
import cards
from art import rgb, INK
from games import pickgame
from games.scoops import mirror

LABEL = 'MoreScoops'
ASM = None
JINGLE = [(4, 0, 0xB1, 36), (4, 0, 0xB1, 40), (10, 0, 0xB2, 48)]
TUNE = None
BG = rgb(31, 28, 24)


def questions(min_gap, choices, rng, n):
    out = []
    tries = 0
    while len(out) < n and tries < 5000:
        tries += 1
        cs = rng.sample(range(6), choices)
        s = sorted(cs)
        if min(b - a for a, b in zip(s, s[1:])) < min_gap:
            continue
        q = ([0], cs, cs.index(max(cs)))
        if q not in out:
            out.append(q)
    return out


def build(defs):
    rng = random.Random(9)
    uni = mirror(art.unicorn())
    prompts = [uni]
    choices = [cards.bowl_card(n) for n in range(1, 7)]
    levels = [(2, 1, 10), (2, 1, 10), (3, 1, 12)]
    qs = [questions(3, 2, rng, 12), questions(2, 2, rng, 20), questions(1, 3, rng, 31)]
    pals = [[BG, a, l, INK] for a, l in cards.SCHEMES]
    stickers = [(cards.bowl_card(n), [0, a, l, INK]) for n, (a, l) in zip([2, 4, 5, 6], cards.SCHEMES)]
    icon = (cards.bowl_card(5), [art.HUB_SKY, cards.SCHEMES[0][0], cards.SCHEMES[0][1], INK])
    return pickgame.make(LABEL, 'morescoops', BG, rgb(28, 14, 20), rgb(31, 24, 26), prompts, choices,
                         levels, stickers, icon, questions=qs, palettes=pals)


bot = pickgame.bot
