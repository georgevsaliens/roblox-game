---
description: Engine properties game scripts may not touch: clients can't read SoundService.DefaultListenerLocation, server scripts can't write Lighting.LightingStyle (set it in the place), and Lighting.Technology is retired
type: gotcha
---

Found while building Ravenhold (2026-12-18):

- A LocalScript that reads `SoundService.DefaultListenerLocation` errors with
  "lacking capability PluginOrOpenCloud". Set it in the place (Camera is a good
  choice) and, on the client, look for an `AudioListener` under the camera
  instead of reading the setting.
- `Lighting.Technology` is deprecated, RobloxScriptSecurity and no longer shown
  in Studio's Properties window. Its replacements are `Lighting.LightingStyle`
  (Soft or Realistic) and `Lighting.PrioritizeLightingQuality`.
- A server Script that writes `Lighting.LightingStyle` errors with "The
  current thread cannot write 'LightingStyle' (lacking capability
  PluginOrOpenCloud)" (found 2026-12-18; it had been assumed writable). Set it,
  and PrioritizeLightingQuality with it, in the saved place in Studio. An error
  like this inside a service's `Init` stops every system after it, so the
  whole game fails to start.
