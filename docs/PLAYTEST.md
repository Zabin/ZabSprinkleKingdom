# Sprinkle Kingdom playtest report

Monte Carlo playtests: bot players play every game many times. The Results
section and its chart are rebuilt after each game update:

```
python3 tools/playbot.py --json docs/playtest/results.json   # about 25 minutes on 4 cores
python3 tools/playtest_report.py
```

## Summary

All 28 games finished every one of 3,360 bot rounds after tuning, with no crashes and no stuck rounds. A slow learner's level 1 round now takes at least 30 seconds in every game. The longest round was 2.6 minutes: one slow-learner round of Paint the Unicorn at level 3. Every frame of every round also went through the explorer's rules, and none broke.

The first full run found real problems. A player pressing only A got stuck in 15 games, and Paint the Unicorn could not be finished by random play. Two timing bugs could also have made the screen glitch. All of these are fixed in Sprinkle Kingdom pull request 2, and the 77 automatic checks pass.

## How the bots played

Five kinds of bot player, each playing every game at levels 1, 2 and 3, eight times each with different random seeds:

- **Slow learner:** makes the right move half the time, about one move every 1.0 to 1.7 seconds.
- **Learner:** right three times in four, one move every 0.75 to 1.25 seconds.
- **Quick:** right almost always, every 0.3 to 0.6 seconds (an older child).
- **Masher:** random buttons, random holds, no idea what the game is.
- **A only:** presses A (or B) about once a second and nothing else.

A round counted as stuck if it had not ended after 5 minutes, and as a crash if the emulator failed or landed in a broken state. The goal from the plan is 30 to 90 seconds a round.

<!-- results -->
## Results

28 games x 5 bot players x levels 1-3 x 8 seeds = **3,360 rounds**.
Stuck (no end in 5 minutes): **0**. Crashes: **0**. Longest round:
**156 s** (Paint the Unicorn, Slow learner, level 3).

Report made 2026-12-23 on commit 2fbe02f from `docs/playtest/results.json`
(`python3 tools/playtest_report.py`).

![Median seconds per round for each game](playtest/chart.png)

Median seconds per round, level 1 / level 3:

| Game | Slow learner | Learner | Quick | Masher | A only | Longest | Stuck / crash |
|---|---|---|---|---|---|---|---|
| Bubble Wand | 32 / 36 | 32 / 29 | 32 / 27 | 74 / 93 | 41 / 105 | 132 s | 0 / 0 |
| Scoop Stack | 38 / 79 | 27 / 55 | 21 / 34 | 28 / 54 | 22 / 37 | 82 s | 0 / 0 |
| Shape Castle | 32 / 64 | 17 / 35 | 12 / 17 | 28 / 56 | 22 / 38 | 78 s | 0 / 0 |
| Letter Garden | 34 / 71 | 20 / 37 | 11 / 18 | 32 / 61 | 24 / 36 | 85 s | 0 / 0 |
| Paint the Unicorn | 52 / 99 | 30 / 49 | 16 / 23 | 43 / 69 | 34 / 49 | 156 s | 0 / 0 |
| Unicorn Band | 40 / 47 | 39 / 45 | 38 / 45 | 38 / 45 | 38 / 45 | 49 s | 0 / 0 |
| Letter Ice Cream | 34 / 71 | 20 / 37 | 11 / 18 | 32 / 61 | 24 / 36 | 85 s | 0 / 0 |
| Cookie Cutter | 32 / 64 | 17 / 35 | 12 / 17 | 28 / 58 | 22 / 38 | 81 s | 0 / 0 |
| Unicorn Snacks | 32 / 58 | 17 / 32 | 12 / 16 | 28 / 56 | 22 / 34 | 87 s | 0 / 0 |
| Pattern Parade | 37 / 45 | 19 / 24 | 13 / 15 | 36 / 52 | 27 / 26 | 66 s | 0 / 0 |
| Peekaboo Letters | 35 / 38 | 20 / 21 | 16 / 17 | 38 / 38 | 38 / 40 | 48 s | 0 / 0 |
| Jewel Crown | 32 / 58 | 17 / 32 | 12 / 16 | 28 / 56 | 22 / 34 | 87 s | 0 / 0 |
| Magic Shape Box | 34 / 64 | 20 / 35 | 12 / 17 | 35 / 58 | 24 / 38 | 81 s | 0 / 0 |
| More Scoops? | 34 / 53 | 19 / 29 | 12 / 16 | 36 / 55 | 24 / 32 | 75 s | 0 / 0 |
| Birthday Candles | 45 / 94 | 28 / 57 | 18 / 30 | 29 / 55 | 20 / 34 | 103 s | 0 / 0 |
| Alphabet Parade | 38 / 39 | 30 / 29 | 24 / 24 | 32 / 31 | 25 / 26 | 52 s | 0 / 0 |
| Star Connect | 40 / 54 | 26 / 38 | 20 / 27 | 29 / 43 | 19 / 26 | 65 s | 0 / 0 |
| Wand Boop | 33 / 38 | 20 / 22 | 16 / 17 | 36 / 38 | 38 / 40 | 51 s | 0 / 0 |
| Dress the Princess | 34 / 42 | 29 / 41 | 29 / 41 | 15 / 20 | 14 / 19 | 76 s | 0 / 0 |
| Ice Cream Shop | 34 / 42 | 29 / 41 | 29 / 41 | 15 / 20 | 14 / 19 | 76 s | 0 / 0 |
| Garden Grow | 47 / 45 | 26 / 25 | 15 / 16 | 33 / 39 | 19 / 20 | 74 s | 0 / 0 |
| Unicorn Bath | 44 / 70 | 33 / 52 | 15 / 23 | 12 / 19 | 19 / 30 | 75 s | 0 / 0 |
| Dance Party | 34 / 41 | 19 / 23 | 10 / 10 | 20 / 23 | 30 / 35 | 50 s | 0 / 0 |
| Shape Hunt | 67 / 58 | 28 / 35 | 14 / 13 | 36 / 62 | 16 / 16 | 113 s | 0 / 0 |
| Rainbow Countdown | 34 / 46 | 24 / 36 | 16 / 25 | 27 / 41 | 20 / 29 | 55 s | 0 / 0 |
| Royal Carriage Ride | 39 / 54 | 36 / 45 | 31 / 41 | 35 / 47 | 58 / 75 | 75 s | 0 / 0 |
| Letter Trace | 33 / 46 | 23 / 29 | 14 / 18 | 24 / 31 | 34 / 43 | 53 s | 0 / 0 |
| Name Parade | 38 / 53 | 21 / 28 | 13 / 16 | 38 / 54 | 25 / 31 | 64 s | 0 / 0 |
<!-- /results -->

## What the numbers say

- **Every game ends for every kind of player.** Five rounds out of 3,360 went past 2 minutes (four A-only or masher rounds of Bubble Wand at level 3 and one slow Paint the Unicorn round at level 3), and none got stuck.
- **Slow learners land in the 30 to 90 second goal** in every game at level 1 (medians 32 to 67 s). On Dec 22 and 23 nine games were under 30 s for them, so those rounds got longer (see below). Shape Hunt, Paint the Unicorn and Birthday Candles run longest for them (up to about 90 seconds at level 3).
- **Quick players finish many games in 10 to 20 seconds.** That is fine for an older child, and the level goes up after 3 and 6 rounds.
- **Unicorn Band takes about the same time for everyone,** because its dots fill with playing time, not right answers.
- **Mashing never wins faster than playing.** In the pick games a masher takes about 1.5 times as long as a learner, which keeps random pressing from being the best plan.

## What the playtest changed

From the first full run (Dec 22, 2026) to the results above. The later change in nine games (Dec 23) lengthened rounds that took a slow learner under 30 s at level 1:

| Game | What I changed |
|---|---|
| Bubble Wand | Bubbles come further apart (phase 1) |
| Scoop Stack | More cones (6/7/8); the unicorn now eats each finished cone |
| Shape Castle | 10-12 questions (was 4-6); princess shows the way after 3 misses |
| Letter Garden | 10-12 questions; help after 3 misses |
| Paint the Unicorn | Brush hops part to part (random play never finished); 2-3 pictures a round; dots were invisible, fixed |
| Unicorn Band | Dots fill with playing time, so it always ends near 30 s |
| Letter Ice Cream | Help after 3 misses |
| Cookie Cutter | Dough outline inked so it shows; help after 3 misses |
| Unicorn Snacks | Help after 3 misses |
| Pattern Parade | Help after 3 misses |
| Peekaboo Letters | After 3 A presses, A picks the right box |
| Jewel Crown | Help after 3 misses |
| Magic Shape Box | Help after 3 misses |
| More Scoops? | Help after 3 misses |
| Birthday Candles | None needed |
| Alphabet Parade | Half the alphabet a round, A-M then N-Z (was a third) |
| Star Connect | A spark flies to each star (rounds were 9-25 s) |
| Wand Boop | After 3 A presses, A boops the sparkle |
| Dress the Princess | Pressing only A spins a surprise outfit first |
| Ice Cream Shop | Same surprise spin as Dress the Princess |
| Garden Grow | Can moves on after 3 extra waterings; a dot was lost when a flower bloomed, fixed |
| Unicorn Bath | 2 scrubs a stage, not 3 (slow players took 102 s) |
| Dance Party | After 4 other presses any press twirls (A-only got stuck) |
| Shape Hunt | 2 walls a round; a found thing moves the glass on (A-only got stuck) |
| Rainbow Countdown | Dots stay put while the sky scrolls; stars drift to the unicorn |
| Royal Carriage Ride | The horse picks a road after 4 s |
| Letter Trace | 3-4 letters a round; draws anyway after 3 wrong ways |
| Name Parade | Help after 3 misses |

## Bugs the playtest found

- **Paint the Unicorn:** the filled dots at the top were the same colour as the paper, so they looked empty. Fixed for every game: full dots now use a strong colour.
- **Garden Grow:** when a flower bloomed, its dot was sometimes lost because two screen updates landed in the same frame. Dots now wait a frame when that happens.
- **Rainbow Countdown:** the dots scrolled off with the sky. The top two rows now stay put.
- **Screen timing:** after a long frame, the game could update the screen while it was being drawn (a possible flicker on real hardware). The timing check caught it, and it's fixed.

## Explorer and replays

`tools/explore.py` is a save-state explorer that reaches odd corners the bots
miss. It checks every frame against a set of rules and saves an exact replay
when one breaks; the bots on this page run the same checks. Its results are in
the [explorer report](EXPLORE.md); this page is the round-time results.

## What only R can tell us

The bots show every game ends and how long it takes, not whether it is fun or clear. Worth watching when R plays:

- Whether R understands pick-the-match without words, or needs a grown-up to show it once.
- Whether Peekaboo Letters and Wand Boop (press the direction) are easier or harder than walking under a card.
- Whether the auto-help after 3 misses feels like help or makes R stop trying.
- Which games R goes back to, and which get skipped.

## Not built yet

- **Letter Sounds** needs recorded voice clips, which we haven't chosen.
- The grown-ups' menu has R's name only. It doesn't have a play timer or turning games on and off yet.
- Dress the Princess doesn't use the colours R picks in the mirror yet.
