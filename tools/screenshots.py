"""Screenshots for the README: the menus and one gameplay frame per game.

    python3 tools/screenshots.py            # everything
    python3 tools/screenshots.py scoops     # only these games (and the menus)

Writes docs/screenshots/*.png at 2x (320 x 288) and rewrites the Screenshots
section of README.md (between its two screenshots markers). Run it after any
change a player would see, and commit the pictures and README with the change.
"""
import os, sys, random, importlib
sys.path.insert(0, os.path.dirname(__file__))
from PIL import Image
from harness import Game, STATE
import playbot

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, 'docs', 'screenshots')
GAME_FRAME = 420          # frames of play before the gameplay picture


def save(g, name):
    im = g.pb.screen.image.convert('RGB').resize((320, 288), Image.NEAREST)
    im.save(os.path.join(OUT, name + '.png'))


def menus():
    g = Game(name='shots')
    for _ in range(400):             # the title stays up a few seconds
        if g.state == STATE['TITLE']:
            break
        g.tick()
    g.tick(40); save(g, 'title')
    g.wait_state('LOOK', 600); g.tick(60); save(g, 'mirror')
    g.press('a'); g.wait_state('HUB', 400); g.tick(60); save(g, 'carousel')
    # sticker book with a few stickers earned
    for i in range(0, 100, 3):
        g.set_at('wStickers', i, 1)
    while g['wHubSel'] != 0:
        g.press('left'); g.tick(24)
    g.tick(30)
    g.press('a'); g.wait_state('BOOK', 300); g.tick(40); save(g, 'sticker-book')
    g.hold('start'); g.tick(150); g.let_go(); g.wait_state('HUB', 400); g.tick(60)
    # grown-ups' menu (name left empty)
    g.hold('select'); g.tick(5); g.hold('b'); g.tick(200); g.let_go(); g.tick(60)
    save(g, 'grownups-menu')
    g.stop()


def game(key, item):
    g = Game(name='shot' + key); g.to_hub()
    while g['wHubSel'] != item:
        g.press('right'); g.tick(24)
    g.press('a'); g.wait_state('GAME', 300)
    mod = importlib.import_module('games.' + key)
    p = playbot.Player('learner', random.Random(3))
    held = None
    t = 0
    shot = False
    while g.state == STATE['GAME'] and t < 60 * 300:
        if t == GAME_FRAME:
            save(g, key)
            shot = True
            if key != 'bubble':      # one celebration picture is enough
                break
        b = p.step(g, t, mod.bot, getattr(mod, 'BOT_STYLE', 'tap'))
        if b != held:
            g.let_go()
            if b:
                g.hold(b)
            held = b
        g.tick()
        t += 1
    g.let_go()
    if not shot:
        save(g, key)
    if key == 'bubble':
        for _ in range(600):         # into the celebration, sticker landed
            if g.state == STATE['CELEB']:
                break
            g.tick()
        g.tick(150)
        save(g, 'celebration')
    g.stop()


MENUS = [('title', 'Title'), ('mirror', 'Mirror (look picker)'),
         ('carousel', 'Carousel'), ('celebration', 'Celebration'),
         ('sticker-book', 'Sticker book'), ('grownups-menu', "Grown-ups' menu")]
COLS = 4
NAMES = {'bubble': 'Bubble Wand', 'scoops': 'Scoop Stack', 'shapes': 'Shape Castle',
         'letters': 'Letter Garden', 'paint': 'Paint the Unicorn', 'band': 'Unicorn Band',
         'letterscoop': 'Letter Ice Cream', 'cookies': 'Cookie Cutter',
         'snacks': 'Unicorn Snacks', 'pattern': 'Pattern Parade',
         'peekaboo': 'Peekaboo Letters', 'crown': 'Jewel Crown', 'magicbox': 'Magic Shape Box',
         'morescoops': 'More Scoops?', 'candles': 'Birthday Candles',
         'parade': 'Alphabet Parade', 'stars': 'Star Connect', 'boop': 'Wand Boop',
         'dress': 'Dress the Princess', 'shop': 'Ice Cream Shop', 'garden': 'Garden Grow',
         'bath': 'Unicorn Bath', 'dance': 'Dance Party', 'hunt': 'Shape Hunt',
         'rainbow': 'Rainbow Countdown', 'carriage': 'Royal Carriage Ride',
         'trace': 'Letter Trace', 'names': 'Name Parade'}


def grid(cells):
    """Markdown table, COLS pictures a row, the name under each."""
    rows = ['|' + ' |' * COLS, '|' + '---|' * COLS]
    for i in range(0, len(cells), COLS):
        part = cells[i:i + COLS] + [('', '')] * (COLS - len(cells[i:i + COLS]))
        rows.append('|' + '|'.join(
            f' <img src="docs/screenshots/{f}.png" width="160" alt="{n}"><br>{n} '
            if f else ' ' for f, n in part) + '|')
    return '\n'.join(rows)


def readme():
    path = os.path.join(ROOT, 'README.md')
    text = open(path).read()
    a, b = '<!-- screenshots -->', '<!-- /screenshots -->'
    games = [(key, NAMES.get(key, label)) for _, key, label in playbot.game_items()]
    body = (f'{a}\n## Screenshots\n\n'
            'Made by `python3 tools/screenshots.py` from the current build.\n\n'
            f'### Menus\n\n{grid(MENUS)}\n\n'
            f'### Games ({len(games)})\n\n{grid(games)}\n{b}')
    if a in text:
        text = text[:text.index(a)] + body + text[text.index(b) + len(b):]
    else:
        at = text.index('## Build and test')
        text = text[:at] + body + '\n\n' + text[at:]
    open(path, 'w').write(text)


def demo():
    """docs/screenshots/demo.gif: title, carousel, a round of Scoop Stack, the
    celebration. About 15 frames a second, 2x."""
    frames = []

    def grab(g, n, every=4):
        for i in range(n):
            g.tick()
            if i % every == 0:
                frames.append(g.pb.screen.image.convert('RGB').resize((320, 288), Image.NEAREST))

    g = Game(name='demo')
    for _ in range(400):
        if g.state == STATE['TITLE']:
            break
        g.tick()
    grab(g, 100)
    g.wait_state('LOOK', 600); grab(g, 40)
    for b in ('right', 'down', 'right', 'down', 'left'):
        g.press(b); grab(g, 14)
    g.press('a'); grab(g, 90)
    items = {k: i for i, k, _ in playbot.game_items()}
    for _ in range(3):
        g.press('right'); grab(g, 30)
    while g['wHubSel'] != items['scoops']:
        g.press('right' if g['wHubSel'] < items['scoops'] else 'left'); grab(g, 30)
    grab(g, 30)
    g.press('a')
    for _ in range(300):
        if g.state == STATE['GAME']:
            break
        grab(g, 1, 1)
    mod = importlib.import_module('games.scoops')
    p = playbot.Player('quick', random.Random(5))
    held, t = None, 0
    while g.state == STATE['GAME'] and t < 60 * 90:
        b = p.step(g, t, mod.bot, getattr(mod, 'BOT_STYLE', 'tap'))
        if b != held:
            g.let_go()
            if b:
                g.hold(b)
            held = b
        g.tick()
        if t % 4 == 0 and len(frames) < 600:
            frames.append(g.pb.screen.image.convert('RGB').resize((320, 288), Image.NEAREST))
        t += 1
    g.let_go()
    grab(g, 300)
    g.stop()
    frames[0].save(os.path.join(OUT, 'demo.gif'), save_all=True, append_images=frames[1:],
                   duration=67, loop=0, optimize=True)


def main():
    os.makedirs(OUT, exist_ok=True)
    want = sys.argv[1:]
    menus()
    demo()
    for item, key, _ in playbot.game_items():
        if not want or key in want:
            game(key, item)
            print('shot', key)
    readme()


if __name__ == '__main__':
    main()
