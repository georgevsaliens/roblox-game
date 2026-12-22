# The siege simulator

Plays whole sieges without Roblox, hundreds of times, to measure groups C, D and
E3 of `docs/measurements/README.md` on any commit. It loads that commit's own
config and pure rules, reads the numbers at the top of its services, and models
the rest: invaders, knights, soldiers, defences, gate, princess and shop, on the
ground plane in steps of 0.1 s.

**Trust the comparison between two builds more than any number by itself.** How
bodies meet was fitted to Studio; how good players are was not (see Calibration).

## Use

`S` stands for `games/ravenhold/tools/sim`, `<game>` for any checkout's
`games/ravenhold`. For an old commit, unpack a copy first:
`mkdir -p .cache/base && git archive 82cf55e games/ravenhold | tar -x -C .cache/base`.

```sh
lune run S/run.luau <game> [runs] [seed] [out.json] [settings]  # tables and JSON; 500 runs a kind: 1 to 3 minutes
lune run S/compare.luau baseline.json new.json                  # every target: pass or miss
lune run S/run.luau sweep <game> <runs> <seed> <settings> ...   # one row for each argument
lune run S/checks.luau <game>                                   # is the simulator itself sane?
lune run S/calibrate.luau <baseline game> [runs] [fit]          # against the Studio recordings
lune run S/whole.luau <game> [runs]                             # the robot, through whole sieges
lune run S/trace.luau <game> <kind or bot> <seed> [knights]     # one siege, told
```

Settings are `Name=number`, joined by commas: `Balance.ENEMY_HEALTH_PER_WAVE=0.1`,
`Enemies.raider.damage=10`, `EnemyService.DOUBLE_TIME=2`, or a local number of a
rules module such as `Waves.DAMAGE_PER_WAVE=0.03`. They change a copy in
`.cache/sim`, never the game. The same seed gives the same output.

A feature is there when its module is: `logic/Combo` (finishers, dodge, Valour,
Fury, streaks), `Boons`, `Omens`, `Champions`, `Renown`, `Oaths`.

## What is measured

- **Wave reached**: the wave being fought when the princess falls; a win is 20.
- **Decision (C1)**: a purchase, build or repair, or a drafted boon, made while
  at least two different things were open (affordable and unlocked, or offered).
  Things in one shop count once each, and one kind of defence once, not once per
  pad. Voting, dodging and choosing whom to fight do not count. It is counted the
  same on every build. Two stricter forms are printed with it: a whole visit to
  the shop as one decision, and decisions per 10 minutes.
- **Line-up difference (C2)**: each wave is a bag of invaders (kind, side, route,
  champion's trait) and its omen as one entry more. The distance is 1 - shared /
  larger, averaged over the 20 waves and 400 pairs of sieges. An omen that only
  changes speed or pay counts as a single entry, so this is a low estimate.
- **Evenness of builds (C3)**: entropy of the boons picked in 500 sieges as a
  share of the maximum, every boon open. Entropy over whole builds is printed too
  but says little: with a dozen drafts nearly every build is unique.
- **Best boon (C4)**: a randomised experiment. For each boon, average players take
  it every time until it is at its most stacks and draft at random otherwise. C4
  compares the best one's mean wave with the mean over all boons. The best of 24
  is partly the luckiest, so a split-sample figure is printed beside it. When
  nearly everyone wins, every boon looks the same: C4 means something only when
  average players often lose. Split Shaft does nothing without a bow.
- **D1 to D5**: solo knights at rank 1. D5 is the ratio of mean waves.
- **Unlocking everything (E3)**: 300 players followed siege by siege, drawing
  from the simulated ones, with Renown, feats and daily oaths paid by the game's
  own rules, 3 sieges a day, no friends, no rescues. "Everything" is read as
  every boon; the last title is printed beside it. They play every siege to its
  end and never improve. Leaving early would make it take longer.

Brackets hold 95% bootstrap intervals. They cover chance only, not wrong assumptions.

## Calibration

`Siege.FIT` holds five numbers about how bodies meet that no config says (how far
a shove carries, how many foes in an arc are really struck, and so on). They were
fitted to the five bot recordings of the baseline in `docs/measurements/raw`, and
to nothing else. After the fit, at skill 0.5 (3 Studio runs, 40 simulated):

| | Studio | Simulated |
|---|---|---|
| Wave at 600 s | 8, 8, 8 | 8 |
| Swings | 242, 252, 244 | 247 |
| Damage dealt | 8671, 8917, 8243 | 8617 |
| Kills; assists | 100 to 103; 33 to 36 | 106; 39 |
| Damage taken | 1100, 1213, 1166 | 1170 |
| Length of waves 1 to 7, s | 47, 49, 59, 53, 77, 79, 83 | 47, 50, 54, 56, 84, 71, 78 |

**Tested on recordings it was not fitted to.** `calibrate.luau <game> 60 final`
holds it against the final build's robot runs (`raw/final-bot-*`). At skill 0.5,
Studio (3 runs) against simulated: wave at 600 s 9, 9, 10 and 9.0; kills 171, 186,
200 and 163; damage dealt 37,014, 39,030, 45,161 and 34,567; damage taken 1235, 923,
1230 and 1091; purchases 16, 15, 18 and 14.7; no deaths in either. The simulated
robot takes boons at random and dodges at once, as the real one does. Until
2026-12-22 it did neither, and then took nearly twice the damage of the real one;
simulated people always did both, and that change left their results as they were.

**Whole sieges are less certain.** `whole.luau <game> [runs]` plays the robot to
the end. On the final build it wins 3, 22 and 47% at skill 0.15, 0.5 and 0.95, with
a median wave of 12, 13 and 17. Studio has two such sieges (`raw/final-bot-long*`):
skill 0.5 lost in wave 17, as the simulated ones do, to a ladder squad that reached
the princess while the knight fought outside; skill 0.15 won. Two sieges are few,
but both went further than most simulated ones, so from about wave 10 on the game
is probably easier than the simulator says. Co-op has not been checked at all.

**Players' skill is assumed, not fitted.** The bot's skill dial made no
difference in Studio (every run reached wave 8 with 94 to 103 kills; the "expert"
had the fewest), so it cannot say what a newcomer or an expert is. `Players.luau`
gives each kind explicit numbers: reaction 0.5, 0.36, 0.26 s; swings that connect
75, 87, 96%; time spent fighting 65, 82, 95%; blows noticed and answered 12, 40,
80%; and so on for aim, targets, alarms, shopping, boons. They were written before
any result of the new build and not changed since. (One siege of the new build was
watched while its rules were being added here, before the last fit of the five
numbers above, which used the baseline only.) Dodging and Fury use the same
numbers as stepping away does on the baseline (reaction, blows noticed, timing).

How much hangs on them (measured before the correction to the old build's ladder
squads, see Results, so the Baseline column is too kind to it): with every kind made worse in a copy of `Players.luau`
(8% fewer swings connecting and less time fighting, 25% fewer blows answered, 15%
slower), or better by as much, 300 runs each:

| Worse / as assumed / better | Baseline | New build | Recommended setting |
|---|---|---|---|
| D2 newcomers' median wave | 8 / 10 / 10 | 10 / 10 / 14 | 7 / 8 / 10 |
| D3 experts who win, % | 79 / 82 / 86 | 97 / 100 / 100 | 17 / 50 / 61 |
| D4 worst wave, % | 26 / 23 / 27 | 23 / 10 / 3 | 40 / 20 / 17 |
| D5 experts over newcomers | 2.36 / 2.16 / 1.96 | 1.91 / 1.69 / 1.43 | 2.46 / 2.21 / 1.96 |

That the new build is easier than the baseline and narrows the skill gap holds in
all three. Landing inside every target does not: treat the recommended setting as
a direction and a starting point, to be checked with real players.

## Modelled, and how

- **Walking**: straight lines by way of the bridge and the sally port (or broken
  gate). Bodies do not block each other. Walls are only "inside" and "outside".
- **Invaders**: spawn list from `Waves.plan`; routes of `MapLayout`; the march
  speeds, leash, wind-ups, strikers' limit, musters, stragglers, slams, heavy
  blows, rams, ladders, paymaster and champions of `EnemyService`. The baseline's
  ladder squads go straight through the river, past whoever holds the bridge, as
  they do in Studio.
- **Knights** hold the castle end of the bridge, fight the nearest foe or the
  most dangerous one, go out to an archer who has stood still for 8 s (as the bot
  does; skilled players sooner), go home when the princess is attacked if they
  notice, back off when badly hurt, and mend a failing gate mid-wave. Several
  knights spread over targets but do not otherwise plan together.
- **A blow** is noticed or not, answered after a reaction time with a spread, by a
  dodge where there is one, otherwise by stepping out of reach if there is time.
- **Shop**: in breaks only. The best buy is judged by a rough gain in strength for
  the gold; less skilled players buy at random more often. Shopping and climbing
  to a pad take time and may make them late.
- **Boons**: a rough worth for each effect times the player's own taste, or any
  one of the three when they do not think about it.
- **Soldiers** follow `TroopService`'s choice of targets; **defences** their
  config, with ballistas seeing only their own side.

## Not modelled: what this cannot tell

- Whether it is fun, readable or fair, and whether players would stay.
- Raising the fallen: solo sieges have nobody to raise; in co-op a fallen knight
  simply returns after `RESPAWN_SECONDS`.
- Players who leave, join late, learn, play on phones, or lag.
- Jumping, high ground, getting stuck, bodies blocking a gap, cover from arrows.
- Clever plans: kiting a boss round the bridge, fighting from the walls,
  exploiting an invader's path. Good players will beat these numbers.
- Co-op is the weakest part: see Calibration. It says waves come in the same size
  of group however many knights there are, which makes four of them win always, on
  the baseline too. Check that in Studio before acting on it.

## Results, 2026-12-22

Old build `82cf55e` against the final build (rules as of `f518379`), 1500 sieges of
each kind, solo knights, seed 777, which no tuning had used. Brackets: 95%
interval.

| | Target | Old | Final |
|---|---|---|---|
| C1 decisions a run | 1.5 x old | 22.9 (22.4 to 23.5) | 50.7 (49.8 to 51.6), 2.2 x |
| the same, one for each shop visit | | 13.0 | 31.0 |
| the same, in 10 minutes | | 7.9 | 17.3 |
| C2 line-up difference | 0.15 | 0 | 0.19 |
| C3 evenness of builds | 80% | none | 97.0% |
| C4 best boon | at most +20% | none | +13.3% (12.0 to 14.5) |
| D1 newcomers lost in waves 1-2 | at most 5% | 0% | 0% |
| D2 newcomers' median wave | 4 to 9 | 9 | 9 (8 to 9) |
| D3 experts who win | 25 to 70% | 20.1% (18.1 to 22.1) | 50.6% (48.1 to 53.1) |
| D4 worst wave, average players | at most 35% | 48.9% (46.3 to 51.3), wave 10 | 20.8% (19.9 to 23.1) |
| D5 experts over newcomers | over the old | 1.52 (1.49 to 1.55) | 2.17 (2.13 to 2.20) |
| E3 runs to every boon | 25 to 100 | none | 58 |
| (runs to the last title) | | none | 102 |

**The old column was corrected after the final build's results were known.** The
simulator had led the old build's ladder squads over the bridge, into the knight;
in Studio they wade the river and reach the princess (`raw/baseline-rerun-bot-long*`:
both sieges lost in wave 8). With that put right the simulated robot loses in wave
8 or 9 as well. Before, the old column read: C1 30.5, D2 10, D3 81.9%, D4 22.3%,
D5 2.15. The final build passed every target against those numbers too, though D4
and D5 only by less than chance. Nothing about the final build changed.

The first build of the round (`4746b89`) missed three targets here: experts won
every siege, newcomers' median wave was 10 and D5 was 1.69, under the 2.16 then
taken for the old build. It was tuned on seeds 1 to 31, 51, 401 and 501: invaders'
health grows by 0.235 a wave instead of 0.06 to 0.10, bosses and blows were set to
match, and six boons open at higher ranks. Tougher invaders widen the gap between
experts and newcomers, while harder blows and tougher bosses only pile the losses
up in waves 10, 15 and 20.
