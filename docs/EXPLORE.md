# Sprinkle Kingdom explorer report

Made by `python3 tools/explore_report.py` from `docs/playtest/explore.json`. How the explorer works is in the README (Playtesting). Round times for every game, from the bot players at every level, are in the [playtest report](PLAYTEST.md).

## At a glance

- **Rules broken:** 1 (every frame checked by `explore.Checks`)
- **Explorer:** 2400 situations, 18.4 hours of play in 30 minutes
- **Games reached:** 28 of 28
- **Celebrations:** 205 situations right after a round

## Where play reached

![Places the explorer reached](playtest/explore-sheet.png)

![Situations found against minutes of play](playtest/coverage.png)

| What | Reached |
|---|---|
| Screens | sticker book, celebration, a game, carousel, mirror, title |
| Levels | 1, 2, 3 |
| Rounds finished in one save | 40+ |
| Sticker kinds in one save | 8+ |
| Carousel items | 30 |
| Mirror looks tried | 9 |

## Each game

| Game | Levels reached | Situations | Celebrations |
|---|---|---|---|
| Alphabet Parade | 1, 2, 3 | 57 | 11 |
| Birthday Candles | 1, 2, 3 | 61 | 10 |
| Bubble Wand | 1, 3 | 81 | 5 |
| Cookie Cutter | 1, 3 | 20 | 4 |
| Dance Party | 1, 2, 3 | 76 | 7 |
| Dress the Princess | 1, 3 | 107 | 20 |
| Garden Grow | 1, 2, 3 | 143 | 8 |
| Ice Cream Shop | 1, 2, 3 | 112 | 18 |
| Jewel Crown | 1, 2, 3 | 20 | 1 |
| Letter Garden | 1, 2 | 15 | 0 |
| Letter Ice Cream | 1, 2 | 23 | 6 |
| Letter Trace | 1, 2, 3 | 97 | 15 |
| Magic Shape Box | 1, 2 | 25 | 8 |
| More Scoops? | 1, 2, 3 | 20 | 0 |
| Name Parade | 1, 2, 3 | 53 | 6 |
| Paint the Unicorn | 1, 3 | 106 | 8 |
| Pattern Parade | 1, 3 | 19 | 2 |
| Peekaboo Letters | 1, 2, 3 | 15 | 0 |
| Rainbow Countdown | 1, 2, 3 | 84 | 11 |
| Royal Carriage Ride | 1, 2, 3 | 95 | 3 |
| Scoop Stack | 1, 2 | 57 | 12 |
| Shape Castle | 1, 2 | 23 | 5 |
| Shape Hunt | 2, 3 | 68 | 3 |
| Star Connect | 1, 2 | 65 | 9 |
| Unicorn Band | 1, 2 | 148 | 8 |
| Unicorn Bath | 1, 2, 3 | 115 | 23 |
| Unicorn Snacks | 1, 2, 3 | 17 | 0 |
| Wand Boop | 1, 2 | 23 | 2 |

Rules broken (replays in `tests/replays/`):
- `vblank-overrun` at frame 3123: Magic Shape Box, holding Start to go home: VBlank work ended on line 16

Build `ce14a61aea`. `python3 tools/explore.py --minutes 30 --seed 7 --out /tmp/ex --sheet docs/playtest/explore-sheet.png`, then copy `/tmp/ex/report.json` to `docs/playtest/explore.json`.

