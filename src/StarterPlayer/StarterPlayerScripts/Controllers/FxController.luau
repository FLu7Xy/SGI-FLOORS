--!strict
-- Grey-box effects: warnings on the floor, shots, hits. Real effects come later, on top of the same messages.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local SoundConfig = require(Shared.Config.SoundConfig)
local WeaponConfig = require(Shared.Config.WeaponConfig)
local Net = require(Shared.Net)
local Make = require(script.Parent.Make)

local FxController = {}

local WARNING = Color3.fromRGB(255, 60, 50)
local SHOT = Color3.fromRGB(255, 210, 110)
local FULL = Color3.fromRGB(255, 250, 220) -- a fully loaded shot
local DASH = Color3.fromRGB(150, 230, 255)
-- The player's own device shows these at once and does not wait for the server's message.
local OWN_AT_ONCE = { Swing = true, HeavySwing = true, Dash = true }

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

local function weaponOf(player: Player?): (BasePart?, WeaponConfig.Weapon?)
	local character = player and player.Character
	local part = character and character:FindFirstChild("Weapon")
	local config = player and WeaponConfig.Weapons[tostring(player:GetAttribute("Weapon"))]
	return if part and part:IsA("BasePart") then part else nil, config
end

-- The front end of the weapon model, seen from the weapon part.
local function tip(config: WeaponConfig.Weapon): CFrame
	return CFrame.new(config.Hold or Vector3.zero) * CFrame.new(0, 0, -config.Size.Z / 2)
end

local function flash(position: Vector3, size: number, seconds: number, color: Color3)
	local ball =
		piece({ Shape = Enum.PartType.Ball, Size = Vector3.one * size, Position = position, Color = color }, seconds)
	Make.new("PointLight", { Color = color, Range = size * 8, Brightness = 4 }, ball)
	fade(ball, seconds, { Size = Vector3.one * size * 0.3 })
end

function handlers.Tracer(data: { Player: Player, From: Vector3, To: Vector3, Strong: boolean? })
	local part, config = weaponOf(data.Player)
	local from = data.From
	if part and config then
		from = (part.CFrame * tip(config)).Position -- the server measures from the chest, the eye wants the muzzle
	end
	local strong = data.Strong == true
	flash(from, if strong then 2.6 else 0.9, if strong then 0.22 else 0.07, if strong then FULL else SHOT)
	local length = (data.To - from).Magnitude
	if length < 0.5 then
		return
	end
	local thick = if strong then 0.9 else 0.18
	local seconds = if strong then 0.4 else 0.14
	local beam = piece({
		Size = Vector3.new(thick, thick, length),
		CFrame = CFrame.lookAt(from, data.To) * CFrame.new(0, 0, -length / 2),
		Color = if strong then FULL else SHOT,
	}, seconds + 0.01)
	fade(beam, seconds, if strong then { Size = Vector3.new(0.05, 0.05, length) } else nil)
	if strong then
		flash(data.To, 3, 0.3, SHOT)
	end
	playAt(if strong and SoundConfig.ChargedShot ~= "" then SoundConfig.ChargedShot else SoundConfig.Shot, from, 0.25)
end

-- A streak behind the blade for as long as the swing lasts.
local function streak(player: Player, seconds: number)
	local part, config = weaponOf(player)
	if not part or not config then
		return
	end
	local trail = part:FindFirstChild("Streak") :: Trail?
	if not trail then
		local half = config.Size.Z / 2
		local new: Trail = Make.new("Trail", {
			Name = "Streak",
			Attachment0 = Make.new("Attachment", { Position = Vector3.new(0, 0, -half) }, part),
			Attachment1 = Make.new("Attachment", { Position = Vector3.new(0, 0, half * 0.2) }, part),
			Color = ColorSequence.new(FULL, config.Color),
			Transparency = NumberSequence.new(0.25, 1),
			LightEmission = 0.8,
			Lifetime = 0.14,
			MinLength = 0.05,
			FaceCamera = false,
		}, part)
		trail = new
	end
	local running = trail :: Trail
	local ends = os.clock() + seconds
	running.Enabled = true
	running:SetAttribute("Ends", ends)
	task.delay(seconds, function()
		if running:GetAttribute("Ends") == ends then
			running.Enabled = false
		end
	end)
end

function handlers.Swing(data: { Player: Player })
	local character = data.Player and data.Player.Character
	if character then
		streak(data.Player, 0.24)
		playAt(SoundConfig.Swing, character:GetPivot().Position, 0.35)
	end
end

function handlers.HeavySwing(data: { Player: Player })
	local character = data.Player and data.Player.Character
	local _, config = weaponOf(data.Player)
	if character and config then
		streak(data.Player, config.Heavy.WindUp + 0.15)
	end
end

-- The strong baton hit: a ring on the floor in front of the feet.
function handlers.Slam(data: { Player: Player })
	local character = data.Player and data.Player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local _, config = weaponOf(data.Player)
	if not root or not root:IsA("BasePart") or not config then
		return
	end
	local ahead = (root.CFrame * CFrame.new(0, 0, -4.5)).Position
	local humanoid = (character :: Model):FindFirstChildOfClass("Humanoid")
	local height = root.Size.Y / 2 + (if humanoid then humanoid.HipHeight else 2)
	local ring = piece({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.25, 3, 3),
		CFrame = CFrame.new(ahead - Vector3.yAxis * (height - 0.15)) * CFrame.Angles(0, 0, math.pi / 2),
		Color = config.Color,
		Transparency = 0.2,
	}, 0.4)
	local wide = config.Heavy.Range * 1.6
	fade(ring, 0.38, { Size = Vector3.new(0.05, wide, wide) })
	playAt(if SoundConfig.HeavyHit ~= "" then SoundConfig.HeavyHit else SoundConfig.Hit, ahead, 0.6)
end

function handlers.Dash(data: { Player: Player })
	local character = data.Player and data.Player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return
	end
	local high: Attachment = Make.new("Attachment", { Position = Vector3.new(0, 1.2, 0) }, root)
	local low: Attachment = Make.new("Attachment", { Position = Vector3.new(0, -1.6, 0) }, root)
	local trail: Trail = Make.new("Trail", {
		Attachment0 = high,
		Attachment1 = low,
		Color = ColorSequence.new(DASH),
		Transparency = NumberSequence.new(0.45, 1),
		LightEmission = 0.7,
		Lifetime = 0.3,
		FaceCamera = true,
	}, root)
	task.delay(GameConfig.Dash.Seconds + 0.05, function()
		trail.Enabled = false
	end)
	for _, item in { trail :: Instance, high, low } do
		Debris:AddItem(item, GameConfig.Dash.Seconds + 0.5)
	end
	playAt(SoundConfig.Dash, root.Position, 0.4)
end

-- A ball of light grows at the muzzle while somebody holds a strong shot (player attribute "Charging").
local charges: { [Player]: Part } = {}

local function watchCharge(player: Player)
	local function refresh()
		local old = charges[player]
		charges[player] = nil
		if old then
			old:Destroy()
		end
		local part, config = weaponOf(player)
		if not player:GetAttribute("Charging") or not part or not config then
			return
		end
		local ball: Part = Make.new("Part", {
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * 0.2,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			CastShadow = false,
			Massless = true,
			Material = Enum.Material.Neon,
			Color = SHOT,
			Transparency = 0.2,
			CFrame = part.CFrame * tip(config),
		})
		local weld = Make.new("Weld", { Part0 = part, Part1 = ball, C0 = tip(config) }, ball)
		local light = Make.new("PointLight", { Color = SHOT, Range = 4, Brightness = 1 }, ball)
		ball.Parent = folder
		charges[player] = ball
		local grow = TweenInfo.new(config.Heavy.WindUp, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		TweenService:Create(ball, grow, { Size = Vector3.one * 1.1 }):Play()
		TweenService:Create(light, grow, { Range = 14, Brightness = 4 }):Play()
		task.delay(config.Heavy.WindUp, function()
			if charges[player] == ball and weld.Parent then
				ball.Color = FULL -- full: let go now
				local pulse = TweenInfo.new(0.16, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
				TweenService:Create(ball, pulse, { Size = Vector3.one * 1.45 }):Play()
			end
		end)
	end
	player:GetAttributeChangedSignal("Charging"):Connect(refresh)
	refresh()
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

-- For effects of the player's own moves, see OWN_AT_ONCE.
function FxController.play(kind: string, data: any)
	local handler = handlers[kind]
	if handler and folder then
		handler(data)
	end
end

function FxController.start()
	folder = Make.new("Folder", { Name = "ClientFx" }, workspace)
	local player = Players.LocalPlayer
	local function handle(kind: string, data: any)
		if not (OWN_AT_ONCE[kind] and data.Player == player) then
			FxController.play(kind, data)
		end
	end
	Net.Fx.OnClientEvent:Connect(handle)
	Net.FastFx.OnClientEvent:Connect(handle)

	Players.PlayerAdded:Connect(watchCharge)
	Players.PlayerRemoving:Connect(function(left)
		local ball = charges[left]
		charges[left] = nil
		if ball then
			ball:Destroy()
		end
	end)
	for _, other in Players:GetPlayers() do
		watchCharge(other)
	end

	-- A revive button on your own body is only confusing.
	local function hideOwnPrompt(character: Model)
		character.DescendantAdded:Connect(function(item)
			if item:IsA("ProximityPrompt") and item.Name == "RevivePrompt" then
				item.Enabled = false
			end
		end)
	end
	player.CharacterAdded:Connect(hideOwnPrompt)
	if player.Character then
		hideOwnPrompt(player.Character)
	end
end

return FxController
