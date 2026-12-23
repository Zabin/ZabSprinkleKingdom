"""Playtest dashboard: turns a playbot run into docs/PLAYTEST.md and a chart.

    python3 tools/playbot.py --json docs/playtest/results.json
    python3 tools/playtest_report.py

Rewrites the part of docs/PLAYTEST.md between its two results markers (the
numbers, the chart and the per-game table) and docs/playtest/chart.png. The
hand-written parts of PLAYTEST.md (how the bots play, what changed, what only
R can tell us) are left alone. Run both after any change to a game.
"""
import json, os, statistics, subprocess, sys, datetime
sys.path.insert(0, os.path.dirname(__file__))
from PIL import Image, ImageDraw, ImageFont
import playbot
from screenshots import NAMES

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA = os.path.join(ROOT, 'docs', 'playtest', 'results.json')
CHART = os.path.join(ROOT, 'docs', 'playtest', 'chart.png')
DOC = os.path.join(ROOT, 'docs', 'PLAYTEST.md')
PROFILES = [('slow', 'Slow learner'), ('learner', 'Learner'), ('quick', 'Quick'),
            ('masher', 'Masher'), ('aonly', 'A only')]
# chart series: (profile, label, colour, marker). Validated categorical slots
# 1-3 (all pairs); markers differ too, so colour is never the only cue.
SERIES = [('slow', 'Slow learner', '#257de0', 'circle'),
          ('learner', 'Learner', '#f47230', 'square'),
          ('masher', 'Masher', '#00b894', 'diamond')]
GOAL = (30, 90)                 # the plan's round length, seconds


def median(xs):
    return round(statistics.median(xs)) if xs else None


def summarise(rows):
    out = []
    for _, key, label in playbot.game_items():
        rs = [r for r in rows if r['key'] == key]
        if not rs:
            continue
        g = {'key': key, 'name': NAMES.get(key, label), 'rounds': len(rs)}
        for p, _ in PROFILES:
            for lv in (1, 2, 3):
                g[p, lv] = median([r['secs'] for r in rs
                                   if r['profile'] == p and r['level'] == lv and r['how'] == 'done'])
            g[p] = median([r['secs'] for r in rs if r['profile'] == p and r['how'] == 'done'])
        done = [r for r in rs if r['how'] == 'done']
        g['longest'] = max(r['secs'] for r in done) if done else None
        g['stuck'] = sum(r['how'] == 'stuck' for r in rs)
        g['crash'] = sum(r['how'] not in ('done', 'stuck') for r in rs)
        out.append(g)
    return out


def font(size, bold=False):
    for f in (f'/usr/share/fonts/opentype/inter/Inter-{"SemiBold" if bold else "Regular"}.otf',
              f'/usr/share/fonts/truetype/dejavu/DejaVuSans{"-Bold" if bold else ""}.ttf'):
        if os.path.exists(f):
            return ImageFont.truetype(f, size)
    return ImageFont.load_default()


def chart(games):
    S = 2                                   # drawn at 2x for sharp edges
    row, left, right, top = 26 * S, 190 * S, 40 * S, 92 * S
    xmax = max(120, max(max(g[p] or 0 for p, *_ in SERIES) for g in games) + 10)
    xmax = (xmax + 29) // 30 * 30
    plot_w = 560 * S
    W, H = left + plot_w + right, top + row * len(games) + 46 * S
    im = Image.new('RGB', (W, H), '#ffffff')
    d = ImageDraw.Draw(im)
    ink, ink2, grid = '#191919', '#666666', '#e6e6e6'
    x = lambda s: left + s * plot_w / xmax
    d.text((24 * S, 16 * S), 'Median seconds per round, levels 1-3 together',
           font=font(15 * S, True), fill=ink)
    d.text((24 * S, 38 * S), f'Shaded: the plan\'s goal of {GOAL[0]} to {GOAL[1]} seconds. '
           'Full numbers in the table below.', font=font(12 * S), fill=ink2)
    # legend
    lx = 24 * S
    for _, name, col, mark in SERIES:
        marker(d, lx + 6 * S, 68 * S, mark, col, S)
        d.text((lx + 16 * S, 60 * S), name, font=font(12 * S), fill=ink)
        lx += (16 + 8 * len(name) + 24) * S
    # goal band and grid
    y0, y1 = top - 6 * S, top + row * len(games)
    d.rectangle((x(GOAL[0]), y0, x(GOAL[1]), y1), fill='#f2f2f2')
    for s in range(0, xmax + 1, 30):
        d.line((x(s), y0, x(s), y1), fill=grid, width=S)
        d.text((x(s), y1 + 6 * S), f'{s} s', font=font(11 * S), fill=ink2, anchor='mt')
    for i, g in enumerate(games):
        cy = top + row * i + row // 2
        d.text((left - 12 * S, cy), g['name'], font=font(12 * S), fill=ink, anchor='rm')
        vals = [g[p] for p, *_ in SERIES if g[p] is not None]
        if vals:
            d.line((x(min(vals)), cy, x(max(vals)), cy), fill='#bdbdbd', width=2 * S)
        for k, (p, _, col, mark) in enumerate(SERIES):
            if g[p] is not None:        # nudged apart so equal values all show
                marker(d, x(g[p]), cy + (k - 1) * 4 * S, mark, col, S)
    im.save(CHART, optimize=True)


def marker(d, cx, cy, kind, col, S):
    r = 5 * S
    ring = '#ffffff'
    if kind == 'circle':
        d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=col, outline=ring, width=S)
    elif kind == 'square':
        r -= S
        d.rectangle((cx - r, cy - r, cx + r, cy + r), fill=col, outline=ring, width=S)
    else:
        r += S
        d.polygon([(cx, cy - r), (cx + r, cy), (cx, cy + r), (cx - r, cy)], fill=col, outline=ring)


def table(games):
    f = lambda a, b: f'{a if a is not None else "-"} / {b if b is not None else "-"}'
    lines = ['| Game | ' + ' | '.join(n for _, n in PROFILES) + ' | Longest | Stuck / crash |',
             '|---' * (len(PROFILES) + 3) + '|']
    for g in games:
        cells = [f(g[p, 1], g[p, 3]) for p, _ in PROFILES]
        lines.append(f"| {g['name']} | " + ' | '.join(cells) +
                     f" | {g['longest']:.0f} s | {g['stuck']} / {g['crash']} |")
    return '\n'.join(lines)


def main():
    rows = json.load(open(DATA))
    games = summarise(rows)
    chart(games)
    n = len(rows)
    stuck = sum(r['how'] == 'stuck' for r in rows)
    crash = sum(r['how'] not in ('done', 'stuck') for r in rows)
    longest = max(rows, key=lambda r: r['secs'] if r['how'] == 'done' else 0)
    seeds = len({r['seed'] for r in rows})
    try:
        commit = subprocess.check_output(['git', 'rev-parse', '--short', 'HEAD'],
                                         cwd=ROOT, text=True).strip()
    except Exception:
        commit = 'unknown'
    today = datetime.date.today().isoformat()
    body = f'''<!-- results -->
## Results

{len(games)} games x {len(PROFILES)} bot players x levels 1-3 x {seeds} seeds = **{n:,} rounds**.
Stuck (no end in 5 minutes): **{stuck}**. Crashes: **{crash}**. Longest round:
**{longest['secs']:.0f} s** ({NAMES.get(longest['key'], longest['key'])}, {dict(PROFILES)[longest['profile']]}, level {longest['level']}).

Report made {today} on commit {commit} from `docs/playtest/results.json`\n(`python3 tools/playtest_report.py`).

![Median seconds per round for each game](playtest/chart.png)

Median seconds per round, level 1 / level 3:

{table(games)}
<!-- /results -->'''
    text = open(DOC).read()
    a, b = '<!-- results -->', '<!-- /results -->'
    text = text[:text.index(a)] + body + text[text.index(b) + len(b):]
    open(DOC, 'w').write(text)
    print(f'{len(games)} games, {n} rounds, {stuck} stuck, {crash} crashes')


if __name__ == '__main__':
    main()
