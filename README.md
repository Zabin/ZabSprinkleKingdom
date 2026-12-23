# Sprinkle Kingdom

A Game Boy Color collection of short mini-games for a 4-year-old: a princess,
her unicorn friend and an ice cream castle. No reading, no losing, a sticker
after every round. The full plan is the "Mini-game collection plan for R" doc.

<!-- screenshots -->
## Screenshots

Made by `python3 tools/screenshots.py` from the current build.

| | | |
|---|---|---|
| <img src="docs/screenshots/title.png" width="160" alt="Title"><br>Title | <img src="docs/screenshots/mirror.png" width="160" alt="Mirror (look picker)"><br>Mirror (look picker) | <img src="docs/screenshots/carousel.png" width="160" alt="Carousel"><br>Carousel |
| <img src="docs/screenshots/bubble.png" width="160" alt="Bubble Wand"><br>Bubble Wand | <img src="docs/screenshots/celebration.png" width="160" alt="Celebration"><br>Celebration | <img src="docs/screenshots/sticker-book.png" width="160" alt="Sticker book"><br>Sticker book |
<!-- /screenshots -->

## Build and test

```
python3 tools/build.py          # SprinkleKingdom.gbc (256 KB, MBC5 + battery save)
pip install pyboy
python3 tests/test_game.py      # headless PyBoy checks
python3 tools/playbot.py        # slow-learner and masher bots: round times
python3 tools/explore.py        # save-state explorer: goes deep, checks every frame
python3 tests/test_replays.py   # replays exact, every rule can break, saved replays
python3 tools/art.py out.png    # every picture on one sheet
python3 tools/screenshots.py    # README pictures (docs/screenshots)
```

No other toolchain: `tools/asm.py` is a small RGBDS-style assembler (from
Bunny Quest) that now knows ROM banks.

## Playtesting

![Places the explorer reached: Bubble Wand at levels 1 to 3, a celebration, the sticker book, the carousel, the mirror and the title](docs/playtest/explore-sheet.png)

*What `tools/explore.py` reached in 15 minutes (about 8 hours of play, Dec 22, 2026).*

**[Explorer and bot report](docs/EXPLORE.md):** the explorer's coverage, slow-learner round times for Bubble Wand and the masher, with a chart. Round times for every game are in the [playtest report](docs/PLAYTEST.md).

- **Explorer:** keeps a save state for each new situation (screen, game,
  level, rounds finished, stickers, how far into the round) and plays on from
  the rarely tried ones, as a toddler or as the slow-learner bot. It reaches
  all three Bubble Wand levels and a fuller sticker book in minutes.
  `--sheet FILE.png` saves a picture like the one above.
- **Checks every frame:** the CPU stays in ROM, VBlank work ends in time, the
  save stays valid, stickers and rounds never go down, a round with plenty of
  presses always ends, and the screen never sits one flat colour. The bots in
  `playbot.py` run the same checks.
- **Replays:** a run that breaks a rule is saved as the buttons of every frame
  from power-on, shrunk, and played back with `python3 tools/explore.py --replay FILE`.
  Keep a found bug's replay in `tests/replays/` and set its `status` to `fixed`
  once it is fixed.
- **New games:** add a line to `PROGRESS` in `tools/explore.py` (the game's
  bank and its progress byte) so the explorer can tell a half-done round apart.

## How to play

- **Carousel:** Left/Right turns it, A climbs on. Each item plays its own jingle.
- **Bubble Wand:** Left/Right walks, A (or B, or holding either) zaps a sparkle up.
  Pop every bubble on the dots at the top.
- **Mirror:** pick hair, skin and dress colours (Up/Down row, Left/Right colour, A done).
- **Sticker book:** the heart moves with the d-pad; A plays a sticker.
- **Anywhere:** hold Start for 2 seconds to go back to the carousel.

## Phase 1 (this version)

Kernel (banking, fades, sound, save, celebration, home meter, idle hint),
title, carousel with two wrapped gifts still to come, look picker, sticker
book, and Bubble Wand. Next: Scoop Stack, Shape Castle, Letter Garden,
Paint the Unicorn and Unicorn Band.
