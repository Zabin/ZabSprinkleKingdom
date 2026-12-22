# Sprinkle Kingdom

A Game Boy Color collection of short mini-games for a 4-year-old: a princess,
her unicorn friend and an ice cream castle. No reading, no losing, a sticker
after every round. The full plan is the "Mini-game collection plan for R" doc.

## Build and test

```
python3 tools/build.py          # SprinkleKingdom.gbc (256 KB, MBC5 + battery save)
pip install pyboy
python3 tests/test_game.py      # headless PyBoy checks
python3 tools/playbot.py        # slow-learner and masher bots: round times
python3 tools/explore.py        # save-state explorer: goes deep, checks every frame
python3 tests/test_replays.py   # replays exact, every rule can break, saved replays
python3 tools/art.py out.png    # every picture on one sheet
```

No other toolchain: `tools/asm.py` is a small RGBDS-style assembler (from
Bunny Quest) that now knows ROM banks.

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
