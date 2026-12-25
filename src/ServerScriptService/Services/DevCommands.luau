--!strict
-- Test shortcuts, Studio only. In a playtest switch the command bar to SERVER and run for example:
--   game.ServerStorage.Dev:Invoke("solve")
-- Commands: solve | start | skip | fuses | boss | floor <n> | god | heal | scrap | reset | help

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local EconomyService = require(script.Parent.EconomyService)
local EnemyService = require(script.Parent.EnemyService)
local FuseService = require(script.Parent.FuseService)
local PlayerService = require(script.Parent.PlayerService)
local PuzzleService = require(script.Parent.PuzzleService)
local RunDirector = require(script.Parent.RunDirector)

local DevCommands = {}

local commands: { [string]: { Help: string, Run: (any) -> () } } = {
	solve = {
		Help = "solve the current puzzle",
		Run = function()
			PuzzleService.solveNow()
		end,
	},
	start = {
		Help = "switch on the fuse machine that has power",
		Run = function()
			RunDirector.devStartMachine()
		end,
	},
	skip = {
		Help = "end the filling or lift timer now",
		Run = function()
			RunDirector.devSkipTimer()
		end,
	},
	fuses = {
		Help = "put all 3 fuses into the lift",
		Run = function()
			FuseService.fillLift()
		end,
	},
	boss = {
		Help = "destroy the awake boss",
		Run = function()
			for _, robot in EnemyService.targets() do
				if robot.Boss then
					EnemyService.damage(robot, 1e9, nil, nil)
				end
			end
		end,
	},
	floor = {
		Help = "floor <1-3>: jump to a floor",
		Run = function(number)
			RunDirector.devGoToFloor(tonumber(number) or 1)
		end,
	},
	god = {
		Help = "switch damage off or on for everyone",
		Run = function()
			for _, player in Players:GetPlayers() do
				player:SetAttribute("God", not player:GetAttribute("God"))
			end
		end,
	},
	heal = {
		Help = "full health",
		Run = function()
			for _, player in Players:GetPlayers() do
				PlayerService.heal(player, 1000)
			end
		end,
	},
	scrap = {
		Help = "+100 scrap",
		Run = function()
			EconomyService.addTeam(100)
		end,
	},
	reset = {
		Help = "back to the ground floor",
		Run = function()
			RunDirector.devReset()
		end,
	},
}

function DevCommands.start()
	if not RunService:IsStudio() then
		return
	end
	local remote = Instance.new("BindableFunction")
	remote.Name = "Dev"
	remote.OnInvoke = function(name: any, argument: any): string
		local command = commands[tostring(name)]
		if command then
			command.Run(argument)
			return "ok: " .. command.Help
		end
		local lines: { string } = {}
		for id, entry in commands do
			table.insert(lines, `{id} - {entry.Help}`)
		end
		table.sort(lines)
		return table.concat(lines, "\n")
	end
	remote.Parent = ServerStorage
end

return DevCommands
