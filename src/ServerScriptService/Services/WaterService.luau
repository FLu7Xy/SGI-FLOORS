--!strict
-- The flood. Keeps the water height on the shared clock (RunState) and draws it as Terrain water,
-- so swimming works by itself on every device.
-- Terrain water is by far the most expensive thing on screen. The open middle always has it. The water under the
-- floors around it is only drawn while somebody is low enough to swim there ("wet"). The rest of the time every
-- client shows a flat sheet instead (WaterController).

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
local cabinX = 0 -- where lift cabins stick out of the building: up to this X, only this far from Z = 0
local cabinZ = 0

-- The footprint is split up: region 1 is the open middle that everybody sees, the others lie under the floors around
-- it. Those follow in bigger steps while the level climbs fast. That keeps a floor this size affordable.
type Region = { X1: number, Z1: number, X2: number, Z2: number, Drawn: number? }
type Piece = { Region: Region, Low: number, High: number, Level: number }
local FAST = 0.6 -- studs per second
local FAST_STEP, SLOW_STEP = 1.5, 0.12
local nextOuter = 1 -- only one outer region is redrawn per frame
local regions: { Region } = {}
local surfaces: { number } = {} -- floor heights, lowest first
local wetFrom: number? = nil -- the outer regions hold water from this floor height up. nil = they are dry
local busy = false -- a big change is being drawn over several frames
local job = 0 -- counts big changes, so a newer one replaces an older one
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

-- Draws a big change piece by piece, one per frame, so the server does not freeze.
local function run(pieces: { Piece }, done: (() -> ())?)
	job += 1
	local mine = job
	busy = true
	task.spawn(function()
		for _, piece in pieces do
			drawLayers(piece.Region, piece.Low, piece.High, piece.Level)
			task.wait()
			if job ~= mine then
				return
			end
		end
		busy = false
		if done then
			done()
		end
	end)
end

-- Cuts a height into pieces for some regions, starting at the bottom or at the top.
local function slices(list: { Region }, low: number, high: number, level: number, fromTop: boolean): { Piece }
	local pieces: { Piece } = {}
	local bottom = snap(low, false)
	local count = math.ceil((high - bottom) / CHUNK)
	for index = 1, count do
		local from = bottom + (if fromTop then count - index else index - 1) * CHUNK
		for _, region in list do
			table.insert(pieces, { Region = region, Low = from, High = math.min(from + CHUNK, high), Level = level })
		end
	end
	return pieces
end

local function outer(): { Region }
	return table.move(regions, 2, #regions, 1, {})
end

-- The first time and after a run: the middle stands at `level`, everything under the floors is dry.
local function drawEverything(level: number)
	RunState.set("WaterWet", false)
	local middle = regions[1]
	local first = middle.Drawn == nil -- nobody knows what is saved in the place
	local lowest = math.min(level, middle.Drawn or minCorner.Y)
	local highest = math.max(level, middle.Drawn or maxCorner.Y)
	local pieces = slices({ middle }, lowest, highest, level, false)
	if first or wetFrom then
		for _, region in outer() do
			highest = math.max(highest, region.Drawn or highest)
		end
		local low = if first then minCorner.Y else wetFrom :: number
		for _, piece in slices(outer(), low, highest, low, false) do
			table.insert(pieces, piece)
		end
	end
	middle.Drawn = level
	wetFrom = nil
	run(pieces, function()
		for _, region in outer() do
			region.Drawn = nil
		end
	end)
end

local function drawRegion(region: Region, level: number, step: number)
	local old = region.Drawn or level
	if math.abs(old - level) >= step then
		region.Drawn = level
		drawLayers(region, math.min(old, level), math.max(old, level), level)
	end
end

-- From which floor up the outer regions need real water, or nil when nobody can swim there.
local function wanted(level: number, lowestPlayer: number): number?
	for index, surface in surfaces do
		local ceiling = surfaces[index + 1] or maxCorner.Y
		if level > surface + WaterConfig.WadeDepth and lowestPlayer < ceiling then
			return surface
		end
	end
	return nil
end

-- Fills or empties the space under the floors when that changes. Returns true while it does.
local function refreshOuter(level: number, lowestPlayer: number): boolean
	local from = wanted(level, lowestPlayer)
	if from == wetFrom or (from and wetFrom and from > wetFrom) then
		return false
	end
	local list = outer()
	if from then
		-- From the top down: whoever fell in is at the surface first.
		local top = wetFrom or level
		wetFrom = from
		run(slices(list, from, top, level, true), function()
			for _, region in list do
				region.Drawn = region.Drawn or level
			end
			RunState.set("WaterWet", true)
		end)
	else
		local high = level
		for _, region in list do
			high = math.max(high, region.Drawn or level)
		end
		local low = wetFrom :: number
		wetFrom = nil
		RunState.set("WaterWet", false)
		run(slices(list, low, high, low, false), function()
			for _, region in list do
				region.Drawn = nil
			end
		end)
	end
	return true
end

-- Called every frame. Redraws only what changed.
local function draw(level: number, middleToo: boolean, lowestPlayer: number)
	if busy then
		return
	end
	local middle = regions[1]
	if not middle.Drawn or math.abs(middle.Drawn - level) > CHUNK then
		drawEverything(level)
		return
	end
	if refreshOuter(level, lowestPlayer) then
		return
	end
	if middleToo then
		drawRegion(middle, level, MIN_CHANGE)
		return
	end
	if wetFrom then
		local speed = if segment.Duration > 0 then math.abs(segment.To - segment.From) / segment.Duration else 0
		local moving = workspace:GetServerTimeNow() < segment.Start + segment.Duration
		nextOuter = nextOuter % (#regions - 1) + 1
		drawRegion(regions[nextOuter + 1], level, if moving and speed > FAST then FAST_STEP else SLOW_STEP)
	end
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
	for _, floor in map:GetChildren() do
		local surface = floor:GetAttribute("SurfaceY")
		if type(surface) == "number" then
			table.insert(surfaces, surface)
		end
	end
	table.sort(surfaces)
	local x, z = maxCorner.X, maxCorner.Z
	-- WaterController lays its sheets over the same regions, but not over the first one.
	regions = {
		{ X1 = -inner, Z1 = -inner, X2 = inner, Z2 = inner },
		{ X1 = -x, Z1 = -z, X2 = x, Z2 = -inner },
		{ X1 = -x, Z1 = inner, X2 = x, Z2 = z },
		{ X1 = -x, Z1 = -inner, X2 = -inner, Z2 = inner },
		{ X1 = inner, Z1 = -inner, X2 = x, Z2 = inner },
	}
	if cabinX > x then
		table.insert(regions, { X1 = -cabinX, Z1 = -cabinZ, X2 = -x, Z2 = cabinZ })
		table.insert(regions, { X1 = x, Z1 = -cabinZ, X2 = cabinX, Z2 = cabinZ })
	end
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
	drawEverything(WaterConfig.PoolLevel)
end

function WaterService.isUnder(position: Vector3): boolean
	if position.Y >= WaterService.level() then
		return false
	end
	local x, z = math.abs(position.X), math.abs(position.Z)
	return (x < maxCorner.X and z < maxCorner.Z) or (x < cabinX and z < cabinZ)
end

-- `lowestPlayer` = height of the lowest player, math.huge when nobody is there.
function WaterService.step(deltaTime: number, lowestPlayer: number)
	sinceWrite += deltaTime
	local middleToo = sinceWrite >= 1 / WaterConfig.WritesPerSecond
	if middleToo then
		sinceWrite = 0
	end
	draw(WaterService.level(), middleToo, lowestPlayer)
end

return WaterService
