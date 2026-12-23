# /// script
# requires-python = ">=3.11"
# dependencies = []
# ///
"""Turn a robot run's log into plain sentences, the same way for any build.

    uv run tell-session.py <raw/...-bot-1.txt> >> <description>.md

For the blind panel: it tells what happened and when, and none of the measures.
"""

import pathlib
import re
import sys

JOINED = 30  # the knight stood in the courtyard this long before the robot started


def words(name: str) -> str:
    return name.replace("_", " ")


def tell(kind: str, rest: str) -> str | None:
    head, _, tail = rest.partition(" ")
    if kind == "PHASE":
        wave, left = re.search(r"wave (\d+) left (\d+)", rest).groups()
        if head == "Wave":
            return f"**Wave {wave} begins, {left} invaders.**"
        return f"Break before wave {wave}." if head == "Prepare" else head
    if kind == "FIRST":
        return {"contact": "First invader near.", "kill": "First kill.", "hurt": "First wound."}.get(head)
    if kind == "BUY":
        return tail.split(" true ", 1)[1] if " true " in tail else None
    if kind == "READY":
        return "Votes to start early."
    if kind == "BOON":
        return f"Takes the boon {words(head)}, offered {', '.join(words(b) for b in tail[3:].split(','))}."
    if kind != "NOTIFY":
        return None
    title, _, text = tail.partition("|")
    match head:
        case "banner":
            return f"{title.capitalize()}: {text}." if "CLEARED" in title else None
        case "levelup":
            return f"Level {title}."
        case "streak":
            return f"Kill streak of {text}."
        case "perfect":
            return "A perfect dodge."
        case "gold":
            return f"{title} gold for the early start."
        case "oath":
            return f"Daily oath or feat done: {title} (+{text} Renown)."
        case "omen":
            return f"This wave's twist, {title}: {text}"
        case _:
            return tail


lines: dict[str, list[str]] = {}
for line in pathlib.Path(sys.argv[1]).read_text().splitlines():
    at, kind, rest = (line.split(" ", 2) + ["", ""])[:3]
    said = tell(kind, rest)
    if said:
        second = int(float(at)) + JOINED
        lines.setdefault(f"{second // 60}:{second % 60:02}", []).append(said)
print("\n## 11 Ten minutes with one knight, as recorded\n")
print("A robot of middling skill played. Times count from joining; it stood still for the first 30 seconds.\n")
for at, said in lines.items():
    print(f"- {at} {' '.join(dict.fromkeys(said))}")
