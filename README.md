# Sprinkle Kingdom

A Game Boy Color collection of 28 short mini-games for a 4-year-old: a
princess, her unicorn friend and an ice cream castle. No reading, no losing,
a sticker after every round, and letters, shapes and counting along the way.

**Version 1.0.** Download `SprinkleKingdom.gbc` from the
[latest release](../../releases/latest) and play it on a Game Boy Color flash
cartridge or any Game Boy Color emulator. On an original Game Boy it shows a
screen asking for a Game Boy Color.

![A minute of play: the title, the mirror, the carousel and a round of Scoop Stack](docs/screenshots/demo.gif)

## What's in it

- **Letters (6):** Letter Garden, Letter Ice Cream, Peekaboo Letters,
  Alphabet Parade, Letter Trace, Name Parade.
- **Shapes (5):** Shape Castle, Cookie Cutter, Magic Shape Box, Pattern
  Parade, Shape Hunt.
- **Counting (6):** Scoop Stack, Unicorn Snacks, Jewel Crown, More Scoops?,
  Birthday Candles, Rainbow Countdown.
- **Play (11):** Bubble Wand, Paint the Unicorn, Unicorn Band, Star Connect,
  Wand Boop, Dress the Princess, Ice Cream Shop, Garden Grow, Unicorn Bath,
  Dance Party, Royal Carriage Ride.
- **Around them:** the carousel to pick a game, the mirror to choose how the
  princess looks, a sticker book with a page per game, and a grown-ups' menu
  for your child's name (used by Name Parade). Progress saves on the cartridge.
- **Made for small hands:** every round ends in a celebration, a game gives a
  gentle hint after 15 seconds idle, picking games show the answer after 3
  misses, and each game steps up to level 2 and 3 after 3 and 6 rounds.

<!-- screenshots -->
## Screenshots

Made by `python3 tools/screenshots.py` from the current build.

### Menus

| | | | |
|---|---|---|---|
| <img src="docs/screenshots/title.png" width="160" alt="Title"><br>Title | <img src="docs/screenshots/mirror.png" width="160" alt="Mirror (look picker)"><br>Mirror (look picker) | <img src="docs/screenshots/carousel.png" width="160" alt="Carousel"><br>Carousel | <img src="docs/screenshots/celebration.png" width="160" alt="Celebration"><br>Celebration |
| <img src="docs/screenshots/sticker-book.png" width="160" alt="Sticker book"><br>Sticker book | <img src="docs/screenshots/grownups-menu.png" width="160" alt="Grown-ups' menu"><br>Grown-ups' menu | | |

### Games (28)

| | | | |
|---|---|---|---|
| <img src="docs/screenshots/bubble.png" width="160" alt="Bubble Wand"><br>Bubble Wand | <img src="docs/screenshots/scoops.png" width="160" alt="Scoop Stack"><br>Scoop Stack | <img src="docs/screenshots/shapes.png" width="160" alt="Shape Castle"><br>Shape Castle | <img src="docs/screenshots/letters.png" width="160" alt="Letter Garden"><br>Letter Garden |
| <img src="docs/screenshots/paint.png" width="160" alt="Paint the Unicorn"><br>Paint the Unicorn | <img src="docs/screenshots/band.png" width="160" alt="Unicorn Band"><br>Unicorn Band | <img src="docs/screenshots/letterscoop.png" width="160" alt="Letter Ice Cream"><br>Letter Ice Cream | <img src="docs/screenshots/cookies.png" width="160" alt="Cookie Cutter"><br>Cookie Cutter |
| <img src="docs/screenshots/snacks.png" width="160" alt="Unicorn Snacks"><br>Unicorn Snacks | <img src="docs/screenshots/pattern.png" width="160" alt="Pattern Parade"><br>Pattern Parade | <img src="docs/screenshots/peekaboo.png" width="160" alt="Peekaboo Letters"><br>Peekaboo Letters | <img src="docs/screenshots/crown.png" width="160" alt="Jewel Crown"><br>Jewel Crown |
| <img src="docs/screenshots/magicbox.png" width="160" alt="Magic Shape Box"><br>Magic Shape Box | <img src="docs/screenshots/morescoops.png" width="160" alt="More Scoops?"><br>More Scoops? | <img src="docs/screenshots/candles.png" width="160" alt="Birthday Candles"><br>Birthday Candles | <img src="docs/screenshots/parade.png" width="160" alt="Alphabet Parade"><br>Alphabet Parade |
| <img src="docs/screenshots/stars.png" width="160" alt="Star Connect"><br>Star Connect | <img src="docs/screenshots/boop.png" width="160" alt="Wand Boop"><br>Wand Boop | <img src="docs/screenshots/dress.png" width="160" alt="Dress the Princess"><br>Dress the Princess | <img src="docs/screenshots/shop.png" width="160" alt="Ice Cream Shop"><br>Ice Cream Shop |
| <img src="docs/screenshots/garden.png" width="160" alt="Garden Grow"><br>Garden Grow | <img src="docs/screenshots/bath.png" width="160" alt="Unicorn Bath"><br>Unicorn Bath | <img src="docs/screenshots/dance.png" width="160" alt="Dance Party"><br>Dance Party | <img src="docs/screenshots/hunt.png" width="160" alt="Shape Hunt"><br>Shape Hunt |
| <img src="docs/screenshots/rainbow.png" width="160" alt="Rainbow Countdown"><br>Rainbow Countdown | <img src="docs/screenshots/carriage.png" width="160" alt="Royal Carriage Ride"><br>Royal Carriage Ride | <img src="docs/screenshots/trace.png" width="160" alt="Letter Trace"><br>Letter Trace | <img src="docs/screenshots/names.png" width="160" alt="Name Parade"><br>Name Parade |
<!-- /screenshots -->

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
- **Alphabet Parade:** A sends the float on and brings the next letter (half
  the alphabet each round, in order).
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

## Playtest results

Every game is played thousands of times by bot players (slow learner,
learner, quick, masher, A only) at levels 1-3, with every frame checked
against rules that must always hold. The [playtest report](docs/PLAYTEST.md)
has round times for each game, stuck and crash counts, and what the playtests
changed. The [explorer report](docs/EXPLORE.md) shows how deep the save-state
explorer got.

[![Median seconds per round for each game](docs/playtest/chart.png)](docs/PLAYTEST.md)

![Places the explorer reached](docs/playtest/explore-sheet.png)

- **Explorer:** keeps a save state for each new situation (screen, game,
  level, rounds finished, stickers, how far into the round) and plays on from
  the rarely tried ones, as a toddler or as a bot player using each game's
  own bot. It reaches later levels and a fuller sticker book in minutes.
  `--sheet FILE.png` saves a picture like the one above.
- **Checks every frame:** the CPU stays in ROM, VBlank work ends in time, the
  save stays valid, stickers and rounds never go down, a round with plenty of
  presses always ends, and the screen never sits one flat colour. The bots in
  `playbot.py` run the same checks.
- **Replays:** a run that breaks a rule is saved as the buttons of every frame
  from power-on, shrunk, and played back with `python3 tools/explore.py --replay FILE`.
  Keep a found bug's replay in `tests/replays/` and set its `status` to `fixed`
  once it is fixed.
- **New games:** a game that fills the kernel's dots needs nothing more; one
  that keeps its own count goes in `PROGRESS` in `tools/explore.py`.

## Build and test

```
python3 tools/build.py          # SprinkleKingdom.gbc (512 KB, MBC5 + battery save)
pip install pyboy
python3 tests/test_game.py      # headless PyBoy checks
python3 tools/playbot.py --json docs/playtest/results.json   # Monte Carlo playtests
python3 tools/playtest_report.py   # rebuilds docs/PLAYTEST.md and its chart
python3 tools/explore.py        # save-state explorer: goes deep, checks every frame
python3 tests/test_replays.py   # replays exact, every rule can break, saved replays
python3 tools/screenshots.py    # README pictures (docs/screenshots)
python3 tools/art.py out.png    # every picture on one sheet
```

No other toolchain: `tools/asm.py` is a small RGBDS-style assembler (from
Bunny Quest) that now knows ROM banks.

## Not in 1.0

- **Letter Sounds:** needs recorded voice clips, still to be chosen.
- **Grown-ups' menu:** has the name only; a play timer and turning games on
  and off are still to come.
- **Dress the Princess:** doesn't use the colours picked in the mirror yet.

The plan behind it is the "Mini-game collection plan for R" doc. Changes by
version are on the [releases page](../../releases).
