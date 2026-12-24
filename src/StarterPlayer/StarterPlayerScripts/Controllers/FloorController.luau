--!strict
-- Draws less: hides the rooms of floors the player cannot look into, and small plants that are far away.
-- Only on the player's own screen and only the look: invisible collision blocks stay where they are.
-- BuildHall sorts the pieces: Floor<n>.Hall.Inside = rooms and gardens, the rest of Hall is seen from every floor.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RunState = require(Shared.RunState)
local ViewConfig = require(Shared.Config.ViewConfig)
local WaterMath = require(Shared.Util.WaterMath)

local FloorController = {}

type Group = {
	Parts: { [BasePart]: boolean },
	Effects: { [any]: boolean },
	Centre: Vector3,
	Range: number?,
	Shown: boolean,
}
type Floor = { Y: number, Rooms: { [string]: Group }, Open: { [string]: Group } }

local floors: { [number]: Floor } = {}
local groupOf: { [BasePart]: Group } = {}

local function isEffect(thing: Instance): boolean
	return thing:IsA("Light") or thing:IsA("Beam") or thing:IsA("ParticleEmitter")
end

local function add(groups: { [string]: Group }, thing: Instance)
	if thing:IsA("BasePart") then
		local range = ViewConfig.Range[thing.Name]
		local position, cell = thing.Position, ViewConfig.Cell
		local key = "all"
		local centre = position
		if range then
			local x, y, z = position.X // cell, position.Y // cell, position.Z // cell
			key = `{range}:{x}:{y}:{z}`
			centre = Vector3.new(x + 0.5, y + 0.5, z + 0.5) * cell
		end
		local group = groups[key]
		if not group then
			local new: Group = { Parts = {}, Effects = {}, Centre = centre, Range = range, Shown = true }
			groups[key] = new
			group = new
		end
		group.Parts[thing] = true
		groupOf[thing] = group
		if not group.Shown then
			thing.LocalTransparencyModifier = 1
		end
	elseif isEffect(thing) then
		local part = thing:FindFirstAncestorWhichIsA("BasePart")
		local group = part and groupOf[part]
		if group then
			group.Effects[thing] = true
			if not group.Shown then
				(thing :: any).Enabled = false
			end
		end
	end
end

local function remove(thing: Instance)
	if thing:IsA("BasePart") then
		local group = groupOf[thing]
		if group then
			group.Parts[thing] = nil
			groupOf[thing] = nil
		end
	elseif isEffect(thing) then
		for _, floor in floors do
			for _, groups in { floor.Rooms, floor.Open } do
				for _, group in groups do
					group.Effects[thing] = nil
				end
			end
		end
	end
end

local function watch(folder: Instance, floor: Floor)
	local inside = folder:WaitForChild("Inside")
	local function sort(thing: Instance)
		add(if thing:IsDescendantOf(inside) then floor.Rooms else floor.Open, thing)
	end
	folder.DescendantAdded:Connect(sort)
	folder.DescendantRemoving:Connect(remove)
	for _, thing in folder:GetDescendants() do
		sort(thing)
	end
end

local function set(group: Group, shown: boolean)
	if group.Shown == shown then
		return
	end
	group.Shown = shown
	for part in group.Parts do
		part.LocalTransparencyModifier = if shown then 0 else 1
	end
	for effect in group.Effects do
		effect.Enabled = shown
	end
end

local function update(groups: { [string]: Group }, open: boolean, eye: Vector3, farther: number)
	for _, group in groups do
		local shown = open
		if shown and group.Range then
			local range = group.Range * farther + (if group.Shown then ViewConfig.Slack else 0)
			shown = (eye - group.Centre).Magnitude < range
		end
		set(group, shown)
	end
end

-- Which floors have visible rooms: the own one, the one above on the way up, the one below until it is under water.
function FloorController.look(eye: Vector3, water: number, farther: number)
	local own = 0
	for number, floor in floors do
		if eye.Y > floor.Y - 2 then
			own = math.max(own, number)
		end
	end
	local above = floors[own + 1]
	local below = floors[own - 1]
	local high = floors[own]
		and above
		and (eye.Y - floors[own].Y) / (above.Y - floors[own].Y) > ViewConfig.NextFloorFrom
	local dry = below and water < below.Y + ViewConfig.FloodedBelow
	for number, floor in floors do
		local open = number == own or (number == own + 1 and high == true) or (number == own - 1 and dry == true)
		update(floor.Rooms, open, eye, farther)
		update(floor.Open, true, eye, farther)
	end
end

function FloorController.gather(map: Instance)
	for number = 0, 9 do
		local folder = map:FindFirstChild("Floor" .. number)
		if not folder then
			break
		end
		local hall = folder:WaitForChild("Hall", 20)
		if hall then
			local floor: Floor = { Y = folder:GetAttribute("SurfaceY") :: number, Rooms = {}, Open = {} }
			floors[number] = floor
			watch(hall, floor)
		end
	end
end

function FloorController.start()
	local farther = if UserInputService.TouchEnabled and not UserInputService.MouseEnabled
		then 1
		else ViewConfig.ComputerRange
	task.spawn(function()
		if not game:IsLoaded() then
			game.Loaded:Wait()
		end
		FloorController.gather(workspace:WaitForChild("Map"))
		while true do
			local level = WaterMath.levelAt({
				From = RunState.number("WaterFrom"),
				To = RunState.number("WaterTo"),
				Start = RunState.number("WaterStart"),
				Duration = RunState.number("WaterDuration"),
			}, workspace:GetServerTimeNow())
			local camera = workspace.CurrentCamera
			if camera then
				FloorController.look(camera.CFrame.Position, level, farther)
			end
			task.wait(ViewConfig.CheckEvery)
		end
	end)
end

return FloorController
