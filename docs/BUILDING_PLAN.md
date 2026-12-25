# SGI FLOORS: building plan and prompts

Agreed with Fluxy on 2026-12-25. Drawing of the lobby floor plan: https://claude.ai/artifact/LtsJd3LJAFCvyeP843AhmW
GAME_DESIGN.md holds the rules, this file holds how the building looks and how to build it.

## Status
| Step | State |
| --- | --- |
| 1. Lobby, grey box | Built 2026-12-25 (tools/studio/BuildLobby.luau) |
| 2. Floors 1 to 3, rooms as a grey box | Built 2026-12-25 (tools/studio/BuildRooms.luau). Same day: lifts inside the building (LiftKit) and 3 tech rooms per floor (TechRoom) after Fluxy's pictures. Waits for his yes |
| 3. Each floor different, after its boss | Not started |
| 4. Finish of lobby and floors: furniture models, screens, light per area, one wrong detail per area | Not started |
| 5. Outside | Not started |

Changed on 2026-12-25 after Fluxy looked at the lobby: everything inside is 15% tighter (floors 1088 instead of 1280, pool
512 instead of 600, height the same), new paths with a round plate on every joint, rooms on all three section floors at once.

| Place | Where on floors 1 to 3 | Ways out |
| --- | --- | --- |
| Guest wings | Both lift sides, two storeys, 28 room fronts on the ground. Two connected rooms per side can be entered | 2 |
| Spa, ballroom, kitchen | One around each station, another order on every floor. Roof on both sides, a side room left and right of the tech room | Court 4, side rooms 2 |
| Tech room | Behind every court, with the fuse machine | 3 |
| Lift hall | Both ends of every floor: dark wall, one working lift, one closed one, the fuse panel "LIFT POWER" | Open |
| Staff corridor | Between stations 1 and 2: servers, laundry, pipes. Short but narrow | 3 |
| Library | Between stations 2 and 3: a roof on columns, open to the hall | Open |

## Decisions (Fluxy, 2026-12-25)
1. Walls are allowed inside floors. Locked gates are not. Every fight room has two ways out.
2. First visit starts at the lobby entrance. Every later visit starts near the lift.
3. Players can walk on the lobby balcony. On the section floors balconies stay scenery for now.
4. Lifts stand inside the building. Three tech rooms per floor with a fuse machine each, players start the machine themselves.
5. Build order: lobby grey box, rooms on floors 1 to 3 as a grey box, finish, outside. (Changed by Fluxy on 2026-12-25)

## The building idea
SGI is a five-star resort hotel run by a tech company. Guests see stone, wood, brass and warm light. Behind the walls are
server rooms, cables and cameras. The lobby shows the hotel side. Each floor up shows more of the machine and the plants.

More props do not fix an empty map. It needs building-sized pieces: a lift core, balconies, column rows, lower ceilings and
a few real rooms.

| Share of the walkable floor | Lobby | Section floors | What it means |
| --- | --- | --- | --- |
| Open | 55% | 60% | Full height, pool views, fights |
| Covered | 35% | 25% | Under a balcony or canopy, open at the sides |
| Rooms | 10% | 15% | Walls and doors, 4 to 6 per floor |

The pool is about 18% of each floor and is not counted.
Realistic means real layout, real proportions, real materials and real light. Models stay low-poly, so phones can run it.

## What we take from the reference games
We copy building ideas, never rooms, names or art.

| Game | What works there | What we build |
| --- | --- | --- |
| Control | Rooms based on real buildings: deep grid ceilings that hold the lights, rows of round lamps, strict symmetry | Grid ceiling with built-in lights, tall stone columns in even rows, a symmetrical entrance |
| Control Resonant | Untouched places next to warped ones make both feel stranger | Perfect hotel rooms next to one thing SGI has changed |
| Abiotic Factor | Paths loop back to a central place, shortcuts open as you go | The pool is the centre, a staff corridor is the shortcut |
| The Last of Us Part II | In the flooded mall a collapsed ceiling breaks up one big space, light marks the ways out of the water | Balconies and half walls break up long views, lit posts mark every way out of the water |

## What the game needs, in build order
| Need | What it is | Skill | Status |
| --- | --- | --- | --- |
| Hotel building kit | Walls, columns, grid ceiling, door frames, balcony edge, stairs, on a 16-stud grid | environment-artist, archviz | Grey box |
| Hotel materials | Pale stone, walnut, brass, smoked glass. Built-in materials first, 3 new textures at most | materials, texture-workflow | Built-in ones in use |
| Lift hall | Dark wall, 1 working lift, 4 closed ones, steel doors, floor display, wood cabin | hard-surface | Built (blocks) |
| Lobby furniture | Reception desk, sofas, bar, luggage carts, turnstiles, information screens | prop-artist | Blocks only |
| SGI tech set | Cameras, wall screens, cable trays, server racks, the red eye | hard-surface | Blocks only |
| Lighting per area | Warm lobby, dim staff wing, bright lift hall | lighting, roblox-world-building | Room lamps made weaker, pale walls were pure white |
| Section floor kit | Guest room fronts, spa, ballroom, kitchen, service corridor, library | environment-artist, prop-artist | Grey box |
| Tech rooms | Battery machine with liquid energy, yellow light beam on the roof, red alarm light | hard-surface, vfx-fx | Built (blocks), sound open |
| Flood marks | Waterline on walls, puddles, floating furniture, lit exit posts | set-dressing, materials | New |
| Outside | Entrance canopy, drop-off loop, clear base and tower | environment-artist, vehicle-artist | Rework |
| Performance | Box collision, fewer vines, loading per floor | roblox-performance, asset-optimization | Lobby and floors measured |
| Sound | Lobby hum, water, SGI voice, robots. Only 3 placeholder sounds today | roblox-audio | Rework |
| Evergreen plants and props | Trees, vines, planters, orbs, farm towers | vegetation-artist | Have |
| Robots and bosses | 3 robots, 3 bosses, 9 attack clips | hard-surface, animation | Have |
| Movement tools | Fast shoes, skates, surfing | prop-artist, roblox-characters-animation | Later |
| Spark and Deep Freeze floors | Sections 2 and 3 from the same hotel kit | biome-worlds, sci-fi-punk-worlds | Later |

## Skills: which ones and in what order
About 25 of the 95 Blender skills fit. The pack does not know Roblox, so every route ends with the Roblox skills and a
check in Studio.

- Style: lowpoly-style for models, stylized-style for colour. Not realistic-style, its budgets are too heavy for phones.
- World: sci-fi-punk-worlds, solarpunk only. Mood: clean and too perfect in the lobby, dark-gritty-mood in staff areas.
- Subtypes: genre-survival (safe and unsafe zones), genre-action-combat (boss plazas), genre-puzzle-platformer (stations),
  biome-worlds (jungle, water, arctic), brutalist-mood (staff wing and lift core only).
- Skip: horror packs, historical, fantasy, racing, card, pixel, retro, and the Unity, Unreal and Godot exports.

```text
LOBBY
blender-director > archviz (scale) > environment-artist (kit) > materials
> prop-artist > set-dressing > lighting > qa-review > roblox-performance

SECTION FLOOR
blender-director > genre-survival > sci-fi-punk-worlds (solarpunk) > environment-artist
> vegetation-artist > set-dressing > lighting > qa-review > roblox-performance

STATION
genre-puzzle-platformer > hard-surface > vfx-fx > lighting > qa-review

OUTSIDE
blender-director > archviz (scale) > environment-artist > vehicle-artist
> lighting > lod-pipeline > qa-review
```

## Prompt 1: outside of the building

```text
GOAL
Make the outside of the SGI hotel look like a real five-star resort tower with a grand
entrance. Nobody walks here. It is seen from the lobby windows, from the upper floors and
in the game thumbnail.

READ FIRST
AGENTS.md, docs/GAME_DESIGN.md section 11, docs/STUDIO_RULES.md,
tools/studio/BuildExterior.luau. South (+Z) is the front.

KEEP
The tower mesh with its golden middle, the low-poly city, the park, the golden evening
light and the blue haze. Do not touch Workspace.Map.

BUILD
1. Entrance canopy: a thin white roof, about 320 wide, 160 deep and 70 high, on 6 slim
   stone columns, with rows of round lamps underneath. It stands in front of the glass base.
2. Entrance portal: a stone frame about 160 wide and 100 high with 3 large revolving doors.
   Big SGI letters on the canopy edge, warm white. One thin red light line: SGI has locked it.
3. Drop-off loop: a ring road under the canopy around a low round fountain, 4 to 6 parked
   cars, luggage carts, two rows of trees leading to the door.
4. Base in three clear layers: dark stone foot, tall glass hall, roof terrace with a pool
   deck and gardens. The glass gets thick stone fins every 160 studs.
5. Arrival hall behind the glass: only floor, columns, a hanging light piece and the shape
   of a desk. It must look right from inside the lobby, looking south.
6. Tower foot: two solid stone cores that carry the tower into the base, so it no longer
   looks like it stands on a glass box.
7. Signs of the flood: wet road, shallow water in the drop-off loop, closed barriers,
   cars left with their lights on.

LOOK
Real hotel proportions: heavy at the bottom, light at the top. 4 materials: pale stone,
glass, white metal, brass. Symmetrical around the door. The door is the brightest point.

LIMITS
At most 900 parts in Workspace.Exterior (677 today). No collisions, no Terrain water,
no see-through layers behind each other where one is enough. Repeat the same meshes.

DONE WHEN
Pictures from the driveway, from the lobby looking south and from floor 3 looking down all
show the entrance as the clear centre. Report parts, triangles and draw calls before and after.
```

## Prompt 2: inside the lobby
The grey box is built. What is left of this prompt is the finish.

```text
GOAL
Rebuild the ground floor (Floor0) as the lobby of a real five-star resort hotel owned by a
tech company. Structured, with a clear entrance, a lift hall and a few real rooms. Not one
open hall with props, and not a maze of rooms.

READ FIRST
AGENTS.md, docs/GAME_DESIGN.md, docs/STUDIO_RULES.md, docs/LESSONS.md, the floor plan in
this document, tools/studio/BuildMap.luau and BuildHall.luau.

KEEP EXACTLY
Floor size 1088 x 1088, height 192, the 512-stud pool, the lift door on the west wall, the
grand stairs on the north wall, the white and black hotel tiles. Never delete or rename
anything in Floor0.Markers. If something moves, move its marker with it.

TAKE OUT OF THE LOBBY ONLY
Giant trees, treehouses, waterfall, farm towers, greenhouse, bamboo, wood helix columns,
leaf walls, vines, grass islands, blue star orbs. They stay on floors 1 to 3.

BUILD, GREY BOX FIRST
1. Entrance (south, middle): locked revolving doors with a view into the arrival hall. Low
   ceiling, 28 high. Walking out from under it shows the full 192-stud atrium.
2. Reception (right of the entrance): a 120-stud stone desk, SGI logo wall, information
   screens, queue posts. Back office behind it with two doors.
3. Equipment (left of the entrance): turnstiles and a luggage scanner lead to the two
   weapon kiosks. Security room behind it with camera screens.
4. Lift hall (west): a stone core with 5 lift doors. 1 works, 4 are closed with a red light.
   A large floor display above. This is the strongest shape in the lobby.
5. Waiting lounge (south-west) and bar (south-east): sofas, low tables, a long bar.
6. Restaurant (east): tables under the balcony, open to the pool.
7. Shops (north): 5 closed glass fronts and 1 shop you can enter.
8. SGI showroom (north-east): one room with robots on stands, asleep.
9. Staff wing (north-west): plain concrete corridor, laundry and server room. A shortcut
   from the lift hall to the shops.
10. Balcony 48 above the floor along the south and east walls, 120 deep. It makes the
    covered areas and breaks up the empty height.
11. Stone columns 24 thick, 160 apart, in rows along the balcony edge and the pool. Grid
    ceiling with the lights built in.

SHARES
About 55% open, 35% covered, 10% rooms. From the entrance the player sees the pool, the
lift hall and the reception. Nothing blocks the way from the entrance to the lift.

SIZES IN STUDS
Building grid 16. Doors 12 wide, 14 high. Room ceilings 24 to 30. Corridors at least 24
wide. Main paths at least 40 wide.

LOOK
Pale stone, walnut, brass, smoked glass. Black marble marks the main paths. Few plants:
small trees in stone pots only. SGI tech is thin white light lines and screens built into
the walls. Red means SGI and nothing else. Yellow means your goal and nothing else.
Clean and undamaged, a little too perfect. One wrong detail per area, such as a camera
that follows you.

LIGHT
Warm and even at the desk, the bar and the lift hall. Darker between them, so light leads
the way. At most 30 lights, no light shadows.

LIMITS
At most 240,000 triangles and 450 draw calls in the worst view (281,000 and 555 before),
measured in Studio with FloorController at phone range. Every mesh on Box collision.
Walls and floors that players touch are simple blocks. Repeat kit pieces.

HOW TO WORK
Put the lobby in its own builder, tools/studio/BuildLobby.luau. Move replaced code to
archive/ with the date. Work area by area. Stop after the grey box and show pictures from
eye height at the entrance, reception, lift hall, bar and shops. Continue only after Fluxy
says yes. Do not playtest or commit without asking.

DONE WHEN
A new player finds the kiosks and the lift without a map, every room has a reason to be
there, and the limits are met.
```

## Prompt 3: section floors, Evergreen inside a hotel
The rooms are built as a grey box on all three floors. What is left of this prompt: the differences between the floors, tech
parts, flood marks and the finish.

The Evergreen look and the props stay. The floors get the missing hotel around them, so the plants look like they are
taking over a real building.

```text
GOAL
Turn floors 1 to 3 from open gardens into hotel floors of a new-tech building that plants
have taken over. Keep the Evergreen solarpunk style and all current models.

READ FIRST
The same files as the lobby prompt. Use the same building kit and grid as the lobby.

KEEP EXACTLY
The three station positions, both lifts, the boss plaza in front of the lift, the pool, the
stairs, all markers, the light and the blue haze.

BUILD
1. Guest wing along the two lift sides: two levels of room fronts with doors, numbers and
   small balconies. 2 rooms per floor can be entered, the rest are fronts.
2. One hotel place around each station, so each station is easy to remember:
   station 1 spa and plant house, station 2 ballroom, station 3 restaurant kitchen.
   Half walls and a canopy, at least 3 ways out.
3. One service corridor between two stations: concrete, pipes, cables, server racks. It is
   shorter but narrow, so it is a risk during a wave.
4. New-tech parts: glass floor strips with cables, wall screens, SGI cameras, robot docks
   where the waves come from.
5. Columns, grid ceiling and balcony edges from the kit. Plants grow over them. Cut the
   hanging vines by a third.
6. Bigger chargers with a yellow light beam seen from the whole floor. No blue orbs within
   100 studs of a station.

EACH FLOOR IS DIFFERENT, NAMED AFTER ITS BOSS
Floor 1, Pruner: tidy hotel garden, cut hedges, first waterline on the walls.
Floor 2, Sprinkler: pipes, wet tiles, puddles, water dripping from the ceiling.
Floor 3, Overgrowth: roots break the marble and the walls, darker, red SGI eyes.

SURVIVAL RULES
About 60% open, 25% covered, 15% rooms. Every room and corridor has 2 or more ways out.
Main paths and boss areas at least 40 wide and 30 high, because the biggest boss needs it.
Players can always see either a station beam or the lift. Lit posts mark every way out of
the water. No place where water and robots cannot reach.

LIMITS
No floor heavier than today: 257,000 triangles and 420 draw calls on floor 1.

HOW TO WORK
Floor 1 only, grey box first, then pictures, then Fluxy decides. Floors 2 and 3 after that.
```
