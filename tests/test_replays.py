"""
test_replays.py - the explorer's record, replay and rules (tools/explore.py).

    python3 tools/build.py && python3 tests/test_replays.py

1. A run that saves and loads states, played again from power-on with the same
   buttons, ends in exactly the same RAM (so every replay is exact).
2. The rules in explore.Checks break when the game breaks them (a poke into RAM
   stands in for the bug), and a saved replay of that run breaks them again.
3. Every replay in tests/replays/ plays through: "fixed" ones must break no
   rule; "open" ones are bugs found and not fixed yet, listed as KNOWN.

Each check prints PASS or FAIL; the script exits non-zero if any fail.
"""
import glob
import json
import os
import random
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import explore as E  # noqa: E402

results = []


def check(name, ok, detail=''):
    results.append(bool(ok))
    print(('PASS ' if ok else 'FAIL ') + name + ('' if ok else f'  [{detail}]'))


def wram(mc):
    return bytes(mc.m[a] for a in range(0xC000, 0xE000))


# ------------------------------------------------------------ 1. exact replays
rng = random.Random(3)
mc = E.Machine(E.ROM)
E.boot(mc)
pol = E.Policy(rng)
for _ in range(1500):
    mc.set(pol.next(mc))
    mc.step()
snap = mc.snapshot()
for _ in range(700):                # a branch that is thrown away
    mc.set(pol.next(mc))
    mc.step()
mc.restore(snap)
for _ in range(1500):
    mc.set(pol.next(mc))
    mc.step()
want, masks, pokes = wram(mc), bytes(mc.masks), mc.pokes
mc.stop()
check('a restored run keeps only the frames on its own branch', len(masks) == 120 + 3000, len(masks))
data = {'masks': E.rle(masks), 'pokes': pokes}
_, again = E.replay(E, data, checks=False)
check('played again from power-on, the RAM is the same', wram(again) == want)
again.stop()

# ------------------------------------------------- 2. every rule can break
def to_hub():
    """A fresh boot, through the title and the look picker to the carousel."""
    mc = E.Machine(E.ROM)
    E.boot(mc)
    ck = E.Checks(mc)
    for _ in range(900):
        st = E.rd(mc, 'wState')
        if st == E.STATE['HUB'] and mc.frame > 400:
            break
        mc.set(E.BIT['a'] if (st in (E.STATE['LOOK'], E.STATE['TITLE']) and mc.frame % 20 < 3) else 0)
        mc.step()
        ck.frame()
    mc.set(0)
    for _ in range(30):
        mc.step()
        ck.frame()
    return mc, ck


def breaks(mc, ck, frames=12):
    for _ in range(frames):
        mc.step()
        b = ck.frame()
        if b:
            return b
    return None


tmp = tempfile.mkdtemp(prefix='sk-replays-')
mc, ck = to_hub()
check('the checks find nothing wrong on the way to the carousel', E.rd(mc, 'wState') == E.STATE['HUB'], E.rd(mc, 'wState'))
mc.stop()

BREAKS = [
    ('bad-state', [('wState', 0, 20)]),
    ('save-magic-lost', [('wMagic', 0, 0)]),
    ('sticker-lost', [('wStickers', 5, 3), None, ('wStickers', 5, 1)]),
    ('rounds-went-down', [('wRounds', 2, 4), None, ('wRounds', 2, 2)]),
]
for rule, steps in BREAKS:
    mc, ck = to_hub()
    broken = None
    for st in steps:
        if st is None:
            broken = breaks(mc, ck)
            continue
        name, off, value = st
        mc.poke(E.SYMS[name] + off, value)
    broken = broken or breaks(mc, ck)
    check(f'rule {rule} breaks', broken and broken['rule'] == rule, broken)
    if broken:
        path = os.path.join(tmp, rule + '.json')
        E.save_replay(path, E, bytes(mc.masks), mc.pokes, broken)
        b2, m2 = E.replay(E, json.load(open(path)))
        m2.stop()
        check('  ... and its replay breaks it again at the same frame',
              b2 and b2['rule'] == rule and b2['frame'] == broken['frame'], (b2, broken['frame']))
    mc.stop()

# the VBlank hook is in place and quiet on a normal run
mc, ck = to_hub()
check('VBlank work ends in time all the way to the carousel', not ck.late, ck.late[:5])
mc.stop()

# shrinking keeps the rule and drops the buttons that did not matter
path = os.path.join(tmp, 'save-magic-lost.json')
if os.path.exists(path):
    data = json.load(open(path))
    small = E.shrink(E, data, budget=30, log=lambda *a: None)
    b, m = E.replay(E, small)
    m.stop()
    check('a shrunk replay still breaks the same rule', b and b['rule'] == 'save-magic-lost', b)

# -------------------------------------------------- 3. the saved replays
for path in sorted(glob.glob(os.path.join(ROOT, 'tests', 'replays', '*.json'))):
    data = json.load(open(path))
    b, m = E.replay(E, data)
    m.stop()
    name = os.path.basename(path)
    if data.get('status') == 'fixed':
        check(f'replay {name} ({data.get("rule")}) is fixed', b is None, b)
    else:
        print(f"KNOWN {name}: {data.get('rule')} " + (f"still breaks at frame {b['frame']}" if b else 'no longer breaks; mark it fixed'))

print(f'\n{sum(results)}/{len(results)} checks passed')
sys.exit(0 if all(results) else 1)
