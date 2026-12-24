--!strict
-- Builds the grey-box puzzle of a charging station and tells the caller when it is solved.
-- Everything is decided on the server; players only press ProximityPrompts or stand on plates.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PuzzleConfig = require(Shared.Config.PuzzleConfig)
local PuzzleLogic = require(Shared.Util.PuzzleLogic)
local ModelService = require(script.Parent.ModelService)
local PlayerService = require(script.Parent.PlayerService)

local PuzzleService = {}

local ON = Color3.fromRGB(70, 230, 110)
local OFF = Color3.fromRGB(200, 60, 60)
local IDLE = Color3.fromRGB(70, 75, 85)
local COLOURS = {
	Color3.fromRGB(235, 70, 70),
	Color3.fromRGB(70, 140, 255),
	Color3.fromRGB(255, 215, 60),
	Color3.fromRGB(80, 220, 120),
}
local COLOUR_NAMES = { "Red", "Blue", "Yellow", "Green" }
local PRESS_DISTANCE = 14

type Active = {
	Kind: string,
	Folder: Folder,
	Solved: boolean,
	OnSolved: () -> (),
	Step: ((number) -> ())?,
	Force: () -> (),
}

local active: Active? = nil
local parent: Folder
local random = Random.new()

local function block(folder: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = folder
	return part
end

local function button(part: BasePart, action: string, object: string, onPress: () -> ()): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = action
	prompt.ObjectText = object
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.Triggered:Connect(function(player: Player)
		local root = PlayerService.root(player)
		if root and PlayerService.isAlive(player) and (root.Position - part.Position).Magnitude <= PRESS_DISTANCE then
			onPress()
		end
	end)
	prompt.Parent = part
	return prompt
end

local function finish(puzzle: Active)
	if puzzle.Solved or active ~= puzzle then
		return
	end
	puzzle.Solved = true
	for _, item in puzzle.Folder:GetDescendants() do
		if item:IsA("ProximityPrompt") then
			item.Enabled = false
		elseif item:IsA("BasePart") and item:GetAttribute("Lamp") then
			item.Color = ON
			item.Material = Enum.Material.Neon
		end
	end
	puzzle.OnSolved()
end

local function buildBreakers(puzzle: Active, anchor: CFrame)
	local count = PuzzleConfig.Breakers.Count
	local state = PuzzleLogic.newBreakers(count, PuzzleConfig.Breakers.Scramble, random)
	local lamps: { BasePart } = {}

	local function redraw()
		for index, lamp in lamps do
			lamp.Color = if state[index] then ON else OFF
		end
		if PuzzleLogic.allOn(state) then
			finish(puzzle)
		end
	end

	for index = 1, count do
		local x = (index - (count + 1) / 2) * 6
		local stand =
			block(puzzle.Folder, "Breaker" .. index, Vector3.new(2.6, 4, 1.6), anchor * CFrame.new(x, 2, 4), IDLE)
		ModelService.dress("Breaker", stand, CFrame.new(0, -2, 0) * CFrame.Angles(0, math.pi, 0))
		local lamp = block(puzzle.Folder, "Lamp" .. index, Vector3.new(2, 1, 1), anchor * CFrame.new(x, 4.6, 4), OFF)
		lamp.Material = Enum.Material.Neon
		lamp:SetAttribute("Lamp", true)
		lamps[index] = lamp
		button(stand, "Flip", `Breaker {index}`, function()
			if not puzzle.Solved then
				PuzzleLogic.flip(state, index)
				redraw()
			end
		end)
	end
	redraw()
end

local function buildSequence(puzzle: Active, anchor: CFrame, length: number)
	local config = PuzzleConfig.Sequence
	local sequence = PuzzleLogic.newSequence(length, config.Pillars, random)
	local tops: { BasePart } = {}
	local prompts: { ProximityPrompt } = {}
	local progress = 0
	local showing = true

	local function light(index: number, on: boolean)
		tops[index].Material = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
		tops[index].Transparency = if on then 0 else 0.45
	end

	local function show()
		showing = true
		progress = 0
		for _, prompt in prompts do
			prompt.Enabled = false
		end
		task.wait(config.StartDelay)
		for _, index in sequence do
			if active ~= puzzle or puzzle.Solved then
				return
			end
			light(index, true)
			task.wait(config.ShowSeconds)
			if active ~= puzzle then
				return
			end
			light(index, false)
			task.wait(config.GapSeconds)
		end
		if active ~= puzzle or puzzle.Solved then
			return
		end
		for _, prompt in prompts do
			prompt.Enabled = true
		end
		showing = false
	end

	local function press(index: number)
		if showing or puzzle.Solved then
			return
		end
		if sequence[progress + 1] ~= index then
			task.spawn(show) -- wrong colour: watch again
			return
		end
		progress += 1
		light(index, true)
		task.delay(0.25, function()
			if active == puzzle and not puzzle.Solved then
				light(index, false)
			end
		end)
		if progress == #sequence then
			finish(puzzle)
		end
	end

	for index = 1, config.Pillars do
		local x = (index - (config.Pillars + 1) / 2) * 7
		local stand =
			block(puzzle.Folder, "Pillar" .. index, Vector3.new(3, 3, 3), anchor * CFrame.new(x, 1.5, 4), IDLE)
		ModelService.dress("Pillar", stand, CFrame.new(0, -1.5, 0))
		local top =
			block(puzzle.Folder, "Top" .. index, Vector3.new(3, 2, 3), anchor * CFrame.new(x, 4, 4), COLOURS[index])
		tops[index] = top
		light(index, false)
		local prompt = button(stand, "Press", COLOUR_NAMES[index], function()
			press(index)
		end)
		prompt.Enabled = false
		prompts[index] = prompt
	end
	task.spawn(show)
end

local function buildPlates(puzzle: Active, anchor: CFrame)
	local config = PuzzleConfig.Plates
	local plates: { BasePart } = {}
	local stood = table.create(config.Count, 0) -- seconds somebody has been on the plate
	local litUntil = table.create(config.Count, 0)
	local clock = 0

	for index = 1, config.Count do
		local x = (index - (config.Count + 1) / 2) * 13
		local z = if index % 2 == 0 then -4 else 8
		local plate =
			block(puzzle.Folder, "Plate" .. index, Vector3.new(6, 0.4, 6), anchor * CFrame.new(x, 0.2, z), OFF)
		plate.Material = Enum.Material.Neon
		plate:SetAttribute("Lamp", true)
		plates[index] = plate
	end

	puzzle.Step = function(deltaTime: number)
		clock += deltaTime
		local lit = 0
		for index, plate in plates do
			local occupied = false
			for _, player in PlayerService.alive() do
				local root = PlayerService.root(player)
				if root then
					local point = plate.CFrame:PointToObjectSpace(root.Position)
					if math.abs(point.X) < 3.5 and math.abs(point.Z) < 3.5 and point.Y > 0 and point.Y < 9 then
						occupied = true
						break
					end
				end
			end
			stood[index] = if occupied then stood[index] + deltaTime else 0
			if stood[index] >= config.StepSeconds then
				litUntil[index] = clock + config.StaySeconds
			end
			local on = clock < litUntil[index]
			plate.Color = if on then ON else OFF
			if on then
				lit += 1
			end
		end
		if lit == config.Count then
			finish(puzzle)
		end
	end
end

-- A random order with every kind once.
function PuzzleService.shuffledKinds(): { string }
	local kinds: { string } = table.clone(PuzzleConfig.Kinds :: any)
	for i = #kinds, 2, -1 do
		local j = random:NextInteger(1, i)
		kinds[i], kinds[j] = kinds[j], kinds[i]
	end
	return kinds
end

function PuzzleService.begin(kind: string, anchor: CFrame, sequenceLength: number, onSolved: () -> ())
	PuzzleService.clear()
	local folder = Instance.new("Folder")
	folder.Name = "Puzzle"
	folder.Parent = parent
	local puzzle: Active = {
		Kind = kind,
		Folder = folder,
		Solved = false,
		OnSolved = onSolved,
		Step = nil,
		Force = function() end,
	}
	puzzle.Force = function()
		finish(puzzle)
	end
	active = puzzle
	if kind == "Breakers" then
		buildBreakers(puzzle, anchor)
	elseif kind == "Sequence" then
		buildSequence(puzzle, anchor, sequenceLength)
	else
		buildPlates(puzzle, anchor)
	end
end

function PuzzleService.step(deltaTime: number)
	local puzzle = active
	if puzzle and not puzzle.Solved and puzzle.Step then
		puzzle.Step(deltaTime)
	end
end

-- Dev only.
function PuzzleService.solveNow()
	if active then
		active.Force()
	end
end

function PuzzleService.clear()
	local puzzle = active
	active = nil
	if puzzle then
		puzzle.Folder:Destroy()
	end
end

function PuzzleService.start(runFolder: Folder)
	parent = runFolder
end

return PuzzleService
