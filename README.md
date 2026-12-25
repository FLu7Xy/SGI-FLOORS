# SGI FLOORS (working name)

Co-op escape game for Roblox. A hotel run by the AI "SGI" floods from the pool in the middle. Charge 3 fuses per
floor, survive, take the lift up. Built so far: ground floor + Section 1 (floors 1-3), all grey boxes.

## Everyday work without VS Code

1. Open **SGI FLOORS** in Studio and keep the Claude desktop app open.
2. Ask Claude for the change. It edits the file in this folder and puts the same change into Studio.
3. Save the place, press Play and say what happened.
4. Say yes to the commit. Claude commits to `main` in this folder.
5. Upload it: **Sync** in VS Code, or in PowerShell:

```powershell
cd "G:\VSCODE\ROBLOX\SGI FLOORS"
git push
```

## First time on a PC (with VS Code and Rojo)

1. Clone or pull this repo and open the folder in VS Code. Install the recommended extensions when it asks.
2. In the VS Code terminal: `rokit install` (gets the exact Rojo, Selene, StyLua and Lune versions).
3. Press **Ctrl+Shift+B** ("Rojo: Serve").
4. In Studio open **SGI FLOORS**, open the Rojo plugin, press **Connect** and accept the changes.
5. Save the place in Studio. Now press Play.

Code goes one way: repo -> Studio. The map lives in the Studio place, not in Rojo.

## Test shortcuts (Studio only)

Start a playtest, switch the command bar to **Server** and run for example:

```lua
print(game.ServerStorage.Dev:Invoke("help"))
game.ServerStorage.Dev:Invoke("god")       -- no damage, on/off
game.ServerStorage.Dev:Invoke("solve")     -- solve the current puzzle
game.ServerStorage.Dev:Invoke("start")     -- switch on the fuse machine that has power
game.ServerStorage.Dev:Invoke("skip")      -- end the filling or lift timer
game.ServerStorage.Dev:Invoke("fuses")     -- all 3 fuses into the lift
game.ServerStorage.Dev:Invoke("boss")      -- destroy the awake boss
game.ServerStorage.Dev:Invoke("floor", 3)  -- jump to floor 3
```

## Where things are

| Folder | What |
| --- | --- |
| `src/ReplicatedStorage/Shared/Config` | Every number and every text. Balance the game here |
| `src/ServerScriptService/Services` | One service per system. `RunDirector` decides what happens when |
| `src/StarterPlayer/StarterPlayerScripts/Controllers` | HUD, screens, SGI, effects, weapon input |
| `tools/studio/BuildMap.luau` | Builds the grey-box map in Studio |
| `tools/studio/BuildModels.luau` | Turns uploaded models into templates in ServerStorage.Models |
| `art/models/` | Blender scripts, FBX files and previews of every model |
| `art/textures/` | Scripts and pictures of the floor tiles, the sky and the effects |
| `tools/studio/HotelKit.luau` | Walls, columns, lamps and furniture of the hotel. BuildLobby and BuildRooms build with it |
| `tools/studio/BuildLobby.luau` | Builds the hotel lobby on the ground floor, area by area |
| `tools/studio/BuildRooms.luau` | Builds the hotel rooms on floors 1 to 3: guest wings, spa, ballroom, kitchen, staff corridor, library |
| `tools/studio/LiftKit.luau` | The lifts: steel doors, floor display, cabin, lift wall |
| `tools/studio/TechRoom.luau` | SGI's tech room with the fuse machine, one per station |
| `docs/BUILDING_PLAN.md` | How the building should look, the build order and the building prompts |
| `tools/studio/BuildHall.luau` | Fills floors 1 to 3: tiles, paths, columns, balconies, plants, orbs, effects, roof. Also the golden-hour light and the shadows |
| `tools/studio/BuildExterior.luau` | Builds the outside: tower, glass base, park, city, evening light |
| `tools/tests/run.luau` | Plays whole runs with bots, without Studio |
| `tools/studio/BuildAnims.luau` | Makes the animation clips in ReplicatedStorage.SGIAnims. Written by `art/anims/mk_specs.py` |
| `art/anims/` | The poses of every clip (`clips.py`), a preview without Blender (`preview.py`, `gif.py`) and the pictures |
| `docs/` | Game design, progress, Studio rules, assets, lessons |

## Checks

```txt
stylua --check src tools
selene src
rojo build default.project.json -o build/test.rbxl
lune run tools/tests/run          all scenarios (some minutes)
lune run tools/tests/run solo     one scenario: solo, revive, drown, leaving, misuse, moves, balance
```

## Rebuild the map (deletes hand-made changes on that floor!)

Studio command bar, in edit mode: `require(game.ServerStorage.Tools.BuildMap:Clone()).floor(1)`
and after that always `require(game.ServerStorage.Tools.BuildHall:Clone()).floor(1)`, because BuildMap replaces the whole floor,
and then `require(game.ServerStorage.Tools.BuildRooms:Clone()).floor(1)`, because BuildHall replaces the rooms
Ground floor: `require(game.ServerStorage.Tools.BuildMap:Clone()).floor(0)`, then `require(game.ServerStorage.Tools.BuildLobby:Clone()).floor()`
Then `.shadows()` of BuildHall once. `.materials()` (tiles) and `.light()` (sky, light, haze) only when their numbers changed

Animations after a change in `art/anims/clips.py`: `python3 art/anims/mk_specs.py` (needs numpy, scipy, opencv), then in Studio
`require(game.ServerStorage.Tools.BuildAnims:Clone()).all()`. The moment of a hit stands twice: marker Hit in the clip and WindUp in WeaponConfig

Outside, one step at a time: `require(game.ServerStorage.Tools.BuildExterior:Clone()).ground()`, then `.base()`, `.tower()`, `.park()`, `.city()`, `.sky()`
