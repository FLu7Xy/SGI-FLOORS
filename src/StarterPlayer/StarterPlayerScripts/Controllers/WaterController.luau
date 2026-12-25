--!strict
-- Flat water sheets under the floors, as long as the server has no Terrain water there (RunState "WaterWet").
-- A few parts instead of about 160,000 triangles. The height comes from the shared clock, like everywhere else.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RunState = require(Shared.RunState)
local WaterMath = require(Shared.Util.WaterMath)
local Make = require(script.Parent.Make)

local WaterController = {}

local THICK = 0.4
local VOXEL = 4

type Sheet = { Part: Part, X: number, Z: number }

local function up(value: number): number
	return math.ceil(value / VOXEL) * VOXEL
end

function WaterController.start()
	local map = workspace:WaitForChild("Map")
	local high = map:GetAttribute("WaterMax") :: Vector3
	local inner = up(map:GetAttribute("WaterInner") :: number)
	local cabins = map:GetAttribute("WaterCabins") :: Vector2
	local x, z, cabinX, cabinZ = up(high.X), up(high.Z), up(cabins.X), up(cabins.Y)
	local folder = Make.new("Folder", { Name = "WaterSheets" }, workspace)
	local sheets: { Sheet } = {}
	-- The same regions as in WaterService: x1, z1, x2, z2
	local regions = {
		{ -x, -z, x, -inner },
		{ -x, inner, x, z },
		{ -x, -inner, -inner, inner },
		{ inner, -inner, x, inner },
	}
	if cabinX > x then
		table.insert(regions, { -cabinX, -cabinZ, -x, cabinZ })
		table.insert(regions, { x, -cabinZ, cabinX, cabinZ })
	end
	for _, r in regions do
		local part: Part = Make.new("Part", {
			Name = "Sheet",
			Anchored = true,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			CastShadow = false,
			Material = Enum.Material.SmoothPlastic,
			Color = workspace.Terrain.WaterColor,
			Transparency = 0.25,
			Reflectance = 0.1,
			Size = Vector3.new(r[3] - r[1], THICK, r[4] - r[2]),
		})
		table.insert(sheets, { Part = part, X = (r[1] + r[3]) / 2, Z = (r[2] + r[4]) / 2 })
	end

	local shown = false
	RunService.Heartbeat:Connect(function()
		local level = WaterMath.levelAt({
			From = RunState.number("WaterFrom"),
			To = RunState.number("WaterTo"),
			Start = RunState.number("WaterStart"),
			Duration = RunState.number("WaterDuration"),
		}, workspace:GetServerTimeNow())
		-- Below the ground floor it is a closed basement: nothing to see.
		local show = level > 0 and RunState.get("WaterWet") ~= true
		if show ~= shown then
			shown = show
			for _, sheet in sheets do
				sheet.Part.Parent = if show then folder else nil
			end
		end
		if show and math.abs(sheets[1].Part.Position.Y + THICK / 2 - level) > 0.01 then
			for _, sheet in sheets do
				sheet.Part.CFrame = CFrame.new(sheet.X, level - THICK / 2, sheet.Z)
			end
		end
	end)
end

return WaterController
