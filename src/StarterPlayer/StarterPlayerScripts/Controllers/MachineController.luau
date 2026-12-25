--!strict
-- Makes the fuse machines live on the player's own screen: the energy rises in the glass tubes while a fuse fills up,
-- power lines light up, and the room turns red while SGI is angry.
-- The server only writes State, FillStart and FillEnd on the Charger markers (MachineService). What moves is marked in
-- the map with the attribute Role (tools/studio/TechRoom.luau).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RunConfig = require(Shared.Config.RunConfig)
local RunState = require(Shared.RunState)

local MachineController = {}

local EMPTY = 0.02 -- a little energy always stays visible
local LEVEL = table.freeze({ Off = EMPTY, Armed = 0.12, Full = 1, Empty = EMPTY })
local DRAIN = 0.7 -- how much of a tube can change per second, so nothing jumps
local NO_POWER = Color3.fromRGB(92, 80, 48)
local ENERGY, DEEP = Color3.fromRGB(255, 205, 70), Color3.fromRGB(255, 160, 30)
local ANGRY, ANGRY_DARK = Color3.fromRGB(255, 44, 36), Color3.fromRGB(120, 14, 12)
local PULSE = 5 -- speed of the flicker while a machine fills

type Tube = { Part: BasePart, Foot: CFrame, Full: number, Lying: boolean }
type Machine = {
	Marker: BasePart,
	Tubes: { Tube },
	Power: { BasePart },
	Alarm: { [BasePart]: Color3 }, -- with their normal colour
	AlarmLights: { PointLight },
	RoomLights: { [PointLight]: number }, -- with their normal brightness
	CoreLights: { PointLight },
	Bubbles: { ParticleEmitter },
	Screens: { TextLabel },
	Level: number,
	State: string,
}

local floors: { [number]: { Machine } } = {}

-- The liquid grows from its foot. Round tubes are lying cylinders stood on their end, so they grow along X.
local function tube(part: BasePart): Tube
	local lying = part:IsA("Part") and part.Shape == Enum.PartType.Cylinder
	local size = part.Size
	local half = if lying then CFrame.new(-size.X / 2, 0, 0) else CFrame.new(0, -size.Y / 2, 0)
	local full = part:GetAttribute("Full")
	return {
		Part = part,
		Foot = part.CFrame * half,
		Full = if type(full) == "number" then full else size.Y,
		Lying = lying,
	}
end

local function pour(item: Tube, level: number)
	local high = math.max(0.05, item.Full * level)
	local size = item.Part.Size
	item.Part.Size = if item.Lying then Vector3.new(high, size.Y, size.Z) else Vector3.new(size.X, high, size.Z)
	item.Part.CFrame = item.Foot * (if item.Lying then CFrame.new(high / 2, 0, 0) else CFrame.new(0, high / 2, 0))
end

local function gather(marker: BasePart, room: Instance): Machine
	local machine: Machine = {
		Marker = marker,
		Tubes = {},
		Power = {},
		Alarm = {},
		AlarmLights = {},
		RoomLights = {},
		CoreLights = {},
		Bubbles = {},
		Screens = {},
		Level = -1,
		State = "",
	}
	for _, thing in room:GetDescendants() do
		local role = thing:GetAttribute("Role")
		if role == "Liquid" and thing:IsA("BasePart") then
			table.insert(machine.Tubes, tube(thing))
		elseif role == "Power" and thing:IsA("BasePart") then
			table.insert(machine.Power, thing)
		elseif role == "Alarm" and thing:IsA("BasePart") then
			machine.Alarm[thing] = thing.Color
		elseif role == "AlarmLight" and thing:IsA("PointLight") then
			table.insert(machine.AlarmLights, thing)
		elseif role == "RoomLight" and thing:IsA("PointLight") then
			machine.RoomLights[thing] = thing.Brightness
		elseif role == "CoreLight" and thing:IsA("PointLight") then
			table.insert(machine.CoreLights, thing)
		elseif role == "Bubbles" and thing:IsA("ParticleEmitter") then
			table.insert(machine.Bubbles, thing)
		elseif role == "Screen" then
			local label = thing:FindFirstChildWhichIsA("TextLabel", true)
			if label then
				table.insert(machine.Screens, label)
			end
		end
	end
	return machine
end

local function progress(marker: BasePart, now: number): number
	local from, to = marker:GetAttribute("FillStart"), marker:GetAttribute("FillEnd")
	if type(from) ~= "number" or type(to) ~= "number" or to <= from then
		return 0
	end
	return math.clamp((now - from) / (to - from), 0, 1)
end

-- Everything that only changes with the state.
local function switch(machine: Machine, state: string)
	machine.State = state
	local power = state == "Armed" or state == "Filling" or state == "Full"
	for _, part in machine.Power do
		part.Material = if power then Enum.Material.Neon else Enum.Material.SmoothPlastic
		part.Color = if power then ENERGY else NO_POWER
	end
	for part, normal in machine.Alarm do
		part.Color = if state == "Filling" then ANGRY else normal
	end
	-- not Enabled: that belongs to FloorController
	for _, light in machine.AlarmLights do
		light.Brightness = 0
	end
	for light, normal in machine.RoomLights do
		light.Brightness = if state == "Filling" then normal * 0.2 else normal
	end
	for _, bubbles in machine.Bubbles do
		bubbles.Rate = if state == "Filling" then 14 else 0
	end
end

local function screenText(state: string, level: number): string
	if state == "Armed" then
		return "READY: START REFILL"
	elseif state == "Filling" then
		return `FILLING {math.floor(level * 100)}%`
	elseif state == "Full" then
		return "TAKE THE FUSE"
	elseif state == "Empty" then
		return "EMPTY"
	end
	return "NO POWER"
end

local function draw(machine: Machine, now: number, deltaTime: number)
	local state = machine.Marker:GetAttribute("State")
	if type(state) ~= "string" then
		return
	end
	if state ~= machine.State then
		switch(machine, state)
	end
	local filling = state == "Filling"
	local goal = if filling then math.max(EMPTY, progress(machine.Marker, now)) else LEVEL[state] or EMPTY
	local step = DRAIN * deltaTime
	local level = if machine.Level < 0 then goal else machine.Level + math.clamp(goal - machine.Level, -step, step)
	if level ~= machine.Level then
		machine.Level = level
		for _, item in machine.Tubes do
			pour(item, level)
		end
		for _, light in machine.CoreLights do
			light.Brightness = 0.2 + level * 0.7
		end
	end
	for _, label in machine.Screens do
		local text = screenText(state, level)
		if label.Text ~= text then
			label.Text = text
		end
	end
	if filling then
		local beat = (math.sin(now * PULSE) + 1) / 2
		for _, item in machine.Tubes do
			item.Part.Color = DEEP:Lerp(ENERGY, beat)
		end
		for part in machine.Alarm do
			part.Color = ANGRY_DARK:Lerp(ANGRY, beat)
		end
		for _, light in machine.AlarmLights do
			light.Brightness = 0.4 + beat * 0.8
		end
	end
end

function MachineController.gather(map: Instance)
	for number = 1, #RunConfig.Floors do
		local floor = map:WaitForChild("Floor" .. number, 20)
		local hall = floor and floor:WaitForChild("Hall", 20)
		local inside = hall and hall:WaitForChild("Inside", 20)
		local list: { Machine } = {}
		for index = 1, RunConfig.FusesPerFloor do
			local marker = floor and floor:WaitForChild("Markers"):WaitForChild("Charger" .. index, 20)
			local room = inside and inside:WaitForChild("Station" .. index, 20)
			if room and marker and marker:IsA("BasePart") then
				table.insert(list, gather(marker, room))
			end
		end
		floors[number] = list
	end
end

function MachineController.step(floor: number, now: number, deltaTime: number)
	for _, machine in floors[floor] or {} do
		draw(machine, now, deltaTime)
	end
end

function MachineController.start()
	task.spawn(function()
		if not game:IsLoaded() then
			game.Loaded:Wait()
		end
		MachineController.gather(workspace:WaitForChild("Map"))
		RunService.Heartbeat:Connect(function(deltaTime: number)
			MachineController.step(RunState.number("Floor"), workspace:GetServerTimeNow(), deltaTime)
		end)
	end)
end

return MachineController
