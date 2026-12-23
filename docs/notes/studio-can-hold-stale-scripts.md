---
description: After a git command changes many files at once, one script in Studio can stay on an old version although Rojo has the new one; compare every script with its file before a playtest that counts
type: gotcha
---

Seen on 2026-12-22 in Ravenhold: `src/` was swapped to an older commit and back with
`git restore` while `rojo serve` ran. `rojo serve` held the right version of all 127
scripts, but Studio kept one of them (`AimController`) from a commit of the day
before. Nothing said so. The game ran, and the errors ("attempt to call a nil value"
where the old script lacks a function) looked like a bug in the new code.

After a merge or a swap, read the `Source` length and a hash of every script under
the synced services in Edit mode (reading only) and compare them with the files. To
repair a stale one, change its file and change it back a few seconds later, so that
Rojo sends it again; if that does not help, a human reconnects the Rojo plugin.

To see whether an earlier playtest was hit, search Studio's own log for the error
(`~/Library/Logs/Roblox/*_Studio_*_last.log`); its clock stands still while the
computer sleeps.
