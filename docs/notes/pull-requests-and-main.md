---
description: Work reaches main only through GitHub pull requests; main is protected (CI must pass, no direct or force pushes, admins included, no approval needed)
type: decision
---

From 2026-12-17 two people work in one repo on separate machines. Merging on
GitHub keeps a single `main` that both pull, and CI runs `lune run check` on every
pull request.

The repo is public, which is what makes branch protection free. `main` needs a
pull request whose `check` job passed, and rejects direct pushes, force pushes and
deletion. The rules bind admins too, because agents push with their human's login.
No approving review is required, so either person can merge their own pull request
after checking it in Studio. Merged branches are deleted automatically. Steps:
`CONTRIBUTING.md`, "Working together".
