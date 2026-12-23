---
description: How Ravenhold saves Renown (merge, not a session lock), who gets paid when, and why Studio never saves
type: decision
---

Decided in the fun round (2026-12-22). Code: `logic/Saves`, `SaveService`,
`RenownService`.

- **Merging instead of a session lock.** A server keeps only what a knight gained
  there and adds it to whatever is stored inside `UpdateAsync`: sums add,
  records take the higher value, fulfilled goals are a union. The order of two
  servers' saves cannot matter, no lock can strand a knight, and a failed load
  heals at the next save. This works because nothing saved is ever spent. A
  currency that can be spent needs a lock instead.
- **A goal pays when it first enters the save**, so the same feat fulfilled on
  two servers pays once.
- **A save that reports failure may have gone through**, so it is sent again
  unchanged under the same id, and `lastSave` stops it counting twice.
- **Data of another version is never written over.** Raising `VERSION` needs a
  migration in `Saves.read`, or every older knight stops saving.
- **Studio neither loads nor saves** (nor sends analytics): progress lasts until
  play stops, and the end screen says Renown is not being saved. Saving can only
  be tried in the published game.
- **Pay:** a wave counts for knights there from its start; victory needs one
  such wave, and a best wave or a counted win needs half the waves up to it;
  leaving in the middle pays for what was done.
- Knights' data keys are `User_<UserId>` in the data store `Knights`. For Roblox
  to delete a player's data on request, a human must register that pattern in
  Creator Hub > Data Stores Manager > RTBF Deletion.
