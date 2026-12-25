--!strict
-- Dash: a short burst in the walking direction. The body moves here, on the player's own device, like walking does.
-- The server only hears about it, so that the others see the effect.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AnimPlayer = require(Shared.AnimPlayer)
local GameConfig = require(Shared.Config.GameConfig)
local Net = require(Shared.Net)
local FxController = require(script.Parent.FxController)
local Make = require(script.Parent.Make)
local MoveButtons = require(script.Parent.MoveButtons)

local MoveController = {}

local PUSH = 3000 -- how hard the body is brought up to speed, in studs per second squared
local SPOT: MoveButtons.Spot = { Small = Vector3.new(103, 22, 62), Large = Vector3.new(185, 100, 92) }

local player = Players.LocalPlayer
local nextDash = 0
local slot: MoveButtons.Slot

local function flat(vector: Vector3): Vector3?
	local level = Vector3.new(vector.X, 0, vector.Z)
	return if level.Magnitude > 0.05 then level.Unit else nil
end

local function dash()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = humanoid and humanoid.RootPart
	local config = GameConfig.Dash
	local now = os.clock()
	if not humanoid or not root or now < nextDash or player:GetAttribute("State") ~= "Alive" then
		return
	end
	if humanoid:GetState() == Enum.HumanoidStateType.Swimming or humanoid.Sit then
		return
	end
	local direction = flat(humanoid.MoveDirection) or flat(root.CFrame.LookVector)
	if not direction then
		return
	end
	nextDash = now + config.Cooldown
	slot.cooldown(config.Cooldown)
	Net.Dash:FireServer()
	FxController.play("Dash", { Player = player })
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if animator then
		AnimPlayer.play(animator, "SGI_Dash", 0.03)
	end

	root.CFrame = CFrame.lookAlong(root.Position, direction)
	humanoid.AutoRotate = false
	local attachment = Make.new("Attachment", { Name = "DashAttachment" }, root)
	-- Only sideways: jumping and falling go on as usual.
	local push: LinearVelocity = Make.new("LinearVelocity", {
		Attachment0 = attachment,
		RelativeTo = Enum.ActuatorRelativeTo.World,
		VelocityConstraintMode = Enum.VelocityConstraintMode.Plane,
		PrimaryTangentAxis = Vector3.xAxis,
		SecondaryTangentAxis = Vector3.zAxis,
		PlaneVelocity = Vector2.new(direction.X, direction.Z) * config.Speed,
		MaxForce = root.AssemblyMass * PUSH,
	}, root)
	task.delay(config.Seconds, function()
		push:Destroy()
		attachment:Destroy()
		if root.Parent then
			local rest = direction * humanoid.WalkSpeed
			root.AssemblyLinearVelocity = Vector3.new(rest.X, root.AssemblyLinearVelocity.Y, rest.Z)
			humanoid.AutoRotate = true
		end
	end)
end

function MoveController.start()
	local context: InputContext = Make.new("InputContext", { Name = "Moves", Priority = 1000 })
	local action: InputAction = Make.new("InputAction", { Name = "Dash", Type = Enum.InputActionType.Bool }, context)
	slot = MoveButtons.new(action, "DASH", Make.Water, SPOT)
	Make.new("InputBinding", { Name = "Keyboard", KeyCode = Enum.KeyCode.Q }, action)
	Make.new("InputBinding", { Name = "Gamepad", KeyCode = Enum.KeyCode.ButtonB }, action)
	Make.new("InputBinding", { Name = "Touch", UIButton = slot.Button }, action)
	context.Parent = player:WaitForChild("PlayerScripts")
	action.Pressed:Connect(dash)
end

return MoveController
