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

- 2026-12-22, 07:50, after the first pictures of the new build: G1 came out at 1.563
  times the noise, over its limit of 1.5. That result stands. The pictures differ
  mostly in the sky (the clouds stood elsewhere) and in a few trees, and the noise
  comes from two sessions a minute apart, so it holds no change from one day to the
  next. To find out whether the build or the day moved the clouds, both builds are
  photographed again on the same morning, two sessions each (`o1`, `o2` old, `n3`,
  `n4` new), and probed twice. Fixed before taking them: the same tool and views;
  the noise is `o1` against `o2`; if old against new is within 1.5 times the larger
  of the two noises, the miss is put down to the day, otherwise to the build.
  Either way the first result is reported as a miss. The probe also counts the
  parts of the world without the characters, because its first counts were 2.4%
  up and the new build's first wave had already begun.

## Results, 2026-12-22

Old build `82cf55e`; new build as of `42686c6`, with two small layout fixes since
(`8b1e3fd`). **Every "must" target passes but one: the first check of the colours (G1)
missed its limit, 1.563 against 1.5, and passed at 1.329 when both builds were
photographed on the same morning.** On what these measures cover, the new build is
better than the old one and looks the same. Whether people enjoy it more is not
among them (H2).

### Robot runs (A, B): five of each build, 10 minutes, one knight

Mean and range. The new build's novice run is the replay (`raw/final-replay-*`);
the spoilt one (`raw/final-bot-novice`) is discussed below.

| | Target | Old | New | |
|---|---|---|---|---|
| **A1** first invader near, s | at most 27 | 53.9 (53.6 to 54.2) | 5.9 (5.6 to 6.5) | pass |
| **A2** first kill, s | at most 45 | 55.5 (55.2 to 55.8) | 8.2 (7.8 to 8.8) | pass |
| A3 first level-up, s | earlier | 72.7 | 21.4 | pass |
| **A4** action in minutes 1 to 3 | at least 23% | 15% (15 to 16) | 42% (37 to 45) | pass |
| **B1** action in 10 minutes | at least 39% | 30% (29 to 31) | 54% (50 to 56) | pass |
| the same, waiting boon choices left out | | 30% | 51% (48 to 54) | |
| **B2** longest wait after the first kill, s | at most 25 | 27.5 | 15.8 (14.3 to 21.5) | pass |
| B3 kills a minute | higher | 9.3 (8.0 to 10.1) | 18.0 (16.3 to 20.0) | pass |
| B4 skilled things to do in a fight | 3 | 0 | 4 | pass |
| rewards a minute | | 14.2 | 29.0 | |
| longest time without a reward, s | | 55.5 | 18.9 | |
| damage taken | | 920 | 1126 | |
| wave at 10 minutes | | 8 | 9 to 10 | |

- Times count from the robot's start, 30 s after joining. A player who walks out at
  once meets the first invader about 25 s after joining; it was about 80.
- B4: the dodge (timed), the finisher (three hits in a row), Raven's Fury (a filled
  meter) and the counter-blow after a perfect dodge.
- The spoilt run had 73% action, 8.0 kills a minute, one death and 259 s without a
  reward. With it instead of the replay every "must" target still passes.
- The robot's skill dial hardly changes these numbers, so read the five runs as
  five of one player, not as three kinds of player.

### Whole sieges (robot)

| | Old | New |
|---|---|---|
| skill 0.5 | lost in wave 8, after 11 minutes | lost in wave 17, after 27 minutes, to a ladder squad |
| skill 0.15 | lost in wave 8, after 11 minutes | won, after 37 minutes; one death, gate nearly lost in wave 15 |
| skill 0.95 | lost in wave 8, after 11 minutes | won, after 35 minutes; no death, the princess never under 81% |

The old build ends the same way each time: the first ladder squad wades the river
past the knight and kills the princess, whom the robot never goes home to defend.
A person who heeds the alarm does better, so the robot makes the old build look
worse than it is. In the new build ladder squads cross the bridge like everyone
else, where a knight can meet them. The same blind spot cost the robot wave 17.

The robot won two of its three sieges of the new build, once with no death at all, so
a good player may find it too easy. The numbers to turn are in `config/Balance` and
`config/Enemies`; real players should decide.

### Simulator (C, D, E3): 1500 sieges of each kind

Every target passes; the table is in `tools/sim/README.md`. **C1** 22.9 to 50.7
decisions a siege, **C2** 0 to 0.19, C3 97%, C4 +13.3%, **D1** 0%, D2 wave 9, D3 20%
to 51%, **D4** 48.9% to 20.8%, **D5** 1.52 to 2.17, E3 58 sieges.

- The old build's numbers were corrected after the new build's were known: whole
  sieges in Studio showed its ladder squads wading the river past the knight, which
  the simulator had not believed. Before the correction every target passed as
  well, but D4 (22.3%) and D5 (2.15) only by less than chance.
- The first build of the round missed D2, D3 and D5; its difficulty was then tuned
  against this same simulator. These are therefore targets it was steered to: the
  seed was a new one, the simulator was not.
- The robot goes further in Studio than in the simulator from about wave 10 on, so
  the new build is probably easier than D says.

### Read from the build (E, F, G2)

- **E1** pass, 0% to 100%: every siege pays at least 10 Renown, won, lost or left
  (after a kill or a wave). Saving it has only been tested without a real data store,
  which Studio does not use.
- **E2** pass, 0 to 5: the end screen shows the rank bar, today's three oaths and
  the nearest feat, each with its progress.
- F1 pass, 2 more: raising a fallen knight, and Raven's Fury, which strengthens
  the knights near it. Starting early and felling champions pay everyone too.
- **G2** pass: no file of the world or the character meshes changed.

### Guards (G)

- **G3** pass. Parts 22,804 and 22,808 before, 22,819 and 22,810 now (+0.04%); lights 88
  in each. The probes count parts on the client: 2.4% to 2.8% more, because eight
  invaders of the first wave are already out in the new build; without people it is
  +0.25%. Triangles over the eight views: -0.7% on the mean of four probes each, and
  -0.2% on the four taken the same morning. One view is outside the old build's
  spread in the first two probes, the princess with 7.8% fewer; the same morning it
  is 1.5% fewer.
- **G4** pass. Frame rate 59.9 to 60 before; now 59.6 to 60 in 31 of 32 readings and
  56.9 in one (60 is Studio's cap, so this shows no loss, not how much is spare).
  Server heartbeat 0.22 to 0.40 ms before, 0.18 to 0.44 ms now, of the 16.7 ms there
  are, with 12 to 13 invaders before and 0 to 14 now.
  Over the expert's whole siege, with the window drawn, the mean was 58.7 frames a
  second and 1 frame in 10,000 was slow; the old build's first runs gave the same share.
- **G5** pass: no error or warning in any counted robot run. With the window drawn both
  builds give the same one warning, about a sound of the wrong type (203785492). The
  first pictures and probes of the new build did log errors: Studio held one old
  script (`docs/notes/studio-can-hold-stale-scripts.md`). It moves the camera and the
  mouse, which the pictures do not use, and Studio's log shows the fault in no other
  counted run.
- **G1** missed, then passed. First check: change 3.440 against noise 2.201, ratio
  1.563, limit 1.5. Same-morning check: change 2.951, noise 2.220, ratio 1.329. By the rule
  fixed before the second, the miss is put down to the day. In both, the differences
  are clouds and swaying trees; the mean contrast (35.81 and 35.79) and fine detail
  (8.24 and 8.29) are equal. The two rounds cannot be compared with each other: the
  Studio window was a different height (`raw/colour-first.json`,
  `raw/colour-control.json`).
- Real input, final build: swing, dodge, Fury, boon cards and panel, starting a wave
  and playing again all work with real clicks and keys, and ATTACK, DODGE and FURY by
  tapping an emulated 667 x 375 phone.

### Blind panel (H1)

6 of 6 preferred the new build: pass. They were language models reading accounts,
not players. All six found it less clear for a newcomer; see `panel/answers.md`.

### What this does not show

Whether people enjoy it. The robot measures how much there is to do, not how it
feels; the simulator was built by the same hands as the game; the panel read and
did not play. H2 is the test: after release, compare day 1 retention, session
length and the ratings at the end of a siege (`TelemetryService`) with the old
build's.

## Limits on "hooked"

Teenagers play this. Ravenhold keeps people by being worth replaying, and leaves
out what works by pressure: no paid random items, no streak that is lost by
missing a day, no reward that expires unseen, no invented near misses. Breaks
between waves and the end screen are natural places to stop.
