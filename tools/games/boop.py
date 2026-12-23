"""Wand Boop: a sparkle pops out of one of four flowers round the princess;
press its direction to boop it (it giggles)."""

import random

import art
import cards
from art import Canvas, rgb, INK, WHITE
from games import pickgame

LABEL = 'WandBoop'
ASM = None
JINGLE = [(2, 0, 0xA1, 55), (2, 0, 0xA1, 59), (2, 0, 0xA1, 55), (2, 0, 0xA1, 59), (10, 0, 0xA2, 62)]
TUNE = None
BG = rgb(26, 31, 26)


def bloom(sparkle):
    c = Canvas(32, 32)
    import math
    for k in range(6):
        a = math.radians(60 * k)
        c.disc(15.5 + 9 * math.cos(a), 15.5 + 9 * math.sin(a), 6, 1)
    c.outline(3)
    c.disc(15.5, 15.5, 5, 2, False)
    c.ring(15.5, 15.5, 4.8, 5.8, 3, False)
    if sparkle:
        c.star(15.5, 15.5, 9, 2, solid=False)
        c.star(15.5, 15.5, 9, 2)
        c.outline(3)
        c.dot(14, 13, 0, False)
        c.dot(17, 13, 0, False)
        c.rect(14, 18, 17, 18, 3, False)
    return c


def wand_card():
    c = Canvas(32, 32)
    for y in range(32):
        for x in range(32):
            pass
    c.star(23, 9, 8, 1)
    c.poly([(3, 29), (18, 14), (20, 16), (5, 31)], 2)
    c.outline(3)
    return c


def questions(rng, n):
    out = []
    for _ in range(n):
        r = rng.randrange(4)
        out.append(([0], [1 if i == r else 0 for i in range(4)], r))
    return out


def build(defs):
    rng = random.Random(5)
    prompts = [wand_card()]
    choices = [bloom(False), bloom(True)]
    levels = [(4, 1, 15), (4, 1, 15), (4, 1, 16)]   # 12 at level 1 was under 30 s
    qs = [questions(rng, 24), questions(rng, 24), questions(rng, 24)]
    pals = [[BG, a, l, INK] for a, l in cards.SCHEMES]
    stickers = [(bloom(True), [0, a, l, INK]) for a, l in cards.SCHEMES[:4]]
    icon = (bloom(True), [art.HUB_SKY, cards.SCHEMES[4][0], rgb(31, 31, 18), INK])
    return pickgame.make(LABEL, 'boop', BG, rgb(10, 22, 8), rgb(20, 30, 18), prompts, choices,
                         levels, stickers, icon, mode='diamond', questions=qs, palettes=pals)


bot = pickgame.bot
