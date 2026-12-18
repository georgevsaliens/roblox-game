---
description: Terrain from scripts: fills snap to 4-stud voxels, SetMaterialColor rejects Water, and setting Decoration or GrassLength crashes the server
type: gotcha
---

Found while building Bullseye Bay's maps (2026-12-16):

- Terrain fills round to whole 4-stud voxels, so they do not land where you aim.
  To put the ground at an exact height, write the top layer voxel by voxel
  (`Build.flatGround` in bullseye-bay does this).
- `Terrain:SetMaterialColor` rejects Water and the build errors. Set
  `Terrain.WaterColor` instead.
- A script may not set `Terrain.Decoration` or `GrassLength`; either one crashed
  the server. Grass then grows tall animated blades through floors, so use
  LeafyGrass, which has none.
- Pebble and Granite are part materials only, not terrain materials (Ravenhold,
  2026-12-18).
- Terrain water can be written as the `LiquidOccupancy` channel through
  `Terrain:WriteVoxelChannels`.
- `Terrain:Clear()` keeps a `Clouds` object parented to Terrain (seen in a
  Ravenhold playtest, 2026-12-18), so a world builder can clear and rebuild the
  terrain without recreating the clouds.

- Ravenhold's flat solid columns written with WriteVoxelChannels at resolution
  4 measured two studs high when the top cell ending at Y=0 was full. Using
  `math.clamp((height - cellBottom) / 4 - 0.5, 0, 1)` for SolidOccupancy
  brought the surface to about -0.016. Raycast against Terrain alone to
  check it. Buried path details and foundations were the visible symptom.
