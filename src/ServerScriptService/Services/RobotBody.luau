--!strict
-- Robot bodies. The body block is the HumanoidRootPart and the hit box, the model hangs on it (see ModelService).
-- Without a model (headless test, new robots) a simple grey-box body is built from blocks.

local ModelService = require(script.Parent.ModelService)

local RobotBody = {}

export type Look = { DisplayName: string, Size: Vector3, Color: Color3, Speed: number }

local HIP = 0.8

local function decoration(
	model: Model,
	root: BasePart,
	name: string,
	size: Vector3,
	offset: CFrame,
	color: Color3
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.CFrame = root.CFrame * offset
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = part
	weld.Parent = part
	part.Parent = model
	return part
end

local function greyBox(model: Model, root: BasePart, size: Vector3, dark: Color3, boss: boolean)
	local eye = decoration(
		model,
		root,
		"Eye",
		Vector3.new(size.X * 0.6, size.Y * 0.14, 0.3),
		CFrame.new(0, size.Y * 0.28, -size.Z / 2),
		Color3.fromRGB(255, 70, 60)
	)
	eye.Material = Enum.Material.Neon
	local base = Vector3.new(size.X * 0.8, HIP, size.Z * 0.8)
	decoration(model, root, "Base", base, CFrame.new(0, -size.Y / 2 - HIP / 2 + 0.05, 0), dark)
	if boss then
		local arm = Vector3.new(size.X * 0.28, size.Y * 0.75, size.Z * 0.4)
		decoration(model, root, "ArmL", arm, CFrame.new(-size.X * 0.65, 0, -size.Z * 0.15), dark)
		decoration(model, root, "ArmR", arm, CFrame.new(size.X * 0.65, 0, -size.Z * 0.15), dark)
		local crown = Vector3.new(size.X * 0.7, size.Y * 0.16, size.Z * 0.7)
		decoration(model, root, "Crown", crown, CFrame.new(0, size.Y * 0.58, 0), dark)
	end
end

function RobotBody.create(name: string, look: Look, boss: boolean): (Model, Humanoid, BasePart)
	local model = Instance.new("Model")
	model.Name = name
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- all pieces arrive together
	local size = look.Size
	local dark = look.Color:Lerp(Color3.new(0, 0, 0), 0.55)

	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = size
	root.Color = look.Color
	root.Material = Enum.Material.SmoothPlastic
	root.CollisionGroup = "Robots"
	root.Parent = model
	model.PrimaryPart = root

	if not ModelService.dress(name, root, CFrame.new(0, -HIP - size.Y / 2, 0)) then
		greyBox(model, root, size, dark, boss)
	end

	local humanoid = Instance.new("Humanoid")
	humanoid.RigType = Enum.HumanoidRigType.R15
	humanoid.AutomaticScalingEnabled = false
	humanoid.RequiresNeck = false
	humanoid.BreakJointsOnDeath = false
	humanoid.HipHeight = HIP
	humanoid.WalkSpeed = look.Speed
	humanoid.MaxHealth = 1e6 -- real health lives in EnemyService
	humanoid.Health = 1e6
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.AutoJumpEnabled = false
	humanoid.Parent = model
	-- Robots drive through water, they do not swim, climb or fall over.
	for _, state in
		{
			Enum.HumanoidStateType.Swimming,
			Enum.HumanoidStateType.Climbing,
			Enum.HumanoidStateType.FallingDown,
			Enum.HumanoidStateType.Ragdoll,
			Enum.HumanoidStateType.Jumping,
		}
	do
		humanoid:SetStateEnabled(state, false)
	end
	return model, humanoid, root
end

-- Distance from the floor to the middle of the body.
function RobotBody.standHeight(size: Vector3): number
	return HIP + size.Y / 2
end

return RobotBody
