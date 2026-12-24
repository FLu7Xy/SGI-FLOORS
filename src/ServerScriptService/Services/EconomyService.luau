--!strict
-- Scrap: money inside a run. Earned by the whole team, lost when the run ends. Also the heal stations.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local Net = require(Shared.Net)
local MapService = require(script.Parent.MapService)
local PlayerService = require(script.Parent.PlayerService)

local EconomyService = {}

local scrap: { [Player]: number } = {}

local function set(player: Player, amount: number)
	scrap[player] = amount
	player:SetAttribute("Scrap", amount)
end

function EconomyService.addTeam(amount: number)
	for _, player in PlayerService.joined() do
		set(player, (scrap[player] or 0) + amount)
	end
end

function EconomyService.spend(player: Player, amount: number): boolean
	local have = scrap[player] or 0
	if amount <= 0 or have < amount then
		return false
	end
	set(player, have - amount)
	return true
end

function EconomyService.resetRun()
	for _, player in Players:GetPlayers() do
		set(player, 0)
	end
end

local function useMedStation(player: Player, station: BasePart)
	local root = PlayerService.root(player)
	if not root or not PlayerService.isAlive(player) or (root.Position - station.Position).Magnitude > 16 then
		return
	end
	if (scrap[player] or 0) < GameConfig.Scrap.HealCost then
		Net.Toast:FireClient(player, `You need {GameConfig.Scrap.HealCost} scrap`)
	elseif PlayerService.heal(player, GameConfig.Scrap.HealAmount) then
		EconomyService.spend(player, GameConfig.Scrap.HealCost)
	else
		Net.Toast:FireClient(player, "You are already at full health")
	end
end

function EconomyService.start(lastFloor: number)
	for floor = 1, lastFloor do
		local station = MapService.findMarker(floor, "MedStation")
		if station then
			local prompt = Instance.new("ProximityPrompt")
			prompt.ActionText = `Heal ({GameConfig.Scrap.HealCost} scrap)`
			prompt.ObjectText = "Med station"
			prompt.HoldDuration = 0.4
			prompt.MaxActivationDistance = 9
			prompt.RequiresLineOfSight = false
			prompt.Triggered:Connect(function(player: Player)
				useMedStation(player, station)
			end)
			prompt.Parent = station
		end
	end
	Players.PlayerRemoving:Connect(function(player)
		scrap[player] = nil
	end)
end

return EconomyService
