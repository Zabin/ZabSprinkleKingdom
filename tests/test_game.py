"""
test_game.py - plays SprinkleKingdom.gbc headlessly in PyBoy and checks it.

    python3 tools/build.py && python3 tests/test_game.py

Needs: pip install pyboy
Each check prints PASS or FAIL; the script exits non-zero if any fail.
The checks are mostly about toddler-proofing: nothing gets stuck, every
press is answered, mashing still finishes a round, and the save survives.
"""

import os
import random
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))

import harness  # noqa: E402
from harness import Game, STATE, SYMS, bubble_bot  # noqa: E402

results = []


def check(name, ok, detail=''):
    results.append(bool(ok))
    print(('PASS ' if ok else 'FAIL ') + name + ('' if ok else f'  [{detail}]'))


def defs():
    out = {}
    for line in open(os.path.join(ROOT, 'src', 'gen', 'defs.inc')):
        if line.startswith('DEF '):
            _, k, _, v = line.split()[:4]
            out[k] = int(v[1:], 16) if v.startswith('$') else int(v)
    return out


D = defs()
NUM_ITEMS = D['NUM_ITEMS']
GAME_BASE = SYMS['wGame']


def open_bubble_wand(g):
    """From the carousel, turn to Bubble Wand and open it."""
    for _ in range(NUM_ITEMS):
        if g['wHubSel'] == 2:
            break
        g.press('right')
        g.tick(24)
    g.press('a')
    return g.wait_state('GAME', 200)


# ---------------------------------------------------------------- start-up
print('-- start-up')
g = Game()
check('boots on a Game Boy Color into the title', g.wait_state('TITLE', 60) or g.state in (STATE['FADEIN'], STATE['TITLE']))
check('first run: no save, so the look picker comes first', g['wFirstRun'] == 1)
g.wait_state('LOOK', 400)
check('the title moves on by itself to the look picker', g.state == STATE['LOOK'])

# ---------------------------------------------------------------- look picker
print('-- look picker')
h0 = g['wLookHair']
g.press('right')
check('Right changes the hair', g['wLookHair'] == (h0 + 1) % D['NUM_HAIR'])
g.press('left')
g.press('left')
check('Left wraps round to the last hair', g['wLookHair'] == D['NUM_HAIR'] - 1)
g.press('down')
g.press('down')
g.press('down')
check('Down stops at the dress row', g['wLookRow'] == 2)
g.press('right')
check('Right on the dress row changes the dress', g['wLookDress'] == 1)
pal_before = [g.at('wPalTarget', 64 + 8 + i) for i in range(8)]
g.press('right')
pal_after = [g.at('wPalTarget', 64 + 8 + i) for i in range(8)]
check('the dress sprite palette follows the choice', pal_before != pal_after)
g.press('a')
check('A goes to the carousel', g.wait_state('HUB', 200))
check('first run is over once the look is picked', g['wFirstRun'] == 0)
look = (g['wLookHair'], g['wLookSkin'], g['wLookDress'])
g.stop()

g = Game(keep_save=True)
g.wait_state('HUB', 400)
check('next boot: the title goes straight to the carousel', g.state == STATE['HUB'])
check('the look is saved', (g['wLookHair'], g['wLookSkin'], g['wLookDress']) == look,
      (g['wLookHair'], g['wLookSkin'], g['wLookDress']))

# ---------------------------------------------------------------- carousel
print('-- carousel')
check('Bubble Wand is in front the first time', g['wHubSel'] == 2)


def slot_ok(g, off):
    """The slot at offset off from the front shows its item's icon: the slot's
    map points at its own tiles, and those tiles hold the item's picture."""
    sel = (g['wHubSel'] + off) % NUM_ITEMS
    rec = SYMS['HubItems'] + sel * 8
    ibank = g.m[1, rec + 3]
    icon = g.m[1, rec + 4] | g.m[1, rec + 5] << 8
    slot = (g['wHubPos'] + off) & 3
    tile = D['ICON_TILE0'] + slot * 16
    if g.m[0x9800 + 4 * 32 + slot * 8 + 2] != tile:
        return False
    vram = [g.m[0x8000 + tile * 16 + i] for i in range(64)]
    rom = [g.m[ibank, icon + i] for i in range(64)]
    return vram == rom


def front_ok(g):
    return slot_ok(g, 0)


def side_ok(g, off):
    return slot_ok(g, off)


ok_turns, ok_scx, ok_sides = True, True, True
for step, b in enumerate(['right'] * 7 + ['left'] * 9):
    before = g['wHubSel']
    g.press(b)
    g.tick(30)
    want = (before + (1 if b == 'right' else -1)) % NUM_ITEMS
    if g['wHubSel'] != want or not front_ok(g):
        ok_turns = False
    if g['wSCX'] != (((g['wHubPos'] & 3) * 64 - 48) & 255):
        ok_scx = False
    if not (side_ok(g, -1) and side_ok(g, 1)):
        ok_sides = False
check('turning both ways all round the ring shows the right icon in front', ok_turns)
check('every turn lands with the front icon centred', ok_scx)
check('the icons either side are always the right ones', ok_sides)
g.press('right', frames=1, after=0)
for _ in range(40):
    g.tick()
    if g['wHubMoveT'] == 0:
        break
check('a turn plays a jingle when it lands', g['wSfxPtrHi'] != 0)
g.stop()

# ---------------------------------------------------------------- Bubble Wand
print('-- Bubble Wand')
g = Game()
g.to_hub()
check('opens Bubble Wand from the carousel', open_bubble_wand(g))
g.wait_state('GAME', 60)
check('the game runs from its own ROM bank', g['wCurBank'] == 2)
check('level 1 the first time, 11 bubbles to pop', g['wLevel'] == 1 and g.m[GAME_BASE + 2] == 11)

answered = 0
for i in range(20):
    g.tick(7)
    g['wSfxPtrHi'] = 0
    g.press('a', frames=1, after=1)
    if g['wSfxPtrHi'] != 0:
        answered += 1
check('every A press makes a sound within 2 frames', answered == 20, answered)

g.hold('start')
g.tick(20)
g.let_go('start')
g.tick(5)
check('a quick tap of Start does nothing', g.state == STATE['GAME'])

frames = bubble_bot(g)
check('a careful player finishes a round', g.state in (STATE['CELEB'], STATE['FADEOUT']), g.state)
check('...in under 90 seconds', frames < 90 * 60, frames)
row = [g.m[0x9800 + 32 + x] for x in range(20)]
check('exactly 11 dots filled, none extra', row.count(D['T_BW_DOT_FULL']) == 11 and row.count(D['T_BW_DOT']) == 0, row)
g.wait_state('HUB', 400)
got = [g.at('wStickers', i) for i in range(6)]
check('the round gave one sticker from the Bubble Wand set', sum(got) == 1, got)
check('the round is counted', g.at('wRounds', 0) == 1)
g.stop()

g = Game(keep_save=True)
g.wait_state('HUB', 400)
check('the sticker is still there after a restart', sum(g.at('wStickers', i) for i in range(6)) == 1)

# home: hold Start
open_bubble_wand(g)
g.wait_state('GAME', 60)
g.hold('start')
g.tick(100)
check('holding Start shows the home meter', g.m[0xC000 + 38 * 4] != 0)
g.tick(30)
g.let_go('start')
check('holding Start for 2 seconds goes home', g.wait_state('HUB', 200))
check('going home early gives no sticker', sum(g.at('wStickers', i) for i in range(6)) == 1)

# levels
for r in range(2):
    open_bubble_wand(g)
    g.wait_state('GAME', 60)
    bubble_bot(g)
    g.wait_state('HUB', 400)
open_bubble_wand(g)
g.wait_state('GAME', 60)
check('after 3 rounds: level 2, 11 bubbles', g['wLevel'] == 2 and g.m[GAME_BASE + 2] == 11,
      (g['wLevel'], g.m[GAME_BASE + 2]))
check('the stickers come out different until the set fills',
      sorted(g.at('wStickers', i) for i in range(6)) == [0, 0, 0, 1, 1, 1])

# the hint
g.tick(60 * 10)
check('no hint before 15 seconds idle', g.m[0xC000 + 36 * 4] == 0 or g['wIdle'] < 900)
seen = False
for _ in range(60 * 7):
    g.tick()
    if g.m[0xC000 + 36 * 4] != 0:
        seen = True
check('after 15 seconds idle the "press A" picture shows', seen)
g.stop()

# ---------------------------------------------------------------- sticker book
print('-- sticker book')
g = Game(keep_save=True)
g.wait_state('HUB', 400)
while g['wHubSel'] != 0:
    g.press('left')
    g.tick(30)
g.press('a')
check('the book opens', g.wait_state('BOOK', 200))
owned = [i for i in range(6) if g.at('wStickers', i)]
attrs = []
for k in range(6):
    col, row = k % 3, k // 3
    addr = 0x9800 + (3 + 7 * row) * 32 + 2 + col * 6
    g.pb.memory[0xFF4F] = 1
    attrs.append(g.m[addr])
    g.pb.memory[0xFF4F] = 0
good = all((attrs[k] & 7) == (k + 1 if k in owned else 7) and attrs[k] & 8 for k in range(6))
check('owned stickers in colour, the rest as grey shadows', good, attrs)
g.press('right')
check('the heart moves to the next sticker', g['wBookSel'] == 1)
g.stop()

# ---------------------------------------------------------------- the save
print('-- save')
ram = os.path.join(harness.TMP, 'game.gbc.ram')
data = bytearray(open(ram, 'rb').read())
data[0x10] ^= 0xFF                      # break copy A
open(ram, 'wb').write(data)
g = Game(keep_save=True)
g.wait_state('HUB', 400)
check('a broken copy A loads from copy B', sum(g.at('wStickers', i) for i in range(6)) == 3)
g.stop()
data[0x110] ^= 0xFF                     # break copy B too
open(ram, 'wb').write(data)
g = Game(keep_save=True)
check('both copies broken: a fresh start', g['wFirstRun'] == 1 and sum(g.at('wStickers', i) for i in range(6)) == 0)
g.stop()

# ---------------------------------------------------------------- original Game Boy
print('-- original Game Boy')
g = Game(cgb=False, name='dmg')
g.tick(60)
check('on an original Game Boy it asks for a Game Boy Color', g.state == STATE['DMG'])
g.stop()

# ---------------------------------------------------------------- VBlank budget and mashing
# ---------------------------------------------------------------- the grown-ups' menu
print("-- grown-ups' menu")
g = Game(name='menu')
g.to_hub()
g.hold('select')
g.tick(5)
g.hold('b')
g.tick(100)
check('Select+B for under 3 seconds: still the carousel', g.state == STATE['HUB'], g.state)
g.tick(100)
g.let_go()
g.tick(60)
check('Select+B held 3 seconds opens the menu (not a game)', g.state == 9, g.state)
for v in (18, 21, 2, 25):                       # R U B Y
    for _ in range(v):
        g.press('up', 2, 2)
    g.press('right', 2, 4)
g.press('start')
g.wait_state('HUB', 300)
check('Start saves the name and goes back', g.state == STATE['HUB'] and
      [g.at('wName', i) for i in range(4)] == [18, 21, 2, 25])
g.stop()
g = Game(keep_save=True, name='menu')
g.tick(30)
check('the name is still there after a restart', [g.at('wName', i) for i in range(5)] == [18, 21, 2, 25, 0])
g.stop()

# ---------------------------------------------------------------- every game, played through
print('-- every game')
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import playbot  # noqa: E402
import build  # noqa: E402
for item, key, label in playbot.game_items():
    g = Game(name='each')
    g.to_hub()
    secs, how = playbot.play_round(g, item, key, playbot.Player('learner', random.Random(7)))
    got = [i for i in range(D['NUM_STICKERS_USED']) if g.at('wStickers', i)]
    first, count = D[f'STK_FIRST_{key.upper()}'], D[f'STK_COUNT_{key.upper()}']
    check(f'{label}: a player finishes a round ({secs:.0f} s) and gets one of its stickers',
          how == 'done' and len(got) == 1 and first <= got[0] < first + count, (secs, how, got, first, count))
    g.stop()

print('-- masher')
g = Game(name='masher')
late = []


def after_vblank(ctx):
    ly = g.m[0xFF44]
    if g.m[0xFF40] & 0x80 and not (144 <= ly <= 153):
        late.append(ly)


g.pb.hook_register(0, SYMS['AfterVBlank'], after_vblank, None)
rng = random.Random(7)
rounds, exits, games, stuck = 0, 0, 0, 0
in_game_since = None
last_state = None
for frame in range(60 * 60 * 12):     # 12 minutes of a toddler mashing
    if frame % 6 == 0:
        g.let_go()
        r = rng.random()
        if r < 0.55:
            g.hold(rng.choice(['a', 'b']))
        elif r < 0.85:
            g.hold(rng.choice(['left', 'right', 'up', 'down']))
        elif r < 0.9:
            g.hold('start')
        elif r < 0.92:
            g.hold('select')
    if g.state == STATE['GAME'] and rng.random() < 0.002:
        g.hold('start')                # sometimes a long Start press
    st = g.state
    if st != last_state:
        if st == STATE['GAME']:
            games += 1
            in_game_since = frame
        if last_state == STATE['GAME'] and st == STATE['CELEB']:
            rounds += 1
        if last_state == STATE['GAME'] and st == STATE['FADEOUT']:
            exits += 1
        last_state = st
    if st == STATE['GAME'] and in_game_since is not None and frame - in_game_since > 60 * 180:
        stuck += 1
        in_game_since = frame
    g.tick()
check('12 minutes of mashing: still running', g['wFrame'] != 0 and g.state in STATE.values())
check('mashing reaches a game and finishes rounds', games > 0 and rounds > 0, (games, rounds))
check('mashing never sits in a game 3 minutes without a celebration', stuck == 0, stuck)
check('VBlank work always ends inside VBlank', not late, late[:10])
print(f'    (masher: {games} games, {rounds} rounds, {exits} long-Start exits)')
g.stop()

# ---------------------------------------------------------------- README pictures
print('-- README')
_root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
_readme = open(os.path.join(_root, 'README.md')).read()
_missing = [k for k in build.GAMES
            if not os.path.exists(os.path.join(_root, 'docs', 'screenshots', k + '.png'))
            or f'docs/screenshots/{k}.png' not in _readme]
check('every game has a screenshot in the README', not _missing, _missing)
import json as _json  # noqa: E402
_played = {r['key'] for r in _json.load(open(os.path.join(_root, 'docs', 'playtest', 'results.json')))}
check('every game is in the playtest results', set(build.GAMES) <= _played, set(build.GAMES) - _played)
check('the README links the playtest report', 'docs/PLAYTEST.md' in _readme)

print(f'\n{sum(results)}/{len(results)} checks passed')
sys.exit(0 if all(results) else 1)
