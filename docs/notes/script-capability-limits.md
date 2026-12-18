---
description: Engine properties game scripts may not touch: clients can't read SoundService.DefaultListenerLocation, and no script can set Lighting.Technology
type: gotcha
---

Found while building Ravenhold (2026-12-18):

- A LocalScript that reads `SoundService.DefaultListenerLocation` errors with
  "lacking capability PluginOrOpenCloud". Set it in the place (Camera is a good
  choice) and, on the client, look for an `AudioListener` under the camera
  instead of reading the setting.
- `Lighting.Technology` is RobloxScriptSecurity: neither game scripts nor Studio
  MCP's `execute_luau` can read or set it. A human sets it in Studio's
  Properties window.
