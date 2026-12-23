"""Dress the Princess: Up/Down picks crown, dress or shoes, Left/Right changes
it, A takes a photo (with a flash)."""

import art
from art import Canvas, rgb, INK, WHITE
from games import dressgame

LABEL = 'DressPrincess'
ASM = None
JINGLE = [(4, 0, 0xC1, 43), (4, 0, 0xC1, 47), (4, 0, 0xC1, 50), (4, 0, 0xC1, 47), (10, 0, 0xC2, 55)]
R = 0xFF
TUNE = [(n, 12) for n in (36, 40, 43, 48, 47, 43, 45, R, 41, 45, 48, 53, 52, 48, 50, R,
                          43, 47, 50, 55, 53, 50, 48, R, 47, R, 43, R, 36, R, R, R)]
WALL = rgb(30, 26, 31)
SKIN = rgb(31, 26, 22)
GOLD = rgb(31, 25, 4)
CROWN_COLS = [GOLD, rgb(24, 26, 30), rgb(31, 14, 22), rgb(10, 20, 31)]
DRESS_COLS = [(rgb(31, 12, 22), rgb(31, 24, 28)), (rgb(20, 10, 31), rgb(28, 24, 31)),
              (rgb(8, 18, 31), rgb(22, 28, 31)), (rgb(6, 24, 14), rgb(22, 31, 24)),
              (rgb(31, 22, 2), rgb(31, 31, 20)), (rgb(28, 4, 8), rgb(31, 20, 20))]
SHOE_COLS = [rgb(31, 12, 22), rgb(8, 18, 31), rgb(31, 25, 4), rgb(20, 10, 31)]


def head(kind):
    """Colour 1 the crown, 2 skin, 3 hair and lines."""
    c = Canvas(32, 32)
    c.ellipse(15.5, 20, 9, 9.5, 3)               # hair behind
    c.rect(6, 20, 25, 31, 3)
    c.ellipse(15.5, 20.5, 6.5, 7, 2)             # face
    c.rect(13, 27, 18, 31, 2)                    # neck
    if kind == 'tiara':
        c.poly([(8, 12), (15.5, 6), (23, 12), (23, 13), (8, 13)], 1)
    elif kind == 'crown':
        c.poly([(7, 13), (7, 3), (11, 8), (15.5, 1), (20, 8), (24, 3), (24, 13)], 1)
    elif kind == 'flowers':
        for x in (8, 12.5, 18.5, 23):
            c.disc(x, 10, 2.8, 1)
    else:                                        # a bow
        c.poly([(15.5, 9), (6, 4), (6, 14)], 1)
        c.poly([(15.5, 9), (25, 4), (25, 14)], 1)
        c.disc(15.5, 9, 2.2, 1)
    c.outline(3)
    if kind in ('tiara', 'crown'):
        c.dot(15, 10 if kind == 'crown' else 10, 2, False)
    c.dot(13, 20, 3, False)                      # eyes and smile
    c.dot(18, 20, 3, False)
    c.rect(14, 24, 17, 24, 3, False)
    c.dot(11, 22, 1, False)                      # cheeks in the crown colour
    c.dot(20, 22, 1, False)
    return c


def dress(kind):
    c = Canvas(32, 32)
    if kind == 'gown':
        c.poly([(11, 0), (20, 0), (21, 10), (30, 31), (1, 31), (10, 10)], 1)
    elif kind == 'puffy':
        c.poly([(11, 0), (20, 0), (21, 10), (28, 31), (3, 31), (10, 10)], 1)
        c.disc(8, 4, 4, 1)
        c.disc(23, 4, 4, 1)
    elif kind == 'tiers':
        c.rect(11, 0, 20, 10, 1)
        c.rect(7, 10, 24, 17, 1)
        c.rect(4, 17, 27, 24, 1)
        c.rect(1, 24, 30, 31, 1)
    else:                                        # stars
        c.poly([(11, 0), (20, 0), (22, 12), (27, 31), (4, 31), (9, 12)], 1)
    c.outline(3)
    c.rect(11, 9, 20, 10, 2, False)              # a sash
    if kind == 'stars':
        for x, y in ((10, 18), (20, 22), (14, 27), (22, 14)):
            c.star(x, y, 2.6, 2, solid=False)
    if kind == 'tiers':
        for y in (17, 24):
            for x in range(2, 30, 3):
                c.dot(x, y, 2, False)
    if kind == 'gown':
        for y in range(14, 31, 5):
            c.dot(15, y, 2, False)
    return c


def shoes(kind):
    c = Canvas(32, 32)
    for x0 in (10, 18):
        c.rect(x0 + 1, 0, x0 + 3, 18, 2)         # legs
    for x0 in (10, 18):
        if kind == 'boots':
            c.rect(x0, 10, x0 + 4, 22, 1)
            c.rect(x0, 19, x0 + 7, 22, 1)
        elif kind == 'heels':
            c.rect(x0, 17, x0 + 6, 20, 1)
            c.rect(x0 + 5, 20, x0 + 6, 23, 1)
        else:                                    # slippers with pompoms
            c.rect(x0, 17, x0 + 6, 21, 1)
            c.disc(x0 + 5, 17, 1.8, 1)
    c.outline(3)
    c.ellipse(16, 27, 12, 2, 1, False)           # a little shadow
    return c


def scene():
    tiles = [[0] * 16]
    floor = [[2 if (x + y) % 4 == 0 else 1 for x in range(8)] for y in range(8)]
    stripe = [[2 if x in (0, 1) else 0 for x in range(8)] for y in range(8)]
    curtain = [[1 if x < 6 else (2 if x == 6 else 3) for x in range(8)] for y in range(8)]
    tiles += [art.tile8(t, 0, 0) for t in (floor, stripe, curtain)]
    m = [[2 if x % 3 == 0 else 0 for x in range(20)] for _ in range(18)]
    a = [[0] * 20 for _ in range(18)]
    for y in range(18):
        for x in (0, 1, 18, 19):
            m[y][x] = 3
            a[y][x] = 4
    for y in (16, 17):
        for x in range(20):
            m[y][x] = 1
            a[y][x] = 5
    return tiles, m, a


def build(defs):
    dressgame.set_scene_pal(LABEL, [WALL, rgb(31, 12, 22), rgb(31, 28, 31), INK])
    crowns = [('tiara', 0), ('crown', 0), ('flowers', 2), ('bow', 3), ('crown', 1), ('tiara', 2)]
    heads = [(head(k), [WALL, CROWN_COLS[c], SKIN, INK]) for k, c in crowns]
    dresses = [(dress(k), [WALL, a, l, INK]) for k, (a, l) in
               zip(['gown', 'puffy', 'tiers', 'stars', 'puffy', 'gown'], DRESS_COLS)]
    shoe_v = [(shoes(k), [WALL, col, SKIN, INK]) for k, col in
              zip(['slippers', 'boots', 'heels', 'slippers'], SHOE_COLS)]
    parts = [(8, 3, heads), (8, 7, dresses), (8, 11, shoe_v)]
    extra = [[WALL, rgb(28, 6, 14), rgb(31, 14, 22), INK], [WALL, rgb(26, 16, 10), rgb(30, 22, 14), INK]]
    stickers = [(head('crown'), [0, GOLD, SKIN, INK]), (dress('puffy'), [0, DRESS_COLS[0][0], DRESS_COLS[0][1], INK]),
                (head('bow'), [0, CROWN_COLS[2], SKIN, INK]), (dress('stars'), [0, DRESS_COLS[2][0], DRESS_COLS[2][1], INK])]
    icon = (dress('puffy'), [art.HUB_SKY, DRESS_COLS[1][0], DRESS_COLS[1][1], INK])
    return dressgame.make(LABEL, 'dress', scene(), parts, [5, 6, 7], True, stickers, icon,
                          tune='TuneDressPrincess', extra_pals=extra)


bot = dressgame.bot
