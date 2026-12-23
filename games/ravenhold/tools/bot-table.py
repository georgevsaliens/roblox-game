# /// script
# requires-python = ">=3.11"
# dependencies = []
# ///
"""Lay the robot runs of two builds side by side, as the tables of docs/measurements/README.md.

uv run bot-table.py <old prefix> <new prefix>
"""

import json
import pathlib
import statistics
import sys

RAW = pathlib.Path(__file__).resolve().parent.parent / "docs/measurements/raw"
RUNS = ["1", "2", "3", "novice", "expert"]


def early(run: dict) -> float:
    return statistics.mean(run["actionByMinute"][:3])


ROWS = {
    "A1 first invader within 40 studs, s": lambda r: r["first"]["contact"],
    "A2 first kill, s": lambda r: r["first"]["kill"],
    "A3 first level-up, s": lambda r: r["first"]["levelup"],
    "A4 action share, minutes 1 to 3": early,
    "B1 action share, 10 minutes": lambda r: r["actionShare"],
    "the same, waiting boon choices not counted": lambda r: r["fightShare"],
    "B2 longest wait after the first kill, s": lambda r: r["longestIdleAfterFirstKill"],
    "B3 kills a minute": lambda r: r["killsPerMinute"],
    "rewards a minute": lambda r: r["rewardsPerMinute"],
    "longest time without a reward, s": lambda r: r["longestRewardGap"],
    "wave at 10 minutes": lambda r: r["wave"],
    "damage taken": lambda r: r["damageTaken"],
    "deaths": lambda r: r["deaths"],
    "purchases": lambda r: r["counts"]["purchases"],
    "G4 server heartbeat, ms": lambda r: r["server"]["heartbeatMs"],
    "invaders at that moment": lambda r: r["server"]["invaders"],
}


def load(prefix: str) -> list[dict]:
    server = json.loads((RAW / f"{prefix}-server.json").read_text())
    runs = []
    for run in RUNS:
        data = json.loads((RAW / f"{prefix}-bot-{run}.json").read_text())
        runs.append(data | {"server": server[run]})
    return runs


def cell(values: list[float]) -> str:
    return f"{statistics.mean(values):.3g} ({min(values):g} to {max(values):g})"


old, new = load(sys.argv[1]), load(sys.argv[2])
print("| | Old: mean (range) | New: mean (range) | New / old |\n|---|---|---|---|")
for name, of in ROWS.items():
    before, after = [round(of(r), 3) for r in old], [round(of(r), 3) for r in new]
    base = statistics.mean(before)
    ratio = f"{statistics.mean(after) / base:.2f}" if base else ""
    print(f"| {name} | {cell(before)} | {cell(after)} | {ratio} |")
