--!strict
-- Everything a player sees of a robot besides its walking: health bar, eyes that show its mood, moving pieces.
-- Also puts a marker on every fuse lying in the world.

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Make = require(script.Parent.Make)

local RobotController = {}

local ANIMATE_WITHIN = 260 -- studs from the camera
local ASLEEP = Color3.fromRGB(58, 34, 36)
local ATTACK = Color3.fromRGB(255, 236, 150)
local OUTLINE = Color3.fromRGB(255, 70, 50)

type Joint = { Motor: Motor6D, Rest: CFrame, Name: string, Side: number }
type Look = { Model: Model, Root: BasePart, Joints: { Joint }, Raise: number }

local looks: { [Model]: Look } = {}

-- Eyes and lamps show the mood. A red outline marks the moment before a hit.
local function watchMood(model: Model, root: BasePart)
	root:WaitForChild("Eye", 5)
	local lights: { [BasePart]: Color3 } = {}
	for _, name in { "Eye", "Glow" } do
		local light = root:FindFirstChild(name)
		if light and light:IsA("BasePart") then
			lights[light] = light.Color
		end
	end
	local outline: Highlight? = nil
	local function refresh()
		local mood = model:GetAttribute("Mood")
		for light, color in lights do
			light.Material = if mood == "Sleep" then Enum.Material.SmoothPlastic else Enum.Material.Neon
			light.Color = if mood == "Sleep"
				then ASLEEP
				elseif mood == "Attack" and light.Name == "Eye" then ATTACK
				else color
		end
		if mood == "Attack" and not outline then
			outline = Make.new("Highlight", {
				FillColor = OUTLINE,
				FillTransparency = 0.6,
				OutlineColor = OUTLINE,
				DepthMode = Enum.HighlightDepthMode.Occluded,
			}, model)
		end
		if outline then
			outline.Enabled = mood == "Attack"
		end
	end
	model:GetAttributeChangedSignal("Mood"):Connect(refresh)
	refresh()
end

local function collectJoints(model: Model, root: BasePart)
	local joints: { Joint } = {}
	local function add(item: Instance)
		if item:IsA("Motor6D") then
			local side = if item.Name:sub(-1) == "L" then 1 else -1
			table.insert(joints, { Motor = item, Rest = item.C0, Name = item.Name, Side = side })
		end
	end
	for _, item in root:GetDescendants() do
		add(item)
	end
	root.DescendantAdded:Connect(add) -- pieces can arrive a moment after the body
	looks[model] = { Model = model, Root = root, Joints = joints, Raise = 0 }
end

-- Simple motion made of sine waves, so it needs no uploaded animation.
local function animate(look: Look, now: number, deltaTime: number)
	local mood = look.Model:GetAttribute("Mood")
	local asleep, attacking = mood == "Sleep", mood == "Attack"
	local velocity = look.Root.AssemblyLinearVelocity
	local walk = math.min(Vector3.new(velocity.X, 0, velocity.Z).Magnitude / 14, 1)
	look.Raise += ((if attacking then 1 else 0) - look.Raise) * math.min(deltaTime * (if attacking then 7 else 16), 1)
	for _, joint in look.Joints do
		local turn = CFrame.identity
		if asleep then
			turn = if joint.Name:sub(1, 3) == "Arm" then CFrame.Angles(-0.4, 0, 0) else turn
		elseif joint.Name == "Rotor" then
			turn = CFrame.Angles(0, now * (if attacking then 9 else 1.6), 0)
		elseif joint.Name == "Drum" then
			turn = CFrame.Angles(-now * (if attacking then 22 else 9), 0, 0)
		elseif joint.Name:sub(1, 5) == "Blade" then
			local open = 0.28 + 0.24 * math.sin(now * (if attacking then 26 else 7 + 8 * walk))
			turn = CFrame.Angles(0, -joint.Side * open, 0)
		elseif joint.Name == "Cannon" then
			turn = CFrame.Angles(0.05 * math.sin(now * 2) + 0.12 * look.Raise, 0, 0)
		else -- arms
			local swing = math.sin(now * 5) * 0.28 * walk * joint.Side + math.sin(now * 1.7) * 0.05
			turn = CFrame.Angles(swing + look.Raise * 1.05, 0, 0)
		end
		joint.Motor.C0 = joint.Rest * turn
	end
end

local function onRobot(model: Instance)
	if not model:IsA("Model") then
		return
	end
	local root = model.PrimaryPart or model:WaitForChild("HumanoidRootPart", 5) :: BasePart?
	if not root then
		return
	end
	collectJoints(model, root)
	task.spawn(watchMood, model, root)
	if model:GetAttribute("Boss") then
		return -- bosses have the big bar at the top
	end
	local billboard = Make.new("BillboardGui", {
		Name = "HealthBar",
		Adornee = root,
		Size = UDim2.fromScale(4, 0.5),
		StudsOffsetWorldSpace = Vector3.new(0, root.Size.Y / 2 + 1.6, 0),
		MaxDistance = 90,
		Enabled = false,
	}, root)
	local _, fill = Make.bar({ Size = UDim2.fromScale(1, 1) }, Make.Bad, billboard)
	model:GetAttributeChangedSignal("Health"):Connect(function()
		local health = model:GetAttribute("Health") :: any
		local maximum = model:GetAttribute("MaxHealth") :: any
		if type(health) == "number" and type(maximum) == "number" then
			billboard.Enabled = health < maximum
			fill.Size = UDim2.fromScale(math.clamp(health / maximum, 0, 1), 1)
		end
	end)
end

local function onObject(object: Instance)
	if object:IsA("BasePart") and object.Name == "Fuse" and object:GetAttribute("FuseInWorld") then
		local billboard = Make.new("BillboardGui", {
			Adornee = object,
			AlwaysOnTop = true,
			Size = UDim2.fromOffset(60, 20),
			StudsOffsetWorldSpace = Vector3.new(0, 3, 0),
		}, object)
		Make.label({ Size = UDim2.fromScale(1, 1), Text = "FUSE", TextColor3 = Make.Fuse }, billboard)
	end
end

function RobotController.start()
	CollectionService:GetInstanceAddedSignal("Robot"):Connect(onRobot)
	CollectionService:GetInstanceRemovedSignal("Robot"):Connect(function(model)
		looks[model :: Model] = nil
	end)
	RunService.PreRender:Connect(function(deltaTime: number)
		local eye = workspace.CurrentCamera.CFrame.Position
		local now = os.clock()
		for _, look in looks do
			if (look.Root.Position - eye).Magnitude < ANIMATE_WITHIN then
				animate(look, now, deltaTime)
			end
		end
	end)
	for _, model in CollectionService:GetTagged("Robot") do
		task.spawn(onRobot, model)
	end
	task.spawn(function()
		local objects = workspace:WaitForChild("RunObjects")
		objects.ChildAdded:Connect(onObject)
		for _, object in objects:GetChildren() do
			onObject(object)
		end
	end)
end

return RobotController
