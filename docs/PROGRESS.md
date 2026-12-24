# Progress

## Now
- Working on: first playable grey box, ground floor + Section 1
- Next exact step: Fluxy syncs with Rojo and plays floor 1 alone on PC, then on a phone
- Blocked by: nothing

## State of each system
| System | State | Last real playtest | Notes |
| --- | --- | --- | --- |
| Project setup (Rojo, tools, checks) | built | - | First sync on the laptop still open |
| Map ground + floors 1-3 | built in Studio | never | Colony version: 1280 x 1280, 192 high, pool 600 wide, no barriers, stations on three arms, always loaded (Persistent). Whole place 8,317 parts, about 99,300 triangles, 120 lights. One water layer takes about 2 ms to draw in Studio on Fluxy's laptop |
| Outside: tower, base, park, city | built, looked at in Studio | never | Rough version from Fluxy's reference picture. 2,379 parts, 28,260 triangles, scaled x2 with the building. Phone speed not measured |
| Run loop, stations, gates, lifts | built, simulated | never | Bots finish all 3 floors |
| Water, swimming, oxygen | built, height checked in Studio | never | Swimming itself never tried |
| Puzzles (3 kinds) | built, simulated | never | |
| Robots and waves | built, simulated | never | Walking and pathfinding never tried in the real engine |
| Bosses (3) | built, simulated | never | |
| Weapons, touch and gamepad input | built | never | Client side, not covered by the simulator |
| Down, revive, out | built, simulated | never | |
| HUD, SGI eye, effects | built | never | Client side, not covered by the simulator |
| Saving (ProfileStore) | built | never | Real store never used yet |
| Sounds | placeholder | never | 3 sounds built into Roblox |
| Robux | not started | - | |

## Waiting for a decision
See docs/GAME_DESIGN.md, section 14. Also:
- [ ] The experience belongs to Fluxy's personal account, not to Synthesis Labs (group 790113946). Move it before any upload. If the place id changes, update servePlaceIds in default.project.json
- [ ] Set the server size to 4 in the experience settings (it is 30)

## Known gaps
- The entrance gate is shut and only a prop: players spawn inside
- The 10 cars stand still; floors above 3 are only the outer shell
- Light before the outside was built: ClockTime 17.2, latitude 0, Brightness 1.6, Exposure -0.35, Atmosphere density .3 offset .25 haze 0 (also as Old... attributes on Workspace.Exterior)
- Section 2 does not exist: after floor 3 the run ends with a win screen
- A player who joins during a run spawns in the arrival cabin of the current floor

## Last sessions
| Date | Done | Not tested | Place version |
| --- | --- | --- | --- |
| 2026-12-24 | Project setup, all systems above, grey-box map, headless simulator | Any real playtest | 4 |
| 2026-12-24 | Rough outside of the hotel: tower, glass base, park, city, evening light | Phone speed, any real playtest | 5 |
| 2026-12-24 | Interior twice as wide and high, big pool, boss arena, bosses about twice as big, water and gates adapted | Any real playtest, phone speed, server cost of the bigger water | 6 |
| 2026-12-24 | Hall feeling: floors twice as high again, balconies, window walls, lattice ceiling, plants, grand stairs, water drawn in steps | Any real playtest, phone speed (parts, 72 lights, water) | 7 |
| 2026-12-24 | Colony: floors 4x the area, barriers gone, stations far apart, homes, shops, galleries, sky bridges, tower scaled, water drawn in regions | Any real playtest, phone speed (parts, lights, water) | 8 |
| 2026-12-24 | Floors twice as wide again, pool 600 wide, more spacing, tower scaled, water drawn one region per frame | Any real playtest, phone speed (parts, lights, water) | 9 |
