#!/usr/bin/env python3
"""Save-state explorer, record and replay, and per-frame checks for Sprinkle Kingdom.

The bots in playbot.py (slow learners and a masher) start from a fresh boot
every time. The explorer works like Go-Explore (Ecoffet et al., Nature 2021):
it keeps an archive of *cells* (a coarse summary of the game's state read from
RAM: which screen, which game, level, rounds finished, stickers ...), keeps a
PyBoy save state for each, and again and again picks a rarely tried cell, loads
it and plays a short burst from there: like a toddler, or like the slow-learner
bot when a game is on. New cells join the archive, so play reaches the later
levels, a full sticker book and odd corners without any training.

Every frame, of the explorer and of the bots, goes through CHECKS: rules that
must always hold (the CPU is in ROM, VBlank work ends before line 153, the
state is a real one, the save stays valid, stickers and rounds never go down,
a round with plenty of presses always ends in a celebration, the screen is not
one flat colour for seconds ...). A broken rule is saved as a replay: the
buttons held on every frame from power-on (and any RAM a bot set), shrunk by
blanking stretches of input while the same rule still breaks.
tests/test_replays.py plays every saved replay.

    python3 tools/explore.py                          # 10 minutes of exploring
    python3 tools/explore.py --minutes 30 --out DIR   # longer, keep the report
    python3 tools/explore.py --replay FILE.json       # play a replay, say what breaks
    python3 tools/explore.py --shrink FILE.json       # make a replay shorter

Needs: pip install pyboy
"""
import argparse
import hashlib
import io
import json
import math
import os
import random
import shutil
import sys
import tempfile
import time
import zlib

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)

# ======================================================================== engine
# (the same in every game's repository; only the ADAPTER part below differs)

BUTTONS = ('a', 'b', 'select', 'start', 'right', 'left', 'up', 'down')
BIT = {b: 1 << i for i, b in enumerate(BUTTONS)}


def mask_of(buttons):
    m = 0
    for b in buttons:
        m |= BIT[b]
    return m


def rle(masks):
    out = []
    for v in masks:
        if out and out[-1][0] == v:
            out[-1][1] += 1
        else:
            out.append([v, 1])
    return out


def unrle(pairs):
    out = bytearray()
    for v, n in pairs:
        out += bytes([v]) * n
    return out


def sha1(path):
    return hashlib.sha1(open(path, 'rb').read()).hexdigest()


class Machine:
    """One PyBoy boot that records every frame's buttons and every RAM poke, so
    the run can be played again exactly from power-on."""

    def __init__(self, rom, cgb=True):
        from pyboy import PyBoy
        self.tmp = tempfile.mkdtemp(prefix='explore-')
        self.path = os.path.join(self.tmp, os.path.basename(rom))
        shutil.copy(rom, self.path)
        self.pb = PyBoy(self.path, window='null', sound_emulated=False, cgb=cgb)
        self.pb.set_emulation_speed(0)
        self.m = self.pb.memory
        self.mask = 0
        self.masks = bytearray()        # buttons held on each frame
        self.pokes = []                 # [frame, address, value]

    @property
    def frame(self):
        return len(self.masks)

    def set(self, mask):
        if mask == self.mask:
            return
        for b in BUTTONS:
            bit = BIT[b]
            if (self.mask & bit) and not (mask & bit):
                self.pb.button_release(b)
            elif (mask & bit) and not (self.mask & bit):
                self.pb.button_press(b)
        self.mask = mask

    def poke(self, addr, value):
        self.pokes.append([self.frame, addr, value])
        self.m[addr] = value

    def step(self, render=False):
        self.masks.append(self.mask)
        self.pb.tick(1, render)

    @property
    def pc(self):
        return self.pb.register_file.PC

    def snapshot(self):
        f = io.BytesIO()
        self.pb.save_state(f)
        return {'state': zlib.compress(f.getvalue(), 1), 'masks': bytes(self.masks),
                'pokes': [p[:] for p in self.pokes], 'mask': self.mask}

    def restore(self, snap):
        self.pb.load_state(io.BytesIO(zlib.decompress(snap['state'])))
        self.masks = bytearray(snap['masks'])
        self.pokes = [p[:] for p in snap['pokes']]
        # the saved state holds the joypad; release and press to match it
        for b in BUTTONS:
            self.pb.button_release(b)
        want = snap['mask']
        for b in BUTTONS:
            if want & BIT[b]:
                self.pb.button_press(b)
        self.mask = want

    def stop(self):
        self.pb.stop(save=False)
        shutil.rmtree(self.tmp, ignore_errors=True)


def replay(adapter, data, upto=None, checks=True):
    """Play a replay from power-on. Returns (broken rule or None, Machine)."""
    masks = unrle(data['masks'])
    if data.get('rom_sha1') and data['rom_sha1'] != sha1(adapter.ROM):
        print('  (this replay was made on another build; it plays, but may go elsewhere)')
    pokes = {}
    for f, a, v in data.get('pokes', []):
        pokes.setdefault(f, []).append((a, v))
    mc = Machine(adapter.ROM, cgb=data.get('cgb', True))
    ck = adapter.Checks(mc) if checks else None
    end = len(masks) if upto is None else min(upto, len(masks))
    broken = None
    for f in range(end):
        for a, v in pokes.get(f, ()):
            mc.poke(a, v)
        mc.set(masks[f])
        mc.step(render=ck is not None and ck.wants_screen(mc.frame))
        if ck:
            broken = ck.frame()
            if broken:
                break
    return broken, mc


def save_replay(path, adapter, masks, pokes, broken, note=''):
    data = {
        'game': adapter.NAME, 'rom_sha1': sha1(adapter.ROM), 'cgb': True,
        'rule': broken['rule'] if broken else None,
        'detail': broken.get('detail') if broken else None,
        'frame': broken['frame'] if broken else len(masks),
        'status': 'open', 'note': note,
        'masks': rle(masks), 'pokes': pokes,
    }
    os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
    json.dump(data, open(path, 'w'))
    return data


def shrink(adapter, data, budget=60, log=print):
    """Blank stretches of input (ddmin style) while the same rule still breaks.
    Pokes stay as they are (a bot's set-up). Returns the smaller replay."""
    rule = data['rule']
    masks = unrle(data['masks'])[:data['frame'] + 1]
    tries = 0

    def still_breaks(ms):
        nonlocal tries
        tries += 1
        d = dict(data, masks=rle(ms))
        broken, mc = replay(adapter, d)
        mc.stop()
        return broken if broken and broken['rule'] == rule else None

    first = still_breaks(masks)
    if not first:
        log('  shrink: the replay no longer breaks the rule')
        return data
    masks = masks[:first['frame'] + 1]
    chunk = max(1, len(masks) // 2)
    while chunk >= 30 and tries < budget:
        changed = False
        start = 0
        while start < len(masks) and tries < budget:
            seg = masks[start:start + chunk]
            if any(seg):
                trial = masks[:start] + bytes(len(seg)) + masks[start + chunk:]
                b = still_breaks(trial)
                if b:
                    masks = trial[:b['frame'] + 1]
                    changed = True
            start += chunk
        if not changed:
            chunk //= 2
    b = still_breaks(masks)
    pressed = sum(1 for v in masks if v)
    log(f'  shrink: {tries} tries, {len(masks)} frames, buttons down on {pressed}')
    out = dict(data, masks=rle(masks), frame=b['frame'] if b else data['frame'])
    out['shrunk'] = True
    return out


class Broken(Exception):
    pass


class Explorer:
    """Go-Explore with save states: archive of cells, pick, return, explore."""

    def __init__(self, adapter, seed=1, burst=(240, 900), log=print):
        self.ad = adapter
        self.rng = random.Random(seed)
        self.burst = burst
        self.log = log
        self.mc = Machine(adapter.ROM)
        self.checks = adapter.Checks(self.mc)
        self.policy = adapter.Policy(self.rng)
        self.archive = {}               # cell -> {'snap', 'chosen', 'seen', 'found_at'}
        self.broken = []                # replays written
        self.rules_seen = set()
        self.frames = 0
        self.t0 = time.time()
        self.timeline = []

    def add(self, cell):
        a = self.archive.get(cell)
        if a is None:
            self.archive[cell] = {'snap': self.mc.snapshot(), 'chosen': 0, 'seen': 1,
                                  'found_at': round(time.time() - self.t0, 1),
                                  'frame': self.mc.frame}
            return True
        a['seen'] += 1
        # keep the shorter way to reach a cell (a smaller replay if it breaks)
        if self.mc.frame < a['frame'] * 0.7:
            a['snap'], a['frame'] = self.mc.snapshot(), self.mc.frame
        return False

    def pick(self):
        cells = list(self.archive)
        w = [1 / math.sqrt(1 + self.archive[c]['chosen']) + 0.5 / math.sqrt(self.archive[c]['seen'])
             + self.ad.depth(c) for c in cells]
        c = self.rng.choices(cells, w)[0]
        self.archive[c]['chosen'] += 1
        return c

    def after_frame(self, out_dir):
        """Checks and archive after each frame; raises Broken to end the burst."""
        self.frames += 1
        broken = self.checks.frame()
        if broken:
            self.on_broken(broken, out_dir)
            raise Broken()
        if self.mc.frame % 30 == 0:
            c = self.ad.cell(self.mc)
            if c is not None:
                self.add(c)

    def run_burst(self, frames, out_dir):
        self.policy.reset()
        end = self.mc.frame + frames
        try:
            driver = getattr(self.policy, 'drive', None)
            if driver and driver(self, end, out_dir):
                return True
            while self.mc.frame < end:
                self.mc.set(self.policy.next(self.mc))
                self.mc.step(render=self.checks.wants_screen(self.mc.frame))
                self.after_frame(out_dir)
        except Broken:
            return False
        return True

    def on_broken(self, broken, out_dir):
        key = (broken['rule'], broken.get('where'))
        self.log(f"  broke: {broken['rule']} at frame {broken['frame']} ({broken.get('detail')})")
        if key in self.rules_seen:
            return
        self.rules_seen.add(key)
        path = os.path.join(out_dir, f"{self.ad.NAME}-{broken['rule']}-{len(self.broken) + 1}.json")
        save_replay(path, self.ad, bytes(self.mc.masks), self.mc.pokes, broken,
                    note='found by tools/explore.py')
        self.broken.append({'path': path, **broken})

    def run(self, minutes, out_dir):
        self.ad.boot(self.mc)
        self.add(self.ad.cell(self.mc) or ('boot',))
        end = self.t0 + minutes * 60
        rounds = 0
        while time.time() < end:
            cell = self.pick()
            self.mc.restore(self.archive[cell]['snap'])
            self.checks.reset()
            self.run_burst(self.rng.randint(*self.burst), out_dir)
            rounds += 1
            if rounds % 25 == 0:
                el = time.time() - self.t0
                self.timeline.append([round(el), len(self.archive), self.frames])
                self.log(f'  {el / 60:4.1f} min: {len(self.archive)} cells, '
                         f'{self.frames / 3600:.0f} min of play, {len(self.broken)} rules broken')
        return self.report(rounds)

    def report(self, rounds):
        cells = list(self.archive)
        return {
            'game': self.ad.NAME, 'rom_sha1': sha1(self.ad.ROM),
            'minutes_wall': round((time.time() - self.t0) / 60, 1),
            'minutes_played': round(self.frames / 3600, 1), 'bursts': rounds,
            'cells': len(cells), 'coverage': self.ad.coverage(cells),
            'deepest': [list(c) for c in sorted(cells, key=self.ad.depth, reverse=True)[:5]],
            'broken': [{k: v for k, v in b.items()} for b in self.broken],
            'timeline': self.timeline,
        }


def contact_sheet(ex, path, cols=4):
    """A picture of the places the explorer reached: the adapter's showcase()
    picks cells and labels, each is loaded from its save state and shown."""
    from PIL import Image, ImageDraw
    picks = ex.ad.showcase(list(ex.archive))
    shots = []
    mc = ex.mc
    for c, label in picks:
        mc.restore(ex.archive[c]['snap'])
        mc.set(0)
        for _ in range(2):
            mc.step(render=True)
        shots.append((mc.pb.screen.image.convert('RGB').resize((320, 288), Image.NEAREST), label))
    if not shots:
        return None
    rows = (len(shots) + cols - 1) // cols
    sheet = Image.new('RGB', (cols * 330 + 10, rows * 318 + 10), (255, 255, 255))
    d = ImageDraw.Draw(sheet)
    for i, (im, label) in enumerate(shots):
        x, y = 10 + (i % cols) * 330, 10 + (i // cols) * 318
        sheet.paste(im, (x, y))
        d.text((x, y + 291), label, fill=(40, 40, 40))
    os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
    sheet.save(path)
    return path


def main(adapter):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('--minutes', type=float, default=10)
    ap.add_argument('--seed', type=int, default=1)
    ap.add_argument('--out', default=os.path.join(tempfile.gettempdir(), adapter.NAME + '-explore'))
    ap.add_argument('--replay')
    ap.add_argument('--shrink')
    ap.add_argument('--budget', type=int, default=60, help='replays to spend shrinking')
    ap.add_argument('--no-shrink', action='store_true')
    ap.add_argument('--sheet', help='save a picture of the places reached (PNG)')
    a = ap.parse_args()
    if a.replay:
        data = json.load(open(a.replay))
        broken, mc = replay(adapter, data)
        mc.stop()
        print(f"{a.replay}: {'breaks ' + broken['rule'] + ' at frame ' + str(broken['frame']) if broken else 'plays through, no rule broken'}")
        sys.exit(1 if broken else 0)
    if a.shrink:
        data = json.load(open(a.shrink))
        json.dump(shrink(adapter, data, a.budget), open(a.shrink, 'w'))
        return
    os.makedirs(a.out, exist_ok=True)
    print(f'exploring {adapter.NAME} for {a.minutes} minutes (seed {a.seed}), replays to {a.out}')
    ex = Explorer(adapter, seed=a.seed, burst=getattr(adapter, 'BURST', (240, 900)))
    rep = ex.run(a.minutes, a.out)
    if a.sheet:
        print('sheet:', contact_sheet(ex, a.sheet))
    ex.mc.stop()
    if not a.no_shrink:
        for b in rep['broken']:
            data = json.load(open(b['path']))
            small = shrink(adapter, data, a.budget)
            json.dump(small, open(b['path'], 'w'))
            b['frames_after_shrink'] = small['frame']
    json.dump(rep, open(os.path.join(a.out, 'report.json'), 'w'), indent=1)
    print(json.dumps({k: rep[k] for k in ('cells', 'minutes_played', 'coverage')}, indent=1))
    print(f"{len(rep['broken'])} rules broken" + ''.join(f"\n  {b['rule']}: {b['path']}" for b in rep['broken']))


# ======================================================================= adapter
# Sprinkle Kingdom: what a cell is, the rules every frame must keep, how to play.

ROM = os.path.join(ROOT, 'SprinkleKingdom.gbc')
NAME = 'sprinklekingdom'
SYMS = json.load(open(os.path.join(ROOT, 'SprinkleKingdom.sym.json')))
STATE = {'TITLE': 0, 'HUB': 1, 'LOOK': 2, 'BOOK': 3, 'GAME': 4, 'CELEB': 5,
         'FADEOUT': 6, 'FADEIN': 7, 'DMG': 8, 'PARENT': 9}
STATE_NAME = {v: k for k, v in STATE.items()}
BURST = (600, 3000)                 # frames per burst: rounds last 30-90 s
ROUND_SECONDS = 300                 # playbot.py's LIMIT: a round this long is stuck
# where a game keeps its progress through a round (offset into wGame), by key;
# a game not listed counts the nonzero bytes among its first 16 (a rough mark)
PROGRESS = {'bubble': 1}            # Bubble Wand: gCount, bubbles popped


def _defs():
    """Constants from src/gen/defs.inc (made by build.py): game numbers and sizes."""
    out = {}
    path = os.path.join(ROOT, 'src', 'gen', 'defs.inc')
    if os.path.exists(path):
        for line in open(path):
            if line.startswith('DEF '):
                parts = line.split()
                if len(parts) >= 4:
                    v = parts[3]
                    try:
                        out[parts[1]] = int(v[1:], 16) if v.startswith('$') else int(v)
                    except ValueError:
                        pass
    return out


DEFS = _defs()
GAMES = {}                          # game number -> key, from build.GAMES
try:
    import build as _build
    for _k in _build.GAMES:
        if f'GAME_{_k.upper()}' in DEFS:
            GAMES[DEFS[f'GAME_{_k.upper()}']] = _k
except Exception:                   # noqa: BLE001  (an older tree with one game)
    GAMES = {0: 'bubble'}


def _ram_size(name, nxt):
    return SYMS[nxt] - SYMS[name] if name in SYMS and nxt in SYMS else 0


NUM_STICKERS = DEFS.get('NUM_STICKERS') or 160
NUM_GAMES = DEFS.get('NUM_GAMES') or 32


def syms_of(mc):
    return getattr(mc, 'syms', SYMS)


def rd(mc, name, off=0):
    return mc.m[syms_of(mc)[name] + off]


def boot(mc):
    for _ in range(120):
        mc.step()


def stickers(mc):
    base = syms_of(mc)['wStickers']
    return [mc.m[base + i] for i in range(NUM_STICKERS)]


def rounds(mc):
    base = syms_of(mc)['wRounds']
    return [mc.m[base + i] for i in range(NUM_GAMES)]


def game_key(mc):
    return GAMES.get(rd(mc, 'wGameNum'), str(rd(mc, 'wGameNum')))


def progress(mc):
    off = PROGRESS.get(game_key(mc))
    if off is not None:
        return rd(mc, 'wGame', off) // 2
    return sum(1 for i in range(16) if rd(mc, 'wGame', i)) // 2


def cell(mc):
    st = rd(mc, 'wState')
    if st not in STATE_NAME or st in (STATE['FADEOUT'], STATE['FADEIN']):
        return None
    name = STATE_NAME[st]
    kinds = sum(1 for s in stickers(mc) if s)
    played = min(sum(rounds(mc)), 40) // 2
    if name in ('GAME', 'CELEB'):
        prog = progress(mc) if name == 'GAME' else 0
        return (name, game_key(mc), rd(mc, 'wLevel'), played, kinds // 4, prog)
    if name == 'HUB':
        return (name, rd(mc, 'wHubSel'), played, kinds // 4)
    if name == 'LOOK':
        return (name, rd(mc, 'wLookRow'), rd(mc, 'wLookHair'), rd(mc, 'wLookSkin'), rd(mc, 'wLookDress'))
    if name == 'BOOK':
        return (name, rd(mc, 'wBookSel') // 4, kinds // 4)
    return (name,)


def depth(c):
    if c[0] in ('GAME', 'CELEB'):
        return 0.12 * c[2] + 0.03 * c[3] + 0.03 * c[4] + 0.02 * c[5]
    if c[0] in ('HUB', 'BOOK'):
        return 0.02 * c[-1]
    return 0


def coverage(cells):
    games = sorted({c[1] for c in cells if c[0] == 'GAME'})
    by_game = {}
    for c in cells:
        if c[0] in ('GAME', 'CELEB'):
            g = by_game.setdefault(c[1], {'levels': set(), 'celebrations': 0, 'situations': 0})
            g['situations'] += 1
            if c[0] == 'GAME':
                g['levels'].add(c[2])
            else:
                g['celebrations'] += 1
    return {
        'screens': sorted({c[0] for c in cells}),
        'games_played': games,
        'games_total': len(GAMES),
        'games_not_reached': sorted(set(GAMES.values()) - set(games)),
        'levels_reached': sorted({c[2] for c in cells if c[0] == 'GAME'}),
        'by_game': {k: {'levels': sorted(v['levels']), 'celebrations': v['celebrations'],
                        'situations': v['situations']} for k, v in sorted(by_game.items())},
        'most_rounds_finished': 2 * max([c[3] for c in cells if c[0] in ('GAME', 'CELEB')] +
                                        [c[2] for c in cells if c[0] == 'HUB'] or [0]),
        'most_sticker_kinds': 4 * max([c[4] for c in cells if c[0] in ('GAME', 'CELEB')] +
                                      [c[-1] for c in cells if c[0] in ('HUB', 'BOOK')] or [0]),
        'celebrations_seen': sum(1 for c in cells if c[0] == 'CELEB'),
        'hub_items_seen': sorted({c[1] for c in cells if c[0] == 'HUB'}),
        'looks_tried': len({c[2:] for c in cells if c[0] == 'LOOK'}),
    }


def label_of(key):
    """The game's name as the README gives it (tools/screenshots.py NAMES)."""
    try:
        import sys
        sys.path.insert(0, HERE)
        from screenshots import NAMES
        return NAMES.get(key, key)
    except Exception:               # noqa: BLE001
        return key


def showcase(cells):
    """Up to eight cells for the contact sheet: games at their highest level
    (as many different games as fit), a celebration and the sticker book."""
    out, used = [], set()

    def take(c, label):
        if c is not None and c not in used:
            used.add(c)
            out.append((c, label))
    games = sorted((c for c in cells if c[0] == 'GAME'), key=lambda c: (c[2], c[5], c[3]), reverse=True)
    seen = set()
    for c in games:
        if len(out) >= 6:
            break
        if c[1] not in seen:
            seen.add(c[1])
            take(c, f'{label_of(c[1])}, level {c[2]}')
    cs = sorted((c for c in cells if c[0] == 'CELEB'), key=lambda c: (c[2], c[3]), reverse=True)
    take(cs[0] if cs else None, f'celebration, {label_of(cs[0][1])}' if cs else '')
    bs = sorted((c for c in cells if c[0] == 'BOOK'), key=lambda c: c[2], reverse=True)
    take(bs[0] if bs else None, f'sticker book, {bs[0][2] * 4}+ kinds' if bs else '')
    return out[:8]


class Checks:
    """Rules every frame must keep. frame() returns the first broken one or None.
    Add a rule: a line in frame() with a name, and a test in tests/test_replays.py
    that breaks it on purpose."""

    SCREEN_EVERY = 30
    ROUND_LIMIT = 60 * ROUND_SECONDS    # a round with plenty of presses ends by then

    def __init__(self, mc):
        self.mc = mc
        self.late = []
        addr = syms_of(mc)['AfterVBlank']
        mc.pb.hook_register(0, addr, self._after_vblank, None)
        self.reset()

    def _after_vblank(self, ctx):
        ly = self.mc.m[0xFF44]
        if self.mc.m[0xFF40] & 0x80 and not (144 <= ly <= 153):
            self.late.append(ly)

    def reset(self):
        self.late.clear()
        self.last_frame_byte = None
        self.frozen = 0
        self.blank = 0
        self.magic = False
        self.stick = None
        self.rnds = None
        self.in_game = None
        self.presses = 0
        self.last_joy = 0

    def wants_screen(self, frame):
        return frame % self.SCREEN_EVERY == 0

    def broke(self, rule, detail='', where=None):
        return {'rule': rule, 'frame': self.mc.frame - 1, 'detail': str(detail), 'where': where}

    def frame(self):
        mc = self.mc
        if mc.frame < 120:
            return None
        pc = mc.pc
        if not (pc < 0x8000 or 0xFF80 <= pc <= 0xFFFE):
            return self.broke('cpu-left-rom', hex(pc), where=hex(pc))
        if self.late:
            ly = self.late[0]
            self.late.clear()
            return self.broke('vblank-overrun', f'VBlank work ended on line {ly}')
        st = rd(mc, 'wState')
        if st not in STATE_NAME:
            return self.broke('bad-state', st)
        fb = rd(mc, 'wFrame')
        if fb == self.last_frame_byte and mc.m[0xFF40] & 0x80:
            self.frozen += 1
            if self.frozen > 120:
                return self.broke('main-loop-hung', f'wFrame stuck at {fb} for 2 s')
        else:
            self.frozen = 0
        self.last_frame_byte = fb
        if st == STATE['GAME'] and not 1 <= rd(mc, 'wLevel') <= 3:
            return self.broke('level-out-of-range', rd(mc, 'wLevel'), where=game_key(mc))
        # the save block: once valid it stays valid ("SK" + version + "!"),
        # and nothing earned is ever lost
        m4 = bytes(rd(mc, 'wMagic', i) for i in range(4))
        magic = m4[:2] == b'SK' and m4[3:] == b'!'
        if self.magic and not magic:
            return self.broke('save-magic-lost', m4)
        self.magic = self.magic or magic
        if mc.frame % 10 == 0:
            s, r = stickers(mc), rounds(mc)
            if self.stick and any(a < b for a, b in zip(s, self.stick)):
                return self.broke('sticker-lost', [i for i, (a, b) in enumerate(zip(s, self.stick)) if a < b])
            if self.rnds and any(a < b for a, b in zip(r, self.rnds)):
                return self.broke('rounds-went-down', [i for i, (a, b) in enumerate(zip(r, self.rnds)) if a < b])
            self.stick, self.rnds = s, r
        # toddler rule: a round with plenty of presses always ends
        if st == STATE['GAME']:
            if self.in_game is None:
                self.in_game, self.presses = mc.frame, 0
            joy = rd(mc, 'wJoyHeld')
            if joy & ~self.last_joy:
                self.presses += 1
            self.last_joy = joy
            if mc.frame - self.in_game > self.ROUND_LIMIT:
                if self.presses >= 120:
                    return self.broke('round-never-ends',
                                      f'{label_of(game_key(mc))} level {rd(mc, "wLevel")}: '
                                      f'{self.presses} presses in {ROUND_SECONDS} s and no celebration',
                                      where=(game_key(mc), rd(mc, 'wLevel')))
                self.in_game, self.presses = mc.frame, 0
        else:
            self.in_game = None
        # the screen is never one flat colour for seconds outside a fade
        if self.wants_screen(mc.frame - 1):
            on = mc.m[0xFF40] & 0x80
            fading = st in (STATE['FADEOUT'], STATE['FADEIN']) or rd(mc, 'wFade')
            flat = on and not fading and \
                len(set(map(tuple, mc.pb.screen.ndarray[::6, ::6, :3].reshape(-1, 3).tolist()))) <= 1
            self.blank = self.blank + 1 if flat else 0
            if self.blank * self.SCREEN_EVERY > 180:
                return self.broke('blank-screen', f'state {STATE_NAME[st]}, one colour for 3 s')
        return None


class BotView:
    """Lets playbot.py's players and each game's bot() drive a Machine: the
    calls of harness.Game, but every frame is recorded and goes through the
    explorer's checks."""

    def __init__(self, ex, out_dir):
        self.ex, self.mc, self.out = ex, ex.mc, out_dir
        self.m = self.mc.m
        self.pb = self.mc.pb
        self.base = SYMS['wGame']
        self.held = set()

    @property
    def frames(self):
        return self.mc.frame

    @property
    def state(self):
        return rd(self.mc, 'wState')

    def __getitem__(self, name):
        return rd(self.mc, name)

    def at(self, name, off):
        return rd(self.mc, name, off)

    def tick(self, n=1):
        for _ in range(n):
            self.mc.step(render=self.ex.checks.wants_screen(self.mc.frame))
            self.ex.after_frame(self.out)

    def hold(self, b):
        self.held.add(b)
        self.mc.set(mask_of(self.held))

    def let_go(self, b=None):
        if b:
            self.held.discard(b)
        else:
            self.held.clear()
        self.mc.set(mask_of(self.held))

    def press(self, b, frames=3, after=3):
        self.hold(b)
        self.tick(frames)
        self.let_go(b)
        self.tick(after)


class Policy:
    """How the explorer plays a burst. In a game, most bursts are one of
    playbot.py's players (slow learner, learner or quick) using that game's
    own bot(), so rounds finish and levels and stickers come. On the carousel,
    some bursts walk to a game picked at random and open it, so every game is
    reached. The rest are a toddler: random buttons held for a while, A and B
    most, the d-pad, Start now and then (a long Start goes home), sometimes
    nothing at all."""

    def __init__(self, rng):
        self.rng = rng
        self.reset()

    def reset(self):
        self.left = 0
        self.mask = 0
        r = self.rng.random()
        self.kind = 'player' if r < 0.6 else 'pick' if r < 0.75 else 'toddler'

    def drive(self, ex, end, out_dir):
        mc = ex.mc
        st = rd(mc, 'wState')
        if self.kind == 'pick' and st == STATE['HUB'] and GAMES:
            return self.pick(ex, end, out_dir)
        if self.kind != 'player' or st != STATE['GAME']:
            return False
        import importlib
        try:
            import playbot
            mod = importlib.import_module('games.' + game_key(mc))
        except Exception:               # noqa: BLE001  (no bot for this game)
            return False
        g = BotView(ex, out_dir)
        player = playbot.Player(self.rng.choice(('slow', 'learner', 'quick')),
                                random.Random(self.rng.randrange(1 << 30)))
        style = getattr(mod, 'BOT_STYLE', 'tap')
        held, t = None, 0
        while mc.frame < end and g.state == STATE['GAME']:
            b = player.step(g, t, mod.bot, style)
            if b != held:
                g.let_go()
                if b:
                    g.hold(b)
                held = b
            g.tick()
            t += 1
        g.let_go()
        return True

    def pick(self, ex, end, out_dir):
        """Walk the carousel to a game picked at random and open it."""
        mc = ex.mc
        g = BotView(ex, out_dir)
        num = self.rng.choice(sorted(GAMES))
        target = 2 + num                                # carousel items: book, mirror, then games
        # like playbot.py, start some rounds at level 2 or 3 by setting the
        # rounds finished (only ever up, so nothing earned is lost)
        lv = self.rng.choice((1, 2, 2, 3, 3))
        addr = SYMS['wRounds'] + num
        if mc.m[addr] < (lv - 1) * 3:
            mc.poke(addr, (lv - 1) * 3)
        for _ in range(60):
            if mc.frame >= end or g.state != STATE['HUB'] or g['wHubSel'] == target:
                break
            g.press('right')
            g.tick(24)
        if g.state == STATE['HUB'] and g['wHubSel'] == target:
            g.press('a')
        return False                    # the rest of the burst plays on at random

    def next(self, mc):
        if self.left <= 0:
            r = self.rng
            self.left = r.choice((3, 4, 6, 10, 30, 60))
            x = r.random()
            if x < 0.5:
                m = BIT[r.choice(('a', 'b'))]
            elif x < 0.82:
                m = BIT[r.choice(('up', 'down', 'left', 'right'))]
            elif x < 0.86:
                m, self.left = BIT['start'], r.choice((3, 3, 3, 150))     # a long Start goes home
            elif x < 0.88:
                m = BIT['select']
            elif x < 0.92:
                m = BIT[r.choice(('a', 'b'))] | BIT[r.choice(('left', 'right'))]
            else:
                m = 0
            self.mask = m
        self.left -= 1
        return self.mask


ADAPTER = sys.modules[__name__]

if __name__ == '__main__':
    main(ADAPTER)
