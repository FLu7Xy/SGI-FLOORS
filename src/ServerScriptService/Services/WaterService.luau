--!strict
-- The flood. Keeps the water height on the shared clock (RunState) and draws it as Terrain water,
-- so swimming works by itself on every device.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local WaterConfig = require(Shared.Config.WaterConfig)
local RunState = require(Shared.RunState)
local WaterMath = require(Shared.Util.WaterMath)

local WaterService = {}

local VOXEL = 4
local CHUNK = 16 -- studs of height drawn in one frame
local MIN_CHANGE = 0.04 -- studs; smaller changes are not worth redrawing

local segment: WaterMath.Segment = {
	From = WaterConfig.PoolLevel,
	To = WaterConfig.PoolLevel,
	Start = 0,
	Duration = 0,
}
local minCorner = Vector3.zero -- footprint and pool bottom, on the 4-stud grid
local maxCorner = Vector3.zero
local cabinX = 0 -- the lift cabins stick out of the building: up to this X, only this far from Z = 0
local cabinZ = 0

-- The footprint is split up: the open middle is what everybody sees, so it is redrawn often. The water under the
-- floor around it follows in bigger steps while the level climbs fast. That keeps a floor this size affordable.
type Region = { X1: number, Z1: number, X2: number, Z2: number, Middle: boolean, Drawn: number? }
local FAST = 0.6 -- studs per second
local FAST_STEP, SLOW_STEP = 1.5, 0.12
local nextOuter = 1 -- only one outer region is redrawn per frame
local regions: { Region } = {}
local draining = false -- a big change is being drawn over several frames
local sinceWrite = 0

local function snap(value: number, up: boolean): number
	return (if up then math.ceil(value / VOXEL) else math.floor(value / VOXEL)) * VOXEL
end

-- Redraws the layers between two heights in one region for water that stands at `level`.
local function drawLayers(region: Region, low: number, high: number, level: number)
	local bottom = math.max(snap(low, false), minCorner.Y)
	local top = math.min(math.max(snap(high, true), bottom + VOXEL), maxCorner.Y)
	if top <= bottom then
		return
	end
	local countX = (region.X2 - region.X1) / VOXEL
	local countY = (top - bottom) / VOXEL
	local countZ = (region.Z2 - region.Z1) / VOXEL
	-- Every X slice looks the same, so they all share one table.
	local materialPlane = table.create(countY) :: { { Enum.Material } }
	local fillPlane = table.create(countY) :: { { number } }
	for y = 1, countY do
		local fill = WaterMath.voxelFill(bottom + (y - 1) * VOXEL, level, VOXEL)
		materialPlane[y] = table.create(countZ, if fill > 0 then Enum.Material.Water else Enum.Material.Air)
		fillPlane[y] = table.create(countZ, fill)
	end
	workspace.Terrain:WriteVoxels(
		Region3.new(Vector3.new(region.X1, bottom, region.Z1), Vector3.new(region.X2, top, region.Z2)),
		VOXEL,
		table.create(countX, materialPlane),
		table.create(countX, fillPlane)
	)
end

-- Draws a big change (the first time, or emptying the tower after a run) piece by piece, one per frame and the
-- lowest first, so the server does not freeze and the ground floor is dry at once.
local function drawEverything(level: number)
	local lowest, highest = math.huge, -math.huge
	for _, region in regions do
		lowest = math.min(lowest, region.Drawn or minCorner.Y, level)
		highest = math.max(highest, region.Drawn or maxCorner.Y, level)
		region.Drawn = level
	end
	draining = true
	task.spawn(function()
		local from = snap(lowest, false)
		while from < highest do
			for _, region in regions do
				drawLayers(region, from, math.min(from + CHUNK, highest), level)
				task.wait()
			end
			from += CHUNK
		end
		draining = false
	end)
end

local function drawRegion(region: Region, level: number, step: number)
	local old = region.Drawn or level
	if math.abs(old - level) >= step then
		region.Drawn = level
		drawLayers(region, math.min(old, level), math.max(old, level), level)
	end
end

-- Called every frame. Redraws only what changed.
local function draw(level: number, middleToo: boolean)
	if draining then
		return
	end
	for _, region in regions do
		if not region.Drawn or math.abs(region.Drawn - level) > CHUNK then
			drawEverything(level)
			return
		end
	end
	if middleToo then
		drawRegion(regions[1], level, MIN_CHANGE)
		return
	end
	local speed = if segment.Duration > 0 then math.abs(segment.To - segment.From) / segment.Duration else 0
	local moving = workspace:GetServerTimeNow() < segment.Start + segment.Duration
	nextOuter = nextOuter % (#regions - 1) + 1
	drawRegion(regions[nextOuter + 1], level, if moving and speed > FAST then FAST_STEP else SLOW_STEP)
end

local function publish()
	RunState.set("WaterFrom", segment.From)
	RunState.set("WaterTo", segment.To)
	RunState.set("WaterStart", segment.Start)
	RunState.set("WaterDuration", segment.Duration)
end

local function attribute(map: Instance, name: string, kind: string): any
	local value: any = map:GetAttribute(name)
	if typeof(value) ~= kind then
		error(`The map needs the attribute {name} ({kind})`)
	end
	return value
end

function WaterService.start(map: Instance)
	local low = attribute(map, "WaterMin", "Vector3")
	local high = attribute(map, "WaterMax", "Vector3")
	local cabins = attribute(map, "WaterCabins", "Vector2")
	local inner = snap(attribute(map, "WaterInner", "number"), true)
	minCorner = Vector3.new(snap(low.X, false), snap(low.Y, false), snap(low.Z, false))
	maxCorner = Vector3.new(snap(high.X, true), snap(high.Y, true), snap(high.Z, true))
	cabinX = snap(cabins.X, true)
	cabinZ = snap(cabins.Y, true)
	local x, z = maxCorner.X, maxCorner.Z
	regions = {
		{ X1 = -inner, Z1 = -inner, X2 = inner, Z2 = inner, Middle = true },
		{ X1 = -x, Z1 = -z, X2 = x, Z2 = -inner, Middle = false },
		{ X1 = -x, Z1 = inner, X2 = x, Z2 = z, Middle = false },
		{ X1 = -x, Z1 = -inner, X2 = -inner, Z2 = inner, Middle = false },
		{ X1 = inner, Z1 = -inner, X2 = x, Z2 = inner, Middle = false },
		{ X1 = -cabinX, Z1 = -cabinZ, X2 = -x, Z2 = cabinZ, Middle = false },
		{ X1 = x, Z1 = -cabinZ, X2 = cabinX, Z2 = cabinZ, Middle = false },
	}
	WaterService.reset()
end

function WaterService.level(): number
	return WaterMath.levelAt(segment, workspace:GetServerTimeNow())
end

-- Rise to a world height in this many seconds. Never goes down.
function WaterService.riseTo(height: number, seconds: number)
	local now = workspace:GetServerTimeNow()
	local level = WaterMath.levelAt(segment, now)
	segment = { From = level, To = math.max(level, height), Start = now, Duration = math.max(seconds, 0) }
	publish()
end

-- Rise slowly at a fixed speed until the limit.
function WaterService.creep(studsPerSecond: number, limit: number)
	local distance = limit - WaterService.level()
	if distance <= 0 or studsPerSecond <= 0 then
		WaterService.hold()
	else
		WaterService.riseTo(limit, distance / studsPerSecond)
	end
end

function WaterService.hold()
	WaterService.riseTo(WaterService.level(), 0)
end

function WaterService.reset()
	segment = {
		From = WaterConfig.PoolLevel,
		To = WaterConfig.PoolLevel,
		Start = workspace:GetServerTimeNow(),
		Duration = 0,
	}
	publish()
	draw(WaterConfig.PoolLevel, true)
end

function WaterService.isUnder(position: Vector3): boolean
	if position.Y >= WaterService.level() then
		return false
	end
	local x, z = math.abs(position.X), math.abs(position.Z)
	return (x < maxCorner.X and z < maxCorner.Z) or (x < cabinX and z < cabinZ)
end

function WaterService.step(deltaTime: number)
	sinceWrite += deltaTime
	local middleToo = sinceWrite >= 1 / WaterConfig.WritesPerSecond
	if middleToo then
		sinceWrite = 0
	end
	draw(WaterService.level(), middleToo)
end

return WaterService
