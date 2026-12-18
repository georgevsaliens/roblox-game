---
description: Every Luau file is --!strict and type-checked with the new solver; every place must set Workspace.UseNewLuauTypeSolver
type: decision
---

Strict types turn an invented API into an immediate error the agent fixes on its
own. luau-lsp checks with the new type solver. Studio uses the old one for strict
scripts unless the place sets Workspace > `UseNewLuauTypeSolver` = Enabled, so
every place we use must set it for the terminal and Studio to report the same
errors.
