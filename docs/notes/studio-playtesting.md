---
description: Playtesting through Studio MCP: keep Studio visible (hidden it throttles, minimised it gives blank screenshots); Roblox's own playtest subagent is only a hint
type: gotcha
---

- Studio drops to about 15 fps when hidden and stops rendering when minimised, so
  screenshots come back blank. Ask the human to keep Studio on screen beside the
  chat.
- Studio MCP offers Roblox's own playtest subagent. It costs nothing and can give a
  second opinion on long scenarios, but treat its "Pass" as a hint, not proof.
- In a playtest the client owns its character, so a Server-context write to the
  HumanoidRootPart CFrame is overwritten. Teleport the character from the Client
  context.
- Setting an NPC's `Humanoid.Health = 0` skips the game's own damage code. A game
  should still count such deaths (Ravenhold listens to `Humanoid.Died`), or a
  test that fast-forwards this way leaves a wave stuck.
- Take screenshots with Studio MCP's `screen_capture`. macOS `screencapture`
  is denied to agents.
