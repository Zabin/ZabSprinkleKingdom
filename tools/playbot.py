"""
playbot.py - bots that play Bubble Wand the way a 4-year-old might.

    python3 tools/playbot.py              # slow learners at every level, then a masher
    python3 tools/playbot.py --record DIR # also keep a replay of every run
    python3 tools/playbot.py --json FILE  # also save the results (tools/playtest_report.py)

Every frame goes through the rules in tools/explore.py (Checks). A run that
breaks one is saved as a replay (the buttons of every frame and the RAM the bot
set) that `python3 tools/explore.py --replay FILE` plays again.

Slow learner: makes the right move with chance P after a reaction time of
0.8-1.5 s, otherwise presses something at random. The goal is a round of
30-90 seconds at every level. Masher: random buttons, holds and gaps; every
round it starts must still end in a celebration.
"""

import json
import os
import random
import statistics
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from harness import Game, STATE, bubble_bot  # noqa: E402
import explore  # noqa: E402

RECORD = sys.argv[sys.argv.index('--record') + 1] if '--record' in sys.argv else None
JSON = sys.argv[sys.argv.index('--json') + 1] if '--json' in sys.argv else None


def checked(name):
    g = Game(name=name)
    g.checks = explore.Checks(g)
    return g


def finish(g, name):
    """Stop a run; keep its replay if it broke a rule (or if --record)."""
    if g.broken or RECORD:
        path = os.path.join(RECORD or '/tmp/sk-replays', name + '.json')
        explore.save_replay(path, explore, bytes(g.masks), g.pokes, g.broken, note=f'playbot {name}')
        if g.broken:
            print(f"  broke {g.broken['rule']} ({g.broken['detail']}): replay {path}")
    g.stop()


def start_round(g, level):
    g['wRounds'] = (level - 1) * 3
    while g['wHubSel'] != 2:
        g.press('right')
        g.tick(24)
    g.press('a')
    g.wait_state('GAME', 200)


def slow_learners(seeds=3):
    print('slow learner: seconds per round (level: P -> times)')
    rows = []
    for level in (1, 2, 3):
        for p in (0.5, 0.7, 0.9):
            times = []
            for s in range(seeds):
                rng = random.Random(s * 31 + level)
                g = checked(f'bot{level}{s}')
                g.to_hub()
                start_round(g, level)
                react = rng.randint(48, 90)
                f = bubble_bot(g, limit=60 * 300, p_right=p, rng=rng, react=react)
                times.append(f / 60)
                rows.append({'level': level, 'p_right': p, 'seed': s, 'seconds': round(f / 60, 1),
                             'broken': g.broken['rule'] if g.broken else None})
                finish(g, f'learner-L{level}-P{p:.1f}-{s}')
            print(f'  L{level} P={p:.1f}: ' + ', '.join(f'{t:.0f}' for t in times) +
                  f'  (median {statistics.median(times):.0f} s)')
    return rows


def masher(minutes=20, seed=3):
    g = checked('mash')
    rng = random.Random(seed)
    games = rounds = exits = 0
    last = None
    longest = 0
    since = 0
    for frame in range(60 * 60 * minutes):
        if frame % rng.choice((4, 6, 10, 30)) == 0:
            g.let_go()
            r = rng.random()
            if r < 0.55:
                g.hold(rng.choice(['a', 'b']))
            elif r < 0.85:
                g.hold(rng.choice(['left', 'right', 'up', 'down']))
            elif r < 0.9:
                g.hold('start')
        st = g.state
        if st != last:
            if st == STATE['GAME']:
                games += 1
                since = frame
            if last == STATE['GAME'] and st == STATE['CELEB']:
                rounds += 1
                longest = max(longest, frame - since)
            if last == STATE['GAME'] and st == STATE['FADEOUT']:
                exits += 1
            last = st
        g.tick()
    finish(g, f'masher-{seed}')
    print(f'masher, {minutes} min: {games} games started, {rounds} rounds finished, '
          f'{exits} left by holding Start, longest round {longest / 60:.0f} s')
    out = {'minutes': minutes, 'seed': seed, 'games': games, 'rounds': rounds, 'exits': exits,
           'longest_round_s': round(longest / 60), 'broken': g.broken['rule'] if g.broken else None}
    return out


if __name__ == '__main__':
    res = {'learners': slow_learners(), 'masher': masher()}
    if JSON:
        res['rom_sha1'] = explore.sha1(explore.ROM)
        json.dump(res, open(JSON, 'w'), indent=1)
