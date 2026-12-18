---
description: A UIGradient on a TextButton or TextLabel tints its text too, so a dark coloured gradient makes light text unreadable
type: gotcha
---

Found in Ravenhold's shop (2026-12-18): buttons with a gold-to-brown or
grey-to-black UIGradient had cream text that came out nearly black, because a
UIGradient multiplies the object's text colour as well as its background.

Fix: put the colour in `BackgroundColor3` and let the gradient only shade, from
white to a light grey (Ravenhold uses 165,165,165). The text is then darkened by
at most a third. A gradient on a Frame doesn't affect the Frame's children.
