# Measuring whether Ravenhold got more fun

Baseline: commit `82cf55e`. This file was committed on 2026-12-21, before any
feature of the "fun" round was written and before the baseline runs were read,
so the targets could not be fitted to the results.

## What this can and cannot prove

Fun happens in people. No robot, simulator or reviewer can prove it, so nothing
here says "players will enjoy this 40% more". What can be proven beforehand is
that the game changed in the ways that published research and Roblox's own
documentation tie to enjoyment and return visits, that the change is large
compared with the noise between runs, and that nothing got worse on the way.
The last part (group H) is how real players then settle it.

## Why these measures

| Finding | Source | Measured by |
|---|---|---|
| Users should be having fun within five minutes; long waits and long tutorials lose them. First-play bounce is one of the four strongest Home ranking signals. | Roblox docs: [Engagement](https://create.roblox.com/docs/production/analytics/engagement), [Discovery FAQ](https://create.roblox.com/docs/discovery-faq) | A |
| Competence, autonomy and relatedness each independently predict enjoyment and future play. | Ryan, Rigby & Przybylski 2006, [doi:10.1007/s11031-006-9051-8](https://doi.org/10.1007/s11031-006-9051-8) | B, C, F |
| In an action RPG (n = 1,699) curiosity was the strongest predictor of enjoyment and the only one of voluntary playtime. Feedback that depends on success raised every motive; merely louder feedback lowered them. | Kao et al., CHI 2024, [abstract](https://spiral.imperial.ac.uk/entities/publication/253c32f5-d124-4a23-88b5-9aaaf114608d) | B, C |
| Hit stop, sound coherence and camera control matter most to impact feel. | Lin et al. 2022, [arXiv:2208.06155](https://arxiv.org/abs/2208.06155) | B |
| Players who quit a level without passing it do so more on harder levels (168 levels, 95,266 players, Spearman −0.59), though difficulty alone explains little of all quitting (−0.14). In a randomised trial (329,999 players) an easier game raised engagement by about 20% and also retention. Both are mobile puzzle games. | Roohi et al. 2020, [arXiv:2008.12937](https://arxiv.org/abs/2008.12937); [Ascarza, Netzer & Runge 2023](https://business.columbia.edu/sites/default/files-efs/citation_file_upload/ascarza_netzer_runge_2023-12-04.pdf) | D |
| Day 7 retention rests on progression: short, middle and long-term goals. Social mechanics support day 30. | Roblox docs: [Retention](https://create.roblox.com/docs/production/analytics/retention), [Quest design](https://create.roblox.com/docs/production/game-design/introduction-to-quest-design) | E, F |

## Instruments

- **Bot**: `tools/playtest-bot.luau`, one script that plays both builds in Studio
  for 10 minutes. Three runs at skill 0.5, one at 0.15, one at 0.95.
- **Simulator**: `tools/sim/`, a headless model of a siege that uses the game's
  own config and rules, 500 seeded runs per kind of player, on both builds. It
  is calibrated against the baseline bot runs before it is used.
- **Graphics probe**: `tools/graphics-probe.luau`, eight fixed views as colour
  grids plus scene counts. Two baseline sessions give the noise floor.
- **Screenshots**: the same eight views through Studio's `screen_capture`,
  compared by `tools/compare-graphics.py`.
- **Blind panel**: reviewers who see the two builds as X and Y in random order.

## Targets, fixed in advance

"Must" targets decide the verdict: the new build is called better only if every
must target passes and no guard fails. The others are reported either way.

### A. First session (bot)

| # | Measure | Target | Must |
|---|---|---|---|
| A1 | Seconds from the bot's start to the first invader within 40 studs | at most half the baseline | yes |
| A2 | Seconds to the first kill | at most 45 | yes |
| A3 | Seconds to the first level-up | earlier than the baseline | |
| A4 | Share of the first 3 minutes with an invader near or a choice open | at least 1.5 times the baseline | yes |

### B. Moment to moment (bot)

| # | Measure | Target | Must |
|---|---|---|---|
| B1 | Share of 10 minutes with an invader near or a choice open | at least 1.3 times the baseline | yes |
| B2 | Longest stretch with neither | at most 25 s after the first fight | yes |
| B3 | Kills a minute | higher than the baseline | |
| B4 | Things a knight can do in a fight besides move, swing and shoot | 0 to at least 3, each with a skill condition | |

### C. Choice and variety (simulator)

| # | Measure | Target | Must |
|---|---|---|---|
| C1 | Real decisions a run (two or more options open to the knight) | at least 1.5 times the baseline | yes |
| C2 | Difference between the wave line-ups of two runs (0 = identical) | from 0 to at least 0.15 | yes |
| C3 | Distinct boon builds in 500 runs, as entropy | at least 80% of the maximum | |
| C4 | No must-pick: the best boon's effect on waves reached | at most +20% over the average boon | |

### D. Challenge (simulator)

| # | Measure | Target | Must |
|---|---|---|---|
| D1 | Newcomers who lose in waves 1 or 2 | at most 5% | yes |
| D2 | Median wave a newcomer reaches | 4 to 9 | |
| D3 | Experts who win | 25% to 70% | |
| D4 | Worst share of average players lost to any one wave | at most 35%, and no worse than the baseline | yes |
| D5 | Skill pays: waves reached by experts over newcomers | higher than the baseline | yes |

### E. Reasons to come back (read from the build)

| # | Measure | Target | Must |
|---|---|---|---|
| E1 | Lost runs that still leave lasting progress | 0% to 100% | yes |
| E2 | Goals with visible progress at the end of a run | at least 3 (this session, today, long term) | yes |
| E3 | Runs an average player needs to unlock everything | 25 to 100 | |

### F. Playing together (read from the build)

| # | Measure | Target | Must |
|---|---|---|---|
| F1 | Actions that directly help another knight | at least 2 more than the baseline | |

### G. Guards: nothing gets worse

| # | Measure | Target | Must |
|---|---|---|---|
| G1 | Colour difference of the eight views against the baseline | within 1.5 times the baseline's own noise | yes |
| G2 | Files under `src/server/world/` and character mesh modules changed | none | yes |
| G3 | Parts, lights and triangles in the scene | within 2% of the baseline | yes |
| G4 | Client frame rate and server heartbeat during a wave | within 10% of the baseline | yes |
| G5 | New errors or warnings in the console | none | yes |

### H. Blind panel, and real players

| # | Measure | Target | Must |
|---|---|---|---|
| H1 | Blind reviewers who prefer the new build | at least 5 of 6 | |
| H2 | After release: day 1 retention, session length, and the one-tap rating at the end of a run | up on the baseline | the real test |

## Changes to the method after it was fixed

- 2026-12-21, before any result of the new build existed: Studio refuses to let
  a script read its own capture, so G1's colour grids come from `screen_capture`
  screenshots of the same eight views instead of the graphics probe. The noise
  floor comes from three baseline sessions, not two. The target is unchanged.

- 2026-12-21: the row on difficulty in "Why these measures" was corrected after
  reading both papers in full; it had claimed too much. No target rested on the
  numbers.

- 2026-12-22, after reading the baseline and before any new result: the first set
  of baseline screenshots was taken 74 s later than the other two, so only the
  second and third set the noise (a stricter bar for G1), and the new build is
  photographed at the same moment, 29 s after the client starts.
- Same day: triangle counts differ by up to 5% between two sessions of the same
  baseline, so 2% cannot be told from chance. G3 keeps 2% for parts and lights
  and asks triangles to stay within the baseline's own spread.
- Same day: the bot also reports `fightShare` (an invader near, a waiting boon
  choice not counted) and the longest wait after the first kill, so that A4 and
  B1 cannot be met by leaving a choice open.
- 2026-12-22, after a trial run of the new build (`raw/trial-bot-1`, which counts
  for nothing): the bot was changed, so the baseline is run again with the same
  bot and both builds are compared on those runs only. The first bot stood still
  for up to 165 s, once in the river, and it tried to dodge on every tick of
  a windup, which made it dodge far more often than its skill says. Now it
  decides once for each blow, stays off the bank, climbs out of the river, and
  logs where it stands every 10 s. It also walks from Heartbeat, because the
  computer's screen was locked during these runs and Studio does not draw then;
  for the same reason they give no frame rate, and G1 and G4 wait for a drawn
  window.

- 2026-12-22, after the final build's five runs: its novice run is spoilt. Two of
  the robot's own rules at the gate tower undid each other, so for 250 s it
  walked back and forth 21 studs from the last two archers while they broke the
  gate. That line of code is changed, and the run is played again; both are
  kept, and the first one is shown too. No other run of either build was ever in
  that spot with an invader at the gate, so none of them is played again.

## Limits on "hooked"

Teenagers play this. Ravenhold keeps people by being worth replaying, and leaves
out what works by pressure: no paid random items, no streak that is lost by
missing a day, no reward that expires unseen, no invented near misses. Breaks
between waves and the end screen are natural places to stop.
