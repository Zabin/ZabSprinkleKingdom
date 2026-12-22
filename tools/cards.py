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
