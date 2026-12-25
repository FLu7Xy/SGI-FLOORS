--!strict
-- Dash. The player's own device moves the body, as it does for walking and jumping. The server only checks the pace
-- and tells the others, so that they see the effect.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local Net = require(Shared.Net)
local PlayerService = require(script.Parent.PlayerService)

local MoveService = {}

local SLACK = 0.15 -- network jitter

local nextDash: { [Player]: number } = {}

local function onDash(player: Player)
	local now = os.clock()
	if now < (nextDash[player] or 0) - SLACK or not PlayerService.isAlive(player) then
		return
	end
	nextDash[player] = now + GameConfig.Dash.Cooldown
	Net.FastFx:FireAllClients("Dash", { Player = player })
end

function MoveService.start()
	Net.Dash.OnServerEvent:Connect(onDash)
	Players.PlayerRemoving:Connect(function(player)
		nextDash[player] = nil
	end)
end

return MoveService
