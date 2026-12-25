# Progress

## Now
- Working on: the hotel building (docs/BUILDING_PLAN.md). Lobby and floors 1 to 3 stand as a grey box
- Next exact step: Fluxy walks through floor 1 and the lobby. After his yes: make floors 1, 2 and 3 different after their bosses, then furniture models and light per area
- Also open: first playtest of minimap, dash and strong attacks, then the upload of the 9 clips and their ids in AnimConfig
- Blocked by: Fluxy's yes to the rooms

## State of each system
| System | State | Last real playtest | Notes |
| --- | --- | --- | --- |
| Project setup (Rojo, tools, checks) | built | - | First sync on the laptop still open |
| Lobby (Floor0) | grey box of the hotel, built in Studio, simulated | never | BuildLobby.luau with HotelKit.luau. Phone range, worst of 4 views: 148,000 triangles / 325 draw calls (first version 230,000 / 362). Furniture, screens and shop goods are blocks. Labels on the weapon kiosks are small |
| Map floors 1-3 | V1 look with hotel rooms as a grey box, built in Studio | Fluxy, before the V1 look | BuildMap, BuildHall, then BuildRooms. 1088 x 1088, 192 high, pool 512 wide (was 1280 and 600). Guest wings, spa, ballroom, kitchen, staff corridor, library; the three floors have the same places in another order. Robots (105 of 105 routes, also into the rooms) and the biggest boss find their ways in Studio. Whole map about 9,400 parts, 180 lights. Phone range, triangles / draw calls without robots: floor 1 up to 208,000 / 426 (was 257,000 / 420), floor 2 180,000 / 377, floor 3 119,000 / 288. About 118,000 is the Terrain water in the pool of the first size |
| Drawing less (FloorController, ViewConfig) | built, tried in edit mode | never | Hides rooms of floors nobody can see into and small plants far away, on the player's own screen only |
| Outside: tower, base, park, city | V1 look, built in Studio | - | Tower is 30 meshes (was 880 parts). City, park and ground stay small, no collisions or shadows on city and park. Skyline cards look like cards from high above, so take pictures from low down. Phone speed not measured |
| Run loop, stations, gates, lifts | built, simulated | never | Bots finish all 3 floors |
| Water, swimming, oxygen | built, simulated | - | Under the floors there is only real water while somebody can swim there, else flat sheets (WaterController). Never seen in a running game |
| Puzzles (3 kinds) | built, simulated | never | |
| Robots and waves | V1 models, simulated | - | Moving blades, drum, arms by code (RobotController). Walking and pathfinding with the models not seen yet |
| Bosses (3) | V1 models, simulated | - | Same. Arms rise before an attack |
| Weapons, touch and gamepad input | built | never | Client side, not covered by the simulator |
| Strong attacks and dash | built, server part simulated | never | Numbers in WeaponConfig (Heavy) and GameConfig (Dash). The dash moves the body on the player's own device |
| Attack animations | 9 clips, poses compared in Studio | never | swing left and right, heavy swing, gun fire, loading, loaded shot, dash, 2 ways to hold. Not uploaded: a live server shows Roblox's old slash and hold |
| Minimap | built, tried in edit mode | never | Small around the player, large on M. Phone layout only seen on a big screen |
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
- When the lift is ready and the water passes 3.5 studs, the expensive water comes back for the last seconds of a floor
- Floor 1 needs up to 426 draw calls, 6 more than the limit in the plan. If phones are slow: smaller numbers in ViewConfig.Range first, then the pool water
- The rooms are plain blocks: no own models, no damage, no flood marks, and floors 1 to 3 still look alike
- While the camera moves between floors the rooms appear at once, without a fade
- The entrance doors are shut and only a prop: players spawn inside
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
| 2026-12-24 | Outside made smaller: 1,726 to 648 parts, buried ground removed, drawing cost measured (outside about 1%, water over 90%) | Any real playtest, phone speed | 11 |
| 2026-12-24 | V1 look: solarpunk floors, robots, bosses, weapons, stations and tower as own models, hidden water no longer drawn, playtest rule | Any run with the new models, phone speed, the balance scenario (too slow here) | 13 |
| 2026-12-24 | Evergreen interior made new after Fluxy's references, window walls gone, 34 new models, leaf backs of robots and plants fixed, FloorController | Any real playtest, FloorController in a running game, phone speed, the balance scenario | 15 |
| 2026-12-24 | Floor in white, gold and black tile, grass cut to a tenth, 8 living models, effects (orbs, holograms, floor lights, sun beams, haze, leaves, butterflies), own sky, golden-hour light, window glass no longer blocks the sun | Any real playtest, FloorController in a running game, phone speed, effects in motion, the balance scenario | 17 |
| 2026-12-24 | Outer walls solid at the bottom and top with one big glass band, soft yellow jungle light, blue haze and mist, wall greenery | Any real playtest, phone speed, mist in motion, the balance scenario | 19 |
| 2026-12-24 | Minimap, dash, heavy swing, loaded shot, 9 own animation clips, streaks, muzzle flash, buttons with cooldown | Any real playtest: how the moves feel, legs while attacking on the run, dash against walls and into the pool, phone, two players | 20 |
| 2026-12-25 | New lobby as a real hotel (grey box): entrance, reception, equipment, lift hall, lounge, bar, restaurant, shops, showroom, staff wing, balcony with stairs. First visit starts at the entrance. Building plan, old lobby in archive/ | Any real playtest: walking, balcony stairs, the two start points, phone. Simulator scenarios revive, drown, moves, balance. selene (no network) | 21 (old lobby: 20) |
| 2026-12-25 | Inside 15% tighter (floors 1088, pool 512), new paths with round plates on every joint, hotel rooms on floors 1 to 3 (BuildRooms, HotelKit), yellow light over every station, red rims where robots arrive. Old builders in archive/ (wide-floors) | Any real playtest: walking, fights in the rooms, robots in doorways, phone. Simulator scenarios revive, drown, moves, balance. selene (no network) | 22 (wide floors: 21) |
