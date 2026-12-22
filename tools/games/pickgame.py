"""
pickgame.py - makes a whole pick-a-card game (code and data) from a short
description, so games built on src/pick.asm are mostly pictures.

    make(label, key, bg, accent, light, prompts, choices, levels, ...)

levels: three (choices, items to pick from, questions per round).
prompts / choices: lists of 32x32 canvases, one per item (same length).
"""

import art
from art import Canvas, INK
from gen_util import db_lines, dw_lines, tiles_blob, pal_words
import cards


def background(accent_band=True):
    """Background tiles: 0 blank, 1-2 a scalloped band, 3 a dotted floor."""
    blank = [[0] * 8 for _ in range(8)]
    band = Canvas(8, 8)
    band.disc(3.5, -1, 5, 1)
    band.p = [[1 if band.shape[y][x] else 0 for x in range(8)] for y in range(8)]
    for x in range(8):
        for y in range(7, -1, -1):
            if band.p[y][x]:
                band.p[y][x] = 3
                break
    floor = [[2 if (x + 2 * y) % 8 == 0 else 0 for x in range(8)] for y in range(8)]
    edge = [[3 if y == 0 else (1 if y < 3 else 0) for x in range(8)] for y in range(8)]
    return [art.tile8(t, 0, 0) for t in (blank, band.p, floor, edge)]


def bg_map(mode):
    m = [[0] * 20 for _ in range(18)]
    a = [[0] * 20 for _ in range(18)]
    for x in range(20):
        m[0][x] = 1
        m[17 if mode == 'diamond' else 16][x] = 3
        if mode != 'diamond':
            m[17][x] = 2
    return m, a


def make(label, key, bg, accent, light, prompts, choices, levels, stickers, icon,
         mode='row', prompt_count=1, palettes=None, jingle=None, tune=None, question=None,
         questions=None, fixpal=False, scene=None, enter_extra=''):
    """questions: per level, a list of (prompt items, choice items, right choice);
    the engine picks one at random (PickTable) instead of making a match.
    fixpal: each item keeps its own colours. scene: optional (tiles, map, attrs)
    replacing the plain background: up to 64 tiles, palette 0 only, rows 3-6 and
    10-13 stay clear for the cards and row 1 for the dots."""
    pals = palettes or cards.scheme_pals(bg)
    out = []
    code = f'''
{label}:
    jp {label}Enter
    jp PickUpdate
    db STK_FIRST_{key.upper()}, STK_COUNT_{key.upper()}
    db GAME_{key.upper()}
    jp {label}Question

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
    ld a, [wLevel]
    dec a
    ld e, a
    add a, a
    add a, e
    ld e, a
    ld d, 0
    ld hl, {label}Levels
    add hl, de
    ld a, [hl+]
    ld [wPkC], a
    ld a, [hl+]
    ld [wPmK], a
    ld a, [hl]
    ld [wPkGoal], a
    ld a, {1 if mode == 'diamond' else 0}
    ld [wPkMode], a
    ld a, {prompt_count}
    ld [wPkN], a
    ld a, $FF
    ld [wPmLast], a
    ld a, {1 if fixpal else 0}
    ld [wPmFixPal], a
{enter_extra}
    call PickEnter
    ld hl, {tune or 'TunePick'}
    jp MusicPlay

{label}Question:
'''
    if question:
        code += question
    elif questions:
        code += f'''    ld a, [wLevel]
    dec a
    add a, a
    ld e, a
    ld d, 0
    ld hl, {label}QTab
    add hl, de
    ld a, [hl+]
    ld [wPtQ], a
    ld a, [hl]
    ld [wPtQ + 1], a
    ld hl, {label}Prompts
    ld a, l
    ld [wPmP], a
    ld a, h
    ld [wPmP + 1], a
    ld hl, {label}Choices
    ld a, l
    ld [wPmC], a
    ld a, h
    ld [wPmC + 1], a
    ld hl, {label}Pals
    ld a, l
    ld [wPmPal], a
    ld a, h
    ld [wPmPal + 1], a
    ld a, {len(pals)}
    ld [wPmPalN], a
    jp PickTable
'''
    else:
        code += f'''    ld hl, {label}Prompts
    ld a, l
    ld [wPmP], a
    ld a, h
    ld [wPmP + 1], a
    ld hl, {label}Choices
    ld a, l
    ld [wPmC], a
    ld a, h
    ld [wPmC + 1], a
    ld hl, {label}Pals
    ld a, l
    ld [wPmPal], a
    ld a, h
    ld [wPmPal + 1], a
    ld a, {len(pals)}
    ld [wPmPalN], a
    jp PickMatch
'''
    out += code.split('\n')
    out += [f'{label}Levels:'] + db_lines([v for lv in levels for v in lv])
    if questions:
        out += [f'{label}QTab:'] + [f'    dw {label}Q{k}' for k in range(3)]
        for k, qs in enumerate(questions):
            assert 2 <= len(qs) <= 25, (label, k, len(qs))
            data = [len(qs)]
            for ps, cs, r in qs:
                data += (list(ps) + [0] * 4)[:4] + (list(cs) + [0] * 4)[:4] + [r, 0]
            out += [f'{label}Q{k}:'] + db_lines(data)
    if scene:
        tiles, m, a = scene
        assert len(tiles) <= 0x40
        out += tiles_blob(f'{label}Bg', tiles)
    else:
        out += tiles_blob(f'{label}Bg', background())
        m, a = bg_map(mode)
    out += [f'{label}Map:'] + db_lines(sum(m, [])) + db_lines(sum(a, []))
    out += [f'{label}Pal0:'] + dw_lines([bg, accent, light, INK])
    out += [f'{label}Pals:'] + dw_lines([0] * 0)
    for k in range(len(pals)):
        out.append(f'    dw {label}Pal{k}x')
    for k, p in enumerate(pals):
        out += [f'{label}Pal{k}x:'] + dw_lines(pal_words(p))
    for which, pics in (('Prompts', prompts), ('Choices', choices)):
        out += [f'{label}{which}:'] + [f'    dw {label}{which[0]}{i}' for i in range(len(pics))]
    seen = {}
    for which, pics in (('Prompts', prompts), ('Choices', choices)):
        for i, c in enumerate(pics):
            out += ['ALIGN 16'] + tiles_blob(f'{label}{which[0]}{i}', art.bg_tiles(c))
    return {'lines': out, 'icon': icon, 'stickers': stickers}


def bot(g, t, rng):
    """Pick the card that matches."""
    if g['wPkState'] != 2:
        return None
    right, sel = g['wPkRight'], g['wPkSel']
    if g['wPkMode']:
        return ['up', 'right', 'down', 'left'][right]
    if sel < right:
        return 'right'
    if sel > right:
        return 'left'
    return 'a'
