# /// script
# requires-python = ">=3.11"
# dependencies = ["pillow", "numpy"]
# ///
"""Compare Ravenhold screenshots from two builds with the builds' own noise.

Not part of the game. Usage:

    uv run compare-graphics.py extract <session.jsonl> <outdir>
    uv run compare-graphics.py compare <shots dir> <out.json> base:s base:s2 base:s3 new:n1 new:n2

`extract` saves the pictures that Studio MCP's screen_capture returned in a
playtester's session log as <capture_id>.jpeg. `compare` reads
<prefix>_<view>.jpeg for each session, averages every picture into a 48 x 27
grid, and reports the mean absolute colour difference (0 to 255) between
sessions of the same build (noise) and between the builds. It also compares
contrast and fine detail, which a drop in quality would lower.
"""

import base64
import itertools
import json
import pathlib
import sys

import numpy as np
from PIL import Image

VIEWS = ["road", "gatehouse", "wallwalk", "courtyard", "keep", "camp", "field", "princess"]
LIMIT = 1.5


def extract(log: str, out: str) -> None:
    folder = pathlib.Path(out)
    folder.mkdir(parents=True, exist_ok=True)
    calls: dict[str, dict] = {}
    for line in open(log, encoding="utf-8"):
        try:
            content = (json.loads(line).get("message") or {}).get("content")
        except (ValueError, AttributeError):
            continue
        if not isinstance(content, list):
            continue
        for block in content:
            if block.get("type") == "tool_use" and block["name"].endswith("screen_capture"):
                calls[block["id"]] = block["input"]
            elif block.get("type") == "tool_result" and block["tool_use_id"] in calls:
                name = calls[block["tool_use_id"]].get("capture_id", block["tool_use_id"])
                for part in block["content"] if isinstance(block["content"], list) else []:
                    if part.get("type") == "image":
                        (folder / f"{name}.jpeg").write_bytes(base64.b64decode(part["source"]["data"]))
    print("\n".join(sorted(p.name for p in folder.glob("*.jpeg"))))


def load(folder: pathlib.Path, prefix: str) -> dict[str, dict]:
    views = {}
    for view in VIEWS:
        path = folder / f"{prefix}_{view}.jpeg"
        if not path.exists():
            continue
        image = Image.open(path).convert("RGB")
        pixels = np.asarray(image, dtype=np.float32)
        grey = pixels.mean(axis=2)
        views[view] = {
            "size": image.size,
            "grid": np.asarray(image.resize((48, 27), Image.Resampling.BOX), dtype=np.float32),
            "contrast": float(grey.std()),
            "detail": float(np.abs(np.diff(grey, axis=1)).mean() + np.abs(np.diff(grey, axis=0)).mean()),
        }
    return views


def difference(a: dict, b: dict) -> float:
    return float(np.abs(a["grid"] - b["grid"]).mean())


def compare(folder: str, out: str, sessions: list[str]) -> None:
    builds: dict[str, list[dict]] = {"base": [], "new": []}
    for item in sessions:
        build, prefix = item.split(":")
        builds[build].append(load(pathlib.Path(folder), prefix))
    result: dict = {"limit": LIMIT, "views": {}}
    for view in VIEWS:
        base = [s[view] for s in builds["base"] if view in s]
        new = [s[view] for s in builds["new"] if view in s]
        if len(base) < 2:
            continue
        noise = [difference(a, b) for a, b in itertools.combinations(base, 2)]
        row = {
            "noise_mean": np.mean(noise),
            "noise_max": np.max(noise),
            "contrast_base": np.mean([s["contrast"] for s in base]),
            "detail_base": np.mean([s["detail"] for s in base]),
        }
        if new:
            change = [difference(a, b) for a in base for b in new]
            row |= {
                "change_mean": np.mean(change),
                "contrast_new": np.mean([s["contrast"] for s in new]),
                "detail_new": np.mean([s["detail"] for s in new]),
            }
        result["views"][view] = {k: round(float(v), 3) for k, v in row.items()}
    rows = list(result["views"].values())
    result["noise"] = round(float(np.mean([r["noise_mean"] for r in rows])), 3)
    if all("change_mean" in r for r in rows):
        result["change"] = round(float(np.mean([r["change_mean"] for r in rows])), 3)
        result["ratio"] = round(result["change"] / max(result["noise"], 1e-6), 3)
        result["pass"] = result["ratio"] <= LIMIT
    pathlib.Path(out).write_text(json.dumps(result, indent=2) + "\n")
    print(json.dumps(result, indent=2))


if __name__ == "__main__":
    if sys.argv[1] == "extract":
        extract(sys.argv[2], sys.argv[3])
    else:
        compare(sys.argv[2], sys.argv[3], sys.argv[4:])
