"""
art.py - every picture in Sprinkle Kingdom, as code or text, plus the palettes.

Pixels are palette indexes 0-3. For sprites 0 is see-through; for the
background it is the palette's first colour.

    python3 tools/art.py preview.png      # draws every picture into one sheet

Where things live in video memory:
    VRAM bank 1, tiles $00+   KERNEL_OBJ: sprites every screen can use (princess,
                              crown, wand, sparkles, home meter, hint, arrows,
                              unicorn, heart) and all the stickers ($30+).
    VRAM bank 0               each screen's own background tiles (and its own
                              sprites, for a game), loaded when the screen opens.
Sprites are 8x16, so a sprite picture's tiles go in column pairs (top, bottom).
"""

import math

# ---------------------------------------------------------------- colours
def rgb(r, g, b):
    return (r & 31) | (g & 31) << 5 | (b & 31) << 10


WHITE = rgb(31, 31, 31)
INK = rgb(6, 4, 10)          # the outline colour almost everything uses
GOLD = [0, rgb(31, 25, 4), rgb(31, 31, 20), rgb(14, 8, 2)]

# princess choices (the look picker); dress has a main and a light shade
HAIR = [rgb(14, 8, 3), rgb(5, 4, 6), rgb(31, 26, 10), rgb(24, 9, 4), rgb(31, 16, 24), rgb(22, 16, 31)]
SKIN = [rgb(31, 26, 22), rgb(29, 22, 16), rgb(24, 17, 11), rgb(18, 11, 7), rgb(12, 7, 4)]
DRESS = [(rgb(31, 12, 22), rgb(31, 22, 28)), (rgb(22, 14, 31), rgb(28, 24, 31)),
         (rgb(10, 20, 31), rgb(22, 28, 31)), (rgb(8, 26, 16), rgb(22, 31, 24)),
         (rgb(31, 26, 4), rgb(31, 31, 20)), (rgb(29, 6, 6), rgb(31, 18, 18))]
DEFAULT_LOOK = (0, 0, 0)     # hair, skin, dress

# kernel sprite palettes (sprite palettes 0-2 and 6-7 belong to the kernel)
OBJ_GOLD = GOLD                                                    # 2: crown, wand, sparkles, meter
OBJ_CONFETTI = [0, rgb(31, 12, 22), rgb(31, 28, 6), rgb(8, 20, 31)]  # 6: sprinkles, heart cursor
UNICORN = [0, WHITE, rgb(31, 14, 24), INK]                         # hub: unicorn

# ---------------------------------------------------------------- canvas
class Canvas:
    """A drawing surface with chunky shapes and an auto-outline."""

    def __init__(self, w=16, h=16, fill=0):
        self.w, self.h = w, h
        self.p = [[fill] * w for _ in range(h)]
        self.shape = [[False] * w for _ in range(h)]

    def dot(self, x, y, c, solid=True):
        x, y = int(round(x)), int(round(y))
        if 0 <= x < self.w and 0 <= y < self.h:
            self.p[y][x] = c
            if solid:
                self.shape[y][x] = True

    def each(self, test, c, solid=True):
        for y in range(self.h):
            for x in range(self.w):
                if test(x + 0.5, y + 0.5):
                    self.dot(x, y, c, solid)

    def disc(self, cx, cy, r, c, solid=True):
        self.each(lambda x, y: (x - cx) ** 2 + (y - cy) ** 2 <= r * r, c, solid)

    def ring(self, cx, cy, r0, r1, c, solid=True):
        self.each(lambda x, y: r0 * r0 <= (x - cx) ** 2 + (y - cy) ** 2 <= r1 * r1, c, solid)

    def ellipse(self, cx, cy, rx, ry, c, solid=True):
        self.each(lambda x, y: ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1.0, c, solid)

    def rect(self, x0, y0, x1, y1, c, solid=True):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.dot(x, y, c, solid)

    def poly(self, pts, c, solid=True):
        def inside(x, y):
            hit = False
            for i in range(len(pts)):
                (ax, ay), (bx, by) = pts[i], pts[i - 1]
                if (ay > y) != (by > y) and x < (bx - ax) * (y - ay) / (by - ay) + ax:
                    hit = not hit
            return hit
        self.each(inside, c, solid)

    def star(self, cx, cy, r, c, points=5, inner=0.45, turn=-90, solid=True):
        pts = []
        for k in range(points * 2):
            rr = r if k % 2 == 0 else r * inner
            a = math.radians(turn + 180 * k / points)
            pts.append((cx + rr * math.cos(a), cy + rr * math.sin(a)))
        self.poly(pts, c, solid)

    def heart(self, cx, cy, s, c, solid=True):
        self.disc(cx - s * 0.5, cy - s * 0.25, s * 0.55, c, solid)
        self.disc(cx + s * 0.5, cy - s * 0.25, s * 0.55, c, solid)
        self.poly([(cx - s * 1.02, cy - s * 0.05), (cx + s * 1.02, cy - s * 0.05), (cx, cy + s * 1.05)], c, solid)

    def outline(self, c=3):
        edge = []
        for y in range(self.h):
            for x in range(self.w):
                if not self.shape[y][x]:
                    continue
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if not (0 <= nx < self.w and 0 <= ny < self.h) or not self.shape[ny][nx]:
                        edge.append((x, y))
                        break
        for x, y in edge:
            self.p[y][x] = c

    def text(self, rows, x0=0, y0=0):
        for y, row in enumerate(rows):
            for x, ch in enumerate(row):
                if ch != '.':
                    self.dot(x0 + x, y0 + y, int(ch))


def grid(rows):
    return [[0 if ch == '.' else int(ch) for ch in row] for row in rows]


def px_of(pic):
    return pic.p if isinstance(pic, Canvas) else grid(pic)


# ---------------------------------------------------------------- tile encoding
def tile8(px, x0, y0):
    out = []
    for y in range(8):
        lo = hi = 0
        for x in range(8):
            v = px[y0 + y][x0 + x]
            lo |= (v & 1) << (7 - x)
            hi |= (v >> 1 & 1) << (7 - x)
        out += [lo, hi]
    return out


def bg_tiles(pic):
    """Row-major 8x8 tiles (for the background)."""
    px = px_of(pic)
    h, w = len(px), len(px[0])
    return [tile8(px, x, y) for y in range(0, h, 8) for x in range(0, w, 8)]


def obj_tiles(pic):
    """8x16 sprite order: for each 16-pixel row of sprites, each column: top tile, bottom tile."""
    px = px_of(pic)
    h, w = len(px), len(px[0])
    out = []
    for y in range(0, h, 16):
        for x in range(0, w, 8):
            out += [tile8(px, x, y), tile8(px, x, y + 8)]
    return out


# ---------------------------------------------------------------- font
FONT = {
    '0': '01110 10001 10011 10101 11001 10001 01110', '1': '00100 01100 00100 00100 00100 00100 01110',
    '2': '01110 10001 00001 00010 00100 01000 11111', '3': '11110 00001 00001 01110 00001 00001 11110',
    '4': '00010 00110 01010 10010 11111 00010 00010', '5': '11111 10000 11110 00001 00001 10001 01110',
    '6': '00110 01000 10000 11110 10001 10001 01110', '7': '11111 00001 00010 00100 01000 01000 01000',
    '8': '01110 10001 10001 01110 10001 10001 01110', '9': '01110 10001 10001 01111 00001 00010 01100',
    'A': '01110 10001 10001 11111 10001 10001 10001', 'B': '11110 10001 10001 11110 10001 10001 11110',
    'C': '01110 10001 10000 10000 10000 10001 01110', 'D': '11100 10010 10001 10001 10001 10010 11100',
    'E': '11111 10000 10000 11110 10000 10000 11111', 'F': '11111 10000 10000 11110 10000 10000 10000',
    'G': '01110 10001 10000 10111 10001 10001 01111', 'H': '10001 10001 10001 11111 10001 10001 10001',
    'I': '01110 00100 00100 00100 00100 00100 01110', 'J': '00111 00010 00010 00010 00010 10010 01100',
    'K': '10001 10010 10100 11000 10100 10010 10001', 'L': '10000 10000 10000 10000 10000 10000 11111',
    'M': '10001 11011 10101 10101 10001 10001 10001', 'N': '10001 10001 11001 10101 10011 10001 10001',
    'O': '01110 10001 10001 10001 10001 10001 01110', 'P': '11110 10001 10001 11110 10000 10000 10000',
    'Q': '01110 10001 10001 10001 10101 10010 01101', 'R': '11110 10001 10001 11110 10100 10010 10001',
    'S': '01111 10000 10000 01110 00001 00001 11110', 'T': '11111 00100 00100 00100 00100 00100 00100',
    'U': '10001 10001 10001 10001 10001 10001 01110', 'V': '10001 10001 10001 10001 10001 01010 00100',
    'W': '10001 10001 10001 10101 10101 10101 01010', 'X': '10001 10001 01010 00100 01010 10001 10001',
    'Y': '10001 10001 01010 00100 00100 00100 00100', 'Z': '11111 00001 00010 00100 01000 10000 11111',
    'x': '00000 00000 10001 01010 00100 01010 10001', '!': '00100 00100 00100 00100 00100 00000 00100',
}
CHARS = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZx!'


def font_tiles(colour=3):
    """One 8x8 tile per character in CHARS, ink = colour, paper = 0."""
    out = []
    for ch in CHARS:
        rows = FONT[ch].split()
        px = [[0] * 8] + [[0] + [colour if b == '1' else 0 for b in r] + [0, 0] for r in rows]
        out.append(tile8(px, 0, 0))
    return out


def text_tiles(s, font_base):
    """Tile numbers for a string, with tile 0 as the space."""
    return [0 if ch == ' ' else font_base + CHARS.index(ch) for ch in s]


# ---------------------------------------------------------------- the princess
# head: 1 skin, 2 hair, 3 outline (sprite palette 0)
PRINCESS_HEAD = [
    '.....333333.....',
    '...3322222233...',
    '..322222222223..',
    '.32222222222223.',
    '.32221111112223.',
    '3222111111111223',
    '3221113111311223',
    '3221113111311223',
    '3221111111111223',
    '3221111111111223',
    '3221111333111223',
    '3222111111112223',
    '.32221111112223.',
    '.32223333332223.',
    '.32222311322223.',
    '..322231132223..',
]
# body: 1 dress, 2 light dress, 3 outline (sprite palette 1)
PRINCESS_BODY = [
    '....33111133....',
    '...3111111113...',
    '..312211112213..',
    '..322211112223..',
    '...3111111113...',
    '....31111113....',
    '....32222223....',
    '...3111111113...',
    '...3111111113...',
    '..311111111113..',
    '..312111111213..',
    '.31111111111113.',
    '.31211111111213.',
    '3111111111111113',
    '3122122122122123',
    '.33333333333333.',
]
# crown, over the top of the head (gold, sprite palette 2); 16x16 with the crown in the top rows
CROWN = [
    '.....3..3..3....',
    '....323323323...',
    '....311111113...',
    '....312121213...',
    '....333333333...',
] + ['.' * 16] * 11


def wand():
    c = Canvas(8, 16)
    c.star(3.5, 4, 4.2, 1)
    c.rect(3, 8, 4, 15, 2)
    c.outline(3)
    c.dot(3, 4, 2, False)
    return c


def sparkle():
    c = Canvas(8, 16)
    c.star(3.5, 7.5, 4, 1, points=4, inner=0.35, turn=0)
    c.outline(3)
    c.dot(3, 7, 2, False)
    c.dot(4, 8, 2, False)
    return c


def meter(k):
    """Hold-Start meter, frame k of 4: a pie filling round a little castle."""
    c = Canvas(16, 16)
    c.disc(7.5, 7.5, 7.5, 2)
    for y in range(16):
        for x in range(16):
            ang = (math.degrees(math.atan2(x + 0.5 - 8, -(y + 0.5 - 8))) + 360) % 360
            if c.shape[y][x] and ang < 90 * (k + 1):
                c.p[y][x] = 1
    c.outline(3)
    c.rect(5, 8, 10, 11, 3)            # castle: walls, two towers, a door
    c.rect(5, 6, 6, 7, 3)
    c.rect(9, 6, 10, 7, 3)
    c.rect(7, 10, 8, 11, 0, False)
    return c


def a_button():
    c = Canvas(16, 16)
    c.disc(7.5, 7.5, 7.5, 1)
    c.outline(3)
    c.text(['.3333.', '33..33', '33..33', '333333', '33..33', '33..33'], 5, 5)
    c.dot(4, 3, 2, False)
    c.dot(3, 4, 2, False)
    return c


def arrow(left=False):
    c = Canvas(8, 16)
    pts = [(1, 3), (7, 8), (1, 13)]
    if left:
        pts = [(7 - x, y) for x, y in pts]
    c.poly(pts, 1)
    c.outline(3)
    return c


def confetti(kind):
    c = Canvas(8, 16)
    if kind == 0:
        c.poly([(1, 5), (3, 3), (7, 7), (5, 9)], 1)
    elif kind == 1:
        c.poly([(1, 7), (5, 3), (7, 5), (3, 9)], 3)
    else:
        c.star(3.5, 5.5, 3.6, 2, points=5)
    return c


def heart_cursor():
    c = Canvas(8, 16)
    c.heart(3.7, 6.5, 3.1, 1)
    c.outline(3)
    c.dot(2, 5, 2, False)
    return c


def unicorn():
    c = Canvas(32, 32)
    c.ellipse(19, 4, 2.5, 3, 2)                 # mane top
    c.ellipse(15, 19, 9, 6, 1)                  # body
    c.ellipse(22, 12, 3.2, 6, 1)                # neck
    c.ellipse(26, 7, 4.8, 3.6, 1)               # head
    c.ellipse(29.5, 8.5, 2.2, 2.6, 1)           # nose
    c.rect(23, 1, 24, 4, 1)                     # ear
    c.poly([(26, 4), (27.5, 3.5), (31, -1)], 2)  # horn
    c.rect(8, 22, 9, 29, 1)                     # back legs
    c.rect(11, 23, 12, 30, 1)
    c.poly([(18, 22), (20, 22), (24, 25), (22, 27)], 1)   # front legs, prancing
    c.poly([(21, 22), (23, 21), (27, 23), (25, 25)], 1)
    c.ellipse(5, 17, 3.5, 5, 2)                 # tail
    c.ellipse(19.5, 9, 2.2, 5.5, 2)             # mane
    c.outline(3)
    c.dot(27, 6, 3, False)                      # eye
    c.dot(30, 9, 3, False)
    for x, y in ((20, 7), (19, 11), (5, 15), (4, 19)):
        c.dot(x, y, 1, False)                   # light streaks in the mane and tail
    return c


# ---------------------------------------------------------------- stickers (32x32 sprites)
STICKERS = []   # (name, canvas, palette)


def sticker(name, pal):
    def deco(fn):
        STICKERS.append((name, fn(), pal))
        return fn
    return deco


@sticker('BUBBLE', [0, rgb(16, 26, 31), WHITE, rgb(4, 8, 22)])
def st_bubble():
    c = Canvas(32, 32)
    c.disc(17, 17, 13.5, 1)
    c.disc(6, 7, 4.5, 1)
    c.disc(27, 4, 3, 1)
    c.outline(3)
    c.ring(17, 17, 8.5, 10, 2, False)
    for x, y in ((9, 10), (10, 9), (11, 8)):
        c.dot(x, y, 3, False)
    c.disc(11, 11, 2.2, 2, False)
    c.dot(5, 6, 2, False)
    return c


@sticker('WAND', [0, rgb(31, 25, 4), rgb(31, 14, 24), rgb(14, 6, 2)])
def st_wand():
    c = Canvas(32, 32)
    c.poly([(14, 17), (17, 14), (30, 27), (27, 30)], 2)
    c.star(12, 12, 11.5, 1)
    c.outline(3)
    c.star(12, 12, 4, 2, solid=False)
    for x, y in ((27, 5), (5, 27), (24, 10)):
        c.star(x, y, 2.6, 1, points=4, inner=0.3, turn=0, solid=False)
    return c


@sticker('CROWN', [0, rgb(31, 25, 4), rgb(31, 10, 20), rgb(14, 8, 2)])
def st_crown():
    c = Canvas(32, 32)
    c.poly([(3, 26), (3, 9), (10, 17), (16, 5), (22, 17), (29, 9), (29, 26)], 1)
    for x, y in ((3, 8), (16, 4), (29, 8)):
        c.disc(x, y, 2.4, 2)
    c.outline(3)
    c.rect(4, 21, 28, 21, 3, False)
    for x in (9, 16, 23):
        c.disc(x, 24, 1.6, 2, False)
    return c


@sticker('RAINBOW', [0, rgb(31, 8, 14), rgb(31, 27, 4), rgb(8, 18, 31)])
def st_rainbow():
    c = Canvas(32, 32)
    c.ring(16, 24, 12, 15.5, 1)
    c.ring(16, 24, 8.5, 12, 2)
    c.ring(16, 24, 5, 8.5, 3)
    c.rect(0, 25, 31, 31, 0, False)
    for x, y, r in ((5, 26, 4), (10, 27, 3.5), (26, 26, 4), (21, 27, 3.5)):
        c.disc(x, y, r, 2)          # clouds at the ends
    return c


@sticker('CUPCAKE', [0, rgb(31, 16, 24), rgb(31, 31, 28), rgb(12, 5, 8)])
def st_cupcake():
    c = Canvas(32, 32)
    c.poly([(7, 18), (25, 18), (22, 30), (10, 30)], 2)
    c.ellipse(16, 15, 11, 6.5, 1)
    c.ellipse(16, 9, 7, 5, 1)
    c.disc(16, 3.5, 3, 3)
    c.outline(3)
    for x in (12, 16, 20):
        c.rect(x, 20, x, 28, 3, False)
    for x, y in ((10, 14), (15, 9), (21, 13), (18, 16), (13, 17)):
        c.dot(x, y, 2, False)
    c.dot(15, 2, 2, False)
    return c


@sticker('HEART', [0, rgb(31, 8, 14), WHITE, rgb(12, 2, 4)])
def st_heart():
    c = Canvas(32, 32)
    c.heart(16, 15, 12, 1)
    c.outline(3)
    c.ellipse(9.5, 9.5, 2.5, 1.6, 2, False)
    c.dot(13, 8, 2, False)
    return c


# ---------------------------------------------------------------- kernel sprite sheet (VRAM bank 1)
def kernel_obj():
    """[(name, tiles)] in order; tile numbers are worked out by build.py."""
    parts = [
        ('PRINCESS_HEAD', obj_tiles(PRINCESS_HEAD)),
        ('PRINCESS_BODY', obj_tiles(PRINCESS_BODY)),
        ('CROWN', obj_tiles(CROWN)),
        ('WAND', obj_tiles(wand())),
        ('SPARKLE', obj_tiles(sparkle())),
        ('METER', sum((obj_tiles(meter(k)) for k in range(4)), [])),
        ('HINT_A', obj_tiles(a_button())),
        ('ARROW_R', obj_tiles(arrow())),
        ('ARROW_L', obj_tiles(arrow(True))),
        ('CONFETTI', sum((obj_tiles(confetti(k)) for k in range(3)), [])),
        ('HEART', obj_tiles(heart_cursor())),
        ('UNICORN', obj_tiles(unicorn())),
        ('DOT_EMPTY', [tile8(dots()[0].p, 0, 0)]),
        ('DOT_FULL', [tile8(dots()[1].p, 0, 0)]),
    ]
    return parts


STICKER_TILE0 = 0x60          # stickers start here in VRAM bank 1, 16 tiles each


# ---------------------------------------------------------------- carousel icons (32x32 background)
ICONS = []    # (name, canvas, palette); colour 0 is the carousel's sky


def icon(name, pal):
    def deco(fn):
        ICONS.append((name, fn(), pal))
        return fn
    return deco


HUB_SKY = rgb(24, 28, 31)


@icon('BOOK', [HUB_SKY, rgb(31, 12, 22), WHITE, INK])
def ic_book():
    c = Canvas(32, 32)
    c.poly([(2, 7), (15, 9), (15, 28), (2, 26)], 2)
    c.poly([(17, 9), (30, 7), (30, 26), (17, 28)], 2)
    c.rect(15, 9, 16, 28, 2)
    c.outline(3)
    c.heart(8.5, 16, 3.6, 1, False)
    c.star(23.5, 16.5, 5, 1, solid=False)
    return c


@icon('MIRROR', [HUB_SKY, rgb(31, 25, 4), rgb(20, 28, 31), INK])
def ic_mirror():
    c = Canvas(32, 32)
    c.rect(14, 22, 17, 31, 1)
    c.ellipse(15.5, 12, 11, 11.5, 1)
    c.outline(3)
    c.ellipse(15.5, 12, 8, 8.5, 2, False)
    c.star(11, 8, 3.4, 0, points=4, inner=0.3, turn=0, solid=False)
    c.dot(11, 8, 0, False)
    return c


@icon('BUBBLES', [HUB_SKY, rgb(31, 25, 4), rgb(31, 14, 24), INK])
def ic_bubbles():
    c = Canvas(32, 32)
    c.poly([(3, 28), (5, 30), (15, 20), (13, 18)], 2)
    c.star(15, 17, 6.5, 1)
    c.ring(23, 9, 5, 7, 2)
    c.ring(9, 6, 3, 4.5, 2)
    c.ring(27, 22, 2.5, 4, 2)
    c.outline(3)
    return c


@icon('GIFT', [HUB_SKY, rgb(31, 12, 22), rgb(31, 27, 6), INK])
def ic_gift():
    c = Canvas(32, 32)
    c.rect(4, 13, 27, 30, 1)
    c.rect(2, 9, 29, 14, 1)
    c.ellipse(11, 6, 5, 3.5, 2)
    c.ellipse(21, 6, 5, 3.5, 2)
    c.outline(3)
    c.rect(14, 9, 17, 30, 2)
    c.rect(3, 15, 28, 15, 3, False)
    c.rect(14, 9, 14, 30, 3, False)
    c.rect(17, 9, 17, 30, 3, False)
    return c


# ---------------------------------------------------------------- the carousel's background
HUB_PALS = {
    0: [HUB_SKY, rgb(31, 12, 22), WHITE, INK],                # sky and canopy
    5: [HUB_SKY, rgb(31, 25, 4), rgb(31, 31, 20), INK],       # poles
    6: [rgb(26, 20, 31), rgb(20, 14, 28), WHITE, INK],        # floor
    7: [rgb(14, 26, 10), rgb(20, 30, 14), rgb(31, 16, 24), rgb(4, 12, 4)],   # grass
}


def hub_tiles():
    """{name: (tile pixels, palette)} for the carousel's background, period 64 px."""
    t = {}
    t['SKY'] = ([[0] * 8 for _ in range(8)], 0)
    stripe = [[1 if x < 4 else 2 for x in range(8)] for _ in range(8)]
    t['CANOPY'] = (stripe, 0)
    scal = Canvas(8, 8)
    for y in range(8):
        for x in range(8):
            scal.p[y][x] = 0
    scal.disc(3.5, 0, 4.2, 1)
    scal.ellipse(3.5, -1, 4.3, 5, 1)
    scal.p = [[(1 if x < 4 else 2) if scal.shape[y][x] else 0 for x in range(8)] for y in range(8)]
    for y in range(8):
        for x in range(8):
            if scal.shape[y][x] and (y == 7 or not scal.shape[min(7, y + 1)][x]):
                scal.p[y][x] = 3
    t['SCALLOP'] = (scal.p, 0)
    pole_l = [[0] * 6 + [1, 2] for _ in range(8)]
    pole_r = [[2, 3] + [0] * 6 for _ in range(8)]
    t['POLE_L'] = (pole_l, 5)
    t['POLE_R'] = (pole_r, 5)
    edge = Canvas(8, 8)
    edge.p = [[3 if y == 0 else (2 if y == 1 else 1) for x in range(8)] for y in range(8)]
    for x in (1, 5):
        edge.p[4][x] = 2
    t['FLOOR_TOP'] = (edge.p, 6)
    t['FLOOR'] = ([[1 if (x + y) % 8 else 0 for x in range(8)] for y in range(8)], 6)
    g = [[0] * 8 for _ in range(8)]
    for y in range(8):
        for x in range(8):
            g[y][x] = 3 if y == 0 else (1 if (x * 3 + y) % 5 else 0)
    g[3][2] = g[3][3] = 2
    t['GRASS'] = (g, 7)
    return t


def hub_map():
    """32x18 tile names (or None for an icon slot) for the carousel background."""
    rows = []
    for r in range(18):
        row = []
        for col in range(32):
            k = col % 8
            if r == 0:
                n = 'CANOPY'
            elif r == 1:
                n = 'SCALLOP'
            elif 4 <= r <= 7 and 2 <= k <= 5:
                n = None                       # an icon goes here
            elif r <= 14 and k == 3:
                n = 'POLE_L'
            elif r <= 14 and k == 4:
                n = 'POLE_R'
            elif r <= 14:
                n = 'SKY'
            elif r == 15:
                n = 'FLOOR_TOP'
            elif r == 16:
                n = 'FLOOR'
            else:
                n = 'GRASS'
            row.append(n)
        rows.append(row)
    return rows


# ---------------------------------------------------------------- the look picker
LOOK_BG = rgb(31, 26, 29)


def look_tiles():
    """Background tiles for the look picker.
    Princess: 4 columns x 7 rows of tiles at 2x scale, each tile row in one part:
    rows 0-1 crown (palette 1: bg, gold, hair, ink), rows 2-4 face (palette 2:
    bg, skin, hair, ink), rows 5-6 dress (palette 3: bg, dress, light, ink)."""
    head = grid(PRINCESS_HEAD)
    body = grid(PRINCESS_BODY)
    crown = grid(CROWN)
    W, H = 32, 56
    part = [[None] * W for _ in range(H)]

    def put(y, x, v, which):
        if 0 <= y < H and 0 <= x < W and v:
            part[y][x] = (which, v)
    for y in range(16):                      # head at 2x, y 6..37
        for x in range(16):
            for d in range(4):
                put(6 + 2 * y + d // 2, 2 * x + d % 2, head[y][x], 'face')
    for y in range(5):                        # crown at 2x, y 0..9
        for x in range(16):
            for d in range(4):
                put(2 * y + d // 2, 2 * x + d % 2, crown[y][x], 'crown')
    for y in range(9):                        # dress top 9 rows at 2x, y 38..55
        for x in range(16):
            for d in range(4):
                put(38 + 2 * y + d // 2, 2 * x + d % 2, body[y][x], 'dress')
    tiles = []
    attrs = []
    for ty in range(H // 8):
        which = 'crown' if ty <= 1 else ('face' if ty <= 4 else 'dress')
        pal = {'crown': 1, 'face': 2, 'dress': 3}[which]
        for tx in range(W // 8):
            px = [[0] * 8 for _ in range(8)]
            for y in range(8):
                for x in range(8):
                    p = part[ty * 8 + y][tx * 8 + x]
                    if p is None:
                        continue
                    w, v = p
                    if w == which:
                        px[y][x] = v
                    elif which == 'crown' and w == 'face':
                        # hair showing under the crown: crown palette colour 2 is the hair
                        px[y][x] = {1: 0, 2: 2, 3: 3}[v]
                    elif which == 'face' and w == 'crown':
                        px[y][x] = 3 if v == 3 else 2
                    elif which == 'dress' and w == 'face':
                        px[y][x] = 3
            tiles.append(tile8(px, 0, 0))
            attrs.append(pal)
    return tiles, attrs


def look_icon(kind):
    """16x16 row pictures for the look picker: hair, face, dress (background tiles)."""
    c = Canvas(16, 16)
    if kind == 0:      # hair: a swish of hair (face palette colour 2)
        c.ellipse(8, 7, 7, 6.5, 2)
        c.rect(1, 7, 4, 15, 2)
        c.rect(11, 7, 14, 15, 2)
        c.ellipse(8, 10, 4, 5, 0)
        c.outline(3)
    elif kind == 1:    # skin: a little face (face palette colour 1)
        c.disc(7.5, 8, 7, 1)
        c.outline(3)
        c.dot(5, 7, 3)
        c.dot(10, 7, 3)
        c.rect(6, 11, 9, 11, 3)
    else:              # dress (dress palette)
        c.poly([(5, 1), (10, 1), (11, 6), (15, 15), (0, 15), (4, 6)], 1)
        c.outline(3)
        c.rect(4, 6, 11, 7, 2)
    return c


# ---------------------------------------------------------------- the title
TITLE_PALS = {0: [rgb(31, 24, 28), rgb(31, 10, 20), WHITE, INK]}

# ---------------------------------------------------------------- the sticker book
BOOK_BG = rgb(31, 30, 26)
BOOK_PALS = {0: [BOOK_BG, rgb(28, 22, 14), rgb(31, 12, 22), INK],
             7: [BOOK_BG, rgb(26, 25, 22), rgb(29, 28, 25), rgb(22, 21, 18)]}   # a sticker not found yet


# ---------------------------------------------------------------- Bubble Wand
BUBBLE_PALS = {
    0: [rgb(20, 27, 31), WHITE, rgb(25, 30, 31), rgb(8, 14, 24)],      # sky, clouds
    1: [rgb(20, 27, 31), rgb(26, 22, 31), rgb(31, 16, 24), rgb(12, 8, 20)],  # castle
    2: [rgb(12, 25, 8), rgb(18, 30, 12), rgb(31, 14, 24), rgb(4, 12, 4)],  # grass, flowers
    3: [rgb(20, 27, 31), rgb(31, 14, 24), WHITE, rgb(8, 14, 24)],      # dots at the top
}
BUBBLE_OBJ = {
    3: [0, rgb(31, 18, 26), WHITE, rgb(20, 4, 12)],
    4: [0, rgb(16, 26, 31), WHITE, rgb(4, 8, 22)],
    5: [0, rgb(18, 31, 20), WHITE, rgb(4, 16, 8)],
}


def bubble(pop=False):
    c = Canvas(16, 16)
    if pop:
        for k in range(8):
            a = math.radians(k * 45 + 22)
            c.disc(7.5 + 5.5 * math.cos(a), 7.5 + 5.5 * math.sin(a), 1.4, 1 if k % 2 else 2)
        return c
    c.disc(7.5, 7.5, 7.3, 1)
    c.outline(3)
    c.disc(5, 5, 1.8, 2, False)
    c.dot(10, 11, 2, False)
    return c


def cloud():
    c = Canvas(32, 16)
    for x, y, r in ((8, 10, 5), (15, 7, 6.5), (23, 9, 5.5), (27, 12, 3.5), (4, 12, 3.5)):
        c.disc(x, y, r, 1)
    c.rect(4, 11, 27, 15, 1)
    c.p = [[1 if c.shape[y][x] else 0 for x in range(32)] for y in range(16)]
    for y in range(16):
        for x in range(32):
            if c.shape[y][x] and y >= 13:
                c.p[y][x] = 2
    return c


def castle():
    c = Canvas(48, 32)
    c.rect(6, 14, 41, 31, 1)
    for x0 in (2, 20, 38):
        c.rect(x0, 8 if x0 == 20 else 11, x0 + 7, 31, 1)
        c.poly([(x0 - 1, 8 if x0 == 20 else 11), (x0 + 3.5, 0 if x0 == 20 else 4), (x0 + 8, 8 if x0 == 20 else 11)], 2)
    c.outline(3)
    c.rect(21, 22, 26, 31, 3)
    for x0 in (5, 23, 41):
        c.rect(x0, 16, x0 + 1, 18, 3)
    c.rect(23, 0, 23, 3, 3, False)
    c.rect(24, 0, 26, 1, 2, False)
    return c


def grass_tiles():
    top = [[0] * 8 for _ in range(8)]
    for x in range(8):
        h = 3 + (x * 5) % 3
        for y in range(8):
            top[y][x] = 0 if y < 8 - h else (3 if y == 8 - h else 1)
    fill = [[1 if (x + 2 * y) % 7 else 0 for x in range(8)] for y in range(8)]
    flower = [row[:] for row in fill]
    for x, y in ((3, 2), (2, 3), (4, 3), (3, 4)):
        flower[y][x] = 2
    flower[3][3] = 3
    return top, fill, flower


def dots():
    empty = Canvas(8, 8)
    empty.ring(3.5, 3.5, 2, 3.6, 3)
    full = Canvas(8, 8)
    full.disc(3.5, 3.5, 3.6, 1)
    full.outline(3)
    full.dot(2, 2, 2, False)
    return empty, full


# ---------------------------------------------------------------- preview
def preview(path):
    from PIL import Image
    pics = [('head', PRINCESS_HEAD, [0, SKIN[0], HAIR[0], INK]),
            ('body', PRINCESS_BODY, [0, DRESS[0][0], DRESS[0][1], INK]),
            ('crown', CROWN, GOLD), ('wand', wand(), GOLD), ('sparkle', sparkle(), GOLD),
            ('meter', meter(1), GOLD), ('meter3', meter(3), GOLD), ('hint', a_button(), GOLD), ('unicorn', unicorn(), UNICORN),
            ('heart', heart_cursor(), OBJ_CONFETTI), ('bubble', bubble(), BUBBLE_OBJ[3]),
            ('pop', bubble(True), BUBBLE_OBJ[4]), ('cloud', cloud(), BUBBLE_PALS[0]),
            ('castle', castle(), BUBBLE_PALS[1])]
    pics += [(n, c, p) for n, c, p in STICKERS] + [(n, c, p) for n, c, p in ICONS]
    pics += [(f'look{k}', look_icon(k), [LOOK_BG, SKIN[0], HAIR[0], INK]) for k in range(2)]
    pics += [('look2', look_icon(2), [LOOK_BG, DRESS[0][0], DRESS[0][1], INK])]
    S = 4
    img = Image.new("RGB", (8 * 52 * S, (len(pics) + 7) // 8 * 52 * S), (200, 200, 200))

    def col(v):
        return ((v & 31) * 255 // 31, (v >> 5 & 31) * 255 // 31, (v >> 10 & 31) * 255 // 31)
    for i, (n, pic, pal) in enumerate(pics):
        px = px_of(pic)
        ox, oy = (i % 8) * 52 * S, (i // 8) * 52 * S
        for y, row in enumerate(px):
            for x, v in enumerate(row):
                if v or pal[0]:
                    for a in range(S):
                        for b in range(S):
                            img.putpixel((ox + x * S + a, oy + y * S + b), col(pal[v]))
    img.save(path)


if __name__ == '__main__':
    import sys
    preview(sys.argv[1] if len(sys.argv) > 1 else 'preview.png')
