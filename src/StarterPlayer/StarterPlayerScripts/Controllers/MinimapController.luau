--!strict
-- Minimap. Small: the surroundings of the player, up = where the camera looks. Large (M, D-pad up or a tap): the whole
-- floor, always drawn with the lift on the right. It only reads what is already on this device: markers, robots,
-- fuses, teammates and the current goal (RunState Beacon...).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MinimapConfig = require(Shared.Config.MinimapConfig)
local RunConfig = require(Shared.Config.RunConfig)
local RunState = require(Shared.RunState)
local WaterMath = require(Shared.Util.WaterMath)
local Make = require(script.Parent.Make)

local MinimapController = {}

type Dot = { Frame: Frame, Text: TextLabel?, Name: TextLabel?, Outline: UIStroke }
type Floor = { Folder: Instance, Y: number }
type Place = { Dot: Dot, Config: MinimapConfig.Place, Marker: BasePart? }
-- How the world lies on the map right now
type View = { Centre: Vector3, Up: Vector3, Scale: number, Half: number, Large: boolean }

local COLORS = MinimapConfig.Colors
local ICON = 20 -- pixels, everything grows by LARGE_ICONS on the large map
local LARGE_ICONS = 1.35
local PIN = 0.86 -- pinned icons stop at this share of the way to the edge

local player = Players.LocalPlayer
local floors: { Floor } = {}
local middle = Vector3.zero
local floorSize = 0
local large = false

-- ---------------------------------------------------------------- building

local function dot(parent: Instance, size: number, color: Color3, order: number, letters: string?): Dot
	local frame: Frame = Make.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		ZIndex = order,
		Visible = false,
	}, parent)
	Make.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, frame)
	local outline: UIStroke = Make.new("UIStroke", { Color = COLORS.Outside, Thickness = 1.5 }, frame)
	local text: TextLabel? = nil
	if letters then
		text = Make.label({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.8, 0.8),
			Text = letters,
			TextColor3 = COLORS.Outside,
			TextStrokeTransparency = 1,
			ZIndex = order,
		}, frame)
	end
	return { Frame = frame, Text = text, Name = nil, Outline = outline }
end

-- The pool is an octagon: four strips across the middle, each turned by 45 degrees.
local function drawPool(ground: Frame, half: number, cut: number): { Frame }
	local strips: { Frame } = {}
	local straight = (half - cut) * 2
	local slanted = cut * math.sqrt(2)
	local across = (half * 2 - cut) * math.sqrt(2) -- from one cut corner to the opposite one
	for quarter = 0, 3 do
		local tilted = quarter % 2 == 1
		strips[quarter + 1] = Make.new("Frame", {
			Name = "Pool",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(
				(if tilted then slanted else straight) / floorSize,
				(if tilted then across else half * 2) / floorSize
			),
			Rotation = quarter * 45,
			BackgroundColor3 = COLORS.Pool,
			BorderSizePixel = 0,
		}, ground)
	end
	return strips
end

-- ---------------------------------------------------------------- world to map

-- Pixels from the middle of the map. The world's right side for a given "up" is up turned by 90 degrees.
local function project(view: View, position: Vector3): Vector2
	local offset = position - view.Centre
	local right = Vector3.new(-view.Up.Z, 0, view.Up.X)
	return Vector2.new(offset:Dot(right), -offset:Dot(view.Up)) * view.Scale
end

-- Puts an icon on the map. Outside the edge it disappears, or stops there when it is pinned.
local function place(view: View, icon: Dot, position: Vector3, pinned: boolean): boolean
	local at = project(view, position)
	local far = math.max(math.abs(at.X), math.abs(at.Y))
	local edge = view.Half * (if pinned then PIN else 0.98)
	if far > edge then
		if not pinned then
			icon.Frame.Visible = false
			return false
		end
		at *= edge / far
	end
	icon.Frame.Position = UDim2.new(0.5, math.round(at.X), 0.5, math.round(at.Y))
	icon.Frame.Visible = true
	return true
end

local function flat(vector: Vector3): Vector3?
	local level = Vector3.new(vector.X, 0, vector.Z)
	return if level.Magnitude > 0.05 then level.Unit else nil
end

local function floorAt(y: number): number
	local own = 0
	for number, floor in floors do
		if y > floor.Y - 4 then
			own = math.max(own, number)
		end
	end
	return own
end

local function markerOf(floor: number, name: string): BasePart?
	local entry = floors[floor]
	local markers = entry and entry.Folder:FindFirstChild("Markers")
	local found = markers and markers:FindFirstChild(name)
	return if found and found:IsA("BasePart") then found else nil
end

local function waterLevel(): number
	return WaterMath.levelAt({
		From = RunState.number("WaterFrom"),
		To = RunState.number("WaterTo"),
		Start = RunState.number("WaterStart"),
		Duration = RunState.number("WaterDuration"),
	}, workspace:GetServerTimeNow())
end

-- Which station the team is at: the one next to the goal marker. After the last one all of them are done.
local function currentStation(floor: number): number
	local text = RunState.text("BeaconText")
	if text == "LIFT" or RunState.text("Phase") == "LiftCharging" then
		return RunConfig.FusesPerFloor + 1
	end
	local goal = RunState.get("BeaconPosition")
	if text == "" or typeof(goal) ~= "Vector3" then
		return 1
	end
	local best, bestDistance = 1, math.huge
	for index = 1, RunConfig.FusesPerFloor do
		local marker = markerOf(floor, "Station" .. index)
		local distance = if marker then (marker.Position - goal).Magnitude else math.huge
		if distance < bestDistance then
			best, bestDistance = index, distance
		end
	end
	return best
end

-- ---------------------------------------------------------------- start

local function gather()
	local map = workspace:WaitForChild("Map")
	local low, high = map:GetAttribute("WaterMin") :: Vector3, map:GetAttribute("WaterMax") :: Vector3
	middle = Vector3.new((low.X + high.X) / 2, 0, (low.Z + high.Z) / 2)
	floorSize = high.X - low.X
	for number = 0, 9 do
		local folder = map:FindFirstChild("Floor" .. number)
		if not folder then
			break
		end
		floors[number] = { Folder = folder, Y = folder:GetAttribute("SurfaceY") :: number }
	end
	return map
end

function MinimapController.build(screen: ScreenGui, map: Instance): (number) -> ()
	local frame: TextButton = Make.new("TextButton", {
		Name = "Map",
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = COLORS.Outside,
		BackgroundTransparency = 0.15,
		ClipsDescendants = true,
	}, screen)
	Make.corner(frame, 4)
	Make.new("UIStroke", {
		Color = COLORS.FloorEdge,
		Thickness = 2,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, frame)
	local ground: Frame = Make.new("Frame", {
		Name = "Ground",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = COLORS.Floor,
		BorderSizePixel = 0,
	}, frame)
	Make.new("UIStroke", { Color = COLORS.FloorEdge, Thickness = 2 }, ground)
	local half, cut = map:GetAttribute("HoleHalf"), map:GetAttribute("HoleCut")
	if type(half) == "number" and type(cut) == "number" then
		drawPool(ground, half, cut)
	end

	local places: { Place } = {}
	for index, config in MinimapConfig.Places do
		local icon = dot(frame, ICON, config.Color, 3, config.Icon)
		icon.Name = Make.label({
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 1, 3),
			Size = UDim2.fromOffset(92, 14),
			Text = config.Name,
			TextStrokeTransparency = 0.3,
			ZIndex = 3,
		}, icon.Frame)
		places[index] = { Dot = icon, Config = config, Marker = nil }
	end
	local fuses: { Dot } = {}
	for index = 1, RunConfig.FusesPerFloor do
		fuses[index] = dot(frame, 12, COLORS.Fuse, 5, "F")
	end
	local robots: { Dot } = {}
	for index = 1, MinimapConfig.MaxRobots do
		robots[index] = dot(frame, 8, COLORS.Robot, 4, nil)
	end
	local boss = dot(frame, 18, COLORS.Boss, 4, "B")
	local mates: { [Player]: Dot } = {}
	local goal = dot(frame, 28, COLORS.Goal, 6, nil)
	goal.Frame.BackgroundTransparency = 1
	goal.Outline.Color = COLORS.Goal
	goal.Outline.Thickness = 3

	-- The player: a circle with a beak that shows where the body looks.
	local you = dot(frame, 12, COLORS.You, 8, nil)
	you.Outline.Enabled = false
	local beakHolder: Frame = Make.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(12, 12),
		BackgroundTransparency = 1,
		ZIndex = 7,
	}, you.Frame)
	Make.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(6, -1),
		Size = UDim2.fromOffset(9, 9),
		Rotation = 45,
		BackgroundColor3 = COLORS.You,
		BorderSizePixel = 0,
		ZIndex = 7,
	}, beakHolder)

	local title = Make.label({
		Name = "Title",
		Position = UDim2.fromOffset(10, 8),
		Size = UDim2.new(1, -20, 0, 20),
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 9,
	}, frame)
	local hint = Make.label({
		Name = "Hint",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -4, 1, -3),
		Size = UDim2.fromOffset(60, 13),
		TextXAlignment = Enum.TextXAlignment.Right,
		TextColor3 = Make.Muted,
		ZIndex = 9,
	}, frame)

	local function arrange()
		local input = UserInputService.PreferredInput
		local touch = input == Enum.PreferredInput.Touch
		local size = screen.AbsoluteSize
		local short = math.min(size.X, size.Y)
		title.Visible = large
		hint.Text = if touch then "" elseif input == Enum.PreferredInput.Gamepad then "D-pad up" else "M"
		if large then
			local pixels = math.floor(short * MinimapConfig.LargeShare)
			frame.AnchorPoint = Vector2.new(0.5, 0.5)
			frame.Position = UDim2.fromScale(0.5, 0.5)
			frame.Size = UDim2.fromOffset(pixels, pixels)
		else
			local pixels = Make.mapPixels(screen)
			-- Touch: top left, thumbs are at the bottom. Else bottom left, because chat and player list are at the top.
			frame.AnchorPoint = if touch then Vector2.zero else Vector2.yAxis
			frame.Position = if touch then UDim2.fromOffset(8, 4) else UDim2.new(0, 10, 1, -10)
			frame.Size = UDim2.fromOffset(pixels, pixels)
		end
		local grow = if large then LARGE_ICONS elseif touch and short <= 500 then 0.8 else 1
		for _, entry in places do
			entry.Dot.Frame.Size = UDim2.fromOffset(ICON * grow, ICON * grow)
			if entry.Dot.Name then
				entry.Dot.Name.Visible = large
			end
		end
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(arrange)
	screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(arrange)
	arrange()

	local function toggle()
		large = not large
		arrange()
	end
	frame.Activated:Connect(toggle)
	local context: InputContext = Make.new("InputContext", { Name = "Map", Priority = 1000 })
	local action: InputAction = Make.new("InputAction", { Name = "Map", Type = Enum.InputActionType.Bool }, context)
	Make.new("InputBinding", { Name = "Keyboard", KeyCode = Enum.KeyCode.M }, action)
	Make.new("InputBinding", { Name = "Gamepad", KeyCode = Enum.KeyCode.DPadUp }, action)
	context.Parent = player:WaitForChild("PlayerScripts")
	action.Pressed:Connect(toggle)

	Players.PlayerRemoving:Connect(function(left)
		local icon = mates[left]
		mates[left] = nil
		if icon then
			icon.Frame:Destroy()
		end
	end)

	local shownFloor = -1

	return function(now: number)
		local camera = workspace.CurrentCamera
		local character = player.Character
		-- Without a body (out of the run) the map follows what the camera watches.
		local body = if character and character.PrimaryPart then character:GetPivot() else camera.Focus
		local eye = body.Position
		local floor = floorAt(eye.Y)
		if floor ~= shownFloor then
			shownFloor = floor
			for _, entry in places do
				entry.Marker = markerOf(floor, entry.Config.Marker)
				entry.Dot.Frame.Visible = false
			end
		end

		local pixels = frame.AbsoluteSize.X
		local view: View
		if large then
			local lift = markerOf(floor, "DepartZone")
			local right = lift and flat(lift.Position - middle) or Vector3.xAxis
			view = {
				Centre = middle,
				Up = Vector3.new(right.Z, 0, -right.X),
				Scale = pixels / (floorSize * MinimapConfig.LargeEdge),
				Half = pixels / 2,
				Large = true,
			}
		else
			view = {
				Centre = eye,
				Up = flat(camera.CFrame.LookVector) or flat(camera.CFrame.UpVector) or -Vector3.zAxis,
				Scale = pixels / (MinimapConfig.CornerStuds * 2),
				Half = pixels / 2,
				Large = false,
			}
		end

		local at = project(view, middle)
		ground.Position = UDim2.new(0.5, at.X, 0.5, at.Y)
		ground.Size = UDim2.fromOffset(floorSize * view.Scale, floorSize * view.Scale)
		ground.Rotation = math.deg(math.atan2(-view.Up.X, -view.Up.Z))
		local flooded = floors[floor] ~= nil and waterLevel() > floors[floor].Y + 0.5
		ground.BackgroundColor3 = if flooded then COLORS.Flooded else COLORS.Floor
		if large then
			title.Text = RunState.text("FloorName")
		end

		-- Places. Finished stations turn grey.
		local station = currentStation(floor)
		for _, entry in places do
			local marker = entry.Marker
			if marker then
				place(view, entry.Dot, marker.Position, false)
				local number = tonumber(entry.Config.Marker:match("^Station(%d)$"))
				entry.Dot.Frame.BackgroundColor3 = if number and number < station
					then COLORS.Done
					else entry.Config.Color
			end
		end

		-- The goal is always on the map, at the edge when it is far away. It pulses.
		local target = RunState.get("BeaconPosition")
		if RunState.text("BeaconText") ~= "" and typeof(target) == "Vector3" then
			place(view, goal, target, true)
			local size = 26 + 5 * math.sin(now * 5)
			goal.Frame.Size = UDim2.fromOffset(size, size)
		else
			goal.Frame.Visible = false
		end

		-- Robots and the boss on this floor
		local used = 0
		boss.Frame.Visible = false
		for _, model in CollectionService:GetTagged("Robot") do
			local root = if model:IsA("Model") then model.PrimaryPart else nil
			if root and math.abs(root.Position.Y - eye.Y) < MinimapConfig.SameFloor then
				if model:GetAttribute("Boss") then
					place(view, boss, root.Position, false)
					boss.Frame.BackgroundColor3 = if model:GetAttribute("Awake") then COLORS.Boss else COLORS.BossAsleep
				elseif used < #robots and place(view, robots[used + 1], root.Position, false) then
					used += 1
				end
			end
		end
		for index = used + 1, #robots do
			robots[index].Frame.Visible = false
		end

		-- Fuses that wait to be picked up
		local found = 0
		local objects = workspace:FindFirstChild("RunObjects")
		for _, object in if objects then objects:GetChildren() else {} do
			if found < #fuses and object:IsA("BasePart") and object:GetAttribute("FuseInWorld") then
				found += 1
				place(view, fuses[found], object.Position, true)
			end
		end
		for index = found + 1, #fuses do
			fuses[index].Frame.Visible = false
		end

		-- Teammates: always visible, red when somebody needs help
		for _, other in Players:GetPlayers() do
			if other ~= player then
				local icon = mates[other]
				if not icon then
					icon = dot(frame, 12, COLORS.Teammate, 7, nil)
					mates[other] = icon
				end
				local root = other.Character and other.Character.PrimaryPart
				if root and other:GetAttribute("State") ~= "Out" then
					local down = other:GetAttribute("State") == "Downed"
					place(view, icon, root.Position, true)
					icon.Frame.BackgroundColor3 = if down and now % 0.6 < 0.3
						then COLORS.You
						elseif down then COLORS.Downed
						else COLORS.Teammate
					local same = math.abs(root.Position.Y - eye.Y) < MinimapConfig.SameFloor
					icon.Frame.BackgroundTransparency = if same then 0 else 0.6
				else
					icon.Frame.Visible = false
				end
			end
		end

		place(view, you, eye, true)
		local look = flat(body.LookVector)
		if look then
			local right = Vector3.new(-view.Up.Z, 0, view.Up.X)
			beakHolder.Rotation = math.deg(math.atan2(look:Dot(right), look:Dot(view.Up)))
		end
	end
end

function MinimapController.start()
	task.spawn(function()
		if not game:IsLoaded() then
			game.Loaded:Wait()
		end
		local map = gather()
		local update = MinimapController.build(Make.screen("Minimap", 2), map)
		local waited = 0
		RunService.Heartbeat:Connect(function(deltaTime)
			waited += deltaTime
			if waited >= 1 / MinimapConfig.UpdatesPerSecond then
				waited = 0
				update(os.clock())
			end
		end)
	end)
end

return MinimapController
