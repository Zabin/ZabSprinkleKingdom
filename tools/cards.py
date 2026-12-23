"""
cards.py - pictures for the pick-a-card games: shapes, letters, numbers, and
the colour schemes their cards come in. Every card is 32x32 for the
background: colour 0 = the game's background, 1 = accent, 2 = light, 3 = ink.
"""

import math

import art
from art import Canvas, rgb, INK, WHITE

SHAPES = ['CIRCLE', 'SQUARE', 'TRIANGLE', 'STAR', 'HEART', 'DIAMOND']

# accent, light: one card's colours (colour 0 and ink come from the game)
SCHEMES = [(rgb(31, 10, 20), rgb(31, 24, 28)), (rgb(8, 18, 31), rgb(22, 28, 31)),
           (rgb(6, 24, 10), rgb(22, 31, 22)), (rgb(31, 22, 2), rgb(31, 31, 20)),
           (rgb(20, 10, 31), rgb(28, 24, 31)), (rgb(31, 14, 4), rgb(31, 26, 18))]


def scheme_pals(bg):
    return [[bg, a, l, INK] for a, l in SCHEMES]


def shape(c, kind, cx, cy, r, col, solid=True):
    if kind == 'CIRCLE':
        c.disc(cx, cy, r, col, solid)
    elif kind == 'SQUARE':
        c.rect(int(cx - r * 0.85), int(cy - r * 0.85), int(cx + r * 0.85) - 1, int(cy + r * 0.85) - 1, col, solid)
    elif kind == 'TRIANGLE':
        c.poly([(cx, cy - r), (cx + r * 1.05, cy + r * 0.85), (cx - r * 1.05, cy + r * 0.85)], col, solid)
    elif kind == 'STAR':
        c.star(cx, cy + 1, r * 1.1, col, solid=solid)
    elif kind == 'HEART':
        c.heart(cx, cy - 1, r * 0.95, col, solid)
    elif kind == 'DIAMOND':
        c.poly([(cx, cy - r * 1.1), (cx + r * 0.85, cy), (cx, cy + r * 1.1), (cx - r * 0.85, cy)], col, solid)


def shape_card(kind):
    """A shape on its own, big (the thing to match)."""
    c = Canvas(32, 32)
    shape(c, kind, 15.5, 15.5, 13, 1)
    c.outline(3)
    c.disc(10, 9, 1.6, 2, False)
    return c


def window_card(kind):
    """A castle window (arched) with the shape in it."""
    c = Canvas(32, 32)
    c.rect(2, 10, 29, 31, 2)
    c.disc(15.5, 12, 13.5, 2)
    c.outline(3)
    shape(c, kind, 15.5, 18, 8.5, 1)
    inner = Canvas(32, 32)
    shape(inner, kind, 15.5, 18, 8.5, 1)
    inner.outline(3)
    for y in range(32):
        for x in range(32):
            if inner.shape[y][x] and inner.p[y][x] == 3:
                c.p[y][x] = 3
    return c


def glyph(ch, scale):
    rows = art.FONT[ch].split()
    out = []
    for r in rows:
        line = []
        for b in r:
            line += [b == '1'] * scale
        for _ in range(scale):
            out.append(line)
    return out


def put_glyph(c, ch, scale, cx, cy, col, outline=None):
    g = glyph(ch, scale)
    h, w = len(g), len(g[0])
    x0, y0 = int(round(cx - w / 2)), int(round(cy - h / 2))
    if outline is not None:
        for y in range(h):
            for x in range(w):
                if g[y][x]:
                    for dx in (-1, 0, 1):
                        for dy in (-1, 0, 1):
                            c.dot(x0 + x + dx, y0 + y + dy, outline, False)
    for y in range(h):
        for x in range(w):
            if g[y][x]:
                c.dot(x0 + x, y0 + y, col, False)


def sign_card(ch):
    """A sign board with a big letter (or digit)."""
    c = Canvas(32, 32)
    c.rect(1, 1, 30, 30, 2)
    c.outline(3)
    c.rect(2, 2, 29, 2, 1, False)
    c.rect(2, 29, 29, 29, 1, False)
    put_glyph(c, ch, 4, 16, 16, 3)
    return c


def flower_card(ch):
    """A flower whose middle holds a letter."""
    c = Canvas(32, 32)
    for k in range(8):
        a = math.radians(45 * k + 22.5)
        c.disc(15.5 + 11.5 * math.cos(a), 15.5 + 11.5 * math.sin(a), 4.4, 1)
    c.outline(3)
    c.disc(15.5, 15.5, 11.2, 2, False)
    c.ring(15.5, 15.5, 10.8, 11.8, 3, False)
    put_glyph(c, ch, 3, 16, 16, 3)
    return c


def dots_card(n):
    """A card with n dots (1-10) in dice-like groups."""
    c = Canvas(32, 32)
    c.rect(1, 1, 30, 30, 2)
    c.outline(3)
    spots = {1: [(16, 16)], 2: [(10, 16), (22, 16)], 3: [(9, 22), (16, 10), (23, 22)],
             4: [(10, 10), (22, 10), (10, 22), (22, 22)], 5: [(9, 9), (23, 9), (16, 16), (9, 23), (23, 23)]}
    if n <= 5:
        pts = spots[n]
        r = 3.6
    else:
        pts = [(6.5 + 5 * (k % 5), 11 if k < 5 else 21) for k in range(n)]
        r = 1.9
    for x, y in pts:
        if n <= 5:
            c.disc(x - 0.5, y - 0.5, r, 1, False)
            c.ring(x - 0.5, y - 0.5, r - 0.2, r + 0.9, 3, False)
        else:
            c.disc(x - 0.5, y - 0.5, 2.3, 3, False)
    return c


# ---------------------------------------------------------------- more cards (phase 2, batch 2)
def scoop_card(ch):
    """An ice cream scoop with a letter on it."""
    c = Canvas(32, 32)
    c.ellipse(15.5, 14, 14, 12.5, 1)
    for x in range(2, 30):
        c.dot(x, 25 + (1 if x % 6 in (2, 3) else 0), 1)
    c.outline(3)
    c.ellipse(15.5, 14, 9.5, 8.5, 2, False)
    put_glyph(c, ch, 3, 16, 14, 3)
    return c


def cone_card(ch):
    """A waffle cone with a letter on it."""
    c = Canvas(32, 32)
    c.poly([(3, 2), (28, 2), (15.5, 31)], 1)
    c.rect(2, 1, 29, 5, 1)
    c.outline(3)
    for y in range(6, 28):
        for x in range(32):
            if c.p[y][x] == 1 and ((x + y) % 6 == 0 or (x - y) % 6 == 0):
                c.p[y][x] = 3
    c.rect(8, 6, 23, 20, 2, False)
    c.rect(8, 6, 23, 20, 2, False)
    put_glyph(c, ch, 3, 16, 13, 3)
    return c


def dough_card(kind):
    """Rolled-out dough with a dashed outline where the cookie goes."""
    c = Canvas(32, 32)
    c.ellipse(15.5, 15.5, 15, 14, 2)
    c.outline(3)
    inner = Canvas(32, 32)
    shape(inner, kind, 15.5, 15.5, 10, 1)
    inner.outline(3)
    for y in range(32):
        for x in range(32):
            if inner.shape[y][x] and inner.p[y][x] == 3 and (x + y) % 3:
                c.p[y][x] = 3
    return c


def cutter_card(kind):
    """A cookie cutter: the shape as a thick metal ring."""
    c = Canvas(32, 32)
    shape(c, kind, 15.5, 15.5, 13, 1)
    hole = Canvas(32, 32)
    shape(hole, kind, 15.5, 15.5, 9.5, 1)
    for y in range(32):
        for x in range(32):
            if hole.shape[y][x]:
                c.shape[y][x] = False
                c.p[y][x] = 0
    c.outline(3)
    for y in range(32):
        for x in range(32):
            if c.p[y][x] == 1 and (x - y) % 7 == 0:
                c.p[y][x] = 2
    return c


def hole_card(kind):
    """The magic box's lid with a shape-shaped hole."""
    c = Canvas(32, 32)
    c.rect(1, 3, 30, 30, 1)
    c.outline(3)
    shape(c, kind, 15.5, 17, 9.5, 3, False)
    c.rect(1, 3, 30, 5, 2, False)
    for x, y in ((4, 27), (27, 27), (4, 8), (27, 8)):
        c.dot(x, y, 2, False)
    return c


def blank_card():
    """An empty slot (who comes next?): a dashed outline with a sparkle."""
    c = Canvas(32, 32)
    for k in range(1, 31):
        if k % 4 < 2:
            for x, y in ((k, 1), (k, 30), (1, k), (30, k)):
                c.dot(x, y, 3, False)
    c.star(15.5, 16, 6, 1)
    c.outline(3)
    return c


def bowl_card(n):
    """A bowl with n scoops (1-6) piled in it."""
    c = Canvas(32, 32)
    spots = {1: [(16, 17)], 2: [(11, 18), (21, 18)], 3: [(9, 19), (22, 19), (15.5, 11)],
             4: [(8, 19), (16, 19), (24, 19), (15.5, 11)],
             5: [(8, 19), (16, 19), (24, 19), (12, 11), (20, 11)],
             6: [(8, 19), (16, 19), (24, 19), (12, 11), (20, 11), (16, 4)]}
    c.poly([(1, 21), (30, 21), (25, 30), (6, 30)], 1)
    c.outline(3)
    for x, y in sorted(spots[n], key=lambda p: p[1]):
        c.disc(x, y, 4.3, 2, False)
        c.ring(x, y, 4.2, 5.2, 3, False)
        c.dot(int(x) - 2, int(y) - 2, 0, False)
    c.rect(2, 21, 29, 21, 3, False)
    return c


def apples_card(n):
    """n apples (1-5)."""
    c = Canvas(32, 32)
    c.rect(1, 1, 30, 30, 2)
    c.outline(3)
    spots = {1: [(16, 16)], 2: [(10, 16), (22, 16)], 3: [(9, 21), (16, 10), (23, 21)],
             4: [(10, 10), (22, 10), (10, 22), (22, 22)], 5: [(9, 9), (23, 9), (16, 16), (9, 23), (23, 23)]}
    r = 5.2 if n <= 2 else 4.2
    for x, y in spots[n]:
        c.disc(x - 0.5, y, r, 1, False)
        c.ring(x - 0.5, y, r - 0.1, r + 0.9, 3, False)
        c.rect(int(x) - 1, int(y - r) - 2, int(x) - 1, int(y - r), 3, False)
        c.dot(int(x) - 3, int(y) - 2, 2, False)
    return c


def crown_card(n):
    """A crown with n gems (1-5) set in it."""
    c = Canvas(32, 32)
    c.poly([(2, 10), (9, 17), (15.5, 6), (22, 17), (29, 10), (27, 27), (4, 27)], 2)
    c.outline(3)
    spots = {1: [15.5], 2: [11, 20], 3: [8, 15.5, 23], 4: [7, 12.5, 18.5, 24], 5: [6, 11, 15.5, 20, 25]}
    for x in spots[n]:
        c.disc(x, 21.5, 2.6, 1, False)
        c.ring(x, 21.5, 2.5, 3.4, 3, False)
    return c


def gift_card(ch):
    """A box with its lid lifted and a letter peeking out."""
    c = Canvas(32, 32)
    c.rect(3, 12, 28, 30, 1)
    c.rect(1, 6, 30, 11, 1)
    c.outline(3)
    c.rect(14, 6, 17, 30, 2, False)
    c.rect(6, 15, 25, 27, 2, False)
    put_glyph(c, ch, 3, 16, 21, 3)
    return c
