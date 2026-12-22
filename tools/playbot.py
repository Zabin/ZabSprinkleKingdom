"""
playbot.py - bots that play Bubble Wand the way a 4-year-old might.

    python3 tools/playbot.py              # slow learners at every level, then a masher

Slow learner: makes the right move with chance P after a reaction time of
0.8-1.5 s, otherwise presses something at random. The goal is a round of
30-90 seconds at every level. Masher: random buttons, holds and gaps; every
round it starts must still end in a celebration.
"""

import os
import random
import statistics
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from harness import Game, STATE, bubble_bot  # noqa: E402


def start_round(g, level):
    g['wRounds'] = (level - 1) * 3
    while g['wHubSel'] != 2:
        g.press('right')
        g.tick(24)
    g.press('a')
    g.wait_state('GAME', 200)


def slow_learners(seeds=3):
    print('slow learner: seconds per round (level: P -> times)')
    for level in (1, 2, 3):
        for p in (0.5, 0.7, 0.9):
            times = []
            for s in range(seeds):
                rng = random.Random(s * 31 + level)
                g = Game(name=f'bot{level}{s}')
                g.to_hub()
                start_round(g, level)
                react = rng.randint(48, 90)
                f = bubble_bot(g, limit=60 * 300, p_right=p, rng=rng, react=react)
                times.append(f / 60)
                g.stop()
            print(f'  L{level} P={p:.1f}: ' + ', '.join(f'{t:.0f}' for t in times) +
                  f'  (median {statistics.median(times):.0f} s)')


def masher(minutes=20, seed=3):
    g = Game(name='mash')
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
    g.stop()
    print(f'masher, {minutes} min: {games} games started, {rounds} rounds finished, '
          f'{exits} left by holding Start, longest round {longest / 60:.0f} s')


if __name__ == '__main__':
    slow_learners()
    masher()
