---
description: Why there is no framework such as Knit: plain service and controller modules with Init/Start, listed in main.server and main.client
type: decision
---

Knit is archived. Plain ModuleScripts listed explicitly in `main.server.luau` and
`main.client.luau` keep every dependency visible to the type checker and to agents.
