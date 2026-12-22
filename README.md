# Sprinkle Kingdom

A Game Boy Color collection of short mini-games for a 4-year-old: a princess,
her unicorn friend and an ice cream castle. No reading, no losing, a sticker
after every round. The full plan is the "Mini-game collection plan for R" doc.

## Build and test

```
python3 tools/build.py          # SprinkleKingdom.gbc (512 KB, MBC5 + battery save)
pip install pyboy
python3 tests/test_game.py      # headless PyBoy checks
python3 tools/playbot.py        # Monte Carlo playtests: round times for every game
python3 tools/art.py out.png    # every picture on one sheet
```

No other toolchain: `tools/asm.py` is a small RGBDS-style assembler (from
Bunny Quest) that now knows ROM banks.

## How to play

- **Carousel:** Left/Right turns it, A climbs on. Each item plays its own jingle.
- **Bubble Wand:** Left/Right walks, A (or B, or holding either) zaps a sparkle up.
  Pop every bubble on the dots at the top.
- **Scoop Stack:** A adds a scoop; fill the cone to match the dots on the sign.
- **Shape Castle / Letter Garden:** Left/Right walks the princess under a card,
  A picks the one that matches the card at the top.
- **Paint the Unicorn:** the d-pad hops the brush between parts, A paints
  (again for the next colour).
- **Unicorn Band:** each direction plays an instrument, A makes the unicorn sing.
- **Mirror:** pick hair, skin and dress colours (Up/Down row, Left/Right colour, A done).
- **Sticker book:** the heart moves with the d-pad; A plays a sticker.
- **Anywhere:** hold Start for 2 seconds to go back to the carousel.

## Status

Phase 1: kernel, title, carousel, look picker, sticker book, Bubble Wand.
Phase 2 (in progress): the rest of the catalogue in the plan doc. Batch 1 adds
Scoop Stack, Shape Castle, Letter Garden, Paint the Unicorn and Unicorn Band.
