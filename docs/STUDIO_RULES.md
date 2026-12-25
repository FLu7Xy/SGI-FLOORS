# Working in Roblox Studio through MCP

## Safety
- Small edits only: one floor or one area per call. Big bulk edits crashed Studio in the last project.
- Save after every finished edit. Announcing a save is not saving.
- Note the place version before any large change.

## Playtest
- Only when Fluxy says to test. Save the place first.
- Move fast to save time: raise your own walk speed in the running test, or jump with the dev commands (README).
- Studio crashed or hangs on the crash page: end the Studio task yourself, wait 10 seconds, start it again and go on.
- It crashes often: stop playtesting, do not spend more time on it, and say what was not tested.

## Scripts
- src/ in the repo is the truth. A script changed in Studio is copied back the same session.
- Required modules are cached. Require a fresh :Clone() after editing one.
- execute_luau has its own module copies, so it cannot see live game state. Use the dev commands.
- Before changing a player's saved values in a test, write down the old ones.

## Map contract
- Workspace.Map has the attributes WaterMin, WaterMax, WaterCabins and the folders Floor0..Floor3.
- The minimap draws the pool from the attributes HoleHalf and HoleCut of Workspace.Map (BuildMap.shell sets them).
- ReplicatedStorage.SGIAnims holds the animation clips. Never edit them by hand: BuildAnims.all() writes them again.
- Every floor folder has the attributes Floor and SurfaceY and a Markers folder (names: see MapService).
- The look can change freely. Do not rename or delete markers. Doors and gates are the parts in Markers.
- Lift doors: the marker (DepartDoor, ArrivalDoor) is invisible. Its children with the attribute Slide are the steel leaves, the child
  Display is the small screen (MapService.setDoor, setDisplay). A door without such children slides up by its own height.
- LiftKit builds every lift: lift walls stand at 520, the cabins behind them lie inside the outer wall (544). Nothing may stick out.
- Fuse machines: TechRoom marks what moves with the attribute Role (list at the top of TechRoom.luau). MachineService writes State,
  FillStart and FillEnd on the Charger marker, MachineController draws it. Do not rename the folders Station1..3 in Hall.Inside.
- After a change in LiftKit build BuildMap, BuildLobby and BuildRooms again, after a change in TechRoom only the Station areas.
- The look comes from ServerStorage.Models. BuildMap, BuildHall and BuildExterior copy from it, so never delete that folder.
- The tiles are MaterialVariants (HotelWhite, HotelBlack) in MaterialService. Do not rename them: a part finds its tile by that name.
- The blue haze is the fog of Lighting. An Atmosphere in Lighting switches fog off, so do not add one. The old one is ServerStorage._OldAtmosphere.
- SILL and LINTEL (height of the glass) stand in BuildMap and in BuildHall. Change both.
- The size of a floor stands in more than one builder: OUT, IN and CUT in BuildMap, BuildHall and BuildLobby, OUT and STATIONS also in BuildRooms,
  HOLE in BuildExterior, and the walking points ROUTE in tools/tests/run.luau. Change them together.
- Judge light only with the Studio camera really standing in the room (set CurrentCamera, wait 2 seconds, then take the picture).
  A picture from a given camera position shows far rooms without their lamps. SOFT in HotelKit makes all room lamps weaker.
- HotelKit holds the building pieces and furniture of BuildLobby and BuildRooms. A change there needs both built again.
- Two blocks must not share a face in the same plane, or they flicker.
- BuildMap.floor(n) replaces the whole floor n, also changes made by hand. After floor(0) run BuildLobby, after floor(1) to (3) run BuildHall, then BuildRooms.
- BuildLobby.area("Reception") replaces one area of the lobby only. Lobby.names() lists them. BuildRooms.area(1, "Library") does the same on a section floor.
- BuildHall.floor(n) deletes the rooms of BuildRooms too, because they lie in Hall.Inside. Run BuildRooms.floor(n) again.
- BuildRooms puts a red rim under every EnemySpawn marker. After moving one: BuildRooms.area(n, "Docks").
- Floor0 has two start markers: Entrance (first visit) and Spawn (near the lift). RunDirector picks one.
- Floor0 is built turned by 180 degrees. In the world the entrance is south (+Z) and the lift is west (-X).
- BuildExterior steps replace their own model in Workspace.Exterior, also changes made by hand. They never touch Workspace.Map.
- No Terrain ground near the building: WaterService writes voxels there. The outside ground is Parts.
- The default Baseplate and SpawnLocation are in ServerStorage/_OldTemplate.
