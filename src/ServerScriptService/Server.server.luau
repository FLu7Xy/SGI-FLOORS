--!strict
-- The only server entry point: starts the services in order and runs their steps.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

require(ReplicatedStorage:WaitForChild("Shared").Net) -- creates the remotes first

local Services = script.Parent:WaitForChild("Services")
local BossService = require(Services.BossService)
local CombatService = require(Services.CombatService)
local DataService = require(Services.DataService)
local DevCommands = require(Services.DevCommands)
local EnemyService = require(Services.EnemyService)
local MapService = require(Services.MapService)
local MoveService = require(Services.MoveService)
local PlayerService = require(Services.PlayerService)
local ProjectileService = require(Services.ProjectileService)
local PuzzleService = require(Services.PuzzleService)
local RunDirector = require(Services.RunDirector)
local WaterService = require(Services.WaterService)

local SLOW_STEP = 0.1 -- run logic, players, puzzles

if not workspace:FindFirstChild("Map") then
	error("Workspace.Map is missing. Build it with tools/studio/BuildMap.luau (see README).")
end

local runFolder = Instance.new("Folder")
runFolder.Name = "RunObjects"
runFolder.Parent = workspace

MapService.start()
PlayerService.start()
EnemyService.start(runFolder)
WaterService.start(MapService.map())
CombatService.start()
MoveService.start()
RunDirector.start(runFolder)
DevCommands.start()

-- Saves load last, when everything that listens is ready. A loaded save lets the player spawn.
DataService.onLoaded(function(player)
	PlayerService.admit(player)
end)
DataService.start()

local sinceSlow = 0
RunService.Heartbeat:Connect(function(deltaTime: number)
	EnemyService.step(deltaTime)
	BossService.step(deltaTime)
	ProjectileService.step(deltaTime)
	WaterService.step(deltaTime, PlayerService.lowest())
	sinceSlow += deltaTime
	if sinceSlow >= SLOW_STEP then
		PlayerService.step(sinceSlow, RunDirector.surfaceY())
		PuzzleService.step(sinceSlow)
		CombatService.step()
		RunDirector.step()
		sinceSlow = 0
	end
end)
