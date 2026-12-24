--!strict
-- SGI shows up: a red eye in the middle of the building that looks at you, and typed subtitles.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local SGIConfig = require(Shared.Config.SGIConfig)
local Net = require(Shared.Net)
local RunState = require(Shared.RunState)
local Make = require(script.Parent.Make)

local SGIController = {}

local EYE_HEIGHT = 62
local queue: { string } = {}

local function part(model: Model, shape: Enum.PartType, size: Vector3, offset: CFrame, color: Color3, see: number): Part
	return Make.new("Part", {
		Shape = shape,
		Size = size,
		CFrame = offset,
		Color = color,
		Transparency = see,
		Material = Enum.Material.Neon,
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
	}, model)
end

local function buildEye(): Model
	local model = Instance.new("Model")
	model.Name = "SGIEye"
	local ball = part(model, Enum.PartType.Ball, Vector3.one * 60, CFrame.identity, Color3.fromRGB(120, 15, 15), 0.35)
	local flat = CFrame.Angles(0, math.pi / 2, 0)
	part(model, Enum.PartType.Cylinder, Vector3.new(3, 39, 39), CFrame.new(0, 0, -24) * flat, Make.SGI, 0)
	part(model, Enum.PartType.Cylinder, Vector3.new(4, 13, 13), CFrame.new(0, 0, -27) * flat, Color3.new(0, 0, 0), 0)
	Make.new("PointLight", { Color = Make.SGI, Range = 60, Brightness = 2 }, ball)
	model.PrimaryPart = ball
	return model
end

function SGIController.start()
	local screen = Make.screen("SGI", 3)
	local panel = Make.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.72),
		Size = UDim2.new(0.56, 0, 0, 46),
		BackgroundColor3 = Color3.fromRGB(35, 8, 10),
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		Visible = false,
	}, screen)
	Make.new("UISizeConstraint", { MaxSize = Vector2.new(640, 46) }, panel)
	Make.corner(panel, 8)
	local text = Make.label({
		Size = UDim2.new(1, -20, 1, -10),
		Position = UDim2.fromOffset(10, 5),
		TextColor3 = Make.SGI,
		Font = Enum.Font.Code,
	}, panel)
	Make.new("UITextSizeConstraint", { MaxTextSize = 20, MinTextSize = 9 }, text)

	local eye = buildEye()
	local speaking = false
	RunService.RenderStepped:Connect(function()
		if not speaking then
			return
		end
		local bob = math.sin(os.clock() * 1.6) * 0.8
		local position = Vector3.new(0, RunState.number("FloorY") + EYE_HEIGHT + bob, 0)
		local character = Players.LocalPlayer.Character
		local goal = if character then character:GetPivot().Position else workspace.CurrentCamera.CFrame.Position
		if (goal - position).Magnitude > 1 then
			eye:PivotTo(CFrame.lookAt(position, goal))
		end
	end)

	Net.Speak.OnClientEvent:Connect(function(line: string)
		table.insert(queue, line)
		while #queue > 2 do
			table.remove(queue, 1) -- never talk about something that is long over
		end
	end)

	task.spawn(function()
		while true do
			local line = table.remove(queue, 1)
			if line then
				speaking = true
				eye.Parent = workspace
				panel.Visible = true
				text.Text = "SGI: " .. line
				text.MaxVisibleGraphemes = 5
				for count = 1, utf8.len(line) or #line do
					text.MaxVisibleGraphemes = 5 + count
					task.wait(SGIConfig.SecondsPerCharacter)
				end
				task.wait(SGIConfig.HoldSeconds)
				if #queue == 0 then
					panel.Visible = false
					eye.Parent = nil
					speaking = false
				end
			else
				task.wait(0.1)
			end
		end
	end)
end

return SGIController
