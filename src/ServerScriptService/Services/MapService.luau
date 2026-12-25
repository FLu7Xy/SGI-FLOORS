--!strict
-- Finds the map pieces scripts need and opens doors and gates.
-- Contract with the Studio map: Workspace.Map holds Floor0..FloorN. Each has the attributes Floor and
-- SurfaceY and a Markers folder. Scripts only use marker names, so the look of the map can change freely.
--
-- Markers: Spawn, ArrivalZone, ArrivalDoor, DepartZone, DepartDoor, LiftPanel, BossSpawn, MedStation,
-- EnemySpawn1.., Station1..3 (puzzle anchor), Charger1..3, StairGate (stairs up from this floor),
-- KioskBaton, KioskBlaster, Entrance (ground floor: where new players start, everybody else starts at Spawn)

local TweenService = game:GetService("TweenService")

local MapService = {}

local OPEN_TIME = 0.8

local map: Instance
local floors: { [number]: Instance } = {}
local closedDoors: { [BasePart]: { CFrame: CFrame, Size: Vector3 } } = {}

function MapService.start()
	map = workspace:WaitForChild("Map")
	for _, child in map:GetChildren() do
		local number = child:GetAttribute("Floor")
		if type(number) == "number" then
			floors[number] = child
		end
	end
end

function MapService.map(): Instance
	return map
end

function MapService.surfaceY(floor: number): number
	local folder = floors[floor]
	local y = folder and folder:GetAttribute("SurfaceY")
	return if type(y) == "number" then y else 0
end

function MapService.findMarker(floor: number, name: string): BasePart?
	local folder = floors[floor]
	local markers = folder and folder:FindFirstChild("Markers")
	local marker = markers and markers:FindFirstChild(name)
	return if marker and marker:IsA("BasePart") then marker else nil
end

function MapService.marker(floor: number, name: string): BasePart
	local marker = MapService.findMarker(floor, name)
	if not marker then
		error(`Map marker {name} is missing on floor {floor}`)
	end
	return marker
end

-- All markers called <prefix>1, <prefix>2, ...
function MapService.markers(floor: number, prefix: string): { BasePart }
	local list: { BasePart } = {}
	local index = 1
	while true do
		local marker = MapService.findMarker(floor, prefix .. index)
		if not marker then
			return list
		end
		table.insert(list, marker)
		index += 1
	end
end

function MapService.isInside(zone: BasePart, position: Vector3): boolean
	local point = zone.CFrame:PointToObjectSpace(position)
	local half = zone.Size / 2
	return math.abs(point.X) <= half.X and math.abs(point.Y) <= half.Y and math.abs(point.Z) <= half.Z
end

-- Doors and gates roll up like a shutter: the tall ones would stick out of the floor above if they slid.
-- Closing is immediate for collisions.
function MapService.setOpen(floor: number, name: string, open: boolean, instant: boolean?)
	local door = MapService.findMarker(floor, name)
	if not door then
		return
	end
	local closed = closedDoors[door]
	if not closed then
		closed = { CFrame = door.CFrame, Size = door.Size }
		closedDoors[door] = closed
	end
	door.CanCollide = not open
	door:SetAttribute("Open", open)
	local size, cframe = closed.Size, closed.CFrame
	if open then
		cframe += Vector3.new(0, size.Y / 2 - 0.5, 0)
		size = Vector3.new(size.X, 1, size.Z)
	end
	if instant then
		door.Size = size
		door.CFrame = cframe
	else
		local goal = { Size = size, CFrame = cframe }
		TweenService:Create(door, TweenInfo.new(OPEN_TIME, Enum.EasingStyle.Quad), goal):Play()
	end
end

return MapService
