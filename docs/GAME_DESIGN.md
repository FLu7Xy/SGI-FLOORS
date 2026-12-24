# SGI FLOORS: game design

Last updated: 2026-12-24. If the code and this file disagree, stop and ask.
Labels: DECIDED = agreed with Fluxy. PLACEHOLDER = works for now, not final. OPEN = needs an answer.

## 1. In one paragraph
1-4 players are locked in a flooded high-tech hotel run by SGI, a mad AI. To go up they must charge three fuses per
floor. Charging takes so much power that SGI notices: it raises the water and sends robots. The team has to hold out,
carry the fuses to the lift, survive the boss that wakes up, and leave before the floor is under water. (DECIDED)

## 2. Core loop (DECIDED)
1. Arrive on a floor, walk around the pool to a station
2. Solve the station's puzzle, the charger starts
3. SGI notices: water rises, a wave of robots comes
4. Take the charged fuse, the next station starts (3 stations)
5. Put 3 fuses into the lift. It powers up slowly and the boss wakes up
6. Survive, get in, ride one floor up

One floor: about 4 minutes for a perfect bot, expected 5-7 for people. (PLACEHOLDER)

## 3. First 5 minutes of a new player
Ground floor: pick a weapon at a kiosk, read one sign, step into the lift. The first floor is the tutorial: a marker
always shows the next goal. OPEN: test if new players understand it without help.

## 4. Map
| Area | Theme | What is there | State |
| --- | --- | --- | --- |
| Ground floor | Hotel lobby | Safe zone, weapon kiosks, signs, pool | Grey box |
| Floors 1-3 | Section 1, Evergreen | 3 stations, floor boss (floor 3: section boss) | Grey box |
| Floors 4-6 | Section 2, Spark | | Later |
| Floors 7-9 | Section 3, Deep Freeze | | Later |
| Bridge | Mid safe zone | No fight, water stops, shop, an NPC gives the 3 fuses | Later |
| Floors 10-18 | Sections 4-6, final boss SGI | | After release |

- Every floor is the same plan turned around: arrive on one side, lift on the other side. (DECIDED, from the drawing)
- Every floor and the whole building must feel like a colony: a small city around the water. (DECIDED)
- Size: a floor is 1280 x 1280 studs and 192 high, the pool 600 wide and open through all floors. (Numbers PLACEHOLDER)
- The water is so wide on purpose: crossing it must be a real choice, with special tools. (DECIDED, see 13)
- No walls, gates or barriers inside a floor. (DECIDED)
- The three stations sit far out on their own arms: north-west, north, north-east. A tall yellow light marks each one.
  The boss waits in front of the lift. (DECIDED, from the drawing)
- The order is kept by the puzzles: only the current station can be used.
- Around it: in the south rock waterfalls under a giant tree, two treehouses and two farm towers. On the lift sides open
  rooms under timber balconies with walls of leaves between them. Lounge, ponds, greenhouse, desks with blue star orbs and garden beds on the tiles,
  plant columns, plank ceiling with round flower windows. (Look V1, from Fluxy's seven reference pictures)
- Everything above the ground is scenery. OPEN: may players get up there? It would be a place to hide from water and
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
Inside, Section 1 Evergreen = solarpunk. (DECIDED) Polished hotel floor: white marble tiles with gold seams, black marble paths, gold and black floor roses. Grass only in islands with a curb, about a tenth of the floor. (DECIDED 2026-12-24) Blue glowing star orbs, terrariums, hanging glass drops and root baskets, holograms, butterflies, falling leaves. Timber, stone, running water, one giant tree, open rooms, solar flowers, plants everywhere. No walls full of lit windows: Fluxy finds them ugly. (DECIDED 2026-12-24)
Outer walls of every floor: solid at the bottom (0 to 44) and the top (152 to 188), one big band of glass with wide panes in the middle. (DECIDED 2026-12-24)
Light of Section 1: jungle in soft yellow light, golden sky, blue haze in the distance, bright enough to play in. (DECIDED 2026-12-24) OPEN: every later section gets its own light. The light is the same everywhere so far, because only Section 1 exists.
Robots are SGI's garden machines. Red eye = under SGI's control, yellow eye and red outline = about to hit, dark eye = asleep. (Look V1)

## 12. Not in version 1
Boats, water monsters, quests, crafting, day and night, hard mode, lucky wheel, sections 4-6.

## 13. Later
- Movement tools for the big floors: fast walking shoes, skates, surfing across the water. (DECIDED direction, not built.
  Until then the walk past all stations takes about 105 s per floor)
- SGI changes the rules by how the team plays (idea, not agreed)
- New weapons and abilities (DECIDED direction)

## 14. Open questions
- [ ] Final name, and what SGI stands for
- [ ] Is it right that floor bosses only need to be survived?
- [ ] What happens on floor 3 after the lift: today it is the win screen
- [ ] Name of the rare currency
