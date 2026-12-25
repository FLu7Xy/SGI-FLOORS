--!strict
-- Everything the player reads while playing: objective, fuses, timer, boss, health, oxygen, water, team, marker.
-- It only shows server state (RunState attributes and player attributes).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local RunConfig = require(Shared.Config.RunConfig)
local WeaponConfig = require(Shared.Config.WeaponConfig)
local Net = require(Shared.Net)
local RunState = require(Shared.RunState)
local WaterMath = require(Shared.Util.WaterMath)
local Make = require(script.Parent.Make)

local HudController = {}

local player = Players.LocalPlayer

local function humanoid(): Humanoid?
	local character = player.Character
	return if character then character:FindFirstChildOfClass("Humanoid") else nil
end

local function waterLevel(): number
	return WaterMath.levelAt({
		From = RunState.number("WaterFrom"),
		To = RunState.number("WaterTo"),
		Start = RunState.number("WaterStart"),
		Duration = RunState.number("WaterDuration"),
	}, workspace:GetServerTimeNow())
end

local function buildTop(screen: ScreenGui)
	local top = Make.new("Frame", {
		Name = "Top",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 4),
		Size = UDim2.new(0.5, 0, 0, 120),
		BackgroundTransparency = 1,
	}, screen)
	Make.new("UISizeConstraint", { MaxSize = Vector2.new(620, 120) }, top)
	Make.new("UIListLayout", {
		Padding = UDim.new(0, 4),
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, top)

	local objectivePanel = Make.new("Frame", {
		Name = "Objective",
		LayoutOrder = 1,
		Size = UDim2.new(1, 0, 0, 34),
		BackgroundColor3 = Make.Panel,
		BackgroundTransparency = 0.3,
		BorderSizePixel = 0,
	}, top)
	Make.corner(objectivePanel, 8)
	local objective = Make.label({
		Size = UDim2.new(1, -20, 1, -10),
		Position = UDim2.fromOffset(10, 5),
	}, objectivePanel)
	Make.new("UITextSizeConstraint", { MaxTextSize = 20, MinTextSize = 9 }, objective)

	local fuseRow = Make.new("Frame", {
		Name = "Fuses",
		LayoutOrder = 2,
		Size = UDim2.new(0, 120, 0, 12),
		BackgroundTransparency = 1,
	}, top)
	Make.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 6),
	}, fuseRow)
	local pips: { Frame } = {}
	for index = 1, RunConfig.FusesPerFloor do
		local pip = Make.new("Frame", {
			Size = UDim2.fromOffset(32, 12),
			BackgroundColor3 = Make.Panel,
			BorderSizePixel = 0,
		}, fuseRow)
		Make.corner(pip, 4)
		pips[index] = pip
	end

	local timer, timerFill =
		Make.bar({ Name = "Timer", LayoutOrder = 3, Size = UDim2.new(0.8, 0, 0, 20) }, Make.Fuse, top)
	local timerText =
		Make.label({ Size = UDim2.new(1, -8, 1, -4), Position = UDim2.fromOffset(4, 2), ZIndex = 2 }, timer)

	local boss, bossFill = Make.bar({ Name = "Boss", LayoutOrder = 4, Size = UDim2.new(1, 0, 0, 22) }, Make.Bad, top)
	local bossText = Make.label({ Size = UDim2.new(1, -8, 1, -4), Position = UDim2.fromOffset(4, 2), ZIndex = 2 }, boss)

	return function()
		objective.Text = RunState.text("Objective")
		local phase = RunState.text("Phase")
		local inserted = RunState.number("FusesInserted")
		fuseRow.Visible = phase == "Stations"
		for index, pip in pips do
			pip.BackgroundColor3 = if index <= inserted then Make.Fuse else Make.Panel
		end

		local now = workspace:GetServerTimeNow()
		local boardEnd = RunState.number("BoardEnd")
		local label = RunState.text("TimerLabel")
		if boardEnd > 0 then
			timer.Visible = true
			timerText.Text = `Lift leaves in {math.max(0, math.ceil(boardEnd - now))}`
			timerFill.Size = UDim2.fromScale(math.clamp((boardEnd - now) / RunConfig.Boarding.PartialSeconds, 0, 1), 1)
		elseif label ~= "" then
			local left = math.max(0, RunState.number("TimerEnd") - now)
			timer.Visible = true
			timerText.Text = `{label}  {math.ceil(left)}s`
			timerFill.Size = UDim2.fromScale(1 - left / math.max(RunState.number("TimerTotal"), 0.1), 1)
		else
			timer.Visible = false
		end

		local bossName = RunState.text("BossName")
		boss.Visible = bossName ~= ""
		if bossName ~= "" then
			bossText.Text = bossName
			local share = RunState.number("BossHealth") / math.max(RunState.number("BossMaxHealth"), 1)
			bossFill.Size = UDim2.fromScale(math.clamp(share, 0, 1), 1)
		end
	end
end

local function buildVitals(screen: ScreenGui)
	local holder = Make.new("Frame", {
		Name = "Vitals",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -8),
		Size = UDim2.new(0.32, 0, 0, 62),
		BackgroundTransparency = 1,
	}, screen)
	Make.new("UISizeConstraint", { MaxSize = Vector2.new(380, 62), MinSize = Vector2.new(170, 62) }, holder)

	local oxygen, oxygenFill = Make.bar({ Size = UDim2.new(1, 0, 0, 12) }, Make.Water, holder)
	local health, healthFill =
		Make.bar({ Position = UDim2.fromOffset(0, 16), Size = UDim2.new(1, 0, 0, 22) }, Make.Good, holder)
	local healthText =
		Make.label({ Size = UDim2.new(1, 0, 1, -4), Position = UDim2.fromOffset(0, 2), ZIndex = 2 }, health)
	local info = Make.label({
		Position = UDim2.fromOffset(0, 42),
		Size = UDim2.new(1, 0, 0, 18),
		TextColor3 = Make.Muted,
	}, holder)

	return function()
		local body = humanoid()
		local current = if body then body.Health else 0
		local share = current / GameConfig.Player.MaxHealth
		healthFill.Size = UDim2.fromScale(math.clamp(share, 0, 1), 1)
		healthFill.BackgroundColor3 = if share < 0.35 then Make.Bad else Make.Good
		healthText.Text = tostring(math.ceil(current))

		local air = player:GetAttribute("Oxygen")
		local airShare = if type(air) == "number" then air else 1
		oxygen.Visible = airShare < 1
		oxygenFill.Size = UDim2.fromScale(airShare, 1)

		local weapon = WeaponConfig.Weapons[tostring(player:GetAttribute("Weapon"))]
		local text = if weapon then weapon.DisplayName else ""
		if weapon and weapon.Magazine then
			text ..= if player:GetAttribute("Reloading")
				then "  reloading..."
				else `  {player:GetAttribute("Ammo") or 0}/{weapon.Magazine}`
		end
		info.Text = `{text}   Scrap {player:GetAttribute("Scrap") or 0}   Fuses {player:GetAttribute("Fuses") or 0}`
	end
end

local function buildWater(screen: ScreenGui)
	local panel = Make.new("Frame", {
		Name = "Water",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -8, 0, 4),
		Size = UDim2.fromOffset(150, 40),
		BackgroundColor3 = Make.Panel,
		BackgroundTransparency = 0.3,
		BorderSizePixel = 0,
	}, screen)
	Make.corner(panel, 8)
	local text = Make.label({
		Size = UDim2.new(1, -12, 1, -10),
		Position = UDim2.fromOffset(6, 5),
		TextColor3 = Make.Water,
	}, panel)

	return function()
		local phase = RunState.text("Phase")
		panel.Visible = phase ~= "Lobby" and phase ~= ""
		local below = RunState.number("FloorY") - waterLevel()
		local rising = RunState.number("WaterTo") > waterLevel() + 0.05
		if below > 0.5 then
			text.Text = `Water {math.floor(below)} studs below{if rising then "  ^" else ""}`
			text.TextColor3 = if below < 5 then Make.Bad else Make.Water
		else
			text.Text = "THE FLOOR IS FLOODING"
			text.TextColor3 = Make.Bad
		end
	end
end

local function buildTeam(screen: ScreenGui)
	local holder = Make.new("Frame", {
		Name = "Team",
		Position = UDim2.fromOffset(8, 4),
		Size = UDim2.fromOffset(150, 110),
		BackgroundTransparency = 1,
	}, screen)
	local function arrange()
		local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		holder.Position = UDim2.fromOffset(8, if touch then Make.mapPixels(screen) + 10 else 4) -- under the small map
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(arrange)
	screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(arrange)
	arrange()
	local rows: { TextLabel } = {}
	for index = 1, GameConfig.MaxPlayers - 1 do
		rows[index] = Make.label({
			Position = UDim2.fromOffset(0, (index - 1) * 22),
			Size = UDim2.new(1, 0, 0, 20),
			TextXAlignment = Enum.TextXAlignment.Left,
		}, holder)
	end
	return function()
		local index = 0
		for _, other in Players:GetPlayers() do
			if other ~= player and index < #rows then
				index += 1
				local row = rows[index]
				local state = other:GetAttribute("State")
				local fuses = other:GetAttribute("Fuses")
				row.Visible = true
				row.Text = other.DisplayName
					.. (if state == "Downed" then "  DOWN!" elseif state == "Out" then "  out" else "")
					.. (if type(fuses) == "number" and fuses > 0 then `  +{fuses} fuse` else "")
				row.TextColor3 = if state == "Downed" then Make.Bad elseif state == "Out" then Make.Muted else Make.Text
			end
		end
		for hidden = index + 1, #rows do
			rows[hidden].Visible = false
		end
	end
end

-- A marker over the current goal, visible through walls.
local function buildBeacon(screen: ScreenGui)
	local anchor = Make.new("Part", {
		Name = "BeaconAnchor",
		Size = Vector3.one,
		Transparency = 1,
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
	}, workspace)
	local billboard = Make.new("BillboardGui", {
		Name = "Beacon",
		Adornee = anchor,
		AlwaysOnTop = true,
		Size = UDim2.fromOffset(130, 36),
		StudsOffsetWorldSpace = Vector3.new(0, 7, 0),
		ResetOnSpawn = false,
	}, screen.Parent)
	local text =
		Make.label({ Size = UDim2.fromScale(1, 1), TextColor3 = Make.Fuse, TextStrokeTransparency = 0.2 }, billboard)

	return function()
		local name = RunState.text("BeaconText")
		local position = RunState.get("BeaconPosition")
		local character = player.Character
		local show = name ~= "" and typeof(position) == "Vector3"
		billboard.Enabled = show
		if show then
			anchor.Position = position
			local distance = if character then (character:GetPivot().Position - position).Magnitude else 0
			text.Text = `{name}\n{math.floor(distance)}`
		end
	end
end

local function buildToast(screen: ScreenGui)
	local toast = Make.label({
		Name = "Toast",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.78),
		Size = UDim2.new(0.5, 0, 0, 24),
		Visible = false,
	}, screen)
	local shown = 0
	Net.Toast.OnClientEvent:Connect(function(message: string)
		shown += 1
		local current = shown
		toast.Text = message
		toast.Visible = true
		task.delay(3, function()
			if shown == current then
				toast.Visible = false
			end
		end)
	end)
end

function HudController.start()
	local screen = Make.screen("Hud", 1)
	local updates: { () -> () } = {
		buildTop(screen),
		buildVitals(screen),
		buildWater(screen),
		buildTeam(screen),
		buildBeacon(screen),
	}
	buildToast(screen)
	local elapsed = 0
	RunService.Heartbeat:Connect(function(deltaTime)
		elapsed += deltaTime
		if elapsed < 0.1 then
			return
		end
		elapsed = 0
		for _, update in updates do
			update()
		end
	end)
end

return HudController
