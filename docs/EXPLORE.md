# Sprinkle Kingdom explorer and bot report

Made by `python3 tools/explore_report.py` from the results in `docs/playtest/`. How each tool works is in the README (Playtesting).

## At a glance

- **Rules broken:** 0 (every frame checked by `explore.Checks`)
- **Slow-learner rounds:** 27, 23 to 38 s (the goal is 30 to 90 s)
- **Rounds under 30 s:** 19 of 27, at level 1, 2, 3: shorter than the goal
- **Masher:** 20 minutes, 7 of 7 rounds finished, longest 66 s
- **Explorer:** 273 situations, 8.3 hours of play in 15 minutes

## Explorer: where play reached

![Places the explorer reached](playtest/explore-sheet.png)

![Situations found against minutes of play](playtest/coverage.png)

| What | Reached |
|---|---|
| Screens | sticker book, celebration, a game, carousel, mirror, title |
| Bubble Wand levels | 1, 2, 3 |
| Rounds finished in one save | 12+ |
| Celebrations | 15 |
| Sticker kinds in one save | 6+ |
| Carousel items | 5 |
| Mirror looks tried | 60 |

No rule broke.

Build `c040936062`. `python3 tools/explore.py --minutes 15 --seed 7 --out /tmp/ex --sheet docs/playtest/explore-sheet.png`, then copy `/tmp/ex/report.json` to `docs/playtest/explore.json`.

## Slow learners: seconds per round

The bot makes the right move with chance P after a 0.8 to 1.5 s reaction, otherwise presses something at random.

|  | P = 0.5 | P = 0.7 | P = 0.9 |
|---|---|---|---|
| Level 1 | 26 s (23-38) | 23 s (23-24) | 23 s (23-24) |
| Level 2 | 30 s (26-31) | 28 s (26-30) | 26 s (26-26) |
| Level 3 | 35 s (29-38) | 31 s (27-32) | 27 s (27-27) |

`python3 tools/playbot.py --json docs/playtest/bots.json`

Round times for every game, from the bot players at every level, are in the [playtest report](PLAYTEST.md) (`tools/playtest_report.py`).

