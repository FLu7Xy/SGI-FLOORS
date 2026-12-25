--!nocheck
-- The ground floor: lobby of a five-star resort hotel owned by a tech company. No Evergreen here, see docs/BUILDING_PLAN.md.
-- First version: walls, levels, ceilings, light and simple furniture in the right size. Details and props come later.
-- Run in edit mode after BuildMap.floor(0). BuildHall is only for floors 1-3.
--   local Lobby = require(game.ServerStorage.Tools.BuildLobby:Clone())
--   Lobby.floor()            everything
--   Lobby.area("LiftHall")   only this area again, the others stay (names: see AREAS at the end)
-- World coordinates: x = east, z = south, the floor is y 0. The entrance is in the south, the lift in the west.
-- Everything players bump into is a plain block. Hall.Inside is hidden for players on far floors (FloorController).

local Tools = game:GetService("ServerStorage").Tools
local Kit = require(Tools.BuildHall:Clone()).tools
local sign = require(Tools.BuildMap:Clone()).sign
local part, disc, tile, put, corner = Kit.part, Kit.disc, Kit.tile, Kit.put, Kit.corner

local Lobby = {}

local OUT, IN, TOP = 640, 300, 188 -- outer wall, edge of the pool, ceiling. Same as BuildMap
local SILL, LINTEL = 44, 152 -- glass of the outer walls, same as BuildMap
local LEVEL = 48 -- the balcony
local DEEP = 520 -- the balcony starts this far from the middle
local LOW = 30 -- ceilings of the lift hall, the shops and the staff wing
local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local rgb, M = Color3.fromRGB, Enum.Material
local NORTH, SOUTH = ANG(0, 0, 0), ANG(0, math.pi, 0) -- which way a sign or a seat looks
local EAST, WEST = ANG(0, -math.pi / 2, 0), ANG(0, math.pi / 2, 0)
local C = {
	Stone = rgb(236, 234, 236),
	StoneDark = rgb(158, 154, 152),
	Plaster = rgb(246, 246, 248),
	Beam = rgb(196, 180, 158),
	Walnut = rgb(188, 154, 130),
	Brass = rgb(206, 184, 148),
	Black = rgb(30, 30, 34),
	Concrete = rgb(196, 200, 206),
	Glass = rgb(186, 210, 218),
	Cloth = rgb(150, 172, 188),
	Leather = rgb(208, 178, 152),
	Rug = rgb(228, 222, 214),
	Lamp = rgb(255, 230, 188),
	White = rgb(222, 240, 255), -- SGI's own light
	Screen = rgb(70, 120, 160),
	Red = rgb(255, 44, 36), -- SGI is watching or has locked it, nothing else is red
	Goal = rgb(255, 205, 70), -- where to go, nothing else is yellow
}

---------------------------------------------------------------- building blocks

-- Block from corner to corner.
local function box(parent, name, x1, x2, y1, y2, z1, z2, color, material, solid, see)
	local size, middle = V3(x2 - x1, y2 - y1, z2 - z1), CF((x1 + x2) / 2, (y1 + y2) / 2, (z1 + z2) / 2)
	return part(parent, name, size, middle, color, material, solid, see)
end

-- Upright round block.
local function drum(parent, name, x, z, y, high, wide, color, material, solid)
	local p = part(
		parent,
		name,
		V3(high, wide, wide),
		CF(x, y + high / 2, z) * ANG(0, 0, math.pi / 2),
		color,
		material,
		solid
	)
	p.Shape = Enum.PartType.Cylinder
	return p
end

local function brass(p)
	p.Reflectance = 0.2
	return p
end

local function lamp(parent, x, y, z, range, brightness, color)
	local p = part(parent, "LobbyLight", V3(1, 1, 1), CF(x, y, z), C.Lamp, nil, false, 1)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = color or C.Lamp, range, brightness
	l.Parent = p
end

-- Round lamp in a ceiling, seen from below. `y` = underside of the ceiling.
local function downlight(parent, x, y, z, wide)
	local p = disc(parent, CF(x, y, z) * ANG(math.pi, 0, 0), wide, 0.2, C.Lamp, M.Neon)
	if p then
		p.Name = "LobbyLamp"
	end
end

-- Wall along "x" or "z" at the line `at`, from a to b. doors = { { middle, wide, high } } in rising order.
local function wall(parent, axis, at, a, b, y1, y2, color, material, doors)
	local function block(name, from, to, low, high, thick, paint, stuff)
		if to - from < 0.05 or high - low < 0.05 then
			return nil
		end
		if axis == "x" then
			return box(parent, name, from, to, low, high, at - thick, at + thick, paint, stuff, true)
		end
		return box(parent, name, at - thick, at + thick, low, high, from, to, paint, stuff, true)
	end
	local from = a
	for _, door in doors or {} do
		local left, right, high = door[1] - door[2] / 2, door[1] + door[2] / 2, door[3]
		block("LobbyWall", from, left, y1, y2, 1, color, material)
		block("LobbyWall", left, right, high, y2, 1, color, material)
		brass(block("LobbyFrame", left - 0.5, left + 0.1, y1, high + 0.5, 1.4, C.Brass, M.Metal))
		brass(block("LobbyFrame", right - 0.1, right + 0.5, y1, high + 0.5, 1.4, C.Brass, M.Metal))
		brass(block("LobbyFrame", left, right, high - 0.1, high + 0.5, 1.3, C.Brass, M.Metal))
		from = right
	end
	block("LobbyWall", from, b, y1, y2, 1, color, material)
end

-- Glass rail between two points on a floor or on the stairs.
local function rail(parent, a, b)
	local long = (b - a).Magnitude
	local frame = CFrame.lookAt((a + b) / 2, b)
	part(parent, "LobbyRail", V3(0.4, 3.4, long), frame * CF(0, 1.8, 0), C.Glass, nil, true, 0.6)
	brass(part(parent, "LobbyBrass", V3(0.9, 0.5, long), frame * CF(0, 3.7, 0), C.Brass, M.Metal, false))
end

-- Tall stone column with a stepped head, from the floor to the ceiling.
local function column(parent, x, z)
	local function ring(name, wide, y1, y2, color, material, solid)
		local half = wide / 2
		return box(parent, name, x - half, x + half, y1, y2, z - half, z + half, color, material, solid)
	end
	ring("LobbyColumn", 18, 0, TOP, C.Stone, M.Plaster, true)
	tile(ring("LobbyFoot", 24, 0, 5, C.Black, nil, true), "HotelBlack")
	brass(ring("LobbyBrass", 19, 5, 6.2, C.Brass, M.Metal, false))
	ring("LobbyHead", 24, TOP - 22, TOP - 15, C.Stone, M.Plaster, false)
	ring("LobbyHead", 32, TOP - 15, TOP - 8, C.Stone, M.Plaster, false)
	ring("LobbyHead", 42, TOP - 8, TOP - 0.2, C.Stone, M.Plaster, false)
	brass(ring("LobbyBrass", 19, TOP - 23.4, TOP - 22, C.Brass, M.Metal, false))
end

---------------------------------------------------------------- furniture, right size but simple

-- Seat, back and two arms. The front is -Z of `frame`.
local function sofa(parent, frame, long, color)
	part(parent, "LobbyProp", V3(long, 2, 4.6), frame * CF(0, 1.2, 0), color, M.Fabric, true)
	part(parent, "LobbyProp", V3(long, 2.6, 1.2), frame * CF(0, 3.2, 2), color, M.Fabric, true)
	for _, side in { -1, 1 } do
		part(parent, "LobbyProp", V3(1.1, 3, 4.7), frame * CF(side * (long / 2 + 0.5), 1.7, 0), C.Walnut, M.Wood, false)
	end
end

local function seats(parent, x, z, turn)
	local frame = CF(x, 0, z) * ANG(0, turn or 0, 0)
	part(parent, "LobbyRug", V3(40, 0.24, 28), frame * CF(0, 0.04, 0), C.Rug, M.Fabric, false)
	sofa(parent, frame * CF(0, 0, 9.5), 15, C.Cloth)
	sofa(parent, frame * CF(0, 0, -9.5) * SOUTH, 15, C.Cloth)
	sofa(parent, frame * CF(14.5, 0, 0) * WEST, 5, C.Leather)
	sofa(parent, frame * CF(-14.5, 0, 0) * EAST, 5, C.Leather)
	part(parent, "LobbyProp", V3(11, 1.6, 5), frame * CF(0, 0.9, 0), C.Walnut, M.Wood, true)
end

local function dining(parent, x, z)
	drum(parent, "LobbyProp", x, z, 3, 0.5, 9, C.Walnut, M.Wood, true)
	drum(parent, "LobbyProp", x, z, 0, 3, 1.6, C.Brass, M.Metal, false)
	for i = 0, 3 do
		local seat = CF(x, 0, z) * ANG(0, (i + 0.5) * math.pi / 2, 0) * CF(0, 0, 6.4)
		part(parent, "LobbyProp", V3(2.8, 2, 2.6), seat * CF(0, 1, 0), C.Leather, M.Fabric, true)
		part(parent, "LobbyProp", V3(2.8, 2.6, 0.5), seat * CF(0, 3.3, 1.2), C.Leather, M.Fabric, false)
	end
end

-- Small tree in a stone pot.
local function pot(parent, x, z, tall)
	drum(parent, "LobbyPot", x, z, 0, 4.6, 8.4, C.StoneDark, M.Plaster, true)
	drum(parent, "LobbyPot", x, z, 4.6, 0.2, 7.4, C.Black, M.Slate, false)
	put(parent, "TreeA", CF(x, 4.4, z) * ANG(0, x + z, 0), (tall or 16) / 18.9)
end

-- Long stone planter with three small trees and a seat along both sides. Breaks up the open floor.
local function planter(parent, x, z, turn)
	local frame = CF(x, 0, z) * ANG(0, turn, 0)
	part(parent, "LobbyWall", V3(56, 3.6, 9), frame * CF(0, 1.8, 0), C.Stone, M.Plaster, true)
	brass(part(parent, "LobbyBrass", V3(56.6, 0.4, 9.6), frame * CF(0, 3.7, 0), C.Brass, M.Metal))
	part(parent, "LobbyPot", V3(53, 0.3, 7), frame * CF(0, 3.9, 0), C.Black, M.Slate)
	for _, side in { -1, 1 } do
		part(parent, "LobbyProp", V3(52, 1.8, 4), frame * CF(0, 1, side * 6.6), C.Walnut, M.Wood, true)
	end
	for i = -1, 1 do
		put(parent, "TreeA", frame * CF(i * 18, 3.8, 0) * ANG(0, i * 2 + x, 0), 0.95)
	end
end

-- Walnut screens in a row along z, half as high as a room: they close a place off without closing it in.
local function screens(parent, x, z1, z2)
	for z = z1, z2 - 20, 28 do
		box(parent, "LobbyWall", x - 0.6, x + 0.6, 0.6, 13, z, z + 20, C.Walnut, M.Wood, true)
		brass(box(parent, "LobbyBrass", x - 0.8, x + 0.8, 0, 0.6, z - 0.4, z + 20.4, C.Brass, M.Metal))
		brass(box(parent, "LobbyBrass", x - 0.8, x + 0.8, 13, 13.5, z - 0.4, z + 20.4, C.Brass, M.Metal))
	end
end

-- Upright information screen.
local function totem(parent, x, z, turn)
	local frame = CF(x, 0, z) * turn
	part(parent, "LobbyProp", V3(5.4, 12, 1), frame * CF(0, 6, 0), C.Black, nil, true)
	part(parent, "LobbyScreen", V3(4.6, 9, 0.1), frame * CF(0, 6.8, -0.55), C.Screen, M.Neon)
end

-- SGI's camera. The front is -Z of `frame`.
local function camera(parent, frame)
	part(parent, "LobbyProp", V3(1.6, 1.6, 3), frame, C.Plaster)
	part(parent, "LobbyEye", V3(0.8, 0.8, 0.2), frame * CF(0, 0, -1.6), C.Red, M.Neon)
end

---------------------------------------------------------------- the shell: floor, walls, ceiling, columns, balcony

local function ground(folder)
	-- white tile with a black border, a pale stone edge around the pool. All sizes fit the 16 stud pattern
	for _, side in { -1, 1 } do
		tile(part(folder, "Tiles", V3(1216, 0.3, 288), CF(0, -0.11, side * 464), C.Stone), "HotelWhite")
		tile(part(folder, "Tiles", V3(288, 0.3, 640), CF(side * 464, -0.11, 0), C.Stone), "HotelWhite")
		tile(part(folder, "Border", V3(32, 0.3, 1216), CF(side * 624, -0.11, 0), C.Black), "HotelBlack")
		tile(part(folder, "Border", V3(1280, 0.3, 32), CF(0, -0.12, side * 624), C.Black), "HotelBlack")
		for _, other in { -1, 1 } do
			tile(corner(folder, "Tiles", CF(0, -0.11, 0), side, other), "HotelWhite")
		end
	end
	-- The pool is a regular octagon: its edges are 300 from the middle, 45 degrees apart.
	local reach = math.tan(math.pi / 8)
	for i = 0, 7 do
		local q = ANG(0, i * math.pi / 4, 0)
		part(folder, "PoolEdge", V3(270, 0.3, 26), q * CF(0, -0.08 + i % 2 * 0.006, -IN - 13), C.Stone, M.Plaster)
		-- black marble promenade, 40 wide, with a brass line on both sides
		local lift = 0.01 + i % 2 * 0.014
		tile(part(folder, "Street", V3(374 * reach * 2, 0.3, 40), q * CF(0, lift, -354), C.Black), "HotelBlack")
		for _, edge in { 334.6, 373.4 } do
			local long = edge * reach * 2
			brass(part(folder, "LobbyBrass", V3(long, 0.3, 0.8), q * CF(0, lift + 0.02, -edge), C.Brass))
		end
		-- SGI's white light leads from the entrance to the lift: south, south-west, west
		if i >= 2 and i <= 4 then
			for _, edge in { 338, 370 } do
				part(
					folder,
					"LobbyVein",
					V3(edge * reach * 2, 0.3, 0.6),
					q * CF(0, lift + 0.03, -edge),
					C.White,
					M.Neon
				)
			end
		end
	end
	-- the ways to the entrance, the lift, the shops and the restaurant
	for _, way in { { SOUTH, 604, true }, { WEST, 604, true }, { NORTH, 484, false }, { EAST, 436, false } } do
		local long = way[2] - 372
		local frame = way[1] * CF(0, 0.036, -372 - long / 2)
		tile(part(folder, "Street", V3(40, 0.3, long), frame, C.Black), "HotelBlack")
		for _, side in { -1, 1 } do
			brass(part(folder, "LobbyBrass", V3(0.8, 0.3, long), frame * CF(side * 19.4, 0.02, 0), C.Brass))
			if way[3] then
				part(folder, "LobbyVein", V3(0.6, 0.3, long), frame * CF(side * 16, 0.03, 0), C.White, M.Neon)
			end
		end
	end
end

-- Stone below the windows, plaster above them. Openings: the glass front in the south, the lift in the west.
local function outer(folder)
	for i, turn in { NORTH, WEST, SOUTH, EAST } do
		local frame = turn * CF(0, 0, -OUT)
		local gap = if i == 2 then 140 elseif i == 3 then 64 else 0
		for _, side in { -1, 1 } do
			local long = OUT - gap
			local middle = frame * CF(side * (gap + long / 2), 0, 0)
			part(folder, "LobbyPanel", V3(long, SILL, 1), middle * CF(0, SILL / 2, 0.5), C.Stone, M.Plaster)
			tile(part(folder, "LobbyFoot", V3(long, 6, 1), middle * CF(0, 3, 1), C.Black), "HotelBlack")
			brass(part(folder, "LobbyBrass", V3(long, 0.7, 0.5), middle * CF(0, 6.3, 1.2), C.Brass, M.Metal))
		end
		local over = TOP - LINTEL
		part(folder, "LobbyPanel", V3(OUT * 2, over, 1), frame * CF(0, LINTEL + over / 2, 0.5), C.Plaster, M.Plaster)
		brass(part(folder, "LobbyBrass", V3(OUT * 2, 0.9, 0.6), frame * CF(0, LINTEL + 0.6, 1.2), C.Brass, M.Metal))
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
			{ 0, 472, 1280, 336 },
			{ 0, -460, 1280, 312 },
			{ 472, 0, 336, 608 },
			{ -472, 0, 336, 608 },
			{ 34, -628, 1212, 24 }, -- the grand stairs go up through the rest of this strip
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
		part(folder, "LobbyBeam", size, CF(x, TOP - 0.3 - size.Y / 2, z), C.Beam)
	end
	for _, a in { 320, 400, 480, 560 } do
		for _, side in { -1, 1 } do
			beam(V3(OUT * 2, 10, 6), 0, side * a)
			beam(V3(6, 9.4, OUT * 2), side * a, 0)
		end
	end
	for i = -3, 3 do
		for _, side in { -1, 1 } do
			beam(V3(6, 9.4, 320), i * 80, side * 480)
			beam(V3(320, 10, 6), side * 480, i * 80)
		end
	end
	for i = -4, 3 do
		for j = -4, 3 do
			local x, z = i * 160 + 40, j * 160 + 40
			if math.max(math.abs(x), math.abs(z)) > 330 then
				downlight(folder, x, TOP - 0.3, z, 44)
			end
		end
	end
end

local function columns(folder)
	for quarter = 0, 3 do
		local turn = ANG(0, quarter * math.pi / 2, 0)
		for _, side in { -1, 1 } do
			local spot = (turn * CF(side * 140, 0, -318)).Position
			column(folder, spot.X, spot.Z)
		end
		local slanted = (turn * ANG(0, math.pi / 4, 0) * CF(0, 0, -322)).Position
		column(folder, slanted.X, slanted.Z)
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

-- One flight of the stairs up to the balcony, 32 wide, going south. Players walk on a hidden ramp along the step edges.
local function flight(folder, side)
	local inner, outer2 = side * 488, side * DEEP
	local x, wide, start, steps = side * 504, 32, 260, 24
	local run, rise = 100 / steps, LEVEL / steps
	for i = 0, steps - 1 do
		local z = start + (i + 0.5) * run
		part(folder, "LobbyStep", V3(wide, rise, run), CF(x, (i + 0.5) * rise, z), C.Stone, M.Plaster)
	end
	for _, slope in { { start, C.StoneDark, 0, false }, { start - run, C.Stone, 1, true } } do
		local wedge = Instance.new("WedgePart")
		wedge.Name = if slope[4] then "Block" else "LobbyStep"
		wedge.Anchored, wedge.Size = true, V3(wide - (if slope[4] then 0 else 0.4), LEVEL, 100)
		wedge.CFrame = CF(x, LEVEL / 2, slope[1] + 50)
		wedge.Color, wedge.Material, wedge.Transparency = slope[2], M.Plaster, slope[3]
		wedge.CanCollide, wedge.CanQuery, wedge.CanTouch, wedge.CastShadow = slope[4], slope[4], false, false
		wedge.Parent = folder
	end
	-- landing on a stone pier
	box(folder, "LobbyDeck", x - 16, x + 16, 44, LEVEL, 360, 392, C.Stone, M.Plaster, true)
	box(folder, "LobbyWall", x - 13, x + 13, 0, 44, 361, 389, C.StoneDark, M.Plaster, true)
	for _, edge in { inner, outer2 } do
		rail(folder, V3(edge, 0, start - run), V3(edge, LEVEL, start + 100 - run))
	end
	rail(folder, V3(inner, LEVEL, 358), V3(inner, LEVEL, 392))
	rail(folder, V3(inner, LEVEL, 392), V3(outer2, LEVEL, 392))
end

local function balcony(folder)
	-- x1, x2, z1, z2 of the three parts
	local strips = { { -OUT, OUT, DEEP, OUT }, { -OUT, -DEEP, 220, DEEP }, { DEEP, OUT, -200, DEEP } }
	for _, s in strips do
		box(folder, "LobbyDeck", s[1], s[2], 44, LEVEL, s[3], s[4], C.Plaster, M.Plaster, true)
		box(folder, "LobbyPlanks", s[1], s[2], LEVEL, LEVEL + 0.15, s[3], s[4], C.Walnut, M.WoodPlanks)
	end
	-- stone edge with a line of light under it, and the rail. Gaps where the stairs arrive
	local edges = {
		{ V3(-DEEP, 0, DEEP), V3(DEEP, 0, DEEP) },
		{ V3(-DEEP, 0, 220), V3(-DEEP, 0, 360) },
		{ V3(-DEEP, 0, 392), V3(-DEEP, 0, DEEP) },
		{ V3(-OUT, 0, 220), V3(-DEEP, 0, 220) },
		{ V3(DEEP, 0, -200), V3(DEEP, 0, 360) },
		{ V3(DEEP, 0, 392), V3(DEEP, 0, DEEP) },
		{ V3(DEEP, 0, -200), V3(OUT, 0, -200) },
	}
	for _, e in edges do
		local frame, long = CFrame.lookAt((e[1] + e[2]) / 2, e[2]), (e[2] - e[1]).Magnitude
		part(folder, "LobbyEdge", V3(2.4, 8, long), frame * CF(0, 44.6, 0), C.Stone, M.Plaster)
		part(folder, "LobbyLine", V3(1, 0.4, long), frame * CF(0, 40.4, 0), C.Lamp, M.Neon)
		rail(folder, e[1] + V3(0, 48.4, 0), e[2] + V3(0, 48.4, 0))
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
		sofa(folder, CF(side * 250, LEVEL + 0.15, 626), 15, C.Cloth)
		sofa(folder, CF(side * 420, LEVEL + 0.15, 626), 15, C.Leather)
	end
end

---------------------------------------------------------------- areas

local AREAS = {}

-- Low and wide on purpose: the full height of the hall opens up when you walk out from under it.
function AREAS.Entrance(folder)
	box(folder, "LobbyCore", -120, 120, 28, 43.9, 500, 639, C.Walnut, M.Wood, true)
	brass(box(folder, "LobbyBrass", -120.3, 120.3, 27.4, 28.6, 499.6, 501, C.Brass, M.Metal))
	brass(box(folder, "LobbyBrass", -120.3, 120.3, 43, 44.2, 499.6, 501, C.Brass, M.Metal))
	for _, side in { -1, 1 } do
		tile(box(folder, "LobbyFoot", side * 113 - 6, side * 113 + 6, 0, 5, 501, 513, C.Black, nil, true), "HotelBlack")
		box(folder, "LobbyColumn", side * 113 - 5, side * 113 + 5, 0, 28, 502, 512, C.Stone, M.Plaster, true)
	end
	for i = -3, 3 do
		for j = 0, 3 do
			downlight(folder, i * 32, 28, 520 + j * 26, 15)
		end
	end
	-- three revolving doors, locked
	box(folder, "LobbyWall", -64, 64, 20, 28, 618, 638, C.Walnut, M.Wood, true)
	for _, x in { -42, 0, 42 } do
		brass(drum(folder, "LobbyBrass", x, 626, 18.4, 1.6, 31, C.Brass, M.Metal))
		brass(drum(folder, "LobbyBrass", x, 626, 0, 0.4, 31, C.Brass, M.Metal))
		drum(folder, "LobbyProp", x, 626, 0.4, 18, 1.2, C.Black, M.Metal)
		for i = 0, 1 do
			local wing = CF(x, 9.4, 626) * ANG(0, 0.5 + i * math.pi / 2, 0)
			part(folder, "LobbyGlass", V3(29, 18, 0.4), wing, C.Glass, nil, false, 0.55)
		end
		box(folder, "Block", x - 14, x + 14, 0, 20, 613, 639, C.Black, nil, true, 1)
		box(folder, "LobbyEye", x - 12, x + 12, 21, 21.6, 617.5, 618, C.Red, M.Neon)
	end
	for _, x in { -21, 21, -63, 63 } do
		box(folder, "LobbyWall", x - 5, x + 5, 0, 20, 620, 638, C.StoneDark, M.Plaster, true)
	end
	local closed = sign(folder, "LOCKED BY SGI", V3(34, 3.4, 0.2), CF(0, 24.6, 617.8), C.Red)
	closed.Transparency = 1
	for _, side in { -1, 1 } do
		sofa(folder, CF(side * 108, 0, 550) * (if side < 0 then EAST else WEST), 16, C.Leather)
		pot(folder, side * 82, 624, 15)
	end
	camera(folder, CF(104, 25, 604) * ANG(0, math.pi / 4, 0))
	lamp(folder, -50, 24, 560, 60, 1.3)
	lamp(folder, 50, 24, 560, 60, 1.3)
	-- the name of the house, seen from the pool
	local name = sign(folder, "SGI", V3(60, 13, 0.3), CF(0, 35.8, 499.4), C.Lamp)
	name.Transparency = 1
end

function AREAS.Reception(folder)
	-- wall behind the desk, back office behind it
	wall(folder, "x", 580, 120, 400, 0, 44, C.Stone, M.Plaster, { { 140, 12, 14 }, { 382, 12, 14 } })
	wall(folder, "z", 120, 580, 639, 0, 44, C.Stone, M.Plaster)
	wall(folder, "z", 400, 580, 639, 0, 44, C.Stone, M.Plaster)
	box(folder, "LobbyPanel", 176, 344, 0, 43.8, 577, 579, C.Walnut, M.Wood)
	for x = 176, 344, 14 do
		brass(box(folder, "LobbyBrass", x - 0.3, x + 0.3, 0, 43.8, 576.4, 577, C.Brass, M.Metal))
	end
	local name = sign(folder, "SGI HOTEL", V3(96, 14, 0.2), CF(260, 27, 576.1), C.Lamp)
	name.Transparency = 1
	-- desk
	box(folder, "LobbyDesk", 200, 320, 0, 5, 540, 549, C.Stone, M.Plaster, true)
	box(folder, "LobbyLine", 201, 319, 4.4, 4.7, 539.7, 540, C.Lamp, M.Neon)
	tile(box(folder, "LobbyDesk", 199, 321, 5, 5.6, 539, 550, C.Black, nil, true), "HotelBlack")
	for _, x in { 220, 260, 300 } do
		box(folder, "LobbyProp", x - 2, x + 2, 5.8, 8.6, 545, 545.4, C.Black)
		box(folder, "LobbyScreen", x - 1.8, x + 1.8, 6, 8.4, 545.4, 545.5, C.Screen, M.Neon)
	end
	for x = 220, 300, 16 do
		for _, z in { 512, 526 } do
			brass(drum(folder, "LobbyProp", x, z, 0, 3.6, 0.6, C.Brass, M.Metal))
		end
	end
	for _, z in { 512, 526 } do
		box(folder, "LobbyProp", 220, 300, 3, 3.3, z - 0.15, z + 0.15, C.Red:Lerp(C.Black, 0.6), M.Fabric)
	end
	totem(folder, 140, 486, NORTH)
	totem(folder, 380, 486, NORTH)
	seats(folder, 356, 545)
	pot(folder, 172, 566)
	pot(folder, 392, 470)
	camera(folder, CF(350, 40, 575))
	lamp(folder, 220, 30, 540, 60, 1.4)
	lamp(folder, 310, 30, 540, 60, 1.4)
	-- back office
	for _, x in { 190, 250, 310 } do
		box(folder, "LobbyProp", x - 8, x + 8, 0, 3.4, 612, 619, C.Walnut, M.Wood, true)
		box(folder, "LobbyProp", x - 2, x + 2, 3.8, 6.6, 615, 615.4, C.Black)
		box(folder, "LobbyProp", x - 1.5, x + 1.5, 0, 4.6, 622, 625, C.Leather, M.Fabric, true)
	end
	box(folder, "LobbyProp", 150, 350, 0, 12, 634, 638, C.Walnut, M.Wood, true)
	box(folder, "LobbyLine", 160, 360, 43.6, 44, 606, 610, C.Lamp, M.Neon)
	lamp(folder, 260, 30, 610, 60, 1)
end

-- Weapons today. The two closed stands are for tools and suits (Fluxy's plan: loadout, tools and suits in the lobby).
function AREAS.Equipment(folder)
	wall(folder, "x", 580, -400, -120, 0, 44, C.Stone, M.Plaster, { { -392, 12, 14 }, { -128, 12, 14 } })
	wall(folder, "z", -120, 580, 639, 0, 44, C.Stone, M.Plaster)
	wall(folder, "z", -400, 580, 639, 0, 44, C.Stone, M.Plaster)
	box(folder, "LobbyPanel", -322, -198, 0, 30, 577, 579, C.Black)
	box(folder, "LobbyVein", -322, -198, 30, 30.5, 576.8, 577.4, C.White, M.Neon)
	for _, x in { -322, -198 } do
		box(folder, "LobbyVein", x - 0.3, x + 0.3, 0, 30.5, 576.8, 577.4, C.White, M.Neon)
	end
	for _, stand in { { -275, "TOOLS" }, { -305, "SUITS" } } do
		put(folder, "Kiosk", CF(stand[1], 0, 562))
		box(folder, "LobbyProp", stand[1] - 4, stand[1] + 4, 0, 3, 560, 564, C.Black, nil, true, 1)
		box(folder, "LobbyGlass", stand[1] - 3, stand[1] + 3, 3, 7, 560.6, 563.4, C.Glass, nil, false, 0.6)
		sign(folder, stand[2] .. "\ncoming later", V3(9, 3, 0.4), CF(stand[1], 9, 567), rgb(170, 176, 184))
	end
	-- turnstiles and a scanner between the entrance and the stands
	for z = 468, 532, 16 do
		box(folder, "LobbyProp", -144, -132, 0, 4.4, z - 1.5, z + 1.5, C.StoneDark, nil, true)
		box(folder, "LobbyVein", -143, -133, 4.4, 4.6, z - 0.3, z + 0.3, C.White, M.Neon)
	end
	for _, z in { 540, 556 } do
		box(folder, "LobbyProp", -143, -133, 0, 17, z - 1, z + 1, C.Plaster, nil, true)
	end
	box(folder, "LobbyProp", -143, -133, 15, 17, 541, 555, C.Plaster)
	box(folder, "LobbyEye", -132.9, -132.7, 15.6, 16.2, 543, 553, C.Red, M.Neon)
	box(folder, "LobbyProp", -200, -166, 0, 3, 480, 488, C.Black, M.Metal, true)
	for i, x in { -195, -184, -173 } do
		local color = ({ C.Leather, C.Cloth, C.Walnut })[i]
		box(folder, "LobbyProp", x - 3, x + 3, 3, 7, 482, 486, color, M.Fabric)
	end
	seats(folder, -360, 512)
	pot(folder, -392, 470)
	camera(folder, CF(-168, 40, 575))
	lamp(folder, -220, 28, 555, 60, 1.6, C.White)
	lamp(folder, -300, 28, 555, 60, 1.6, C.White)
	-- security room: somebody is still watching
	box(folder, "LobbyPanel", -340, -180, 4, 32, 637, 639, C.Black)
	for i = 0, 4 do
		for row = 0, 1 do
			local x, y = -320 + i * 30, 7 + row * 12
			box(folder, "LobbyScreen", x - 12, x + 12, y, y + 10, 636.8, 637, C.Screen, M.Neon)
		end
	end
	box(folder, "LobbyProp", -320, -200, 0, 3.6, 616, 624, C.Walnut, M.Wood, true)
	for _, x in { -300, -260, -220 } do
		box(folder, "LobbyProp", x - 1.5, x + 1.5, 0, 4.6, 610, 613, C.Cloth, M.Fabric, true)
	end
	box(folder, "LobbyProp", -399, -394, 0, 12, 600, 636, C.StoneDark, M.Metal, true)
	lamp(folder, -260, 24, 622, 50, 1, C.Screen)
end

-- The strongest shape of the lobby: a stone core up to the ceiling with five lift doors. Only the middle one works.
function AREAS.LiftHall(folder)
	local front = -626
	box(folder, "LobbyCore", -640, front, 20, TOP - 0.3, -140, 140, C.StoneDark, M.Plaster, true)
	for _, p in { { -140, -114 }, { -94, -62 }, { -42, -10 }, { 10, 42 }, { 62, 94 }, { 114, 140 } } do
		box(folder, "LobbyCore", -640, front, 0, 20, p[1], p[2], C.StoneDark, M.Plaster, true)
	end
	for _, z in { -104, -52, 52, 104 } do
		box(folder, "LobbyProp", -638, -636, 0, 20, z - 10, z + 10, C.Brass:Lerp(C.Black, 0.55), M.Metal, true).Reflectance =
			0.1
		box(folder, "LobbyProp", -636, -635.8, 0, 20, z - 0.2, z + 0.2, C.Black)
		box(folder, "LobbyEye", front, front + 0.4, 21.4, 22, z - 8, z + 8, C.Red, M.Neon)
	end
	-- yellow frame: this is the way
	for _, side in { -1, 1 } do
		box(folder, "LobbyGoal", front, front + 0.6, 0, 21, side * 10.6 - 0.6, side * 10.6 + 0.6, C.Goal, M.Neon)
	end
	box(folder, "LobbyGoal", front, front + 0.6, 21, 22.2, -11.2, 11.2, C.Goal, M.Neon)
	-- roof of the hall on stone pillars
	box(folder, "LobbyCore", front, -460, LOW, LOW + 6, -180, 180, C.Walnut, M.Wood, true)
	brass(box(folder, "LobbyBrass", -460.6, -459.4, LOW - 0.4, LOW + 6.4, -180.4, 180.4, C.Brass, M.Metal))
	for _, z in { -172, -62, 62, 172 } do
		box(folder, "LobbyColumn", -472, -462, 0, LOW, z - 5, z + 5, C.Stone, M.Plaster, true)
		tile(box(folder, "LobbyFoot", -473, -461, 0, 4, z - 6, z + 6, C.Black, nil, true), "HotelBlack")
	end
	for _, z in { -156, -104, -52, 0, 52, 104, 156 } do
		box(folder, "LobbyLine", -616, -480, LOW - 0.3, LOW, z - 1.6, z + 1.6, C.Lamp, M.Neon)
	end
	for _, z in { -181, 181 } do
		box(folder, "LobbyWall", -639, -560, 0, LOW + 6, z - 1, z + 1, C.Stone, M.Plaster, true)
	end
	for _, z in { -110, 110 } do
		sofa(folder, CF(-500, 0, z) * WEST, 20, C.Leather)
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
	sign(folder, "LIFT TO FLOOR 1", V3(96, 10, 0.4), CF(-459, LOW + 3, 0) * EAST, C.Goal).Color = C.Black
	-- above the roof: SGI's eye over the whole hall
	for _, z in { -70, 70 } do
		box(folder, "LobbyVein", front, front + 0.5, 62, TOP - 4, z - 0.8, z + 0.8, C.White, M.Neon)
	end
	local eye = CF(front, 112, 0) * ANG(0, 0, -math.pi / 2)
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
	if Kit.hasModels then
		Kit.place(folder, CF(-440, 0, 260), 76, 46)
	end
	-- bar in the south-east
	box(folder, "LobbyDesk", 592, 600, 0, 5.4, 410, 570, C.Walnut, M.Wood, true)
	tile(box(folder, "LobbyDesk", 590, 602, 5.4, 6, 408, 572, C.Black, nil, true), "HotelBlack")
	box(folder, "LobbyLine", 591.7, 592, 4.6, 5, 410, 570, C.Lamp, M.Neon)
	box(folder, "LobbyPanel", 634, 639, 0, 36, 400, 580, C.Walnut, M.Wood, true)
	for _, y in { 10, 17, 24 } do
		box(folder, "LobbyBrass", 629, 634, y, y + 0.6, 410, 570, C.Brass, M.Metal)
		box(folder, "LobbyLine", 633.6, 634, y + 1, y + 1.4, 410, 570, C.Lamp, M.Neon)
	end
	for z = 420, 560, 14 do
		drum(folder, "LobbyProp", 584, z, 3.4, 0.8, 3, C.Leather, M.Fabric, true)
		drum(folder, "LobbyProp", 584, z, 0, 3.4, 0.6, C.Brass, M.Metal)
	end
	seats(folder, 456, 580, math.pi / 2)
	seats(folder, 452, 440)
	seats(folder, 546, 610)
	pot(folder, 612, 600)
	pot(folder, 612, 386)
	camera(folder, CF(628, 40, 402) * WEST)
	lamp(folder, 600, 30, 450, 60, 1.3)
	lamp(folder, 600, 30, 530, 60, 1.3)
end

function AREAS.Restaurant(folder)
	for i, z in { -150, -95, 5, 60, 150, 205 } do
		dining(folder, 482, z)
		dining(folder, 560, z + (if i % 2 == 0 then -8 else 8))
	end
	for z = -160, 200, 45 do
		box(folder, "LobbyProp", 628, 638, 0, 2.4, z - 18, z + 18, C.Leather, M.Fabric, true)
		box(folder, "LobbyProp", 636, 638.5, 2.4, 5.6, z - 18, z + 18, C.Leather, M.Fabric)
		box(folder, "LobbyProp", 616, 623, 2.6, 3.2, z - 10, z + 10, C.Walnut, M.Wood, true)
	end
	-- wooden slats over the tables at the pool, low walls towards the promenade
	for z = -172, 212, 16 do
		box(folder, "LobbySlat", 442, 519, 26, 28, z - 0.8, z + 0.8, C.Walnut, M.Wood)
	end
	for _, x in { 444, 516 } do
		box(folder, "LobbySlat", x - 1, x + 1, 24, 26, -176, 216, C.Walnut, M.Wood)
	end
	for _, z in { -174, -44, 86, 214 } do
		box(folder, "LobbyColumn", 442, 446, 0, 24, z - 2, z + 2, C.Walnut, M.Wood, true)
	end
	for _, s in { { -174, -120 }, { -84, -44 }, { 44, 86 }, { 126, 214 } } do
		box(folder, "LobbyWall", 441, 444, 0, 3.4, s[1], s[2], C.Stone, M.Plaster, true)
		brass(box(folder, "LobbyBrass", 440.6, 444.4, 3.4, 3.8, s[1], s[2], C.Brass, M.Metal))
	end
	screens(folder, 612, 226, 320)
	pot(folder, 612, -188)
	pot(folder, 456, 232)
	camera(folder, CF(628, 40, 40) * WEST)
	lamp(folder, 580, 32, -110, 60, 1.1)
	lamp(folder, 580, 32, 30, 60, 1.1)
	lamp(folder, 580, 32, 160, 60, 1.1)
end

-- Five closed fronts and one open shop under a low roof.
function AREAS.Shops(folder)
	box(folder, "LobbyCore", -200, 360, LOW, LOW + 6, -639, -480, C.Plaster, M.Plaster, true)
	box(folder, "LobbyPanel", -201, 361, LOW - 1, LOW + 7, -481, -479, C.Walnut, M.Wood)
	brass(box(folder, "LobbyBrass", -201.4, 361.4, LOW - 1.8, LOW - 1, -481.4, -478.6, C.Brass, M.Metal))
	for _, x in { -194, -80, 30, 140, 250, 354 } do
		box(folder, "LobbyColumn", x - 5, x + 5, 0, LOW, -492, -482, C.Stone, M.Plaster, true)
	end
	for x = -168, 344, 32 do
		downlight(folder, x, LOW, -512, 10)
	end
	for i = 0, 4 do
		local x1, x2 = -80 + i * 88, 8 + i * 88
		box(folder, "LobbyWall", x1, x2, 21, LOW, -541, -538, C.Walnut, M.Wood, true)
		box(folder, "LobbyWall", x1, x2, 0, 2.4, -541, -538, C.StoneDark, M.Plaster, true)
		box(folder, "LobbyGlass", x1 + 4, x2 - 4, 2.4, 21, -539.8, -539.4, C.Glass, nil, true, 0.6)
		box(folder, "LobbyPanel", x1, x2, 0, LOW, -563, -561, C.StoneDark)
		box(folder, "LobbyLine", x1 + 8, x2 - 8, LOW - 0.6, LOW, -552, -550, C.Lamp, M.Neon)
		sign(folder, "CLOSED", V3(20, 4, 0.2), CF((x1 + x2) / 2, 25.4, -537.8) * SOUTH, C.Lamp).Transparency = 1
		for k = -1, 1 do
			local x, high = (x1 + x2) / 2 + k * 22, 5 + (i + k) % 3 * 2
			box(folder, "LobbyProp", x - 4, x + 4, 2.4, high, -556, -548, C.Plaster)
			local color = ({ C.Leather, C.Cloth, C.Brass })[(i + k) % 3 + 1]
			box(folder, "LobbyProp", x - 1.6, x + 1.6, high, high + 5, -553.6, -550.4, color, M.Fabric)
		end
	end
	for i = 0, 5 do
		local x = -80 + i * 88
		box(folder, "LobbyWall", x - 4, x + 4, 0, LOW, -542, -537, C.Stone, M.Plaster, true)
	end
	box(folder, "LobbyWall", 358, 360, 0, LOW, -639, -541, C.Stone, M.Plaster, true)
	-- the open one
	wall(folder, "x", -540, -200, -84, 0, LOW, C.Stone, M.Plaster, { { -140, 24, 18 } })
	wall(folder, "z", -199, -639, -541, 0, LOW, C.Stone, M.Plaster, { { -590, 14, 16 } })
	wall(folder, "z", -81, -639, -542, 0, LOW, C.Stone, M.Plaster)
	for _, x in { -170, -140, -110 } do
		box(folder, "LobbyProp", x - 3, x + 3, 0, 8, -606, -570, C.Walnut, M.Wood, true)
		box(folder, "LobbyLine", x - 3.1, x + 3.1, 5, 5.3, -606, -570, C.Lamp, M.Neon)
	end
	box(folder, "LobbyDesk", -190, -160, 0, 4.6, -632, -625, C.Walnut, M.Wood, true)
	box(folder, "LobbyLine", -180, -100, LOW - 0.3, LOW, -590, -586, C.Lamp, M.Neon)
	camera(folder, CF(-88, 26, -548) * ANG(0, math.pi / 4, 0))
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
	box(folder, "LobbyCore", 438, 639, 40, 44, -639, -438, C.Plaster, M.Plaster, true)
	brass(box(folder, "LobbyBrass", 437.4, 638, 39.4, 40.2, -438.6, -437.4, C.Brass, M.Metal))
	brass(box(folder, "LobbyBrass", 437.4, 438.6, 39.4, 40.2, -638, -438, C.Brass, M.Metal))
	-- glass between stone piers, one wide door on each side
	for _, z in { -634, -586, -494, -443 } do
		box(folder, "LobbyColumn", 439, 447, 0, 40, z - 4, z + 4, C.Stone, M.Plaster, true)
	end
	for _, x in { 494, 586, 634 } do
		box(folder, "LobbyColumn", x - 4, x + 4, 0, 40, -447, -439, C.Stone, M.Plaster, true)
	end
	for _, z in { { -630, -590 }, { -490, -447 } } do
		box(folder, "LobbyGlass", 442.6, 443, 0, 40, z[1], z[2], C.Glass, nil, true, 0.6)
	end
	for _, x in { { 447, 490 }, { 590, 630 } } do
		box(folder, "LobbyGlass", x[1], x[2], 0, 40, -443, -442.6, C.Glass, nil, true, 0.6)
	end
	box(folder, "LobbyPanel", 440, 446, 24, 40, -582, -498, C.Walnut, M.Wood)
	box(folder, "LobbyPanel", 498, 582, 24, 40, -446, -440, C.Walnut, M.Wood)
	sign(folder, "SGI ROBOTICS", V3(60, 9, 0.2), CF(540, 32, -439.8) * SOUTH, C.White).Transparency = 1
	sign(folder, "SGI ROBOTICS", V3(60, 9, 0.2), CF(439.8, 32, -540) * WEST, C.White).Transparency = 1
	for _, robot in { { "Trimmer", 496, -596, 2.6 }, { "Mower", 548, -546, 2.4 }, { "Sprayer", 600, -496, 2.3 } } do
		local x, z = robot[2], robot[3]
		drum(folder, "LobbyProp", x, z, 0, 2.6, 26, C.Black, nil, true)
		drum(folder, "LobbyVein", x, z, 2.6, 0.2, 22, C.White, M.Neon)
		drum(folder, "LobbyProp", x, z, 2.8, 0.2, 20, C.Plaster, nil, true)
		local groups = put(folder, robot[1], CF(x, 3, z) * ANG(0, -math.pi / 4, 0) * SOUTH, robot[4])
		if groups.Eye then
			groups.Eye.Color, groups.Eye.Material = C.Black, M.SmoothPlastic -- asleep
		end
	end
	for _, z in { -600, -540, -480 } do
		box(folder, "LobbyLine", 460, 624, 39.6, 40, z - 1.4, z + 1.4, C.White, M.Neon)
	end
	box(folder, "LobbyPanel", 560, 636, 4, 30, -638, -636.6, C.Black)
	box(folder, "LobbyScreen", 563, 633, 6, 28, -636.6, -636.4, C.Screen, M.Neon)
	camera(folder, CF(630, 36, -630) * ANG(0, -math.pi * 0.75, 0))
	lamp(folder, 510, 30, -590, 60, 1.5, C.White)
	lamp(folder, 590, 30, -500, 60, 1.5, C.White)
end

-- Behind the pretty front: concrete, pipes, laundry and SGI's servers. A shortcut from the lift to the shops.
function AREAS.Staff(folder)
	local high = LOW
	box(folder, "LobbyCore", -639, -459, high, high + 4, -561, -299, C.Concrete, M.Concrete, true)
	box(folder, "LobbyFloor", -639, -461, 0, 0.3, -559, -301, C.Concrete, M.Concrete)
	wall(folder, "x", -300, -639, -460, 0, high, C.Stone, M.Plaster, { { -550, 16, 16 } })
	wall(folder, "x", -560, -639, -460, 0, high, C.Stone, M.Plaster)
	wall(folder, "z", -460, -560, -300, 0, high, C.Stone, M.Plaster, { { -515, 16, 16 } })
	-- laundry in the west, servers in the east, a 40 wide corridor between them
	wall(folder, "z", -570, -560, -301, 0, high, C.Concrete, M.Concrete, { { -500, 14, 14 }, { -370, 14, 14 } })
	wall(folder, "x", -470, -530, -461, 0, high, C.Concrete, M.Concrete)
	wall(folder, "z", -530, -470, -301, 0, high, C.Concrete, M.Concrete, { { -400, 14, 14 } })
	sign(folder, "STAFF ONLY", V3(16, 3, 0.2), CF(-550, 20, -298.6) * SOUTH, C.Lamp)
	sign(folder, "STAFF ONLY", V3(16, 3, 0.2), CF(-458.6, 20, -515) * EAST, C.Lamp)
	for i = 0, 3 do
		local x = -562 + i * 3.4
		local pipe = part(folder, "LobbyProp", V3(258, 2.2, 2.2), CF(x, 26.4, -430) * EAST, C.StoneDark, M.Metal)
		pipe.Shape = Enum.PartType.Cylinder
	end
	for _, z in { -340, -430, -520 } do
		box(folder, "LobbyLine", -548, -540, high - 0.4, high, z - 14, z + 14, C.White, M.Neon)
	end
	for i = 0, 4 do
		local z = -450 + i * 34
		box(folder, "LobbyProp", -484, -470, 0, 16, z - 8, z + 8, C.Black, M.Metal, true)
		for k = 0, 3 do
			local color = if (i + k) % 5 == 2 then C.Red else C.White
			box(folder, "LobbyVein", -484.2, -484, 3 + k * 3.4, 3.3 + k * 3.4, z - 6, z + 6, color, M.Neon)
		end
	end
	for i = 0, 4 do
		local z = -540 + i * 44
		box(folder, "LobbyProp", -638, -630, 0, 8, z - 5, z + 5, C.Plaster, nil, true)
		disc(folder, CF(-630, 4.4, z) * ANG(0, 0, -math.pi / 2), 6, 0.3, C.Black)
	end
	for _, z in { -470, -430, -340 } do
		box(folder, "LobbyProp", -600, -590, 1, 6, z - 4, z + 4, C.Rug, M.Fabric, true)
	end
	camera(folder, CF(-552, 27, -552) * SOUTH)
	lamp(folder, -550, 22, -340, 60, 2, C.White)
	lamp(folder, -550, 22, -500, 60, 2, C.White)
	lamp(folder, -500, 22, -385, 60, 2, C.White)
	lamp(folder, -604, 22, -440, 60, 1.8)
end

-- Benches and small trees along the promenade.
function AREAS.Promenade(folder)
	for _, spot in
		{
			{ -60, 430 },
			{ 60, 430 },
			{ -60, -420 },
			{ 60, -420 },
			{ -420, -60 },
			{ -420, 60 },
			{ 412, -60 },
			{ 412, 60 },
		}
	do
		pot(folder, spot[1], spot[2], 18)
	end
	for _, side in { -1, 1 } do
		planter(folder, side * 215, 420, 0)
		planter(folder, side * 316, 316, side * math.pi / 4)
		planter(folder, side * 316, -316, -side * math.pi / 4)
		planter(folder, side * 215, -424, 0)
	end
	seats(folder, -330, -450)
	seats(folder, 400, -330, math.pi / 2)
end

---------------------------------------------------------------- putting it together

-- These throw a shadow, the same names stand in Hall.shadows().
local SHADOW = { LobbyWall = true, LobbyColumn = true, LobbyCore = true, LobbyDeck = true, LobbyHead = true }

local function finish(folder)
	for _, p in folder:GetDescendants() do
		if p:IsA("BasePart") and SHADOW[p.Name] then
			p.CastShadow = true
		end
		if p:IsA("MeshPart") then
			-- the kit models are never solid, a box keeps their collision data small (works only in Studio)
			pcall(function()
				p.CollisionFidelity = Enum.CollisionFidelity.Box
			end)
		end
	end
	return #folder:GetDescendants()
end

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
