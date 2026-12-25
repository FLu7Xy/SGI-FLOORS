# SGI FLOORS: game design

Last updated: 2026-12-25. If the code and this file disagree, stop and ask.
Labels: DECIDED = agreed with Fluxy. PLACEHOLDER = works for now, not final. OPEN = needs an answer.

## 1. In one paragraph
1-4 players are locked in a flooded high-tech hotel run by SGI, a mad AI. To go up they must fill three fuses per
floor. A fuse machine takes so much power that SGI notices: it raises the water and sends robots. The team has to hold out,
carry the fuses to the lift, survive the boss that wakes up, and leave before the floor is under water. (DECIDED)

## 2. Core loop (DECIDED)
1. Arrive on a floor, walk around the pool to a tech room (3 on every floor)
2. Solve the puzzle in front of it: the fuse machine gets power
3. Get ready, then start the machine yourself. That wakes SGI: the water rises and waves of robots come without a break
   until the fuse is full (DECIDED 2026-12-25)
4. Take the full fuse. On the way to the next tech room only a few robots come (DECIDED 2026-12-25)
5. Put 3 fuses into the lift. It powers up slowly and the boss wakes up
6. Survive, get in, ride one floor up

One floor: about 4 minutes for a perfect bot, expected 5-7 for people. (PLACEHOLDER)

## 3. First 5 minutes of a new player
First visit: start at the hotel entrance, pick a weapon at a kiosk left of it, walk past the pool to the lift. Later visits
start near the lift. (DECIDED 2026-12-25) The first floor is the tutorial: a marker
always shows the next goal. OPEN: test if new players understand it without help.

## 4. Map
| Area | Theme | What is there | State |
| --- | --- | --- | --- |
| Ground floor | Resort hotel lobby, no Evergreen (DECIDED 2026-12-25) | Safe zone: entrance, reception, weapon kiosks, lift hall, lounge, bar, restaurant, shops, showroom, staff wing, balcony, pool | Grey box |
| Floors 1-3 | Section 1, Evergreen inside a hotel | 3 tech rooms (inside the spa, ballroom and kitchen, in another order on every floor), guest wings, staff corridor, library, floor boss (floor 3: section boss) | Rooms are a grey box, plants have the V1 look |
| Floors 4-6 | Section 2, Spark | | Later |
| Floors 7-9 | Section 3, Deep Freeze | | Later |
| Bridge | Mid safe zone | No fight, water stops, shop, an NPC gives the 3 fuses | Later |
| Floors 10-18 | Sections 4-6, final boss SGI | | After release |

- Every floor is the same plan turned around: arrive on one side, lift on the other side. (DECIDED, from the drawing)
- Every floor and the whole building must feel like a colony: a small city around the water. (DECIDED)
- Size: a floor is 1088 x 1088 studs and 192 high, the pool 512 wide and open through all floors. (DECIDED 2026-12-25: a little
  tighter than before, that was 1280 and 600. Exact numbers PLACEHOLDER)
- The water is so wide on purpose: crossing it must be a real choice, with special tools. (DECIDED, see 13)
- Walls are allowed inside a floor, locked gates are not. Every fight room has two ways out. (DECIDED 2026-12-25, before
  that: no walls at all) Neither one open hall nor a maze: about 60% open, 25% covered, 15% rooms.
- How the building looks and the building prompts: docs/BUILDING_PLAN.md
- The three stations sit far out on their own arms: north-west, north, north-east. A tall yellow light marks each one.
  The boss waits in front of the lift. (DECIDED, from the drawing)
- The order is kept by the puzzles: only the current station can be used.
- Paths: one ring of black marble runs parallel to the pool, straight arms lead to the stations and lifts, a round plate lies
  on every joint. Light lines end at the plates and never cross. No other black floor next to a path. (DECIDED 2026-12-25)
- Hotel rooms on every section floor: guest wings with two storeys along both lift sides (two connected rooms per side can be
  entered), a covered court around every tech room, a staff corridor as the short but narrow way between
  stations 1 and 2, an open library between stations 2 and 3. Red rims on the floor show where robots arrive. (DECIDED 2026-12-25)
- Tech room: behind every court, 88 wide, 44 deep, 30 high, with a wide front door and one door on each side. In it stands
  the fuse machine: a big battery with glass tubes, the energy inside rises like a liquid while the fuse fills. White light
  normally, red while SGI is angry. (DECIDED 2026-12-25, look from Fluxy's pictures)
- Lifts are inside the building: steel doors that slide open, a floor display, call button, plants, a cabin with wood walls
  and a steel handrail. Next to the working one stands a closed one, in the lobby four. (DECIDED 2026-12-25)
- Around it: in the south rock waterfalls under a giant tree, two treehouses and two farm towers. On the lift sides open
  rooms on the timber balconies above the guest wings. Lounge, ponds, greenhouse, desks with blue star orbs and garden beds on the tiles,
  plant columns, plank ceiling with round flower windows. (Look V1, from Fluxy's seven reference pictures)
- Players can walk on the balcony of the lobby. (DECIDED 2026-12-25)
- On the section floors everything above the ground is scenery. OPEN: may players get up there? It would be a place to hide from water and
  bosses.
- The grand stairs run along the south window of the arena, closed by a glass screen. (PLACEHOLDER)
- Stairs open only after the lift reached the next floor, for players who were left behind. (DECIDED: only for going back)

## 5. Threats
- Water: 1st fuse -> 114 studs below the floor, 2nd -> 57, 3rd -> 3, lift ready -> knee high, then it keeps rising. (PLACEHOLDER)
- Under water: 20 s of air, then damage. (PLACEHOLDER)
- No health left: down for 30 s, a teammate can revive. Then out until the next floor. (PLACEHOLDER)
- Alone: get back up twice per run. (PLACEHOLDER)
- Everybody down or out: the run is lost, back to the ground floor.
- Never allowed: losing a fuse for good, dying without a warning.

- Waves: while a machine fills (35, 40, 45 s on floor 1, 2, 3) a new wave starts every 10 s, never more than 12 robots at once. Points per
  wave at fuse 1, 2, 3: floor 1 has 3, 3, 4, floor 2 has 4, 5, 6, floor 3 has 6, 7, 8, and 50% more for every extra player. (PLACEHOLDER)
- On the way: one or two robots every 9 s, at most 3 alive (one more per extra player), until somebody is in the next
  tech room, and after the 3rd fuse until all fuses are in the lift. (PLACEHOLDER)

Robots (names PLACEHOLDER): Trimmer (fast, close), Sprayer (shoots), Mower (slow, hits hard).

| Boss | Floor | Attacks | Must be beaten? |
| --- | --- | --- | --- |
| Pruner | 1 | Slam, Summon | No, only survive |
| Sprinkler | 2 | Charge, Spray, Slam | No, only survive |
| Overgrowth | 3 (section boss) | Slam, Charge, Spray, Roots, Summon, faster below 50% | Yes |

## 6. Puzzles (PLACEHOLDER)
One of each per floor in random order: Breakers (turn all green, neighbours flip too), Sequence (repeat the colours),
Plates (light 3 plates at the same time, works alone and in a team).

## 7. Weapons (PLACEHOLDER)
Shock Baton (close) and Pulse Blaster (far, 16 shots). Free choice on the ground floor, the choice is saved.
Strong attack, one per weapon (DECIDED 2026-12-24 that they exist, all numbers PLACEHOLDER):
- Baton, heavy swing: hits everything in front after 0.4 s, 70 damage, again after 2.5 s.
- Blaster, loaded shot: hold for 0.9 s and let go, 70 damage, goes through a row of robots, uses 4 shots.

Dash for everybody (DECIDED 2026-12-24, numbers PLACEHOLDER): about 18 studs in the walking direction, again after 2.5 s.
No protection from damage, not while swimming.

| | Keyboard | Gamepad | Touch |
| --- | --- | --- | --- |
| Attack | Mouse / F | R2 | ATTACK |
| Strong attack | R | L2 | HEAVY / CHARGE |
| Dash | Q | B | DASH |
| Large map | M or click on it | D-pad up | tap on it |

## 8. Money
| Money | From | For | Kept? |
| --- | --- | --- | --- |
| Scrap | robots and bosses, whole team | heal station on every floor (25 for 50 health) | No |
| Rare currency (name OPEN) | section boss | ground floor shop, later | Yes |

## 9. SGI
Talks at every important moment as a red eye over the pool, with typed subtitles. (DECIDED: like Ultron)
Lines are in Shared/Config/SGIConfig. (PLACEHOLDER writing)

## 10. Robux
OPEN. Never sold: anything that removes the danger.

## 11. Style
Outside (from Fluxy's reference picture): tall glass tower in two halves with a golden atrium between them, hanging gardens, solar panels and a lotus crown, wide warm glass base, park, pale low-poly city, early evening.
The building: a five-star resort hotel run by a tech company. (DECIDED 2026-12-25) Real layout, proportions, materials and light, low-poly models. References for the building: Control, Control Resonant, Abiotic Factor, The Last of Us.
Lobby: pale stone, walnut, brass, black marble paths, grid ceiling, small trees in stone pots only. Red = SGI and nothing else, yellow = the way and nothing else. (DECIDED 2026-12-25)
Inside, Section 1 Evergreen = solarpunk inside a hotel. (DECIDED) Floor 1 tidy garden, floor 2 pipes and puddles, floor 3 roots and darkness, after their bosses. (DECIDED 2026-12-25, not built) Polished hotel floor: white marble tiles with gold seams, black marble paths, gold and black floor roses. Grass only in islands with a curb, about a tenth of the floor. (DECIDED 2026-12-24) Blue glowing star orbs, terrariums, hanging glass drops and root baskets, holograms, butterflies, falling leaves. Timber, stone, running water, one giant tree, open rooms, solar flowers, plants everywhere. No walls full of lit windows: Fluxy finds them ugly. (DECIDED 2026-12-24)
Outer walls of every floor: solid at the bottom (0 to 44) and the top (152 to 188), one big band of glass with wide panes in the middle. (DECIDED 2026-12-24)
Light of Section 1: jungle in soft yellow light, golden sky, blue haze in the distance, bright enough to play in. (DECIDED 2026-12-24) OPEN: every later section gets its own light. The light is the same everywhere so far, because only Section 1 exists.
Robots are SGI's garden machines. Red eye = under SGI's control, yellow eye and red outline = about to hit, dark eye = asleep. (Look V1)

## 12. Not in version 1
Boats, water monsters, quests, crafting, day and night, hard mode, lucky wheel, sections 4-6.

## 13. Later
- Movement tools for the big floors: fast walking shoes, skates, surfing across the water. (DECIDED direction, not built.
  Until then the walk past all stations takes about 90 s per floor)
- SGI changes the rules by how the team plays (idea, not agreed)
- New weapons and abilities (DECIDED direction)

## 14. Open questions
- [ ] Final name, and what SGI stands for
- [ ] Is it right that floor bosses only need to be survived?
- [ ] What happens on floor 3 after the lift: today it is the win screen
- [ ] Name of the rare currency
