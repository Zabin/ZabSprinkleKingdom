"""Screenshots for the README: the menus and Bubble Wand.

    python3 tools/screenshots.py

Writes docs/screenshots/*.png at 2x (320 x 288). Run it after any change a
player would see, and commit the pictures and README with the change.
"""
import os, sys
sys.path.insert(0, os.path.dirname(__file__))
from PIL import Image
from harness import Game, STATE

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, 'docs', 'screenshots')


def save(g, name):
    im = g.pb.screen.image.convert('RGB').resize((320, 288), Image.NEAREST)
    im.save(os.path.join(OUT, name + '.png'))


def main():
    os.makedirs(OUT, exist_ok=True)
    g = Game(name='shots')
    for _ in range(400):
        if g.state == STATE['TITLE']:
            break
        g.tick()
    g.tick(40); save(g, 'title')
    g.wait_state('LOOK', 600); g.tick(60); save(g, 'mirror')
    g.press('a'); g.wait_state('HUB', 400); g.tick(60); save(g, 'carousel')
    while g['wHubSel'] != 2:                 # Bubble Wand
        g.press('right'); g.tick(24)
    g.press('a'); g.wait_state('GAME', 300)
    import harness
    harness.bubble_bot(g, limit=420)          # play a few seconds
    g.let_go(); save(g, 'bubble')
    harness.bubble_bot(g)
    for _ in range(600):
        if g.state == STATE['CELEB']:
            break
        g.tick()
    g.tick(150); save(g, 'celebration')
    g.wait_state('HUB', 1200); g.tick(60)
    while g['wHubSel'] != 0:
        g.press('left'); g.tick(24)
    g.tick(30)
    g.press('a'); g.wait_state('BOOK', 300); g.tick(40); save(g, 'sticker-book')
    g.stop()


if __name__ == '__main__':
    main()
