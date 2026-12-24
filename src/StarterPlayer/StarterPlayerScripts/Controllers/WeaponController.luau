--!strict
-- Attack input for mouse, touch and gamepad. Sends only the aim point; the server decides about hits.
-- Mouse aims at the cursor. Touch and gamepad aim at the closest robot in front of the camera.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local WeaponConfig = require(Shared.Config.WeaponConfig)
local Net = require(Shared.Net)
local Make = require(script.Parent.Make)

local WeaponController = {}

local player = Players.LocalPlayer

-- Roblox's own animations, so they are allowed to play in every game.
local SLASH = "rbxassetid://522635514"
local HOLD = "rbxassetid://507768375"

local slashTrack: AnimationTrack? = nil
local holdTrack: AnimationTrack? = nil
local nextAttack = 0

local function currentWeapon(): WeaponConfig.Weapon?
	return WeaponConfig.Weapons[tostring(player:GetAttribute("Weapon"))]
end

local function track(animator: Animator, id: string, priority: Enum.AnimationPriority, looped: boolean): AnimationTrack
	local animation = Instance.new("Animation")
	animation.AnimationId = id
	local result = animator:LoadAnimation(animation)
	result.Priority = priority
	result.Looped = looped
	return result
end

local function refreshHold()
	local weapon = currentWeapon()
	if holdTrack then
		if weapon and weapon.Kind == "Ranged" then
			holdTrack:Play()
		else
			holdTrack:Stop()
		end
	end
end

local function onCharacter(character: Model)
	slashTrack, holdTrack = nil, nil
	local humanoid = character:WaitForChild("Humanoid", 10)
	local animator = humanoid and humanoid:WaitForChild("Animator", 10)
	if animator and animator:IsA("Animator") and player.Character == character then
		slashTrack = track(animator, SLASH, Enum.AnimationPriority.Action2, false)
		holdTrack = track(animator, HOLD, Enum.AnimationPriority.Action, true)
		refreshHold()
	end
end

local function mousePoint(character: Model): Vector3
	local camera = workspace.CurrentCamera
	local location = UserInputService:GetMouseLocation()
	local ray = camera:ViewportPointToRay(location.X, location.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	params.IgnoreWater = true
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 400, params)
	return if hit then hit.Position else ray.Origin + ray.Direction * 400
end

local function nearestPoint(root: BasePart, range: number): Vector3
	local look = workspace.CurrentCamera.CFrame.LookVector
	local best: Vector3? = nil
	local bestDistance = range + 12
	for _, model in CollectionService:GetTagged("Robot") do
		local body = if model:IsA("Model") then model.PrimaryPart else nil
		local asleep = model:GetAttribute("Boss") and not model:GetAttribute("Awake")
		if body and not asleep then
			local offset = body.Position - root.Position
			local distance = offset.Magnitude
			local inFront = distance < 14 or offset.Unit:Dot(look) > 0.25
			if inFront and distance < bestDistance and math.abs(offset.Y) < 14 then
				best = body.Position
				bestDistance = distance
			end
		end
	end
	return best or root.Position + look * 40
end

local function attack()
	local weapon = currentWeapon()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not weapon or not character or not root or not root:IsA("BasePart") then
		return
	end
	local now = os.clock()
	if now < nextAttack or player:GetAttribute("State") ~= "Alive" or player:GetAttribute("Reloading") then
		return
	end
	nextAttack = now + weapon.Cooldown
	local point = if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
		then mousePoint(character)
		else nearestPoint(root, weapon.Range)
	Net.Attack:FireServer(point)

	local flat = Vector3.new(point.X, root.Position.Y, point.Z)
	if (flat - root.Position).Magnitude > 1 then
		root.CFrame = CFrame.lookAt(root.Position, flat)
	end
	if weapon.Kind == "Melee" and slashTrack then
		slashTrack:Play(0.05, 1, 1.4)
	end
end

local function touchButton(): TextButton
	local screen = Make.screen("AttackButton", 2)
	local camera = workspace.CurrentCamera
	local small = math.min(camera.ViewportSize.X, camera.ViewportSize.Y) <= 500
	local button: TextButton = Make.new("TextButton", {
		Name = "Attack",
		AnchorPoint = Vector2.new(1, 1),
		-- Above Roblox's jump button, clear of the thumbstick side.
		Position = if small then UDim2.new(1, -20, 1, -100) else UDim2.new(1, -45, 1, -225),
		Size = if small then UDim2.fromOffset(80, 80) else UDim2.fromOffset(120, 120),
		Text = "ATTACK",
		Font = Enum.Font.GothamBold,
		TextSize = if small then 15 else 20,
		TextColor3 = Make.Text,
		BackgroundColor3 = Make.Bad,
		BackgroundTransparency = 0.35,
		AutoButtonColor = true,
	}, screen)
	Make.new("UICorner", { CornerRadius = UDim.new(1, 0) }, button)
	local function refresh()
		button.Visible = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refresh)
	refresh()
	return button
end

function WeaponController.start()
	local context = Make.new("InputContext", { Name = "Combat", Priority = 1000 })
	local action: InputAction = Make.new("InputAction", { Name = "Attack", Type = Enum.InputActionType.Bool }, context)
	Make.new("InputBinding", { Name = "Mouse", KeyCode = Enum.KeyCode.MouseLeftButton }, action)
	Make.new("InputBinding", { Name = "Keyboard", KeyCode = Enum.KeyCode.F }, action)
	Make.new("InputBinding", { Name = "Gamepad", KeyCode = Enum.KeyCode.ButtonR2 }, action)
	Make.new("InputBinding", { Name = "Touch", UIButton = touchButton() }, action)
	context.Parent = player:WaitForChild("PlayerScripts")

	action.Pressed:Connect(attack)
	RunService.Heartbeat:Connect(function()
		if action:GetState() == true then
			attack() -- holding the button keeps attacking
		end
	end)

	player:GetAttributeChangedSignal("Weapon"):Connect(refreshHold)
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
end

return WeaponController
