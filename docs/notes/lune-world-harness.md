description: Measuring world-building code outside Studio with a throwaway Lune harness: luau.load ignores environment metatables, and each module's requires must resolve relative to that module
type: gotcha

# A Lune harness for world-building code

Builders without Studio count parts and check gameplay clearances by running a
game's world modules (`src/server/world/*.luau`) in Lune with stand-in
Instances, `Vector3`, `CFrame` and so on. These harnesses are throwaway and not
committed. Two things trip them up:

- **`luau.load` ignores a metatable on its environment.** An `env` with an
  `__index` fallback to the real globals does not work; put every global the
  module reads (`game`, `workspace`, `Instance`, `Vector3`, `CFrame`, `Color3`,
  `Enum`, `math`, `table`, `print` ...) into the environment table itself.
- **Requires resolve from each module.** `script.Parent.X` and relative paths
  inside a loaded module must be resolved against that module's own file, so
  give each loaded module its own `script` and `require` rather than one shared
  pair.

Saved models (`Assets.place`) are missing in Lune, so counts use the
part-built fallbacks and differ from Studio's `[WorldService] built N parts`.
