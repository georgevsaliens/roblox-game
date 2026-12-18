---
description: Ravenhold's sound uses the Audio API (AudioPlayer, AudioEmitter, Wire) with free Creator Store sounds chosen by name; no one has listened to them yet
type: decision
---

- All sound is client-side in `EffectsController`: an AudioPlayer wired to an
  AudioEmitter on an Attachment under Terrain for world sounds, or to an
  AudioDeviceOutput for 2D sounds and music. The place sets
  `SoundService.DefaultListenerLocation = Camera`, so the engine supplies the
  AudioListener (see `docs/notes/script-capability-limits.md`).
- Sound and music IDs are at the top of `EffectsController.luau`. They are free
  Creator Store assets, mostly ProSoundEffects and APM Music, picked by their
  titles. As of 2026-12-18 no agent can hear them: a human should listen and swap
  any that sound wrong.
- Music follows the phase: calm in the Intermission and Prepare, battle during
  waves, a fanfare at victory, silence at defeat.
