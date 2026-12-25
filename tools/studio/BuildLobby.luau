--!nocheck
-- The ground floor: lobby of a five-star resort hotel owned by a tech company. No Evergreen here, see docs/BUILDING_PLAN.md.
-- First version: walls, levels, ceilings, light and simple furniture in the right size. Details and props come later.
-- Run in edit mode after BuildMap.floor(0). BuildHall and BuildRooms are only for floors 1-3.
--   local Lobby = require(game.ServerStorage.Tools.BuildLobby:Clone())
--   Lobby.floor()            everything
--   Lobby.area("LiftHall")   only this area again, the others stay (names: see AREAS at the end)
-- World directions: x = east, z = south, the floor is y 0. The entrance is in the south, the lift in the west.
-- The plan is drawn for walls 640 from the middle and built SCALE times as big, so everything stands closer together.
-- Everything players bump into is a plain block. Hall.Inside is hidden for players on far floors (FloorController).

local Tools = game:GetService("ServerStorage").Tools
local HotelKit = require(Tools.HotelKit:Clone())
local sign = require(Tools.BuildMap:Clone()).sign
local SCALE = 0.85
local K = HotelKit.at(CFrame.identity, SCALE)
local C, Hall, finish, brass = HotelKit.C, HotelKit.Hall, HotelKit.finish, HotelKit.brass
local part, disc, tile, put, corner = Hall.part, Hall.disc, Hall.tile, Hall.put, Hall.corner
local at, box, drum, lamp, downlight, wall = K.at, K.box, K.drum, K.lamp, K.downlight, K.wall
local rail, column, sofa, seats, dining = K.rail, K.column, K.sofa, K.seats, K.dining
local pot, planter, screens, totem, camera = K.pot, K.planter, K.screens, K.totem, K.camera

local Lobby = {}

-- Real sizes, same as BuildMap: outer wall, edge of the pool, ceiling, and the glass of the outer walls.
local OUT, IN, TOP = 544, 256, 188
local SILL, LINTEL = 44, 152
-- On the plan (see SCALE):
local LEVEL = 48 -- height of the balcony
local DEEP = 520 -- the balcony starts this far from the middle
local LOW = 30 -- ceilings of the lift hall, the shops and the staff wing
local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local rgb, M = Color3.fromRGB, Enum.Material
local NORTH, SOUTH = ANG(0, 0, 0), ANG(0, math.pi, 0) -- which way a sign or a seat looks
local EAST, WEST = ANG(0, -math.pi / 2, 0), ANG(0, math.pi / 2, 0)

---------------------------------------------------------------- the shell: floor, walls, ceiling, columns, balcony

local function ground(folder)
	-- white tile with a black border, a pale stone edge around the pool. All sizes fit the 16 stud pattern
	for _, side in { -1, 1 } do
		tile(part(folder, "Tiles", V3(1024, 0.3, 224), CF(0, -0.11, side * 400), C.Stone), "HotelWhite")
		tile(part(folder, "Tiles", V3(224, 0.3, 576), CF(side * 400, -0.11, 0), C.Stone), "HotelWhite")
		tile(part(folder, "Border", V3(32, 0.3, 1024), CF(side * 528, -0.11, 0), C.Black), "HotelBlack")
		tile(part(folder, "Border", V3(1088, 0.3, 32), CF(0, -0.12, side * 528), C.Black), "HotelBlack")
		for _, other in { -1, 1 } do
			tile(corner(folder, "Tiles", CF(0, -0.11, 0), side, other), "HotelWhite")
		end
	end
	for i = 0, 7 do
		local q = ANG(0, i * math.pi / 4, 0)
		local lift = -0.08 + i % 2 * 0.006
		part(folder, "PoolEdge", V3(Hall.flat(290), 0.3, 34), q * CF(0, lift, -IN - 17), C.Stone, M.Plaster)
	end
	-- Black marble promenade: the same ring as on every floor. SGI lights the way from the entrance to the lift, the
	-- other ways only have a brass edge.
	local look = { Line = C.White, Edge = C.Brass, Plate = C.Stone, Name = "HotelVein" }
	Hall.paths(folder, CFrame.identity, look, {
		{ Side = 2, To = 512, Lit = true }, -- west: the lift
		{ Side = 4, To = 512, Lit = true }, -- south: the entrance
		{ Side = 0, To = 410 }, -- north: the shops
		{ Side = 6, To = 372 }, -- east: the restaurant
	}, function(side, half)
		return side == 3 or (side == 4 and half == 1) or (side == 2 and half == -1)
	end)
end

-- Stone below the windows, plaster above them. Openings: the glass front in the south, the lift in the west.
local function outer(folder)
	for i, turn in { NORTH, WEST, SOUTH, EAST } do
		local frame = turn * CF(0, 0, -OUT)
		local gap = if i == 2 then 119 elseif i == 3 then 54 else 0
		for _, side in { -1, 1 } do
			local long = OUT - gap
			local middle = frame * CF(side * (gap + long / 2), 0, 0)
			part(folder, "HotelPanel", V3(long, SILL, 1), middle * CF(0, SILL / 2, 0.5), C.Stone, M.Plaster)
			tile(part(folder, "HotelFoot", V3(long, 6, 1), middle * CF(0, 3, 1), C.Black), "HotelBlack")
			brass(part(folder, "HotelBrass", V3(long, 0.7, 0.5), middle * CF(0, 6.3, 1.2), C.Brass, M.Metal))
		end
		local over = TOP - LINTEL
		part(folder, "HotelPanel", V3(OUT * 2, over, 1), frame * CF(0, LINTEL + over / 2, 0.5), C.Plaster, M.Plaster)
		brass(part(folder, "HotelBrass", V3(OUT * 2, 0.9, 0.6), frame * CF(0, LINTEL + 0.6, 1.2), C.Brass, M.Metal))
	end
	-- the window posts of BuildMap are timber
	for _, p in folder.Parent:GetChildren() do
		if p.Name == "Mullion" then
			p.Color = C.StoneDark
		end
	end
end

-- Plaster with a grid of deep beams, a round lamp in every fourth field.
local function ceiling(folder)
	for _, p in
		{
			{ 0, 402, 1088, 284 },
			{ 0, -391, 1088, 262 },
			{ 402, 0, 284, 520 },
			{ -402, 0, 284, 520 },
			{ 29, -533, 1030, 22 }, -- the grand stairs go up through the rest of this strip
		}
	do
		part(folder, "Ceiling", V3(p[3], 0.3, p[4]), CF(p[1], TOP - 0.15, p[2]), C.Plaster, M.Plaster)
	end
	for _, side in { -1, 1 } do
		for _, other in { -1, 1 } do
			corner(folder, "Ceiling", CF(0, TOP - 0.15, 0), side, other, C.Plaster, M.Plaster)
		end
	end
	local function beam(size, x, z)
		part(folder, "HotelBeam", size, CF(x, TOP - 0.3 - size.Y / 2, z), C.Beam)
	end
	for _, a in { 272, 340, 408, 476 } do
		for _, side in { -1, 1 } do
			beam(V3(OUT * 2, 10, 6), 0, side * a)
			beam(V3(6, 9.4, OUT * 2), side * a, 0)
		end
	end
	for i = -3, 3 do
		for _, side in { -1, 1 } do
			beam(V3(6, 9.4, 272), i * 68, side * 408)
			beam(V3(272, 10, 6), side * 408, i * 68)
		end
	end
	for i = -4, 3 do
		for j = -4, 3 do
			local x, z = i * 160 + 40, j * 160 + 40
			if math.max(math.abs(x), math.abs(z)) > 330 then
				downlight(folder, x, TOP - 0.3, z, 38)
			end
		end
	end
end

local function columns(folder)
	for quarter = 0, 3 do
		local turn = ANG(0, quarter * math.pi / 2, 0)
		for _, side in { -1, 1 } do
			local spot = (turn * CF(side * 88, 0, -IN - 17)).Position
			column(folder, spot.X / SCALE, spot.Z / SCALE)
		end
		local slanted = (turn * ANG(0, math.pi / 4, 0) * CF(0, 0, -IN - 17)).Position
		column(folder, slanted.X / SCALE, slanted.Z / SCALE)
	end
	for _, side in { -1, 1 } do
		for _, x in { 160, 320, 520 } do
			column(folder, side * x, DEEP)
		end
		column(folder, side * DEEP, 412)
		column(folder, side * DEEP, 232)
	end
	for _, z in { -188, -40, 100 } do
		column(folder, DEEP, z)
	end
end

-- One flight of the stairs up to the balcony, 32 wide on the plan, going south. Players walk on a hidden ramp along
-- the step edges.
local function flight(folder, side)
	local inner, outer2 = side * 488, side * DEEP
	local x, start, steps = side * 504, 260, 24
	local run, rise = 100 / steps, LEVEL / steps
	for i = 0, steps - 1 do
		local z = start + (i + 0.5) * run
		local step = V3(32 * SCALE, rise, run * SCALE)
		part(folder, "HotelStep", step, at(x, (i + 0.5) * rise, z), C.Stone, M.Plaster)
	end
	for _, slope in { { start, C.StoneDark, 0, false }, { start - run, C.Stone, 1, true } } do
		local wedge = Instance.new("WedgePart")
		wedge.Name = if slope[4] then "Block" else "HotelStep"
		wedge.Anchored = true
		wedge.Size = V3(32 * SCALE - (if slope[4] then 0 else 0.4), LEVEL, 100 * SCALE)
		wedge.CFrame = at(x, LEVEL / 2, slope[1] + 50)
		wedge.Color, wedge.Material, wedge.Transparency = slope[2], M.Plaster, slope[3]
		wedge.CanCollide, wedge.CanQuery, wedge.CanTouch, wedge.CastShadow = slope[4], slope[4], false, false
		wedge.Parent = folder
	end
	-- landing on a stone pier
	box(folder, "HotelDeck", x - 16, x + 16, 44, LEVEL, 360, 392, C.Stone, M.Plaster, true)
	box(folder, "HotelWall", x - 13, x + 13, 0, 44, 361, 389, C.StoneDark, M.Plaster, true)
	for _, edge in { inner, outer2 } do
		rail(folder, { edge, 0, start - run }, { edge, LEVEL, start + 100 - run })
	end
	rail(folder, { inner, LEVEL, 358 }, { inner, LEVEL, 392 })
	rail(folder, { inner, LEVEL, 392 }, { outer2, LEVEL, 392 })
end

local function balcony(folder)
	-- x1, x2, z1, z2 of the three parts
	local strips = { { -640, 640, DEEP, 640 }, { -640, -DEEP, 220, DEEP }, { DEEP, 640, -200, DEEP } }
	for _, s in strips do
		box(folder, "HotelDeck", s[1], s[2], 44, LEVEL, s[3], s[4], C.Plaster, M.Plaster, true)
		box(folder, "HotelPlanks", s[1], s[2], LEVEL, LEVEL + 0.15, s[3], s[4], C.Walnut, M.WoodPlanks)
	end
	-- stone edge with a line of light under it, and the rail. Gaps where the stairs arrive
	local edges = {
		{ { -DEEP, DEEP }, { DEEP, DEEP } },
		{ { -DEEP, 220 }, { -DEEP, 360 } },
		{ { -DEEP, 392 }, { -DEEP, DEEP } },
		{ { -640, 220 }, { -DEEP, 220 } },
		{ { DEEP, -200 }, { DEEP, 360 } },
		{ { DEEP, 392 }, { DEEP, DEEP } },
		{ { DEEP, -200 }, { 640, -200 } },
	}
	for _, e in edges do
		local from, to = at(e[1][1], 0, e[1][2]).Position, at(e[2][1], 0, e[2][2]).Position
		local frame, long = CFrame.lookAt((from + to) / 2, to), (to - from).Magnitude
		part(folder, "HotelEdge", V3(2.4, 8, long), frame * CF(0, 44.6, 0), C.Stone, M.Plaster)
		part(folder, "HotelLine", V3(1, 0.4, long), frame * CF(0, 40.4, 0), C.Lamp, M.Neon)
		rail(folder, { e[1][1], 48.4, e[1][2] }, { e[2][1], 48.4, e[2][2] })
	end
	for x = -600, 600, 48 do
		if math.abs(x) > 130 then
			downlight(folder, x, 44, 552, 10)
		end
	end
	for z = -168, 504, 48 do
		downlight(folder, 580, 44, z, 10)
		if z > 220 then
			downlight(folder, -580, 44, z, 10)
		end
	end
	flight(folder, -1)
	flight(folder, 1)
	for _, side in { -1, 1 } do
		sofa(folder, at(side * 250, LEVEL + 0.15, 626), 15, C.Cloth)
		sofa(folder, at(side * 420, LEVEL + 0.15, 626), 15, C.Leather)
	end
end

---------------------------------------------------------------- areas

local AREAS = {}

-- Low and wide on purpose: the full height of the hall opens up when you walk out from under it.
function AREAS.Entrance(folder)
	box(folder, "HotelCore", -120, 120, 28, 43.9, 500, 639, C.Walnut, M.Wood, true)
	brass(box(folder, "HotelBrass", -120.3, 120.3, 27.4, 28.6, 499.6, 501, C.Brass, M.Metal))
	brass(box(folder, "HotelBrass", -120.3, 120.3, 43, 44.2, 499.6, 501, C.Brass, M.Metal))
	for _, side in { -1, 1 } do
		tile(box(folder, "HotelFoot", side * 113 - 6, side * 113 + 6, 0, 5, 501, 513, C.Black, nil, true), "HotelBlack")
		box(folder, "HotelColumn", side * 113 - 5, side * 113 + 5, 0, 28, 502, 512, C.Stone, M.Plaster, true)
	end
	for i = -3, 3 do
		for j = 0, 3 do
			downlight(folder, i * 32, 28, 520 + j * 26, 15)
		end
	end
	-- three revolving doors, locked
	box(folder, "HotelWall", -64, 64, 20, 28, 618, 638, C.Walnut, M.Wood, true)
	for _, x in { -42, 0, 42 } do
		brass(drum(folder, "HotelBrass", x, 626, 18.4, 1.6, 26, C.Brass, M.Metal))
		brass(drum(folder, "HotelBrass", x, 626, 0, 0.4, 26, C.Brass, M.Metal))
		drum(folder, "HotelProp", x, 626, 0.4, 18, 1.2, C.Black, M.Metal)
		for i = 0, 1 do
			local wing = at(x, 9.4, 626) * ANG(0, 0.5 + i * math.pi / 2, 0)
			part(folder, "HotelGlass", V3(24, 18, 0.4), wing, C.Glass, nil, false, 0.55)
		end
		box(folder, "Block", x - 14, x + 14, 0, 20, 613, 639, C.Black, nil, true, 1)
		box(folder, "HotelEye", x - 12, x + 12, 21, 21.6, 617.5, 618, C.Red, M.Neon)
	end
	for _, x in { -21, 21, -63, 63 } do
		box(folder, "HotelWall", x - 5, x + 5, 0, 20, 620, 638, C.StoneDark, M.Plaster, true)
	end
	local closed = sign(folder, "LOCKED BY SGI", V3(34, 3.4, 0.2), at(0, 24.6, 617.8), C.Red)
	closed.Transparency = 1
	for _, side in { -1, 1 } do
		sofa(folder, at(side * 108, 0, 550) * (if side < 0 then EAST else WEST), 16, C.Leather)
		pot(folder, side * 82, 624, 15)
	end
	camera(folder, at(104, 25, 604) * ANG(0, math.pi / 4, 0))
	lamp(folder, -50, 24, 560, 60, 1.3)
	lamp(folder, 50, 24, 560, 60, 1.3)
	-- the name of the house, seen from the pool
	local name = sign(folder, "SGI", V3(60, 13, 0.3), at(0, 35.8, 499.4), C.Lamp)
	name.Transparency = 1
end

function AREAS.Reception(folder)
	-- wall behind the desk, back office behind it
	wall(folder, "x", 580, 120, 400, 0, 44, C.Stone, M.Plaster, { { 140, 12, 14 }, { 382, 12, 14 } })
	wall(folder, "z", 120, 580, 639, 0, 44, C.Stone, M.Plaster)
	wall(folder, "z", 400, 580, 639, 0, 44, C.Stone, M.Plaster)
	box(folder, "HotelPanel", 176, 344, 0, 43.8, 577, 579, C.Walnut, M.Wood)
	for x = 176, 344, 14 do
		brass(box(folder, "HotelBrass", x - 0.3, x + 0.3, 0, 43.8, 576.4, 577, C.Brass, M.Metal))
	end
	local name = sign(folder, "SGI HOTEL", V3(96, 14, 0.2), at(260, 27, 576.1), C.Lamp)
	name.Transparency = 1
	-- desk
	box(folder, "HotelDesk", 200, 320, 0, 5, 540, 549, C.Stone, M.Plaster, true)
	box(folder, "HotelLine", 201, 319, 4.4, 4.7, 539.7, 540, C.Lamp, M.Neon)
	tile(box(folder, "HotelDesk", 199, 321, 5, 5.6, 539, 550, C.Black, nil, true), "HotelBlack")
	for _, x in { 220, 260, 300 } do
		box(folder, "HotelProp", x - 2, x + 2, 5.8, 8.6, 545, 545.4, C.Black)
		box(folder, "HotelScreen", x - 1.8, x + 1.8, 6, 8.4, 545.4, 545.5, C.Screen, M.Neon)
	end
	for x = 220, 300, 16 do
		for _, z in { 512, 526 } do
			brass(drum(folder, "HotelProp", x, z, 0, 3.6, 0.6, C.Brass, M.Metal))
		end
	end
	for _, z in { 512, 526 } do
		box(folder, "HotelProp", 220, 300, 3, 3.3, z - 0.15, z + 0.15, C.Red:Lerp(C.Black, 0.6), M.Fabric)
	end
	totem(folder, 140, 486, NORTH)
	totem(folder, 380, 486, NORTH)
	seats(folder, 356, 545)
	pot(folder, 172, 566)
	pot(folder, 392, 470)
	camera(folder, at(350, 40, 575))
	lamp(folder, 220, 30, 540, 60, 1.4)
	lamp(folder, 310, 30, 540, 60, 1.4)
	-- back office
	for _, x in { 190, 250, 310 } do
		box(folder, "HotelProp", x - 8, x + 8, 0, 3.4, 612, 619, C.Walnut, M.Wood, true)
		box(folder, "HotelProp", x - 2, x + 2, 3.8, 6.6, 615, 615.4, C.Black)
		box(folder, "HotelProp", x - 1.5, x + 1.5, 0, 4.6, 622, 625, C.Leather, M.Fabric, true)
	end
	box(folder, "HotelProp", 150, 350, 0, 12, 634, 638, C.Walnut, M.Wood, true)
	box(folder, "HotelLine", 160, 360, 43.6, 44, 606, 610, C.Lamp, M.Neon)
	lamp(folder, 260, 30, 610, 60, 1)
end

-- Weapons today. The two closed stands are for tools and suits (Fluxy's plan: loadout, tools and suits in the lobby).
function AREAS.Equipment(folder)
	wall(folder, "x", 580, -400, -120, 0, 44, C.Stone, M.Plaster, { { -392, 12, 14 }, { -128, 12, 14 } })
	wall(folder, "z", -120, 580, 639, 0, 44, C.Stone, M.Plaster)
	wall(folder, "z", -400, 580, 639, 0, 44, C.Stone, M.Plaster)
	box(folder, "HotelPanel", -322, -198, 0, 30, 577, 579, C.Black)
	box(folder, "HotelVein", -322, -198, 30, 30.5, 576.8, 577.4, C.White, M.Neon)
	for _, x in { -322, -198 } do
		box(folder, "HotelVein", x - 0.3, x + 0.3, 0, 30.5, 576.8, 577.4, C.White, M.Neon)
	end
	for _, stand in { { -275, "TOOLS" }, { -305, "SUITS" } } do
		put(folder, "Kiosk", at(stand[1], 0, 562))
		box(folder, "HotelProp", stand[1] - 4, stand[1] + 4, 0, 3, 560, 564, C.Black, nil, true, 1)
		box(folder, "HotelGlass", stand[1] - 3, stand[1] + 3, 3, 7, 560.6, 563.4, C.Glass, nil, false, 0.6)
		sign(folder, stand[2] .. "\ncoming later", V3(9, 3, 0.4), at(stand[1], 9, 567), rgb(170, 176, 184))
	end
	-- turnstiles and a scanner between the entrance and the stands
	for z = 468, 532, 16 do
		box(folder, "HotelProp", -144, -132, 0, 4.4, z - 1.5, z + 1.5, C.StoneDark, nil, true)
		box(folder, "HotelVein", -143, -133, 4.4, 4.6, z - 0.3, z + 0.3, C.White, M.Neon)
	end
	for _, z in { 540, 556 } do
		box(folder, "HotelProp", -143, -133, 0, 17, z - 1, z + 1, C.Plaster, nil, true)
	end
	box(folder, "HotelProp", -143, -133, 15, 17, 541, 555, C.Plaster)
	box(folder, "HotelEye", -132.9, -132.7, 15.6, 16.2, 543, 553, C.Red, M.Neon)
	box(folder, "HotelProp", -200, -166, 0, 3, 480, 488, C.Black, M.Metal, true)
	for i, x in { -195, -184, -173 } do
		local color = ({ C.Leather, C.Cloth, C.Walnut })[i]
		box(folder, "HotelProp", x - 3, x + 3, 3, 7, 482, 486, color, M.Fabric)
	end
	seats(folder, -360, 512)
	pot(folder, -392, 470)
	camera(folder, at(-168, 40, 575))
	lamp(folder, -220, 28, 555, 60, 1.6, C.White)
	lamp(folder, -300, 28, 555, 60, 1.6, C.White)
	-- security room: somebody is still watching
	box(folder, "HotelPanel", -340, -180, 4, 32, 637, 639, C.Black)
	for i = 0, 4 do
		for row = 0, 1 do
			local x, y = -320 + i * 30, 7 + row * 12
			box(folder, "HotelScreen", x - 12, x + 12, y, y + 10, 636.8, 637, C.Screen, M.Neon)
		end
	end
	box(folder, "HotelProp", -320, -200, 0, 3.6, 616, 624, C.Walnut, M.Wood, true)
	for _, x in { -300, -260, -220 } do
		box(folder, "HotelProp", x - 1.5, x + 1.5, 0, 4.6, 610, 613, C.Cloth, M.Fabric, true)
	end
	box(folder, "HotelProp", -399, -394, 0, 12, 600, 636, C.StoneDark, M.Metal, true)
	lamp(folder, -260, 24, 622, 50, 1, C.Screen)
end

-- The strongest shape of the lobby: a stone core up to the ceiling with five lift doors. Only the middle one works.
function AREAS.LiftHall(folder)
	local front = -626
	box(folder, "HotelCore", -640, front, 20, TOP - 0.3, -140, 140, C.StoneDark, M.Plaster, true)
	for _, p in { { -140, -114 }, { -94, -62 }, { -42, -10 }, { 10, 42 }, { 62, 94 }, { 114, 140 } } do
		box(folder, "HotelCore", -640, front, 0, 20, p[1], p[2], C.StoneDark, M.Plaster, true)
	end
	for _, z in { -104, -52, 52, 104 } do
		box(folder, "HotelProp", -638, -636, 0, 20, z - 10, z + 10, C.Brass:Lerp(C.Black, 0.55), M.Metal, true).Reflectance =
			0.1
		box(folder, "HotelProp", -636, -635.8, 0, 20, z - 0.2, z + 0.2, C.Black)
		box(folder, "HotelEye", front, front + 0.4, 21.4, 22, z - 8, z + 8, C.Red, M.Neon)
	end
	-- yellow frame: this is the way
	for _, side in { -1, 1 } do
		box(folder, "HotelGoal", front, front + 0.6, 0, 21, side * 10.6 - 0.6, side * 10.6 + 0.6, C.Goal, M.Neon)
	end
	box(folder, "HotelGoal", front, front + 0.6, 21, 22.2, -11.2, 11.2, C.Goal, M.Neon)
	-- roof of the hall on stone pillars
	box(folder, "HotelCore", front, -460, LOW, LOW + 6, -180, 180, C.Walnut, M.Wood, true)
	brass(box(folder, "HotelBrass", -460.6, -459.4, LOW - 0.4, LOW + 6.4, -180.4, 180.4, C.Brass, M.Metal))
	for _, z in { -172, -62, 62, 172 } do
		box(folder, "HotelColumn", -472, -462, 0, LOW, z - 5, z + 5, C.Stone, M.Plaster, true)
		tile(box(folder, "HotelFoot", -473, -461, 0, 4, z - 6, z + 6, C.Black, nil, true), "HotelBlack")
	end
	for _, z in { -156, -104, -52, 0, 52, 104, 156 } do
		box(folder, "HotelLine", -616, -480, LOW - 0.3, LOW, z - 1.6, z + 1.6, C.Lamp, M.Neon)
	end
	for _, z in { -181, 181 } do
		box(folder, "HotelWall", -639, -560, 0, LOW + 6, z - 1, z + 1, C.Stone, M.Plaster, true)
	end
	for _, z in { -110, 110 } do
		sofa(folder, at(-500, 0, z) * WEST, 20, C.Leather)
	end
	for _, z in { -36, 36 } do
		totem(folder, -478, z, EAST)
	end
	pot(folder, -612, -160)
	pot(folder, -612, 160)
	for _, spot in { { -590, -90 }, { -590, 90 }, { -590, 0 }, { -510, 0 } } do
		lamp(folder, spot[1], 26, spot[2], 60, 1.4)
	end
	-- on the edge of the roof, so the roof never hides it
	sign(folder, "LIFT TO FLOOR 1", V3(96, 10, 0.4), at(-459, LOW + 3, 0) * EAST, C.Goal).Color = C.Black
	-- above the roof: SGI's eye over the whole hall
	for _, z in { -70, 70 } do
		box(folder, "HotelVein", front, front + 0.5, 62, TOP - 4, z - 0.8, z + 0.8, C.White, M.Neon)
	end
	local eye = at(front, 112, 0) * ANG(0, 0, -math.pi / 2)
	disc(folder, eye, 62, 0.5, C.Black)
	disc(folder, eye, 50, 0.8, C.StoneDark)
	disc(folder, eye, 46, 1.1, C.Black)
	disc(folder, eye, 14, 1.4, C.Red, M.Neon)
end

function AREAS.Lounges(folder)
	seats(folder, -582, 290)
	seats(folder, -582, 440, 0.3)
	seats(folder, -582, 580)
	seats(folder, -462, 580, math.pi / 2)
	seats(folder, -452, 440)
	screens(folder, -424, 420, 510)
	screens(folder, 424, 420, 620)
	pot(folder, -530, 612)
	pot(folder, -612, 236)
	pot(folder, -540, 510)
	lamp(folder, -580, 30, 300, 60, 1.1)
	lamp(folder, -570, 30, 520, 60, 1.1)
	-- where players start again after a run
	if Hall.hasModels then
		Hall.place(folder, at(-440, 0, 260), 66, 40)
	end
	-- bar in the south-east
	box(folder, "HotelDesk", 592, 600, 0, 5.4, 410, 570, C.Walnut, M.Wood, true)
	tile(box(folder, "HotelDesk", 590, 602, 5.4, 6, 408, 572, C.Black, nil, true), "HotelBlack")
	box(folder, "HotelLine", 591.7, 592, 4.6, 5, 410, 570, C.Lamp, M.Neon)
	box(folder, "HotelPanel", 634, 639, 0, 36, 400, 580, C.Walnut, M.Wood, true)
	for _, y in { 10, 17, 24 } do
		box(folder, "HotelBrass", 629, 634, y, y + 0.6, 410, 570, C.Brass, M.Metal)
		box(folder, "HotelLine", 633.6, 634, y + 1, y + 1.4, 410, 570, C.Lamp, M.Neon)
	end
	for z = 420, 560, 14 do
		drum(folder, "HotelProp", 584, z, 3.4, 0.8, 3, C.Leather, M.Fabric, true)
		drum(folder, "HotelProp", 584, z, 0, 3.4, 0.6, C.Brass, M.Metal)
	end
	seats(folder, 456, 580, math.pi / 2)
	seats(folder, 452, 440)
	seats(folder, 546, 610)
	pot(folder, 612, 600)
	pot(folder, 612, 386)
	camera(folder, at(628, 40, 402) * WEST)
	lamp(folder, 600, 30, 450, 60, 1.3)
	lamp(folder, 600, 30, 530, 60, 1.3)
end

function AREAS.Restaurant(folder)
	for i, z in { -150, -95, 5, 60, 150, 205 } do
		dining(folder, 482, z)
		dining(folder, 560, z + (if i % 2 == 0 then -8 else 8))
	end
	for z = -160, 200, 45 do
		box(folder, "HotelProp", 628, 638, 0, 2.4, z - 18, z + 18, C.Leather, M.Fabric, true)
		box(folder, "HotelProp", 636, 638.5, 2.4, 5.6, z - 18, z + 18, C.Leather, M.Fabric)
		box(folder, "HotelProp", 616, 623, 2.6, 3.2, z - 10, z + 10, C.Walnut, M.Wood, true)
	end
	-- wooden slats over the tables at the pool, low walls towards the promenade
	for z = -172, 212, 16 do
		box(folder, "HotelSlat", 442, 519, 26, 28, z - 0.8, z + 0.8, C.Walnut, M.Wood)
	end
	for _, x in { 444, 516 } do
		box(folder, "HotelSlat", x - 1, x + 1, 24, 26, -176, 216, C.Walnut, M.Wood)
	end
	for _, z in { -174, -44, 86, 214 } do
		box(folder, "HotelColumn", 442, 446, 0, 24, z - 2, z + 2, C.Walnut, M.Wood, true)
	end
	for _, s in { { -174, -120 }, { -84, -44 }, { 44, 86 }, { 126, 214 } } do
		box(folder, "HotelWall", 441, 444, 0, 3.4, s[1], s[2], C.Stone, M.Plaster, true)
		brass(box(folder, "HotelBrass", 440.6, 444.4, 3.4, 3.8, s[1], s[2], C.Brass, M.Metal))
	end
	screens(folder, 612, 226, 320)
	pot(folder, 612, -188)
	pot(folder, 456, 232)
	camera(folder, at(628, 40, 40) * WEST)
	lamp(folder, 580, 32, -110, 60, 1.1)
	lamp(folder, 580, 32, 30, 60, 1.1)
	lamp(folder, 580, 32, 160, 60, 1.1)
end

-- Five closed fronts and one open shop under a low roof.
function AREAS.Shops(folder)
	box(folder, "HotelCore", -200, 360, LOW, LOW + 6, -639, -480, C.Plaster, M.Plaster, true)
	box(folder, "HotelPanel", -201, 361, LOW - 1, LOW + 7, -481, -479, C.Walnut, M.Wood)
	brass(box(folder, "HotelBrass", -201.4, 361.4, LOW - 1.8, LOW - 1, -481.4, -478.6, C.Brass, M.Metal))
	for _, x in { -194, -80, 30, 140, 250, 354 } do
		box(folder, "HotelColumn", x - 5, x + 5, 0, LOW, -492, -482, C.Stone, M.Plaster, true)
	end
	for x = -168, 344, 32 do
		downlight(folder, x, LOW, -512, 10)
	end
	for i = 0, 4 do
		local x1, x2 = -80 + i * 88, 8 + i * 88
		box(folder, "HotelWall", x1, x2, 21, LOW, -541, -538, C.Walnut, M.Wood, true)
		box(folder, "HotelWall", x1, x2, 0, 2.4, -541, -538, C.StoneDark, M.Plaster, true)
		box(folder, "HotelGlass", x1 + 4, x2 - 4, 2.4, 21, -539.8, -539.4, C.Glass, nil, true, 0.6)
		box(folder, "HotelPanel", x1, x2, 0, LOW, -563, -561, C.StoneDark)
		box(folder, "HotelLine", x1 + 8, x2 - 8, LOW - 0.6, LOW, -552, -550, C.Lamp, M.Neon)
		sign(folder, "CLOSED", V3(20, 4, 0.2), at((x1 + x2) / 2, 25.4, -537.8) * SOUTH, C.Lamp).Transparency = 1
		for k = -1, 1 do
			local x, high = (x1 + x2) / 2 + k * 22, 5 + (i + k) % 3 * 2
			box(folder, "HotelProp", x - 4, x + 4, 2.4, high, -556, -548, C.Plaster)
			local color = ({ C.Leather, C.Cloth, C.Brass })[(i + k) % 3 + 1]
			box(folder, "HotelProp", x - 1.6, x + 1.6, high, high + 5, -553.6, -550.4, color, M.Fabric)
		end
	end
	for i = 0, 5 do
		local x = -80 + i * 88
		box(folder, "HotelWall", x - 4, x + 4, 0, LOW, -542, -537, C.Stone, M.Plaster, true)
	end
	box(folder, "HotelWall", 358, 360, 0, LOW, -639, -541, C.Stone, M.Plaster, true)
	-- the open one
	wall(folder, "x", -540, -200, -84, 0, LOW, C.Stone, M.Plaster, { { -140, 24, 18 } })
	wall(folder, "z", -199, -639, -541, 0, LOW, C.Stone, M.Plaster, { { -590, 14, 16 } })
	wall(folder, "z", -81, -639, -542, 0, LOW, C.Stone, M.Plaster)
	for _, x in { -170, -140, -110 } do
		box(folder, "HotelProp", x - 3, x + 3, 0, 8, -606, -570, C.Walnut, M.Wood, true)
		box(folder, "HotelLine", x - 3.1, x + 3.1, 5, 5.3, -606, -570, C.Lamp, M.Neon)
	end
	box(folder, "HotelDesk", -190, -160, 0, 4.6, -632, -625, C.Walnut, M.Wood, true)
	box(folder, "HotelLine", -180, -100, LOW - 0.3, LOW, -590, -586, C.Lamp, M.Neon)
	camera(folder, at(-88, 26, -548) * ANG(0, math.pi / 4, 0))
	lamp(folder, -140, 24, -588, 60, 1.2)
	lamp(folder, 0, 24, -512, 60, 1.2)
	lamp(folder, 140, 24, -512, 60, 1.2)
	lamp(folder, 280, 24, -512, 60, 1.2)
	seats(folder, 90, -444)
	pot(folder, -40, -470)
	pot(folder, 220, -470)
end

-- What SGI sells: its own garden robots, asleep on round stands.
function AREAS.Showroom(folder)
	box(folder, "HotelCore", 438, 639, 40, 44, -639, -438, C.Plaster, M.Plaster, true)
	brass(box(folder, "HotelBrass", 437.4, 638, 39.4, 40.2, -438.6, -437.4, C.Brass, M.Metal))
	brass(box(folder, "HotelBrass", 437.4, 438.6, 39.4, 40.2, -638, -438, C.Brass, M.Metal))
	-- glass between stone piers, one wide door on each side
	for _, z in { -634, -586, -494, -443 } do
		box(folder, "HotelColumn", 439, 447, 0, 40, z - 4, z + 4, C.Stone, M.Plaster, true)
	end
	for _, x in { 494, 586, 634 } do
		box(folder, "HotelColumn", x - 4, x + 4, 0, 40, -447, -439, C.Stone, M.Plaster, true)
	end
	for _, z in { { -630, -590 }, { -490, -447 } } do
		box(folder, "HotelGlass", 442.6, 443, 0, 40, z[1], z[2], C.Glass, nil, true, 0.6)
	end
	for _, x in { { 447, 490 }, { 590, 630 } } do
		box(folder, "HotelGlass", x[1], x[2], 0, 40, -443, -442.6, C.Glass, nil, true, 0.6)
	end
	box(folder, "HotelPanel", 440, 446, 24, 40, -582, -498, C.Walnut, M.Wood)
	box(folder, "HotelPanel", 498, 582, 24, 40, -446, -440, C.Walnut, M.Wood)
	sign(folder, "SGI ROBOTICS", V3(60, 9, 0.2), at(540, 32, -439.8) * SOUTH, C.White).Transparency = 1
	sign(folder, "SGI ROBOTICS", V3(60, 9, 0.2), at(439.8, 32, -540) * WEST, C.White).Transparency = 1
	for _, robot in { { "Trimmer", 496, -596, 2.6 }, { "Mower", 548, -546, 2.4 }, { "Sprayer", 600, -496, 2.3 } } do
		local x, z = robot[2], robot[3]
		drum(folder, "HotelProp", x, z, 0, 2.6, 26, C.Black, nil, true)
		drum(folder, "HotelVein", x, z, 2.6, 0.2, 22, C.White, M.Neon)
		drum(folder, "HotelProp", x, z, 2.8, 0.2, 20, C.Plaster, nil, true)
		local groups = put(folder, robot[1], at(x, 3, z) * ANG(0, -math.pi / 4, 0) * SOUTH, robot[4])
		if groups.Eye then
			groups.Eye.Color, groups.Eye.Material = C.Black, M.SmoothPlastic -- asleep
		end
	end
	for _, z in { -600, -540, -480 } do
		box(folder, "HotelLine", 460, 624, 39.6, 40, z - 1.4, z + 1.4, C.White, M.Neon)
	end
	box(folder, "HotelPanel", 560, 636, 4, 30, -638, -636.6, C.Black)
	box(folder, "HotelScreen", 563, 633, 6, 28, -636.6, -636.4, C.Screen, M.Neon)
	camera(folder, at(630, 36, -630) * ANG(0, -math.pi * 0.75, 0))
	lamp(folder, 510, 30, -590, 60, 1.5, C.White)
	lamp(folder, 590, 30, -500, 60, 1.5, C.White)
end

-- Behind the pretty front: concrete, pipes, laundry and SGI's servers. A shortcut from the lift to the shops.
function AREAS.Staff(folder)
	local high = LOW
	box(folder, "HotelCore", -639, -459, high, high + 4, -561, -299, C.Concrete, M.Concrete, true)
	box(folder, "HotelFloor", -639, -461, 0, 0.3, -559, -301, C.Concrete, M.Concrete)
	wall(folder, "x", -300, -639, -460, 0, high, C.Stone, M.Plaster, { { -550, 16, 16 } })
	wall(folder, "x", -560, -639, -460, 0, high, C.Stone, M.Plaster)
	wall(folder, "z", -460, -560, -300, 0, high, C.Stone, M.Plaster, { { -515, 16, 16 } })
	-- laundry in the west, servers in the east, a 40 wide corridor between them
	wall(folder, "z", -570, -560, -301, 0, high, C.Concrete, M.Concrete, { { -500, 14, 14 }, { -370, 14, 14 } })
	wall(folder, "x", -470, -530, -461, 0, high, C.Concrete, M.Concrete)
	wall(folder, "z", -530, -470, -301, 0, high, C.Concrete, M.Concrete, { { -400, 14, 14 } })
	sign(folder, "STAFF ONLY", V3(16, 3, 0.2), at(-550, 20, -298.6) * SOUTH, C.Lamp)
	sign(folder, "STAFF ONLY", V3(16, 3, 0.2), at(-458.6, 20, -515) * EAST, C.Lamp)
	for i = 0, 3 do
		local x = -562 + i * 3.4
		local pipe = part(folder, "HotelProp", V3(219, 2.2, 2.2), at(x, 26.4, -430) * EAST, C.StoneDark, M.Metal)
		pipe.Shape = Enum.PartType.Cylinder
	end
	for _, z in { -340, -430, -520 } do
		box(folder, "HotelLine", -548, -540, high - 0.4, high, z - 14, z + 14, C.White, M.Neon)
	end
	for i = 0, 4 do
		local z = -450 + i * 34
		box(folder, "HotelProp", -484, -470, 0, 16, z - 8, z + 8, C.Black, M.Metal, true)
		for k = 0, 3 do
			local color = if (i + k) % 5 == 2 then C.Red else C.White
			box(folder, "HotelVein", -484.2, -484, 3 + k * 3.4, 3.3 + k * 3.4, z - 6, z + 6, color, M.Neon)
		end
	end
	for i = 0, 4 do
		local z = -540 + i * 44
		box(folder, "HotelProp", -638, -630, 0, 8, z - 5, z + 5, C.Plaster, nil, true)
		disc(folder, at(-630, 4.4, z) * ANG(0, 0, -math.pi / 2), 6, 0.3, C.Black)
	end
	for _, z in { -470, -430, -340 } do
		box(folder, "HotelProp", -600, -590, 1, 6, z - 4, z + 4, C.Rug, M.Fabric, true)
	end
	camera(folder, at(-552, 27, -552) * SOUTH)
	lamp(folder, -550, 22, -340, 60, 2, C.White)
	lamp(folder, -550, 22, -500, 60, 2, C.White)
	lamp(folder, -500, 22, -385, 60, 2, C.White)
	lamp(folder, -604, 22, -440, 60, 1.8)
end

-- Benches and small trees along the promenade.
function AREAS.Promenade(folder)
	for _, spot in
		{
			{ -46, 450 },
			{ 46, 450 },
			{ -46, -430 },
			{ 46, -430 },
			{ -430, -46 },
			{ -430, 46 },
			{ 418, -46 },
			{ 418, 46 },
		}
	do
		pot(folder, spot[1], spot[2], 18)
	end
	for _, side in { -1, 1 } do
		planter(folder, side * 190, 430, 0)
		planter(folder, side * 314, 314, side * math.pi / 4)
		planter(folder, side * 314, -314, -side * math.pi / 4)
		planter(folder, side * 190, -430, 0)
	end
	seats(folder, -330, -450)
	seats(folder, 400, -330, math.pi / 2)
end

---------------------------------------------------------------- putting it together

local function hall()
	return workspace.Map.Floor0:FindFirstChild("Hall")
end

-- Floor, walls, ceiling, columns and balcony. Seen from every floor through the open middle.
function Lobby.shell()
	local old = hall()
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Hall"
	local inside = Instance.new("Folder")
	inside.Name = "Inside"
	inside.Parent = folder
	folder.Parent = workspace.Map.Floor0
	ground(folder)
	outer(folder)
	ceiling(folder)
	columns(folder)
	balcony(folder)
	return finish(folder)
end

function Lobby.area(name)
	local inside = hall().Inside
	local old = inside:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = name
	AREAS[name](folder)
	folder.Parent = inside
	return finish(folder)
end

function Lobby.names()
	local list = {}
	for name in AREAS do
		table.insert(list, name)
	end
	table.sort(list)
	return list
end

function Lobby.floor()
	local count = Lobby.shell()
	for _, name in Lobby.names() do
		count += Lobby.area(name)
	end
	return count
end

return Lobby
