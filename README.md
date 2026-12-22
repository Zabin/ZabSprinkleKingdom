# Sprinkle Kingdom

A Game Boy Color collection of short mini-games for a 4-year-old: a princess,
her unicorn friend and an ice cream castle. No reading, no losing, a sticker
after every round. The full plan is the "Mini-game collection plan for R" doc.

## Build and test

```
python3 tools/build.py          # SprinkleKingdom.gbc (512 KB, MBC5 + battery save)
pip install pyboy
python3 tests/test_game.py      # headless PyBoy checks
python3 tools/playbot.py        # Monte Carlo playtests: round times for every game (docs/PLAYTEST.md)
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
- **Letter Ice Cream, Cookie Cutter, Magic Shape Box, Unicorn Snacks, Jewel
  Crown, Pattern Parade, More Scoops?:** more pick-a-card games (letters on
  scoops and cones, cutters and dough, holes in a box, apples and dots, jewels
  and dots, who comes next in a row of shapes, which bowl has more).
- **Peekaboo Letters:** four boxes around the letter; press the direction of
  the box with the same letter.
- **Birthday Candles:** A adds candles to match the dots, then A blows them out.
- **Alphabet Parade:** A sends the float on and brings the next letter (a
  third of the alphabet each round, in order).
- **Star Connect:** A sends a spark to the next star; the lines make a picture.
- **Wand Boop:** a sparkle pops out of one of four flowers; press its direction.
- **Dress the Princess / Ice Cream Shop:** Up/Down picks a part, Left/Right
  changes it, A takes a photo (or serves the unicorn). Only A? A surprise spin.
- **Garden Grow:** Left/Right picks a pot, A waters it until it blooms.
- **Unicorn Bath:** any button scrubs; the sponge goes from spot to spot.
- **Dance Party:** press the arrow (or A) the unicorn shows; any press dances.
- **Shape Hunt:** the d-pad hops the magnifying glass round the castle wall,
  A checks a thing; find every shape like the one in the corner.
- **Rainbow Countdown:** A counts 5 to 1, then Up/Down steers the unicorn
  over the rainbow to catch stars.
- **Royal Carriage Ride:** A rings the bell; at each fork Up or Down picks
  who to visit.
- **Letter Trace:** press the way the arrow points to draw each stroke.
- **Name Parade:** R's name with one letter missing; pick the letter that goes
  back (UNICORN until a name is set).
- **Grown-ups' menu:** on the carousel, hold Select and B for 3 seconds.
  Up/Down changes a letter of R's name, Left/Right moves, Start saves.
- **Mirror:** pick hair, skin and dress colours (Up/Down row, Left/Right colour, A done).
- **Sticker book:** the heart moves with the d-pad; A plays a sticker.
- **Anywhere:** hold Start for 2 seconds to go back to the carousel.

## Status

Phase 1: kernel, title, carousel, look picker, sticker book, Bubble Wand.
Phase 2 (in progress): the rest of the catalogue in the plan doc. Batch 1 adds
Scoop Stack, Shape Castle, Letter Garden, Paint the Unicorn and Unicorn Band;
batch 2 the other letter, shape and counting games above; batch 3 the play games; batch 4 Shape Hunt, Rainbow Countdown, Royal
Carriage Ride and Letter Trace; batch 5 the grown-ups' menu and Name Parade.
