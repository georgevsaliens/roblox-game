---
description: Engine properties game scripts may not touch: clients can't read SoundService.DefaultListenerLocation, and Lighting.Technology is retired and hidden (use LightingStyle)
type: gotcha
---

Found while building Ravenhold (2026-12-18):

- A LocalScript that reads `SoundService.DefaultListenerLocation` errors with
  "lacking capability PluginOrOpenCloud". Set it in the place (Camera is a good
  choice) and, on the client, look for an `AudioListener` under the camera
  instead of reading the setting.
- `Lighting.Technology` is deprecated, RobloxScriptSecurity and no longer shown
  in Studio's Properties window. Its replacements are `Lighting.LightingStyle`
  (Soft or Realistic) and `Lighting.PrioritizeLightingQuality`, both normal
  properties that scripts can read and set.
