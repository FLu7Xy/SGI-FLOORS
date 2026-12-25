--!strict
-- The lifts. Each floor has an arrival cabin and a departure cabin. A ride moves the players inside from
-- one cabin to the next one, at the same spot in the cabin, while their screens shake.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local RunConfig = require(Shared.Config.RunConfig)
local RunState = require(Shared.RunState)
local MapService = require(script.Parent.MapService)
local PlayerService = require(script.Parent.PlayerService)

local LiftService = {}

local READY = Color3.fromRGB(255, 205, 70) -- yellow = the way
local QUIET = Color3.fromRGB(150, 200, 220)

local function name(floor: number): string
	return if floor == 0 then "L" else tostring(floor)
end

local boardEnd: number? = nil

function LiftService.openDeparture(floor: number)
	boardEnd = nil
	RunState.set("BoardEnd", 0)
	MapService.setOpen(floor, "DepartDoor", true)
	MapService.setDisplay(floor, "DepartDoor", `{name(floor)} ▲`, READY)
end

-- What stands over the lift doors of a floor while nothing moves.
function LiftService.resetDisplays(floor: number)
	MapService.setDisplay(floor, "DepartDoor", "- -", QUIET)
	MapService.setDisplay(floor, "ArrivalDoor", name(floor), QUIET)
end

-- Call every step while a departure cabin is open. Returns the riders when it leaves.
function LiftService.board(floor: number): { Player }?
	local zone = MapService.marker(floor, "DepartZone")
	local alive = PlayerService.alive()
	local inside: { Player } = {}
	for _, player in alive do
		local root = PlayerService.root(player)
		if root and MapService.isInside(zone, root.Position) then
			table.insert(inside, player)
		end
	end
	if #inside == 0 then
		if boardEnd then
			boardEnd = nil
			RunState.set("BoardEnd", 0)
		end
		return nil
	end
	local now = workspace:GetServerTimeNow()
	local wait = if #inside == #alive then RunConfig.Boarding.FullSeconds else RunConfig.Boarding.PartialSeconds
	local leaveAt = math.min(boardEnd or math.huge, now + wait)
	if leaveAt ~= boardEnd then
		boardEnd = leaveAt
		RunState.set("BoardEnd", leaveAt)
	end
	if now < leaveAt then
		return nil
	end
	boardEnd = nil
	RunState.set("BoardEnd", 0)
	return inside
end

function LiftService.depart(floor: number, riders: { Player })
	MapService.setOpen(floor, "DepartDoor", false)
	MapService.setDisplay(floor, "DepartDoor", `{name(floor + 1)} ▲`, QUIET)
	for _, player in riders do
		Net.Ride:FireClient(player, RunConfig.RideSeconds)
	end
end

function LiftService.moveRiders(riders: { Player }, fromFloor: number, toFloor: number)
	local from = MapService.marker(fromFloor, "DepartZone").CFrame
	local to = MapService.marker(toFloor, "ArrivalZone").CFrame
	for _, player in riders do
		local root = PlayerService.root(player)
		if root and root.Parent then
			local offset = from:ToObjectSpace(root.CFrame)
			root.AssemblyLinearVelocity = Vector3.zero;
			(root.Parent :: Model):PivotTo(to * offset)
		end
	end
end

return LiftService
