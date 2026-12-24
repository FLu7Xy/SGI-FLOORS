# Lessons

- 2026-12-24: The water stopped at the outer wall, so the lift cabins were a safe spot. The bots found it. Test hiding places.
- 2026-12-24: Walls that end at the edge of the pool can be walked around where the corners are cut. Let them reach over the hole.
- 2026-12-24: A boss taller than the gates gets stuck behind them. The gates are 30 x 30 now: body with arms and crown must stay below that.
- 2026-12-24: The big boss found no path through the gates (Roblox pathfinding needs more room than the body). Path size is capped in Mover, checked up to radius 10 and height 24.
- 2026-12-24: Everything that measured from a boss's middle (shots, floor checks, distances) broke once bosses got tall. Measure flat, or from the floor.
- 2026-12-24: Tall doors that slide up stick out of the floor above. They roll up now (MapService.setOpen).
- 2026-12-24: Studio's multi_edit "replace_all" replaced only the first match. Check the result, or edit the Source with a script and count.
- 2026-12-24: The first screenshot after a big build shows flat blue light. Wait about 10 seconds before judging it.
- 2026-12-24: Wide alone does not feel huge. 320 studs under a flat ceiling looked like a parking garage. Height, layers (balconies), thin columns, big windows and small things for scale make a space big.
- 2026-12-24: Stations in a row next to each other did not match the drawing. Check positions against Fluxy's drawing before building, not only the order.
- 2026-12-24: Read the whole output of the type checker, not only the end. One warning went into a commit that way.
- 2026-12-24: The type checker thinks the second value of `a, b = f(), f()` can be nil when a and b live outside the function. Use two lines.
- 2026-12-24: One before/after reading of the render stats was wrong by up to 40%. Warm up every view first, then switch the thing on and off several times in the same run.
