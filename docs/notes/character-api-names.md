---
description: Current names for character APIs: LoadCharacterAsync, CreateHumanoidModelFromDescriptionAsync, Animator:LoadAnimation; the older names are deprecated
type: gotcha
---

Checked against Roblox's docs on 2026-12-18:

- `Player:LoadCharacter` is deprecated; use `Player:LoadCharacterAsync`.
- `Players:CreateHumanoidModelFromDescription` is deprecated; use
  `Players:CreateHumanoidModelFromDescriptionAsync` (it yields; retry in a pcall).
- Load animations through the `Animator` under the Humanoid, not
  `Humanoid:LoadAnimation`.
- With Avatar Joint Upgrade, don't edit Motor6D `C0`/`C1`. Weld gear to body
  parts instead.
- Tool grips are set with `Tool.Grip` (a CFrame). `GripForward`, `GripRight`
  and `GripUp` are hidden.
