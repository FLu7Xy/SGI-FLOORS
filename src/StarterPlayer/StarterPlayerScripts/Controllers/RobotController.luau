--!strict
-- Health bars over damaged robots and a marker on every fuse lying in the world.

local CollectionService = game:GetService("CollectionService")

local Make = require(script.Parent.Make)

local RobotController = {}

local function onRobot(model: Instance)
	if not model:IsA("Model") or model:GetAttribute("Boss") then
		return -- bosses have the big bar at the top
	end
	local root = model.PrimaryPart or model:WaitForChild("HumanoidRootPart", 5) :: BasePart?
	if not root then
		return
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
