--!strict
-- Attack input for mouse, touch and gamepad. Sends only the aim point; the server decides about hits.
-- Mouse aims at the cursor. Touch and gamepad aim at the closest robot in front of the camera.
-- Normal attack: hold to go on. Strong attack: the baton hits once after a wind-up, the blaster loads up while the
-- button is held and shoots when it is let go (WeaponConfig, Heavy).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AnimPlayer = require(Shared.AnimPlayer)
local WeaponConfig = require(Shared.Config.WeaponConfig)
local Net = require(Shared.Net)
local FxController = require(script.Parent.FxController)
local Make = require(script.Parent.Make)
local MoveButtons = require(script.Parent.MoveButtons)

local WeaponController = {}

local player = Players.LocalPlayer

local HEAVY_SPOT: MoveButtons.Spot = { Small = Vector3.new(108, 140, 62), Large = Vector3.new(180, 285, 92) }
local HEAVY_WAIT = 0.6 -- seconds
local ATTACK_CLIPS =
	{ "SGI_Swing", "SGI_SwingBack", "SGI_GunFire", "SGI_HeavyMelee", "SGI_GunCharge", "SGI_ChargedShot" }

local animator: Animator? = nil
local nextAttack = 0
local nextHeavy = 0
local heavyWanted = 0 -- pressed during a normal swing: the strong one follows as soon as it can, until this time
local chargeFrom: number? = nil
local swings = 0 -- held attacks go left and right in turn
local heavySlot: MoveButtons.Slot

local function currentWeapon(): WeaponConfig.Weapon?
	return WeaponConfig.Weapons[tostring(player:GetAttribute("Weapon"))]
end

-- Starts an attack clip. The one before ends at once, so two clips never mix.
local function show(name: string, fade: number)
	local body = animator
	if body then
		for _, other in ATTACK_CLIPS do
			if other ~= name then
				AnimPlayer.stop(body, other, fade)
			end
		end
		AnimPlayer.play(body, name, fade)
	end
end

local function cancelCharge()
	if chargeFrom then
		chargeFrom = nil
		Net.Heavy:FireServer("Cancel")
		if animator then
			AnimPlayer.stop(animator, "SGI_GunCharge", 0.15)
		end
	end
end

-- How the weapon is carried between attacks.
local function refreshHold()
	cancelCharge()
	local weapon = currentWeapon()
	local body = animator
	if not weapon or not body then
		return
	end
	heavySlot.setText(weapon.Heavy.Label)
	local melee = weapon.Kind == "Melee"
	AnimPlayer.stop(body, if melee then "SGI_GunHold" else "SGI_BatonHold", 0.15)
	AnimPlayer.play(body, if melee then "SGI_BatonHold" else "SGI_GunHold", 0.15)
end

local function onCharacter(character: Model)
	animator = nil
	chargeFrom = nil
	local humanoid = character:WaitForChild("Humanoid", 10)
	local found = humanoid and humanoid:WaitForChild("Animator", 10)
	if found and found:IsA("Animator") and player.Character == character then
		AnimPlayer.preload(found)
		if player.Character == character then
			animator = found
			refreshHold()
		end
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

-- Weapon and body when the player may attack right now, else nil.
local function ready(): (WeaponConfig.Weapon?, Model?, BasePart?)
	local weapon = currentWeapon()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not weapon or not character or not root or not root:IsA("BasePart") then
		return nil, nil, nil
	end
	if player:GetAttribute("State") ~= "Alive" or player:GetAttribute("Reloading") then
		return nil, nil, nil
	end
	return weapon, character, root
end

-- Where the attack goes. Also turns the body there.
local function aim(character: Model, root: BasePart, range: number): Vector3
	local point = if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
		then mousePoint(character)
		else nearestPoint(root, range)
	local flat = Vector3.new(point.X, root.Position.Y, point.Z)
	if (flat - root.Position).Magnitude > 1 then
		root.CFrame = CFrame.lookAt(root.Position, flat)
	end
	return point
end

local function attack()
	local weapon, character, root = ready()
	local now = os.clock()
	if not weapon or not character or not root or now < nextAttack or chargeFrom then
		return
	end
	nextAttack = now + weapon.Cooldown
	Net.Attack:FireServer(aim(character, root, weapon.Range))
	if weapon.Kind == "Melee" then
		swings += 1
		show(if swings % 2 == 1 then "SGI_Swing" else "SGI_SwingBack", 0.03)
		FxController.play("Swing", { Player = player })
	else
		show("SGI_GunFire", 0)
	end
end

local function heavyPressed()
	local weapon, character, root = ready()
	local now = os.clock()
	if not weapon or not character or not root or now < nextHeavy or chargeFrom then
		return
	end
	local heavy = weapon.Heavy
	if heavy.Mode == "Charge" then
		chargeFrom = now
		Net.Heavy:FireServer("Start")
		show("SGI_GunCharge", 0.2)
	elseif now < nextAttack then
		heavyWanted = now + HEAVY_WAIT
	else
		heavyWanted = 0
		nextHeavy = now + heavy.Cooldown
		nextAttack = now + heavy.WindUp + heavy.Recover
		heavySlot.cooldown(heavy.Cooldown)
		Net.Heavy:FireServer("Start", aim(character, root, heavy.Range))
		swings = 0
		show("SGI_HeavyMelee", 0.05)
		FxController.play("HeavySwing", { Player = player })
	end
end

local function heavyReleased()
	local from = chargeFrom
	if not from then
		return
	end
	local weapon, character, root = ready()
	local now = os.clock()
	if not weapon or not character or not root or now - from < weapon.Heavy.WindUp then
		cancelCharge() -- let go too early: nothing happens and no ammo is used
		return
	end
	local heavy = weapon.Heavy
	chargeFrom = nil
	nextHeavy = now + heavy.Cooldown
	nextAttack = now + heavy.Recover
	heavySlot.cooldown(heavy.Cooldown)
	Net.Heavy:FireServer("Release", aim(character, root, heavy.Range))
	show("SGI_ChargedShot", 0.03)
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
	local strong: InputAction = Make.new("InputAction", { Name = "Heavy", Type = Enum.InputActionType.Bool }, context)
	heavySlot = MoveButtons.new(strong, "HEAVY", Make.SGI, HEAVY_SPOT)
	Make.new("InputBinding", { Name = "Keyboard", KeyCode = Enum.KeyCode.R }, strong)
	Make.new("InputBinding", { Name = "Gamepad", KeyCode = Enum.KeyCode.ButtonL2 }, strong)
	Make.new("InputBinding", { Name = "Touch", UIButton = heavySlot.Button }, strong)
	context.Parent = player:WaitForChild("PlayerScripts")

	strong.Pressed:Connect(heavyPressed)
	strong.Released:Connect(heavyReleased)
	action.Pressed:Connect(attack)
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		if now < heavyWanted and now >= nextAttack then
			heavyPressed()
		end
		if action:GetState() == true then
			attack() -- holding the button keeps attacking
		end
	end)

	player:GetAttributeChangedSignal("Weapon"):Connect(refreshHold)
	player:GetAttributeChangedSignal("State"):Connect(function()
		if player:GetAttribute("State") ~= "Alive" then
			cancelCharge()
		end
	end)
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
end

return WeaponController
