"""
playbot.py - Monte Carlo playtests: bots that play every game the way a
4-year-old might, many times over, with numbers to tune against.

    python3 tools/playbot.py                    # every game, every profile, levels 1-3
    python3 tools/playbot.py --games scoops paint --seeds 20
    python3 tools/playbot.py --json out.json    # also save every round

Profiles (a decision every `react` frames; with chance `p` it's the right
move for that stretch, otherwise a random button):
    slow     p 0.5, 1.0-1.7 s to react   (still learning the game)
    learner  p 0.75, 0.75-1.25 s
    quick    p 0.95, 0.3-0.6 s
    masher   random buttons, random holds, no idea what the game is
    aonly    presses only A (or B), about once a second: can they still finish?

Each game's module in tools/games/ has bot(g, t, rng): its right move now.
A round that hasn't ended after LIMIT seconds counts as stuck; an exception
or a broken state counts as a crash. Every frame also goes through the rules
in tools/explore.py (Checks); a round that breaks one counts as
'broke:<rule>' and is saved as a replay (`python3 tools/explore.py --replay
FILE` plays it again). --record DIR keeps a replay of every round.
"""

import argparse
import importlib
import json
import os
import random
import statistics
import sys
from multiprocessing import Pool

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from harness import Game, STATE  # noqa: E402
import build  # noqa: E402

LIMIT = 300                     # seconds before a round counts as stuck
BUTTONS = ['a', 'b', 'up', 'down', 'left', 'right']
PROFILES = {
    'slow': dict(p=0.5, react=(60, 100)),
    'learner': dict(p=0.75, react=(45, 75)),
    'quick': dict(p=0.95, react=(18, 36)),
    'masher': dict(p=0.0, react=(4, 30)),
    'aonly': dict(p=0.0, react=(20, 50)),
}


_DEFS = {}


def build_defs():
    if not _DEFS:
        for line in open(os.path.join(os.path.dirname(HERE), 'src', 'gen', 'defs.inc')):
            if line.startswith('DEF '):
                _, k, _, v = line.split()[:4]
                _DEFS[k] = int(v[1:], 16) if v.startswith('$') else int(v)
    return _DEFS


def game_items():
    """(carousel item, key, label) for every game."""
    out = []
    for i, key in enumerate(build.GAMES):
        mod = importlib.import_module('games.' + key)
        out.append((2 + i, key, mod.LABEL))
    return out


class Player:
    def __init__(self, profile, rng):
        self.prof = PROFILES[profile]
        self.name = profile
        self.rng = rng
        self.until = 0
        self.right = False
        self.wrong = None

    def step(self, g, t, oracle, style='tap'):
        """Which button to hold this frame. style 'tap': one move per decision
        (a press, or a short push of the d-pad); 'steer': keeps doing the right
        thing all through the stretch (for games with something moving to chase)."""
        rng = self.rng
        if t >= self.until:
            lo, hi = self.prof['react']
            self.until = t + rng.randint(lo, hi)
            self.right = rng.random() < self.prof['p']
            self.wrong = 'a' if self.name == 'aonly' else rng.choice(BUTTONS + [None])
            self.hold_for = rng.choice((3, 3, 6, 20, 60)) if self.name == 'masher' else 4
            self.start = t
            self.pending = True
            self.act = None
        if self.right and style == 'steer':
            b = oracle(g, t, rng)
            if b in ('a', 'b'):
                return b if t % 8 < 3 else None
            return b
        if self.right:
            if self.pending:
                b = oracle(g, t, rng)
                if b:
                    self.act, self.act_t, self.pending = b, t, False
            if self.act and t - self.act_t < (4 if self.act in ('a', 'b') else 12):
                return self.act
            return None
        if self.wrong and (t - self.start) < self.hold_for:
            return self.wrong
        return None


def play_round(g, item, key, player, level=1, limit=LIMIT):
    """From the carousel: open `item`, play until the round ends. -> (seconds, how)
    how: 'done' (celebration), 'stuck' (no end in `limit` s), 'left' (went home), 'crash'."""
    mod = importlib.import_module('games.' + key)
    num = build_defs()[f'GAME_{key.upper()}']
    g.set_at('wRounds', num, (level - 1) * 3)
    for _ in range(40):
        if g['wHubSel'] == item:
            break
        g.press('right')
        g.tick(24)
    g.press('a')
    if not g.wait_state('GAME', 300):
        return 0, 'crash'
    start = g.frames
    t = 0
    held = None
    try:
        while g.state == STATE['GAME'] and g.frames - start < limit * 60:
            b = player.step(g, t, mod.bot, getattr(mod, 'BOT_STYLE', 'tap'))
            if b != held:
                g.let_go()
                if b:
                    g.hold(b)
                held = b
            g.tick()
            t += 1
    except Exception as e:                      # noqa: BLE001
        return (g.frames - start) / 60, 'crash:' + repr(e)
    g.let_go()
    secs = (g.frames - start) / 60
    st = g.state
    if st == STATE['GAME']:
        return secs, 'stuck'
    if st == STATE['CELEB']:
        g.wait_state('HUB', 600)
        return secs, 'done'
    if st in (STATE['FADEOUT'], STATE['FADEIN'], STATE['HUB']):
        return secs, 'left'
    return secs, f'crash:state {st}'


RECORD = None


def run_one(args):
    item, key, profile, level, seed = args[:5]
    record = args[5] if len(args) > 5 else RECORD
    import explore
    rng = random.Random(seed * 7919 + level * 131 + sum(map(ord, profile)))
    name = f'mc-{key}-{profile}-{level}-{seed}'
    g = Game(name=name)
    g.checks = explore.Checks(g)
    try:
        g.to_hub()
        secs, how = play_round(g, item, key, Player(profile, rng), level)
        if g.broken:
            how = 'broke:' + g.broken['rule']
        if g.broken or record:
            path = os.path.join(record or '/tmp/sk-replays', name + '.json')
            explore.save_replay(path, explore, bytes(g.masks), g.pokes, g.broken, note='playbot ' + name)
    finally:
        g.stop()
    return dict(key=key, profile=profile, level=level, seed=seed, secs=round(secs, 1), how=how)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--games', nargs='*')
    ap.add_argument('--profiles', nargs='*', default=list(PROFILES))
    ap.add_argument('--levels', nargs='*', type=int, default=[1, 2, 3])
    ap.add_argument('--seeds', type=int, default=8)
    ap.add_argument('--json')
    ap.add_argument('--procs', type=int, default=os.cpu_count())
    ap.add_argument('--record', help='keep a replay of every round in this folder')
    a = ap.parse_args()
    items = [x for x in game_items() if not a.games or x[1] in a.games]
    jobs = [(item, key, prof, lv, s, a.record) for item, key, _ in items for prof in a.profiles
            for lv in a.levels for s in range(a.seeds)]
    with Pool(a.procs) as pool:
        rows = pool.map(run_one, jobs, chunksize=1)
    if a.json:
        json.dump(rows, open(a.json, 'w'), indent=0)
    for item, key, label in items:
        print(f'{label}')
        for prof in a.profiles:
            for lv in a.levels:
                rs = [r for r in rows if r['key'] == key and r['profile'] == prof and r['level'] == lv]
                done = [r['secs'] for r in rs if r['how'] == 'done']
                bad = [r['how'] for r in rs if r['how'] != 'done']
                med = f'{statistics.median(done):5.0f}' if done else '    -'
                rng_ = f'{min(done):3.0f}-{max(done):<3.0f}' if done else '   -   '
                print(f'  {prof:8} L{lv}: {len(done)}/{len(rs)} done, median {med} s, range {rng_} s'
                      + (f'  {bad}' if bad else ''))


if __name__ == '__main__':
    main()
