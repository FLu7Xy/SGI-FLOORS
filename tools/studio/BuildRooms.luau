--!nocheck
-- The hotel on floors 1-3: rooms and covered places between the plants of BuildHall. First version like the lobby: walls,
-- levels, light and simple furniture in the right size.
-- Run in edit mode after BuildHall.floor(n), which replaces the whole Hall folder:
--   local Rooms = require(game.ServerStorage.Tools.BuildRooms:Clone())
--   Rooms.floor(1)              everything on floor 1
--   Rooms.area(1, "Service")    only this area again (names: Rooms.names())
-- Rules (docs/BUILDING_PLAN.md): no locked gates, every room has two ways out, main paths stay 40 wide, robots can walk
-- into every room. Red = SGI and nothing else, yellow = the way and nothing else.
-- Local floor plan like in BuildMap: west = arrival, east = lift, stations in the north-west, north and north-east.

local Tools = game:GetService("ServerStorage").Tools
local HotelKit = require(Tools.HotelKit:Clone())
local LiftKit = require(Tools.LiftKit:Clone())
local TechRoom = require(Tools.TechRoom:Clone())
local sign = require(Tools.BuildMap:Clone()).sign
local C, Hall, finish, brass = HotelKit.C, HotelKit.Hall, HotelKit.finish, HotelKit.brass
local part, tile, put, row = Hall.part, Hall.tile, Hall.put, Hall.row

local Rooms = {}

local H, OUT = 192, 544 -- same as BuildMap
local STATIONS = { { -427, -247, 45 }, { 0, -452, 0 }, { 427, -247, -45 } } -- same as BuildMap
local DECK = 56 -- the lower balcony of BuildHall, the roof of the guest wings
local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local SOUTH, EAST, WEST = ANG(0, math.pi, 0), ANG(0, -math.pi / 2, 0), ANG(0, math.pi / 2, 0)
local LEAF, WATER = Color3.fromRGB(110, 160, 72), Color3.fromRGB(110, 226, 214)

-- Sign. `far` = up to how far away it is drawn (the door numbers are many), nil = always.
local function label(folder, text, size, frame, color, far)
	local board = sign(folder, text, size, frame, color)
	board.CanCollide, board.CanQuery, board.CastShadow = false, false, false
	local gui = board:FindFirstChildOfClass("SurfaceGui")
	if gui then
		gui.MaxDistance = far or 0
	end
	return board
end

---------------------------------------------------------------- guest wings

local BAY = 36 -- width of one guest room
local FRONT, BACK = -52, -2 -- front and back wall, measured from the outer wall into the hall
local CEILING, GALLERY = 26, 28.4 -- ceiling of the ground floor rooms, floor of the gallery above them

local function bedroom(folder, K, x, flip)
	local box = K.box
	box(folder, "HotelRug", x - 9, x + 9, 0, 0.3, -38, -14, C.Rug, M.Fabric)
	-- bed with its head to the back wall
	local bed = x - flip * 6
	box(folder, "HotelProp", bed - 5, bed + 5, 0, 2.6, -20, -4.5, C.Walnut, M.Wood, true)
	box(folder, "HotelProp", bed - 4.7, bed + 4.7, 2.6, 3.6, -19.6, -5, C.Plaster, M.Fabric, true)
	box(folder, "HotelProp", bed - 4.7, bed + 4.7, 3.6, 3.9, -19.6, -10, C.Cloth, M.Fabric)
	box(folder, "HotelProp", bed - 6, bed + 6, 0, 7.5, -4.5, -3.4, C.Walnut, M.Wood)
	-- desk, wardrobe, lamp
	local side = x + flip * 13.5
	box(folder, "HotelProp", side - 2, side + 2, 2.8, 3.3, -30, -18, C.Walnut, M.Wood, true)
	box(folder, "HotelProp", side - 1.6, side + 1.6, 0, 2.8, -29.5, -28.5, C.Brass, M.Metal)
	box(folder, "HotelProp", side - 1.6, side + 1.6, 0, 2.8, -19.5, -18.5, C.Brass, M.Metal)
	box(folder, "HotelProp", side - 2.2, side + 2.2, 0, 13, -12, -4, C.Walnut, M.Wood, true)
	box(folder, "HotelLine", x - 8, x + 8, CEILING - 0.3, CEILING, -30, -28.6, C.Lamp, M.Neon)
	K.lamp(folder, x, 18, -26, 44, 1.2)
end

-- Two storeys of guest rooms in front of the outer wall. `side` = -1 west, 1 east; `from`, `to` along the wall (floor
-- plan, z); `number` = number of the first room; `open` = the first of two rooms players can walk into, or nil.
local function wing(folder, base, side, from, to, number, open)
	local K = HotelKit.at(base * CF(side * OUT, 0, 0) * ANG(0, side * math.pi / 2, 0), 1)
	local box, at = K.box, K.at
	-- along the wall: x of the kit runs against z in the east
	local a, b = if side < 0 then from else -to, if side < 0 then to else -from
	local count = math.round((b - a) / BAY)
	local doors = {}
	for i = 1, count do
		if open and (i == open or i == open + 1) then
			table.insert(doors, { a + (i - 0.5) * BAY + 6, 10, 14 })
		end
	end
	K.wall(folder, "x", FRONT, a, b, 0, CEILING, C.Stone, M.Plaster, doors)
	K.wall(folder, "z", a + 1, FRONT + 1, BACK, 0, CEILING, C.Stone, M.Plaster)
	K.wall(folder, "z", b - 1, FRONT + 1, BACK, 0, CEILING, C.Stone, M.Plaster)
	-- gallery in front of the upper rooms, a roof for everybody below
	box(folder, "HotelDeck", a, b, CEILING, GALLERY, -66, BACK, C.Plaster, M.Plaster, true)
	box(folder, "HotelPanel", a - 0.3, b + 0.3, CEILING - 0.5, GALLERY + 0.4, -66.8, -66, C.Walnut, M.Wood)
	box(folder, "HotelLine", a, b, CEILING - 0.3, CEILING, -64.6, -64, C.Lamp, M.Neon)
	box(folder, "HotelRail", a, b, GALLERY, GALLERY + 3.4, -65.6, -65.2, C.Glass, nil, false, 0.6)
	brass(box(folder, "HotelBrass", a, b, GALLERY + 3.4, GALLERY + 3.9, -65.8, -65, C.Brass, M.Metal))
	box(folder, "HotelWall", a, b, GALLERY, DECK - 2.4, FRONT - 1, FRONT + 1, C.Stone, M.Plaster, true)
	for _, x in { a, b } do
		local inner = if x == a then 1 else -1
		local x1, x2 = math.min(x, x + inner * 2), math.max(x, x + inner * 2)
		box(folder, "HotelWall", x1, x2, GALLERY, DECK - 2.4, FRONT + 1, BACK, C.Stone, M.Plaster, true)
	end
	for i = 0, count, 2 do
		local x = math.clamp(a + i * BAY, a + 3, b - 3)
		K.post(folder, x, -62, CEILING, 5)
	end
	for i = 1, count do
		local x = a + (i - 0.5) * BAY
		local door = x + 6
		for level = 0, 1 do
			local y = level * GALLERY
			if level == 1 or not (open and (i == open or i == open + 1)) then
				brass(box(folder, "HotelFrame", door - 5.6, door + 5.6, y, y + 13.6, -53.4, -53, C.Brass, M.Metal))
				box(folder, "HotelDoor", door - 5, door + 5, y, y + 13, -53.7, -53.4, C.Walnut, M.Wood)
				box(folder, "HotelBrass", door - 4.2, door - 3.7, y + 5, y + 7.6, -54, -53.7, C.Brass, M.Metal)
			end
			box(folder, "HotelPanel", x - 16, x - 3, y + 1, y + 20, -53.4, -53, C.Walnut, M.Wood)
			box(folder, "HotelLine", x - 1.4, x - 0.8, y + 8, y + 12, -53.8, -53, C.Lamp, M.Neon)
		end
		label(folder, tostring(number + i - 1), V3(3.4, 1.7, 0.2), at(door, 15.6, -53.2), C.Lamp, 220)
		if i % 2 == 0 then
			put(folder, "PlantBox", at(x - 9.5, 0, -57))
		end
	end
	row(folder, "DeckVine", at((a + b) / 2, GALLERY - 0.4, -66.4), b - a, 88)
	if open then
		-- two rooms with a door between them, so nobody gets trapped in one
		local x1 = a + (open - 1) * BAY
		K.wall(folder, "z", x1, FRONT + 1, BACK, 0, CEILING, C.Plaster, M.Plaster)
		K.wall(folder, "z", x1 + BAY, FRONT + 1, BACK, 0, CEILING, C.Plaster, M.Plaster, { { -40, 10, 14 } })
		K.wall(folder, "z", x1 + BAY * 2, FRONT + 1, BACK, 0, CEILING, C.Plaster, M.Plaster)
		box(folder, "HotelPlanks", x1 + 1, x1 + BAY * 2 - 1, 0, 0.14, FRONT - 1, BACK, C.Walnut, M.WoodPlanks)
		bedroom(folder, K, x1 + BAY / 2, 1)
		bedroom(folder, K, x1 + BAY * 1.5, 1)
	end
end

---------------------------------------------------------------- the places around the stations

-- An open court with a roofed gallery on both sides. Behind it SGI's tech room with the fuse machine, and a hotel room on
-- both sides of that. Everywhere two ways out or more. `K` starts at the station, -Z = away from the pool.
local ROOF, TOP = 24, 27.6
local function court(folder, K, name, number)
	local box, at = K.box, K.at
	TechRoom.build(folder, K, number)
	for _, side in { -1, 1 } do
		local function span(a, b)
			return math.min(side * a, side * b), math.max(side * a, side * b)
		end
		-- roof of the gallery and of the room behind it, with a brass edge
		local x1, x2 = span(34, 66)
		box(folder, "HotelCore", x1, x2, ROOF, TOP, -33.4, 28, C.Walnut, M.Wood, true)
		brass(box(folder, "HotelBrass", x1 - 0.4, x2 + 0.4, ROOF - 0.5, TOP + 0.5, 28, 28.8, C.Brass, M.Metal))
		brass(
			box(
				folder,
				"HotelBrass",
				side * 34 - 0.4,
				side * 34 + 0.4,
				ROOF - 0.5,
				TOP + 0.5,
				-33.4,
				28,
				C.Brass,
				M.Metal
			)
		)
		for _, z in { 24, -10 } do
			K.post(folder, side * 37, z, ROOF, 5)
			K.post(folder, side * 63, z, ROOF, 5)
		end
		-- low walls on the outer side, a gap in the middle
		local w1, w2 = span(64, 66)
		for _, z in { { -34, -20 }, { 0, 21 } } do
			box(folder, "HotelWall", w1, w2, 0, 3.4, z[1], z[2], C.Stone, M.Plaster, true)
			brass(box(folder, "HotelBrass", w1 - 0.3, w2 + 0.3, 3.4, 3.8, z[1], z[2], C.Brass, M.Metal))
		end
		for _, z in { -24, 8 } do
			K.downlight(folder, side * 50, ROOF, z, 9)
		end
		-- plants grow over the edge of the roof
		row(folder, "Ledge", at(side * 50, TOP + 0.4, 29) * SOUTH, 30, 24)
		K.lamp(folder, side * 50, 18, -10, 52, 1.2)
		label(folder, name, V3(27, 4.4, 0.4), at(side * 50, 25.8, 29) * SOUTH, C.Lamp)
		-- the hotel room beside the tech room: doors to the gallery, to the outside and to the tech room
		local r1, r2 = span(45, 66)
		box(folder, "HotelCore", r1, r2, ROOF, TOP, -80, -33.4, C.Walnut, M.Wood, true)
		K.wall(folder, "x", -35, r1, r2, 0, ROOF, C.Stone, M.Plaster, { { side * 55, 11, 14 } })
		K.wall(folder, "x", -79, r1, r2, 0, ROOF, C.Stone, M.Plaster)
		K.wall(folder, "z", side * 65, -78, -36, 0, ROOF, C.Stone, M.Plaster, { { -60, 12, 14 } })
		local p1, p2 = span(45, 64)
		box(folder, "HotelPlanks", p1, p2, 0, 0.14, -78, -34, C.Walnut, M.WoodPlanks)
		box(folder, "HotelLine", side * 55 - 0.7, side * 55 + 0.7, ROOF - 0.3, ROOF, -72, -42, C.Lamp, M.Neon)
	end
	K.camera(folder, at(60, 21, -32) * ANG(0, math.pi * 0.8, 0))
end

local PLACES = {}

function PLACES.Spa(folder, K, number)
	court(folder, K, "SPA", number)
	local box = K.box
	for _, side in { -1, 1 } do
		for _, z in { -27, 6, 16 } do
			local x = side * 53
			box(folder, "HotelProp", x - 6.5, x + 6.5, 0.6, 1.8, z - 2, z + 2, C.Walnut, M.Wood, true)
			box(folder, "HotelProp", x - 6.2, x + 3, 1.8, 2.3, z - 1.8, z + 1.8, C.Rug, M.Fabric)
			box(folder, "HotelProp", x + 3, x + 6.4, 1.8, 3.6, z - 1.8, z + 1.8, C.Rug, M.Fabric)
		end
	end
	-- left a plunge pool with a stone rim, right a warm bench and towels
	K.drum(folder, "HotelProp", -55, -72, 0, 2.4, 11, C.Stone, M.Plaster, true)
	K.drum(folder, "HotelProp", -55, -72, 2.4, 0.12, 9, WATER, M.Glass)
	box(folder, "HotelProp", 47, 63, 0, 2, -77.6, -72, C.Walnut, M.Wood, true)
	box(folder, "HotelProp", 47, 63, 6, 6.4, -77.8, -75, C.Walnut, M.Wood)
	for i = 0, 2 do
		box(folder, "HotelProp", 48.6 + i * 5, 52 + i * 5, 6.4, 7.8, -77.4, -75.2, C.Rug, M.Fabric)
	end
	K.pot(folder, -48.6, -40.5, 12)
	K.pot(folder, 48.6, -40.5, 12)
end

function PLACES.Ballroom(folder, K, number)
	court(folder, K, "BALLROOM", number)
	local box = K.box
	for _, side in { -1, 1 } do
		K.dining(folder, side * 50, -25)
		K.dining(folder, side * 50, 10)
	end
	-- left a small stage with a curtain and a piano, right a bar
	box(folder, "HotelProp", -64, -46, 0, 1.4, -78, -68, C.Walnut, M.WoodPlanks, true)
	for i = 0, 5 do
		local x, deep = -62.4 + i * 3, 0.8 + i % 2 * 0.7
		box(folder, "HotelProp", x - 1.5, x + 1.5, 1.4, 21, -78, -78 + deep, C.Cloth, M.Fabric)
	end
	box(folder, "HotelProp", -60, -51, 3.4, 5.2, -76, -70.4, C.Black, nil, true)
	box(folder, "HotelProp", -60, -51, 3.8, 4.4, -70.4, -69, C.Plaster)
	box(folder, "HotelProp", -59.2, -51.8, 1.4, 3.4, -75.2, -73, C.Black)
	box(folder, "HotelDesk", 48, 62, 0, 4.4, -72, -69, C.Walnut, M.Wood, true)
	tile(box(folder, "HotelDesk", 47.4, 62.6, 4.4, 5, -72.6, -68.4, C.Black, nil, true), "HotelBlack")
	for _, y in { 6, 11 } do
		box(folder, "HotelBrass", 47, 63, y, y + 0.5, -77.8, -75.4, C.Brass, M.Metal)
		box(folder, "HotelLine", 47, 63, y + 0.6, y + 0.9, -77.9, -77.6, C.Lamp, M.Neon)
	end
end

function PLACES.Kitchen(folder, K, number)
	court(folder, K, "KITCHEN", number)
	local box = K.box
	K.dining(folder, -50, -25)
	K.dining(folder, -50, 10)
	-- buffet on the other side
	for _, z in { { -32, -18 }, { 2, 20 } } do
		box(folder, "HotelDesk", 48, 55, 0, 3.8, z[1], z[2], C.Walnut, M.Wood, true)
		tile(box(folder, "HotelDesk", 47.5, 55.5, 3.8, 4.3, z[1] - 0.5, z[2] + 0.5, C.Black, nil, true), "HotelBlack")
		box(folder, "HotelGlass", 50, 50.3, 4.3, 7, z[1], z[2], C.Glass, nil, false, 0.6)
	end
	-- left ovens under a hood, right cold stores
	box(folder, "HotelDesk", -63, -47, 0, 4, -77.8, -72.4, C.Concrete, M.Metal, true)
	box(folder, "HotelDesk", -63.4, -46.6, 4, 4.4, -77.8, -72, C.StoneDark, M.Metal, true)
	box(folder, "HotelProp", -63, -47, 13, 16, -77.8, -72, C.StoneDark, M.Metal)
	for i = 0, 2 do
		box(folder, "HotelLine", -61.6 + i * 5, -58.4 + i * 5, 1, 3, -72.4, -72.2, C.Lamp, M.Neon)
		box(folder, "HotelProp", 47 + i * 5.4, 52 + i * 5.4, 0, 12, -77.8, -73, C.Concrete, M.Metal, true)
		box(folder, "HotelBrass", 51 + i * 5.4, 51.5 + i * 5.4, 4, 8, -73, -72.6, C.Brass, M.Metal)
	end
end

-- Every floor has all three, at other stations each time.
local ORDER = { { "Spa", "Ballroom", "Kitchen" }, { "Kitchen", "Spa", "Ballroom" }, { "Ballroom", "Kitchen", "Spa" } }

---------------------------------------------------------------- areas. `base` = middle of the floor, turned like the floor

local AREAS = {}

function AREAS.GuestWest(folder, base, number)
	wing(folder, base, -1, -180, -36, number * 100 + 1, nil)
	wing(folder, base, -1, 36, 396, number * 100 + 5, 2)
end

function AREAS.GuestEast(folder, base, number)
	wing(folder, base, 1, -180, -36, number * 100 + 15, nil)
	wing(folder, base, 1, 36, 396, number * 100 + 19, 2)
end

for index = 1, 3 do
	AREAS["Station" .. index] = function(folder, base, number)
		local s = STATIONS[index]
		local K = HotelKit.at(base * CF(s[1], 0, s[2]) * ANG(0, math.rad(s[3]), 0), 1)
		PLACES[ORDER[number][index]](folder, K, index)
	end
end

-- The lift walls at both ends: the working lift in the middle, one that never opens beside it, plants in between. On the
-- other side the fuse panel (lift up) or the heal station (arrival), both from BuildMap.
function AREAS.Lifts(folder, base)
	for _, side in { -1, 1 } do
		local frame = base * CF(side * LiftKit.WALL, 0, 0) * ANG(0, side * math.pi / 2, 0)
		local K = HotelKit.at(frame, 1)
		LiftKit.wall(folder, frame, -36, 36, 53.6)
		LiftKit.front(folder, frame, LiftKit.WIDE, { Goal = side == 1 })
		LiftKit.cabin(folder, frame)
		LiftKit.front(folder, K.at(-27, 0, 0), 12, { Closed = "CLOSED" })
		for _, x in { -13.2, 16.4 } do
			LiftKit.pot(folder, K.at(x, 0, -3.4), put)
		end
		K.box(folder, "HotelPanel", 19.6, 34.4, 0, 16, -0.4, 0, C.Black, M.Metal)
		local text = if side == 1 then "LIFT POWER" else "FIRST AID"
		label(folder, text, V3(13, 2.6, 0.2), K.at(27, 13.6, -0.5), if side == 1 then C.Goal else C.Lamp)
		K.box(folder, "HotelLine", -32, 32, 25.4, 25.9, -0.9, 0, C.Lamp, M.Neon)
		K.box(folder, "LeafWall", -32, 32, 27.4, 50, -1, 0, LEAF, M.LeafyGrass)
		for _, x in { -15, 15 } do
			put(folder, "Garland", K.at(x, 47, -1.6), V3(1.5, 1, 1.5))
		end
	end
end

-- Behind the pretty front: concrete, pipes and SGI's servers. The short way from station 1 to station 2, but narrow.
function AREAS.Service(folder, base)
	local K = HotelKit.at(base, 1)
	local box, at, wall = K.box, K.at, K.wall
	local x1, x2, z1, z2, high = -336, -92, -542, -496, 26
	box(folder, "HotelCore", x1, x2, high, high + 3, z1, z2, C.Concrete, M.Concrete, true)
	box(folder, "HotelFloor", x1 + 2, x2 - 2, 0, 0.3, z1, z2 - 2, C.Concrete, M.Concrete)
	wall(folder, "x", z2 - 1, x1, x2, 0, high, C.Stone, M.Plaster, { { -196, 16, 16 } })
	wall(folder, "z", x1 + 1, z1, z2 - 2, 0, high, C.Stone, M.Plaster, { { -511, 14, 16 } })
	wall(folder, "z", x2 - 1, z1, z2 - 2, 0, high, C.Stone, M.Plaster, { { -511, 14, 16 } })
	wall(folder, "z", -232, z1, z2 - 2, 0, high, C.Concrete, M.Concrete, { { -511, 18, 16 } })
	label(folder, "STAFF ONLY", V3(16, 3, 0.2), at(-196, 20, z2 + 0.2) * SOUTH, C.Lamp)
	label(folder, "STAFF ONLY", V3(16, 3, 0.2), at(x1 - 0.2, 20, -511) * WEST, C.Lamp)
	label(folder, "STAFF ONLY", V3(16, 3, 0.2), at(x2 + 0.2, 20, -511) * EAST, C.Lamp)
	for i = 0, 3 do
		local pipe = V3(x2 - x1 - 6, 2, 2)
		local p = part(folder, "HotelProp", pipe, at((x1 + x2) / 2, 23.6, -512 + i * 2.6), C.StoneDark, M.Metal)
		p.Shape = Enum.PartType.Cylinder
	end
	for _, x in { -300, -260, -196, -130 } do
		box(folder, "HotelLine", x - 10, x + 10, high - 0.3, high, -520, -518, C.White, M.Neon)
	end
	-- SGI's servers in the west part, between the timber ribs of the wall
	for i = 0, 4 do
		local x = -326 + i * 18 + (if i > 2 then 12 else 0)
		box(folder, "HotelProp", x - 7, x + 7, 0, 15, z1 + 0.4, z1 + 9, C.Black, M.Metal, true)
		for k = 0, 3 do
			local color = if (i + k) % 5 == 2 then C.Red else C.White
			local y = 3 + k * 3.2
			box(folder, "HotelLine", x - 5.4, x + 5.4, y, y + 0.3, z1 + 9, z1 + 9.2, color, M.Neon)
		end
	end
	-- laundry in the east part
	for i = 0, 3 do
		local x = -220 + i * 15
		box(folder, "HotelProp", x - 5.5, x + 5.5, 0, 8, z1 + 0.4, z1 + 8.4, C.Plaster, nil, true)
		K.drum(folder, "HotelProp", x, z1 + 8.6, 1.6, 0.3, 0.3, C.Black)
		box(folder, "HotelProp", x - 2.6, x + 2.6, 2, 6.4, z1 + 8.4, z1 + 8.7, C.Black)
	end
	for _, x in { -118, -106 } do
		box(folder, "HotelProp", x - 4.4, x + 4.4, 1, 5.6, -537, -530, C.Rug, M.Fabric, true)
	end
	-- plants have the outside of it
	for _, x in { { -330, -210 }, { -182, -98 } } do
		box(folder, "LeafWall", x[1], x[2], 9, 23, z2, z2 + 0.8, LEAF, M.LeafyGrass)
	end
	row(folder, "Garland", at(-214, high + 2.4, z2 + 1.4) * SOUTH, 230, 58, V3(2, 0.8, 1.6))
	K.camera(folder, at(-100, 22, -502) * ANG(0, math.pi * 0.4, 0))
	K.lamp(folder, -286, 20, -514, 60, 1.8, C.White)
	K.lamp(folder, -166, 20, -514, 60, 1.8, C.White)
end

-- Reading gallery between station 2 and station 3: a roof on columns, open to the hall.
function AREAS.Library(folder, base)
	local K = HotelKit.at(base, 1)
	local box, at = K.box, K.at
	local x1, x2, z1, z2 = 92, 336, -542, -496
	box(folder, "HotelCore", x1, x2, ROOF, TOP, z1, z2, C.Walnut, M.Wood, true)
	brass(box(folder, "HotelBrass", x1 - 0.4, x2 + 0.4, ROOF - 0.5, TOP + 0.5, z2, z2 + 0.8, C.Brass, M.Metal))
	for _, x in { 96, 155, 214, 273, 332 } do
		K.post(folder, x, z2 - 4, ROOF, 5)
	end
	-- shelves with a sliding ladder, between the timber ribs of the wall
	for _, x in { { 96, 126 }, { 146, 200 }, { 204, 262 }, { 282, 332 } } do
		box(folder, "HotelProp", x[1], x[2], 0, 18, z1 + 0.4, z1 + 5, C.Walnut, M.Wood, true)
		for i = 0, 3 do
			local color = ({ C.Leather, C.Cloth, C.Brass, C.Concrete })[(i + x[1] // 10) % 4 + 1]
			local y = 1.4 + i * 4.2
			box(folder, "HotelProp", x[1] + 1.4, x[2] - 1.4, y, y + 3.2, z1 + 5, z1 + 5.4, color, M.Fabric)
		end
	end
	K.seats(folder, 155, -516)
	K.seats(folder, 273, -516)
	box(folder, "HotelProp", 206, 222, 2.8, 3.3, -520, -512, C.Walnut, M.Wood, true)
	for _, x in { 208, 220 } do
		box(folder, "HotelProp", x - 0.5, x + 0.5, 0, 2.8, -519, -513, C.Brass, M.Metal)
	end
	K.totem(folder, 190, -503, SOUTH)
	for x = 118, 322, 34 do
		K.downlight(folder, x, ROOF, -512, 8)
	end
	label(folder, "LIBRARY", V3(32, 4.4, 0.4), at(214, 25.8, z2 + 1) * SOUTH, C.Lamp)
	row(folder, "Ledge", at(214, TOP + 0.4, z2 + 1) * SOUTH, 240, 60)
	K.lamp(folder, 155, 18, -514, 60, 1.1)
	K.lamp(folder, 273, 18, -514, 60, 1.1)
end

-- Where SGI's robots come up: a black plate with a red rim under every place they arrive.
function AREAS.Docks(folder, base, number)
	local markers = workspace.Map:FindFirstChild("Floor" .. number).Markers
	for _, m in markers:GetChildren() do
		if m.Name:match("^EnemySpawn") then
			local spot = (base:ToObjectSpace(m.CFrame)).Position
			local K = HotelKit.at(base, 1)
			K.drum(folder, "HotelEye", spot.X, spot.Z, 0, 0.42, 9, C.Red, M.Neon)
			K.drum(folder, "HotelBrass", spot.X, spot.Z, 0, 0.47, 8.2, C.Black, M.Metal)
		end
	end
end

---------------------------------------------------------------- putting it together

function Rooms.names()
	local list = {}
	for name in AREAS do
		table.insert(list, name)
	end
	table.sort(list)
	return list
end

function Rooms.area(number, name)
	local inside = workspace.Map:FindFirstChild("Floor" .. number).Hall.Inside
	local old = inside:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = name
	AREAS[name](folder, ANG(0, math.pi * (number - 1), 0) * CF(0, number * H, 0), number)
	folder.Parent = inside
	return finish(folder)
end

function Rooms.floor(number)
	assert(number > 0, "The ground floor is built by BuildLobby")
	local count = 0
	for _, name in Rooms.names() do
		count += Rooms.area(number, name)
	end
	return count
end

return Rooms
