#!/usr/bin/env python3
"""Build docs/EXPLORE.md, the explorer and bot report, from saved results.

Inputs in docs/playtest/:
  explore.json   tools/explore.py --out DIR     (DIR/report.json)
  results.json   tools/playbot.py --json FILE   (every game, every bot; each
                 frame checked by the same rules, see PLAYTEST.md)

Writes docs/EXPLORE.md and its chart (docs/playtest/coverage.png). The per-game
round-time report is docs/PLAYTEST.md (tools/playtest_report.py).

    python3 tools/explore_report.py
"""
import json
import os
import statistics

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
DATA = os.path.join(ROOT, 'docs', 'playtest')
OUT = os.path.join(ROOT, 'docs', 'EXPLORE.md')
SCREEN = {'TITLE': 'title', 'HUB': 'carousel', 'LOOK': 'mirror', 'BOOK': 'sticker book',
          'GAME': 'a game', 'CELEB': 'celebration'}
COLOURS = [(226, 92, 140), (70, 130, 200), (80, 170, 90), (230, 150, 40), (140, 90, 200),
           (40, 170, 170), (200, 70, 60), (120, 120, 120), (170, 140, 60), (90, 90, 160)]


def load(name):
    p = os.path.join(DATA, name)
    return json.load(open(p)) if os.path.exists(p) else None


def line_chart(path, series, xlabel, ylabel, w=640, h=300):
    """series: [(label, [(x, y), ...])]. A plain PIL line chart, no extra packages."""
    from PIL import Image, ImageDraw
    im = Image.new('RGB', (w, h), (255, 255, 255))
    d = ImageDraw.Draw(im)
    L, R, T, B = 50, w - 150, 15, h - 35
    xs = [x for _, pts in series for x, _ in pts] or [0, 1]
    ys = [y for _, pts in series for _, y in pts] or [0, 1]
    x0, x1, y1 = min(xs), max(xs) or 1, max(ys) or 1
    sx = lambda x: L + (x - x0) / ((x1 - x0) or 1) * (R - L)
    sy = lambda y: B - y / y1 * (B - T)
    d.line([(L, T), (L, B), (R, B)], fill=(90, 90, 90))
    for k in range(5):
        y = y1 * k / 4
        d.line([(L - 4, sy(y)), (R, sy(y))], fill=(230, 230, 230))
        d.text((5, sy(y) - 6), f'{y:.0f}', fill=(60, 60, 60))
    for k in range(5):
        x = x0 + (x1 - x0) * k / 4
        d.text((sx(x) - 10, B + 5), f'{x:.0f}', fill=(60, 60, 60))
    d.text((L, h - 15), xlabel, fill=(60, 60, 60))
    d.text((L + 5, T), ylabel, fill=(60, 60, 60))
    for i, (label, pts) in enumerate(series):
        c = COLOURS[i % len(COLOURS)]
        if len(pts) > 1:
            d.line([(sx(x), sy(y)) for x, y in pts], fill=c, width=2)
        d.rectangle([R + 12, T + 4 + i * 16, R + 22, T + 14 + i * 16], fill=c)
        d.text((R + 28, T + 3 + i * 16), label, fill=(40, 40, 40))
    im.save(path)
    return os.path.relpath(path, os.path.dirname(OUT))


def table(head, rows):
    out = ['| ' + ' | '.join(head) + ' |', '|' + '---|' * len(head)]
    out += ['| ' + ' | '.join(str(c) for c in r) + ' |' for r in rows]
    return '\n'.join(out)


def main():
    md = ['# Sprinkle Kingdom explorer and bot report', '',
          'Made by `python3 tools/explore_report.py` from the results in `docs/playtest/`. '
          'How each tool works is in the README (Playtesting).', '']
    ex, rows = load('explore.json'), load('results.json')
    broken = [r['how'][6:] for r in (rows or []) if r['how'].startswith('broke:')]
    broken += [b['rule'] for b in (ex or {}).get('broken', [])]
    md += ['## At a glance', '', f'- **Rules broken:** {len(broken)} (every frame checked by `explore.Checks`)']
    if rows:
        md.append(f"- **Bot rounds checked:** {len(rows):,} across {len({r['key'] for r in rows})} games "
                  f"(round times in the [playtest report](PLAYTEST.md))")
    if ex:
        md.append(f"- **Explorer:** {ex['cells']} situations, {ex['minutes_played'] / 60:.1f} hours of play "
                  f"in {ex['minutes_wall']:.0f} minutes")
    md.append('')

    if ex:
        cov = ex['coverage']
        md += ['## Explorer: where play reached', '',
               '![Places the explorer reached](playtest/explore-sheet.png)', '']
        pts = [(t[2] / 3600, t[1]) for t in ex['timeline']]
        chart = line_chart(os.path.join(DATA, 'coverage.png'), [('situations', pts)],
                           'minutes of play', 'situations found')
        md += [f'![Situations found against minutes of play]({chart})', '']
        md += [table(['What', 'Reached'], [
            ['Screens', ', '.join(SCREEN.get(s, s.lower()) for s in cov['screens'])],
            ['Games played', f"{len(cov.get('games_played', []))} of 28"],
            ['Levels reached', ', '.join(map(str, cov['levels_reached']))],
            ['Rounds finished in one save', f"{cov['most_rounds_finished']}+"],
            ['Celebrations', cov['celebrations_seen']],
            ['Sticker kinds in one save', f"{cov['most_sticker_kinds']}+"],
            ['Carousel items', len(cov['hub_items_seen'])],
            ['Mirror looks tried', cov['looks_tried']],
        ]), '']
        md += ['No rule broke.' if not ex['broken'] else 'Rules broken (replays in `tests/replays/`):']
        md += [f"- `{b['rule']}` at frame {b['frame']}: {b['detail']}" for b in ex['broken']]
        md += ['', f"Build `{ex['rom_sha1'][:10]}`. "
               '`python3 tools/explore.py --minutes 15 --seed 7 --out /tmp/ex --sheet docs/playtest/explore-sheet.png`, '
               'then copy `/tmp/ex/report.json` to `docs/playtest/explore.json`.', '']

    md += ['Round times for every game, from the bot players at every level, are in the '
           '[playtest report](PLAYTEST.md) (`tools/playtest_report.py`).', '']
    open(OUT, 'w').write('\n'.join(md) + '\n')
    print('wrote', OUT)


if __name__ == '__main__':
    main()
