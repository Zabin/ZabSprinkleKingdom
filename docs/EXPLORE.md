# Sprinkle Kingdom explorer and bot report

Made by `python3 tools/explore_report.py` from the results in `docs/playtest/`. How each tool works is in the README (Playtesting).

## At a glance

- **Rules broken:** 0 (every frame checked by `explore.Checks`)
- **Bot rounds checked:** 3,360 across 28 games (round times in the [playtest report](PLAYTEST.md))
- **Explorer:** 1311 situations, 6.7 hours of play in 15 minutes

## Explorer: where play reached

![Places the explorer reached](playtest/explore-sheet.png)

![Situations found against minutes of play](playtest/coverage.png)

| What | Reached |
|---|---|
| Screens | sticker book, celebration, a game, carousel, mirror, title |
| Games played | 28 of 28 |
| Levels reached | 1, 2 |
| Rounds finished in one save | 10+ |
| Celebrations | 140 |
| Sticker kinds in one save | 10+ |
| Carousel items | 30 |
| Mirror looks tried | 11 |

No rule broke.

Build `8563571e96`. `python3 tools/explore.py --minutes 15 --seed 7 --out /tmp/ex --sheet docs/playtest/explore-sheet.png`, then copy `/tmp/ex/report.json` to `docs/playtest/explore.json`.

Round times for every game, from the bot players at every level, are in the [playtest report](PLAYTEST.md) (`tools/playtest_report.py`).

