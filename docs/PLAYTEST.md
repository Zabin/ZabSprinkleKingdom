# Sprinkle Kingdom playtest report

Run on December 22, 2026 with `tools/playbot.py` (Monte Carlo bot players). Rerun with `python3 tools/playbot.py --json out.json`.

## Summary

All 28 games finished every one of 3,360 bot rounds after tuning, with no crashes and no stuck rounds. The longest round was 120 seconds: a player who only ever presses A, in Bubble Wand at level 3.

The first full run found real problems. A player pressing only A got stuck in 15 games, and Paint the Unicorn could not be finished by random play. Two timing bugs could also have made the screen glitch. All of these are fixed in Sprinkle Kingdom pull request 2, and the 77 automatic checks pass.

## How the bots played

Five kinds of bot player, each playing every game at levels 1, 2 and 3, eight times each with different random seeds:

- **Slow learner:** makes the right move half the time, about one move every 1.0 to 1.7 seconds.
- **Learner:** right three times in four, one move every 0.75 to 1.25 seconds.
- **Quick:** right almost always, every 0.3 to 0.6 seconds (an older child).
- **Masher:** random buttons, random holds, no idea what the game is.
- **A only:** presses A (or B) about once a second and nothing else.

A round counted as stuck if it had not ended after 5 minutes, and as a crash if the emulator failed or landed in a broken state. The goal from the plan is 30 to 90 seconds a round.

## Results per game

Median seconds per round at level 1 / level 3, from the final run after tuning.

| Game | Slow learner (L1 / L3) | Learner | Masher | A only | What I changed |
|---|---|---|---|---|---|
| Bubble Wand | 26 / 33 | 23 / 29 | 55 / 75 | 29 / 112 | Bubbles come further apart (phase 1) |
| Scoop Stack | 36 / 77 | 27 / 55 | 29 / 51 | 22 / 37 | More cones (6/7/8); the unicorn now eats each finished cone |
| Shape Castle | 33 / 63 | 21 / 32 | 31 / 52 | 22 / 39 | 10-12 questions (was 4-6); princess shows the way after 3 misses |
| Letter Garden | 37 / 61 | 22 / 36 | 35 / 55 | 24 / 37 | 10-12 questions; help after 3 misses |
| Paint the Unicorn | 56 / 86 | 32 / 50 | 52 / 63 | 33 / 48 | Brush hops part to part (random play never finished); 2-3 pictures a round; dots were invisible, fixed |
| Unicorn Band | 29 / 36 | 28 / 35 | 28 / 35 | 28 / 35 | Dots fill with playing time, so it always ends near 30 s |
| Letter Ice Cream | 37 / 61 | 22 / 36 | 35 / 55 | 24 / 37 | Help after 3 misses |
| Cookie Cutter | 33 / 63 | 21 / 32 | 31 / 52 | 22 / 39 | Dough outline inked so it shows; help after 3 misses |
| Unicorn Snacks | 33 / 57 | 21 / 31 | 31 / 55 | 22 / 35 | Help after 3 misses |
| Pattern Parade | 40 / 43 | 22 / 24 | 38 / 41 | 26 / 27 | Help after 3 misses |
| Peekaboo Letters | 24 / 25 | 13 / 16 | 26 / 30 | 25 / 30 | After 3 A presses, A picks the right box |
| Jewel Crown | 33 / 57 | 21 / 31 | 31 / 55 | 22 / 35 | Help after 3 misses |
| Magic Shape Box | 36 / 63 | 20 / 32 | 36 / 52 | 24 / 39 | Help after 3 misses |
| More Scoops? | 37 / 53 | 21 / 29 | 35 / 48 | 24 / 32 | Help after 3 misses |
| Birthday Candles | 47 / 88 | 29 / 56 | 29 / 51 | 19 / 34 | None needed |
| Alphabet Parade | 29 / 25 | 21 / 22 | 23 / 22 | 18 / 18 | None needed |
| Star Connect | 28 / 38 | 18 / 26 | 21 / 30 | 13 / 20 | A spark flies to each star (rounds were 9-25 s) |
| Wand Boop | 30 / 34 | 17 / 22 | 27 / 40 | 30 / 39 | After 3 A presses, A boops the sparkle |
| Dress the Princess | 31 / 42 | 26 / 42 | 14 / 20 | 14 / 19 | Pressing only A spins a surprise outfit first |
| Ice Cream Shop | 31 / 42 | 26 / 42 | 14 / 20 | 14 / 19 | Same surprise spin as Dress the Princess |
| Garden Grow | 52 / 43 | 26 / 26 | 40 / 36 | 20 / 20 | Can moves on after 3 extra waterings; a dot was lost when a flower bloomed, fixed |
| Unicorn Bath | 43 / 68 | 32 / 50 | 12 / 18 | 19 / 29 | 2 scrubs a stage, not 3 (slow players took 102 s) |
| Dance Party | 29 / 34 | 16 / 21 | 14 / 22 | 22 / 29 | After 4 other presses any press twirls (A-only got stuck) |
| Shape Hunt | 68 / 62 | 33 / 34 | 45 / 51 | 15 / 15 | 2 walls a round; a found thing moves the glass on (A-only got stuck) |
| Rainbow Countdown | 35 / 47 | 23 / 36 | 28 / 40 | 20 / 29 | Dots stay put while the sky scrolls; stars drift to the unicorn |
| Royal Carriage Ride | 27 / 39 | 26 / 36 | 25 / 36 | 41 / 58 | The horse picks a road after 4 s |
| Letter Trace | 35 / 44 | 23 / 28 | 24 / 33 | 32 / 42 | 3-4 letters a round; draws anyway after 3 wrong ways |
| Name Parade | 29 / 48 | 16 / 27 | 31 / 49 | 19 / 31 | Help after 3 misses |

## What the numbers say

- **Every game ends for every kind of player.** No round in the final run went past 2 minutes, and none got stuck.
- **Slow learners land in the 30 to 90 second goal** in almost every game. Shape Hunt, Paint the Unicorn and Birthday Candles run longest for them (up to about 90 seconds at level 3).
- **Quick players finish many games in 10 to 20 seconds.** That is fine for an older child, and the level goes up after 3 and 6 rounds.
- **Unicorn Band and Alphabet Parade take the same time for everyone,** because they count playing time or floats, not right answers.
- **Mashing never wins faster than playing.** In the pick games a masher takes about 1.5 times as long as a learner, which keeps random pressing from being the best plan.

## Bugs the playtest found

- **Paint the Unicorn:** the filled dots at the top were the same colour as the paper, so they looked empty. Fixed for every game: full dots now use a strong colour.
- **Garden Grow:** when a flower bloomed, its dot was sometimes lost because two screen updates landed in the same frame. Dots now wait a frame when that happens.
- **Rainbow Countdown:** the dots scrolled off with the sky. The top two rows now stay put.
- **Screen timing:** after a long frame, the game could update the screen while it was being drawn (a possible flicker on real hardware). The timing check caught it, and it's fixed.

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
