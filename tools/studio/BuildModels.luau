--!nocheck
-- Turns the uploaded model batches (art/models, ids in docs/ASSETS.md) into clean templates in ServerStorage.Models.
-- Run in edit mode, one batch per call, after inserting the batch into ServerStorage as "Import_<batch>":
--   require(game.ServerStorage.Tools.BuildModels:Clone()).batch("sgi_robots")
-- A template is a Model with its origin on the floor, front = -Z. Its parts are named after their group:
-- Body = textured, everything in LOOKS = neon or glass. Moving groups carry the attribute Pivot.

local Models = {}

local PALETTE = "rbxassetid://139892137216111"
local EVERGREEN = "rbxassetid://98195870397122" -- colour texture of the batches eg_...
local rgb, V3 = Color3.fromRGB, Vector3.new

local GLOW = {
	default = rgb(255, 214, 120),
	Trimmer = rgb(110, 240, 200),
	Sprayer = rgb(110, 230, 255),
	Pruner = rgb(110, 240, 200),
	Sprinkler = rgb(90, 220, 255),
	Overgrowth = rgb(255, 90, 170),
	Charger = rgb(250, 205, 70),
	LiftPanel = rgb(250, 205, 70),
	Fuse = rgb(255, 220, 80),
	Kiosk = rgb(110, 230, 220),
	Baton = rgb(90, 220, 255),
	Blaster = rgb(255, 170, 60),
	HomeFront = rgb(255, 200, 120),
	GalleryFront = rgb(255, 200, 120),
	Shop = rgb(255, 210, 140),
	SkyRose = rgb(255, 196, 112),
}
-- group = { colour, material, transparency }
local LOOKS = {
	Eye = { rgb(255, 60, 50), Enum.Material.Neon, 0 },
	Diamond = { rgb(190, 244, 240), Enum.Material.Neon, 0.1 },
	Edge = { rgb(70, 160, 235), Enum.Material.Neon, 0 },
	Atrium = { rgb(255, 188, 96), Enum.Material.Neon, 0.05 },
	Clear = { rgb(110, 176, 190), Enum.Material.Glass, 0.72 },
	Glass = { rgb(170, 226, 220), Enum.Material.Glass, 0.6 },
	Cyan = { rgb(120, 232, 224), Enum.Material.Neon, 0.1 },
	Pink = { rgb(255, 150, 214), Enum.Material.Neon, 0 },
	Sky = { rgb(164, 214, 236), Enum.Material.Neon, 0 },
	Shell = { rgb(120, 210, 255), Enum.Material.ForceField, 0 }, -- glass balls: shows its rim, and effects inside stay visible
	-- Solid: see-through water hides the moving streaks in front of it, and costs more on phones.
	Water = { rgb(118, 204, 224), Enum.Material.SmoothPlastic, 0 },
}
-- Roblox axes, from art/models/models.json
local PIVOTS = {
	Trimmer_BladeL = V3(0.5, 1.2, -1.1),
	Trimmer_BladeR = V3(-0.5, 1.2, -1.1),
	Sprayer_Cannon = V3(-0.98, 2.5, 0),
	Mower_Drum = V3(0, 0.78, -2.35),
	Pruner_ArmL = V3(5, 9.6, -0.2),
	Pruner_ArmR = V3(-5, 9.6, -0.2),
	Sprinkler_Rotor = V3(0, 17, 0),
	Sprinkler_ArmL = V3(3.9, 11.2, 0),
	Sprinkler_ArmR = V3(-3.9, 11.2, 0),
	Overgrowth_ArmL = V3(7.6, 14.4, -0.4),
	Overgrowth_ArmR = V3(-7.6, 14.4, -0.4),
}

function Models.batch(name)
	local storage = game:GetService("ServerStorage")
	local import = storage:FindFirstChild("Import_" .. name)
	assert(import, "Insert the batch as Import_" .. name)
	local all = storage:FindFirstChild("Models")
	if not all then
		all = Instance.new("Folder")
		all.Name = "Models"
		all.Parent = storage
	end
	local origin = import:GetPivot()
	local built = {}
	for _, source in import:GetDescendants() do
		if source:IsA("MeshPart") then
			local asset, group = source.Name:match("^(.-)_(.+)$")
			local model = built[asset]
			if not model then
				model = Instance.new("Model")
				model.Name = asset
				model.WorldPivot = CFrame.identity
				built[asset] = model
			end
			local part = source:Clone()
			for _, child in part:GetChildren() do
				child:Destroy()
			end
			part.Name = group
			part.Anchored = true
			part.CFrame = origin:ToObjectSpace(source.CFrame)
			part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
			pcall(function()
				part.CollisionFidelity = Enum.CollisionFidelity.Box
			end)
			local look = LOOKS[group] or (group == "Glow" and { GLOW[asset] or GLOW.default, Enum.Material.Neon, 0 })
			if look then
				part.Color, part.Material, part.Transparency = look[1], look[2], look[3]
				part.DoubleSided = asset == "SkyRose" -- its glass was modelled facing up
			else
				part.TextureID = if name:sub(1, 3) == "eg_" then EVERGREEN else PALETTE
				part.Color, part.Material = rgb(255, 255, 255), Enum.Material.SmoothPlastic
			end
			part:SetAttribute("Pivot", PIVOTS[source.Name])
			part.Parent = model
			if group == "Body" or (group == "Atrium" and not model.PrimaryPart) then
				model.PrimaryPart = part
			end
		end
	end
	local count = 0
	for asset, model in built do
		local old = all:FindFirstChild(asset)
		if old then
			old:Destroy()
		end
		model.WorldPivot = CFrame.identity
		-- With a PrimaryPart the pivot lives in that part.
		if model.PrimaryPart then
			model.PrimaryPart.PivotOffset = model.PrimaryPart.CFrame:Inverse()
		end
		model.Parent = all
		count += 1
	end
	import:Destroy()
	return count
end

return Models
