"""Ice Cream Shop: Up/Down picks topping, scoops or cone, Left/Right changes it,
A serves it to the unicorn."""

import art
from art import Canvas, rgb, INK, WHITE
from games import dressgame
from games.scoops import mirror

LABEL = 'IceCreamShop'
ASM = None
JINGLE = [(4, 0, 0xB1, 48), (4, 0, 0xB1, 45), (4, 0, 0xB1, 43), (4, 0, 0xB1, 40), (10, 0, 0xB2, 36)]
R = 0xFF
TUNE = [(n, 10) for n in (36, R, 40, R, 43, 45, 43, R, 41, R, 38, R, 36, R, R, R,
                          38, R, 41, R, 45, 47, 45, R, 43, R, 40, R, 36, R, R, R)]
SHOP = rgb(31, 29, 26)
FLAVOURS = [(rgb(31, 14, 22), rgb(31, 25, 28)), (rgb(12, 27, 18), rgb(24, 31, 26)),
            (rgb(18, 10, 5), rgb(26, 18, 12)), (rgb(31, 27, 12), rgb(31, 31, 24)),
            (rgb(18, 12, 31), rgb(27, 24, 31)), (rgb(8, 20, 31), rgb(22, 28, 31))]


def topping(kind):
    c = Canvas(32, 32)
    if kind == 'cherry':
        c.disc(15.5, 24, 5, 1)
        c.poly([(15, 19), (20, 8), (21, 9), (16, 19)], 1)
    elif kind == 'cream':
        c.ellipse(15.5, 26, 11, 5, 2)
        c.ellipse(15.5, 20, 8, 4.5, 2)
        c.ellipse(15.5, 14, 5, 4, 2)
        c.poly([(13, 11), (18, 11), (15.5, 6)], 2)
    elif kind == 'wafer':
        c.poly([(8, 31), (12, 31), (22, 8), (18, 6)], 1)
        c.disc(22, 27, 3.5, 1)
    elif kind == 'heart':
        c.heart(15.5, 22, 7, 1)
    else:                                       # sprinkles on a dome of cream
        c.ellipse(15.5, 27, 12, 5, 2)
    c.outline(3)
    if kind == 'sprinkles':
        for x, y in ((8, 26), (13, 24), (18, 27), (22, 25), (11, 29), (20, 29), (16, 30)):
            c.rect(x, y, x + 1, y, 1, False)
    if kind == 'cherry':
        c.dot(13, 22, 2, False)
    return c


def scoops(n):
    c = Canvas(32, 32)
    if n == 1:
        c.ellipse(15.5, 16, 13, 15, 1)
    elif n == 2:
        c.ellipse(15.5, 22, 13, 9, 1)
        c.ellipse(15.5, 8, 10, 8, 1)
    else:
        c.ellipse(9, 22, 8.5, 9, 1)
        c.ellipse(22, 22, 8.5, 9, 1)
        c.ellipse(15.5, 8, 8.5, 8, 1)
    for x in range(3, 29):
        c.dot(x, 30 + (1 if x % 5 in (1, 2) else 0), 1)
    c.outline(3)
    for x, y in ((9, 12), (12, 18), (20, 15)):
        c.dot(x, y, 2, False)
    return c


def container(kind):
    c = Canvas(32, 32)
    if kind == 'cone':
        c.poly([(3, 0), (28, 0), (15.5, 31)], 1)
    elif kind == 'cup':
        c.poly([(2, 0), (29, 0), (25, 22), (6, 22)], 1)
        c.rect(10, 22, 21, 27, 1)
        c.rect(6, 27, 25, 30, 1)
    else:                                       # a waffle bowl
        c.poly([(1, 0), (30, 0), (24, 18), (7, 18)], 1)
    c.outline(3)
    for y in range(1, 30):
        for x in range(32):
            if c.p[y][x] == 1 and ((x + y) % 6 == 0 or (x - y) % 6 == 0):
                c.p[y][x] = 2
    return c


def scene():
    tiles = [[0] * 16]
    tile_floor = [[1 if (x // 4 + y // 4) % 2 else 2 for x in range(8)] for y in range(8)]
    counter_top = [[3 if y == 0 else 1 for x in range(8)] for y in range(8)]
    awning = [[1 if x < 4 else 2 for x in range(8)] for y in range(8)]
    tiles += [art.tile8(t, 0, 0) for t in (tile_floor, counter_top, awning)]   # 1-3
    u0 = len(tiles)
    tiles += art.bg_tiles(mirror(art.unicorn()))
    m = [[0] * 20 for _ in range(18)]
    a = [[0] * 20 for _ in range(18)]
    for x in range(20):
        m[0][x] = 3
        a[0][x] = 5
        m[15][x] = 2
        a[15][x] = 6
        for y in (16, 17):
            m[y][x] = 1
            a[y][x] = 6
    for i in range(16):
        ty, tx = divmod(i, 4)
        m[11 + ty][14 + tx] = u0 + i
        a[11 + ty][14 + tx] = 4
    return tiles, m, a


def build(defs):
    dressgame.set_scene_pal(LABEL, [SHOP, rgb(31, 12, 22), WHITE, INK])
    tops = [('cherry', rgb(28, 4, 8), WHITE), ('sprinkles', rgb(31, 12, 22), WHITE), ('cream', rgb(31, 20, 26), WHITE),
            ('wafer', rgb(28, 20, 8), WHITE), ('heart', rgb(31, 10, 20), WHITE), ('sprinkles', rgb(8, 18, 31), rgb(31, 28, 24))]
    tv = [(topping(k), [SHOP, c1, c2, INK]) for k, c1, c2 in tops]
    sv = [(scoops(1 + k % 3), [SHOP, a, l, INK]) for k, (a, l) in enumerate(FLAVOURS)]
    cv = [(container(k), [SHOP, c1, c2, INK]) for k, c1, c2 in
          (('cone', rgb(28, 18, 8), rgb(31, 27, 16)), ('cup', rgb(31, 12, 22), WHITE),
           ('bowl', rgb(26, 16, 6), rgb(31, 26, 14)), ('cup', rgb(8, 18, 31), WHITE))]
    parts = [(8, 3, tv), (8, 7, sv), (8, 11, cv)]
    extra = [[SHOP, WHITE, rgb(31, 14, 24), INK], [SHOP, rgb(31, 12, 22), WHITE, INK],
             [SHOP, rgb(31, 20, 26), rgb(28, 12, 20), INK]]
    stickers = [(scoops(2), [0, a, l, INK]) for a, l in FLAVOURS[:2]] + \
               [(topping('cherry'), [0, rgb(28, 4, 8), WHITE, INK]), (container('cup'), [0, rgb(31, 12, 22), WHITE, INK])]
    icon = (scoops(3), [art.HUB_SKY, FLAVOURS[4][0], FLAVOURS[4][1], INK])
    return dressgame.make(LABEL, 'shop', scene(), parts, [5, 6, 7], False, stickers, icon,
                          tune='TuneIceCreamShop', extra_pals=extra)


bot = dressgame.bot
