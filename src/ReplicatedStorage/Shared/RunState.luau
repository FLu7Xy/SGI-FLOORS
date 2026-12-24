--!strict
-- The run state everyone can see: attributes on one Configuration in ReplicatedStorage.
-- Only the server writes. Times are workspace:GetServerTimeNow() values, so clients count down by themselves.
--
-- Phase            "Lobby" | "Riding" | "Stations" | "LiftCharging" | "LiftReady" | "Victory" | "Defeat"
-- Floor            0 = ground floor, 1.. = floors
-- Objective        text for the HUD
-- FusesInserted    0..3
-- TimerLabel, TimerEnd, TimerTotal   the bar under the objective ("" = hidden)
-- BoardEnd         when the lift leaves (0 = nobody inside)
-- WaterFrom, WaterTo, WaterStart, WaterDuration   see Util/WaterMath
-- WaterWet         true = Terrain water under the floors too, false = clients show flat sheets there
-- FloorY           surface height of the current floor
-- BossName, BossHealth, BossMaxHealth   ("" = no boss bar)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local NAME = "RunState"

local function find(): Instance
	if RunService:IsServer() then
		local found = ReplicatedStorage:FindFirstChild(NAME)
		if found then
			return found
		end
		local created = Instance.new("Configuration")
		created.Name = NAME
		created.Parent = ReplicatedStorage
		return created
	end
	return ReplicatedStorage:WaitForChild(NAME)
end

local instance = find()

local RunState = { Instance = instance }

function RunState.set(name: string, value: any)
	if instance:GetAttribute(name) ~= value then
		instance:SetAttribute(name, value)
	end
end

function RunState.get(name: string): any
	return instance:GetAttribute(name)
end

function RunState.number(name: string): number
	local value = instance:GetAttribute(name)
	return if type(value) == "number" then value else 0
end

function RunState.text(name: string): string
	local value = instance:GetAttribute(name)
	return if type(value) == "string" then value else ""
end

return RunState
