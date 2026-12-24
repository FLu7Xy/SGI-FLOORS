--!strict
-- Full-screen moments: lift ride, being down, watching teammates, win and lose.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local RunState = require(Shared.RunState)
local Make = require(script.Parent.Make)

local ScreenController = {}

local player = Players.LocalPlayer
local shakeUntil = 0

local function teammate(): Humanoid?
	for _, other in Players:GetPlayers() do
		if other ~= player and other:GetAttribute("State") == "Alive" and other.Character then
			return other.Character:FindFirstChildOfClass("Humanoid")
		end
	end
	return nil
end

function ScreenController.start()
	local screen = Make.screen("Screens", 5, true)
	local fade: Frame = Make.new("Frame", {
		Name = "Fade",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	}, screen)
	local tint: Frame = Make.new("Frame", {
		Name = "Tint",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Make.Bad,
		BackgroundTransparency = 0.7,
		BorderSizePixel = 0,
		Visible = false,
	}, screen)
	local title = Make.label({
		Name = "Title",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.4),
		Size = UDim2.fromScale(0.7, 0.12),
		Visible = false,
		ZIndex = 3,
	}, screen)
	local subtitle = Make.label({
		Name = "Subtitle",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.48),
		Size = UDim2.fromScale(0.6, 0.05),
		Visible = false,
		ZIndex = 3,
	}, screen)

	Net.Ride.OnClientEvent:Connect(function(seconds: number)
		shakeUntil = os.clock() + seconds
		-- Black exactly while the server moves the riders (half way through the ride).
		TweenService:Create(fade, TweenInfo.new(seconds * 0.35), { BackgroundTransparency = 0 }):Play()
		task.delay(seconds * 0.65, function()
			TweenService:Create(fade, TweenInfo.new(seconds * 0.3), { BackgroundTransparency = 1 }):Play()
		end)
	end)

	RunService:BindToRenderStep("LiftShake", Enum.RenderPriority.Camera.Value + 1, function()
		if os.clock() < shakeUntil then
			local camera = workspace.CurrentCamera
			local time = os.clock() * 24
			camera.CFrame *= CFrame.new(math.noise(time) * 0.18, math.noise(0, time) * 0.18, 0)
		end
	end)

	local function refresh()
		local phase = RunState.text("Phase")
		local state = player:GetAttribute("State")
		local showTitle = true
		tint.Visible = state == "Downed"
		if phase == "Victory" then
			title.Text = "SECTION 1 CLEARED"
			title.TextColor3 = Make.Good
			subtitle.Text = "SGI will remember this. Section 2 is not built yet"
		elseif phase == "Defeat" then
			title.Text = "THE HOTEL WON"
			title.TextColor3 = Make.Bad
			subtitle.Text = RunState.text("Objective")
		elseif state == "Downed" then
			local ending = player:GetAttribute("BleedoutEnd")
			local left = if type(ending) == "number" then math.max(0, ending - workspace:GetServerTimeNow()) else 0
			title.Text = "YOU ARE DOWN"
			title.TextColor3 = Make.Bad
			subtitle.Text = if #Players:GetPlayers() == 1
				then `Backup power in {math.ceil(left)}`
				else `A teammate can revive you: {math.ceil(left)}s`
		elseif state == "Out" and phase ~= "Lobby" then
			title.Text = "OUT"
			title.TextColor3 = Make.Muted
			subtitle.Text = "You are back when your team reaches the next floor"
		else
			showTitle = false
		end
		title.Visible = showTitle
		subtitle.Visible = showTitle

		if state == "Out" then
			local target = teammate()
			if target then
				workspace.CurrentCamera.CameraSubject = target
			end
		end
	end

	player.CharacterAdded:Connect(function(character)
		local body = character:WaitForChild("Humanoid", 10)
		if body and player.Character == character then
			workspace.CurrentCamera.CameraSubject = body :: Humanoid
			workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
		end
	end)

	task.spawn(function()
		while true do
			refresh()
			task.wait(0.2)
		end
	end)
end

return ScreenController
