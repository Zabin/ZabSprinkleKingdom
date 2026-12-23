"""
dressgame.py - makes a dress-up game (code and data) for src/dress.asm.

    make(label, key, scene, parts, levels, flash, stickers, icon, tune=None, extra_pals=())

scene: (tiles, map, attrs) for the background (tiles 0-$3F; palette 0 and any
       extra palettes from 4 up). The cards' squares are filled in here.
parts: up to 3 of (column, row, [(32x32 canvas, palette), ...]); part p uses
       tiles $40 + 16p and background palette 1 + p.
levels: shows in a round at levels 1-3.
"""

import art
from gen_util import db_lines, dw_lines, tiles_blob, pal_words


def make(label, key, scene, parts, levels, flash, stickers, icon, tune=None, extra_pals=()):
    tiles, m, a = scene
    assert len(tiles) <= 0x40
    m = [row[:] for row in m]
    a = [row[:] for row in a]
    for p, (col, row, _) in enumerate(parts):
        for i in range(16):
            ty, tx = divmod(i, 4)
            m[row + ty][col + tx] = 0x40 + 16 * p + i
            a[row + ty][col + tx] = 1 + p
    code = f'''
{label}:
    jp {label}Enter
    jp DressUpdate
    db STK_FIRST_{key.upper()}, STK_COUNT_{key.upper()}
    db GAME_{key.upper()}
    ret
    nop
    nop

{label}Enter:
    ld hl, $8000
    ld de, {label}Bg
    ld bc, {label}BgEnd - {label}Bg
    call LoadTiles
    ld hl, MAP0
    ld de, {label}Map
    ld b, 18
    ld c, 20
    call LoadMap
    ld de, {label}Pal0
    xor a
    ld b, 1
    call SetPals
    ld de, {label}Extra
    ld a, 4
    ld b, {max(1, len(extra_pals))}
    call SetPals
    ld a, [wLevel]
    dec a
    ld e, a
    ld d, 0
    ld hl, {label}Levels
    add hl, de
    ld a, [hl]
    ld [wDrGoal], a
    ld a, {1 if flash else 0}
    ld [wDrFlash], a
    ld hl, {label}Parts
    ld a, l
    ld [wDrData], a
    ld a, h
    ld [wDrData + 1], a
    call DressEnter
    ld hl, {tune or 'TunePick'}
    jp MusicPlay
'''
    out = code.split('\n')
    out += [f'{label}Levels:'] + db_lines(levels)
    out += tiles_blob(f'{label}Bg', tiles)
    out += [f'{label}Map:'] + db_lines(sum(m, [])) + db_lines(sum(a, []))
    out += [f'{label}Pal0:'] + dw_lines(pal_words(scene_pal(label, extra_pals, 0)))
    out += [f'{label}Extra:'] + dw_lines(sum((pal_words(p) for p in (extra_pals or [[0, 0, 0, 0]])), []))
    out += [f'{label}Parts:', f'    db {len(parts)}']
    for p, (col, row, vs) in enumerate(parts):
        out += [f'    db {col}, {row}, {len(vs)}', f'    dw {label}V{p}']
    for p, (col, row, vs) in enumerate(parts):
        out += [f'{label}V{p}:'] + [f'    dw {label}V{p}T{k}, {label}V{p}P{k}' for k in range(len(vs))]
        for k, (c, pal) in enumerate(vs):
            out += ['ALIGN 16'] + tiles_blob(f'{label}V{p}T{k}', art.bg_tiles(c))
            out += [f'{label}V{p}P{k}:'] + dw_lines(pal_words(pal))
    return {'lines': out, 'icon': icon, 'stickers': stickers}


_SCENE_PAL = {}


def scene_pal(label, extra, k):
    return _SCENE_PAL[label]


def set_scene_pal(label, pal):
    _SCENE_PAL[label] = pal


def bot(g, t, rng):
    """Change something, then show it off; now and then pick another part."""
    base = g.base
    if t % 400 < 300:
        return rng.choice(['left', 'right', 'right', 'up', 'down', 'right'])
    return 'a'
