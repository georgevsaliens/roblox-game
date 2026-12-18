---
description: Touched does not fire for a character standing on a part; check every frame instead (how launch pads work)
type: gotcha
---

`BasePart.Touched` fires when parts overlap, and a character who walks onto a pad
stands on top of it without overlapping, so Bullseye Bay's first launch pads
ignored players. Each player's client now checks every frame whether they are
standing on a pad (bullseye-bay `LaunchPadController`). (2026-12-16)
