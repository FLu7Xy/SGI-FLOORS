--!strict
-- Grey-box effects: warnings on the floor, shots, hits. Real effects come later, on top of the same messages.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local SoundConfig = require(Shared.Config.SoundConfig)
local Net = require(Shared.Net)
local Make = require(script.Parent.Make)

local FxController = {}

local WARNING = Color3.fromRGB(255, 60, 50)
local folder: Folder

local function piece(properties: { [string]: any }, life: number): Part
	local part = Make.new("Part", {
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
		Material = Enum.Material.Neon,
	})
	for name, value in properties do
		part[name] = value
	end
	part.Parent = folder
	task.delay(life, function()
		part:Destroy()
	end)
	return part
end

local function fade(part: Part, seconds: number, extra: { [string]: any }?)
	local goal: { [string]: any } = extra or {}
	goal.Transparency = 1
	TweenService:Create(part, TweenInfo.new(seconds), goal):Play()
end

local function playAt(id: string, position: Vector3, volume: number)
	if id == "" then
		return
	end
	local holder = piece({ Size = Vector3.one * 0.2, Transparency = 1, Position = position }, 2)
	local sound = Make.new("Sound", { SoundId = id, Volume = volume, RollOffMaxDistance = 90 }, holder)
	sound:Play()
end

local handlers: { [string]: (any) -> () } = {}

-- A disc that fills up: when it is full, the hit happens.
function handlers.Circle(data: { Position: Vector3, Radius: number, Seconds: number })
	local flat = CFrame.new(data.Position) * CFrame.Angles(0, 0, math.pi / 2)
	local width = data.Radius * 2
	piece({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.2, width, width),
		CFrame = flat,
		Color = WARNING,
		Transparency = 0.75,
	}, data.Seconds)
	local fill = piece({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.3, 1, 1),
		CFrame = flat,
		Color = WARNING,
		Transparency = 0.45,
	}, data.Seconds + 0.25)
	TweenService
		:Create(fill, TweenInfo.new(data.Seconds, Enum.EasingStyle.Linear), { Size = Vector3.new(0.3, width, width) })
		:Play()
	task.delay(data.Seconds, function()
		fade(fill, 0.25)
	end)
end

function handlers.Line(data: { From: Vector3, To: Vector3, Width: number, Seconds: number })
	local length = (data.To - data.From).Magnitude
	local middle = CFrame.lookAt(data.From, data.To) * CFrame.new(0, 0, -length / 2)
	local strip = piece({
		Size = Vector3.new(data.Width, 0.2, length),
		CFrame = middle,
		Color = WARNING,
		Transparency = 0.8,
	}, data.Seconds + 0.3)
	TweenService:Create(strip, TweenInfo.new(data.Seconds), { Transparency = 0.35 }):Play()
end

function handlers.Charge(data: { Position: Vector3, Seconds: number })
	local ball = piece({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 14,
		Position = data.Position,
		Color = WARNING,
		Transparency = 0.85,
	}, data.Seconds)
	TweenService:Create(ball, TweenInfo.new(data.Seconds), { Size = Vector3.one * 5, Transparency = 0.4 }):Play()
end

function handlers.Wake(data: { Position: Vector3 })
	local ring = piece({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 6,
		Position = data.Position,
		Color = WARNING,
		Transparency = 0.5,
	}, 0.9)
	fade(ring, 0.8, { Size = Vector3.one * 60 })
end

function handlers.Shot(data: { Position: Vector3, Velocity: Vector3, Life: number })
	local ball = piece({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 1.4,
		Position = data.Position,
		Color = Color3.fromRGB(120, 220, 255),
	}, data.Life)
	local params = RaycastParams.new()
	params.RespectCanCollide = true
	params.IgnoreWater = true
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { folder, workspace:FindFirstChild("RunObjects") or folder }
	local connection: RBXScriptConnection
	connection = RunService.Heartbeat:Connect(function(deltaTime)
		if not ball.Parent then
			connection:Disconnect()
			return
		end
		local move = data.Velocity * deltaTime
		if workspace:Raycast(ball.Position, move, params) then
			connection:Disconnect()
			ball:Destroy()
		else
			ball.Position += move
		end
	end)
end

function handlers.Tracer(data: { Player: Player, From: Vector3, To: Vector3 })
	local length = (data.To - data.From).Magnitude
	if length < 0.5 then
		return
	end
	local beam = piece({
		Size = Vector3.new(0.18, 0.18, length),
		CFrame = CFrame.lookAt(data.From, data.To) * CFrame.new(0, 0, -length / 2),
		Color = Color3.fromRGB(255, 210, 110),
	}, 0.15)
	fade(beam, 0.14)
	playAt(SoundConfig.Shot, data.From, 0.25)
end

function handlers.Swing(data: { Player: Player })
	local character = data.Player and data.Player.Character
	if character then
		playAt(SoundConfig.Swing, character:GetPivot().Position, 0.35)
	end
end

function handlers.Hit(data: { Position: Vector3, Amount: number })
	local holder =
		piece({ Size = Vector3.one * 0.2, Transparency = 1, Position = data.Position + Vector3.yAxis * 3 }, 0.7)
	local billboard = Make.new("BillboardGui", {
		Size = UDim2.fromOffset(60, 26),
		AlwaysOnTop = true,
		StudsOffset = Vector3.new(math.random(-10, 10) / 10, 0, 0),
	}, holder)
	Make.label(
		{ Size = UDim2.fromScale(1, 1), Text = tostring(math.round(data.Amount)), TextColor3 = Make.Fuse },
		billboard
	)
	TweenService:Create(holder, TweenInfo.new(0.6), { Position = holder.Position + Vector3.yAxis * 3 }):Play()
	playAt(SoundConfig.Hit, data.Position, 0.2)
end

function handlers.Break(data: { Position: Vector3, Color: Color3 })
	for _ = 1, 6 do
		local cube = piece({
			Size = Vector3.one * math.random(5, 11) / 10,
			Position = data.Position,
			Color = data.Color,
			Material = Enum.Material.SmoothPlastic,
		}, 0.6)
		local direction = Vector3.new(math.random(-10, 10), math.random(2, 12), math.random(-10, 10)) / 2
		fade(cube, 0.55, { Position = data.Position + direction, Size = Vector3.one * 0.1 })
	end
end

function handlers.Spawn(data: { Position: Vector3 })
	local pillar = piece({
		Size = Vector3.new(3, 14, 3),
		Position = data.Position + Vector3.yAxis * 7,
		Color = WARNING,
		Transparency = 0.5,
	}, 0.5)
	fade(pillar, 0.45, { Size = Vector3.new(0.4, 18, 0.4) })
end

function FxController.start()
	folder = Make.new("Folder", { Name = "ClientFx" }, workspace)
	local function handle(kind: string, data: any)
		local handler = handlers[kind]
		if handler then
			handler(data)
		end
	end
	Net.Fx.OnClientEvent:Connect(handle)
	Net.FastFx.OnClientEvent:Connect(handle)

	-- A revive button on your own body is only confusing.
	local function hideOwnPrompt(character: Model)
		character.DescendantAdded:Connect(function(item)
			if item:IsA("ProximityPrompt") and item.Name == "RevivePrompt" then
				item.Enabled = false
			end
		end)
	end
	local player = Players.LocalPlayer
	player.CharacterAdded:Connect(hideOwnPrompt)
	if player.Character then
		hideOwnPrompt(player.Character)
	end
end

return FxController
