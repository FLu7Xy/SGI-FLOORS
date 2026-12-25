--!nocheck
-- Building blocks and furniture of the hotel. BuildLobby (ground floor) and BuildRooms (floors 1-3) build with them.
--   local K = HotelKit.at(frame, scale)
-- `frame` = where the coordinates start, on the floor. `scale` moves things closer together: the lobby was drawn for
-- 1280 studs and stands on 1088 now. Rooms and walls shrink with it, furniture keeps its size.
-- Everything players bump into is a plain block.

local Tools = game:GetService("ServerStorage").Tools
local Hall = require(Tools.BuildHall:Clone()).tools
local part, disc, tile, put = Hall.part, Hall.disc, Hall.tile, Hall.put

local SOFT = 0.35 -- all room lamps. At 1 pale walls are pure white
local HotelKit = {}

local TOP = 188 -- ceiling, same as BuildMap
local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local rgb, M = Color3.fromRGB, Enum.Material
local SOUTH, EAST, WEST = ANG(0, math.pi, 0), ANG(0, -math.pi / 2, 0), ANG(0, math.pi / 2, 0)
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
HotelKit.C, HotelKit.Hall = C, Hall

-- These throw a shadow, the same names stand in Hall.shadows().
local SHADOW = { HotelWall = true, HotelColumn = true, HotelCore = true, HotelDeck = true, HotelHead = true }

-- Run on every finished folder. Returns how much is in it.
function HotelKit.finish(folder)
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

function HotelKit.brass(p)
	p.Reflectance = 0.2
	return p
end
local brass = HotelKit.brass

function HotelKit.at(base, S)
	local K = {}

	-- Place on the plan.
	local function at(x, y, z)
		return base * CF(x * S, y, z * S)
	end
	K.at = at

	-- Block from corner to corner.
	local function box(parent, name, x1, x2, y1, y2, z1, z2, color, material, solid, see)
		local size = V3((x2 - x1) * S, y2 - y1, (z2 - z1) * S)
		local middle = at((x1 + x2) / 2, (y1 + y2) / 2, (z1 + z2) / 2)
		return part(parent, name, size, middle, color, material, solid, see)
	end
	K.box = box

	-- Upright round block.
	local function drum(parent, name, x, z, y, high, wide, color, material, solid)
		local frame = at(x, y + high / 2, z) * ANG(0, 0, math.pi / 2)
		local p = part(parent, name, V3(high, wide, wide), frame, color, material, solid)
		p.Shape = Enum.PartType.Cylinder
		return p
	end
	K.drum = drum

	-- Judge it with the camera really standing in the room: Studio only draws the lights near its own camera.
	function K.lamp(parent, x, y, z, range, brightness, color)
		local p = part(parent, "HotelLight", V3(1, 1, 1), at(x, y, z), C.Lamp, nil, false, 1)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = color or C.Lamp, range, brightness * SOFT
		l.Parent = p
	end

	-- Round lamp in a ceiling, seen from below. `y` = underside of the ceiling.
	function K.downlight(parent, x, y, z, wide)
		local p = disc(parent, at(x, y, z) * ANG(math.pi, 0, 0), wide, 0.2, C.Lamp, M.Neon)
		if p then
			p.Name = "HotelLamp"
		end
	end

	-- Wall along "x" or "z" at the line `line`, from a to b. doors = { { middle, wide, high } } in rising order.
	function K.wall(parent, axis, line, a, b, y1, y2, color, material, doors)
		local function block(name, from, to, low, high, thick, paint, stuff)
			if to - from < 0.05 or high - low < 0.05 then
				return nil
			end
			if axis == "x" then
				return box(parent, name, from, to, low, high, line - thick, line + thick, paint, stuff, true)
			end
			return box(parent, name, line - thick, line + thick, low, high, from, to, paint, stuff, true)
		end
		local from = a
		for _, door in doors or {} do
			local left, right, high = door[1] - door[2] / 2, door[1] + door[2] / 2, door[3]
			block("HotelWall", from, left, y1, y2, 1, color, material)
			block("HotelWall", left, right, high, y2, 1, color, material)
			brass(block("HotelFrame", left - 0.5, left + 0.1, y1, high + 0.5, 1.4, C.Brass, M.Metal))
			brass(block("HotelFrame", right - 0.1, right + 0.5, y1, high + 0.5, 1.4, C.Brass, M.Metal))
			brass(block("HotelFrame", left, right, high - 0.1, high + 0.5, 1.3, C.Brass, M.Metal))
			from = right
		end
		block("HotelWall", from, b, y1, y2, 1, color, material)
	end

	-- Glass rail between two points: { x, y, z } on the plan.
	function K.rail(parent, a, b)
		local from, to = at(a[1], a[2], a[3]).Position, at(b[1], b[2], b[3]).Position
		local long = (to - from).Magnitude
		local frame = CFrame.lookAt((from + to) / 2, to)
		part(parent, "HotelRail", V3(0.4, 3.4, long), frame * CF(0, 1.8, 0), C.Glass, nil, true, 0.6)
		brass(part(parent, "HotelBrass", V3(0.9, 0.5, long), frame * CF(0, 3.7, 0), C.Brass, M.Metal, false))
	end

	-- Tall stone column with a stepped head, from the floor to the ceiling.
	function K.column(parent, x, z)
		local function ring(name, wide, y1, y2, color, material, solid)
			return part(parent, name, V3(wide, y2 - y1, wide), at(x, (y1 + y2) / 2, z), color, material, solid)
		end
		ring("HotelColumn", 18, 0, TOP, C.Stone, M.Plaster, true)
		tile(ring("HotelFoot", 24, 0, 5, C.Black, nil, true), "HotelBlack")
		brass(ring("HotelBrass", 19, 5, 6.2, C.Brass, M.Metal, false))
		ring("HotelHead", 24, TOP - 22, TOP - 15, C.Stone, M.Plaster, false)
		ring("HotelHead", 32, TOP - 15, TOP - 8, C.Stone, M.Plaster, false)
		ring("HotelHead", 42, TOP - 8, TOP - 0.2, C.Stone, M.Plaster, false)
		brass(ring("HotelBrass", 19, TOP - 23.4, TOP - 22, C.Brass, M.Metal, false))
	end

	-- Small stone column with a marble foot, for low roofs.
	function K.post(parent, x, z, high, wide)
		part(parent, "HotelColumn", V3(wide, high, wide), at(x, high / 2, z), C.Stone, M.Plaster, true)
		tile(part(parent, "HotelFoot", V3(wide + 2, 3, wide + 2), at(x, 1.5, z), C.Black, nil, true), "HotelBlack")
	end

	------------------------------------------------------------ furniture, right size but simple

	-- Seat, back and two arms. `frame` = a place from K.at, the front is its -Z.
	local function sofa(parent, frame, long, color)
		part(parent, "HotelProp", V3(long, 2, 4.6), frame * CF(0, 1.2, 0), color, M.Fabric, true)
		part(parent, "HotelProp", V3(long, 2.6, 1.2), frame * CF(0, 3.2, 2), color, M.Fabric, true)
		for _, side in { -1, 1 } do
			local arm = frame * CF(side * (long / 2 + 0.5), 1.7, 0)
			part(parent, "HotelProp", V3(1.1, 3, 4.7), arm, C.Walnut, M.Wood, false)
		end
	end
	K.sofa = sofa

	function K.seats(parent, x, z, turn)
		local frame = at(x, 0, z) * ANG(0, turn or 0, 0)
		part(parent, "HotelRug", V3(40, 0.24, 28), frame * CF(0, 0.04, 0), C.Rug, M.Fabric, false)
		sofa(parent, frame * CF(0, 0, 9.5), 15, C.Cloth)
		sofa(parent, frame * CF(0, 0, -9.5) * SOUTH, 15, C.Cloth)
		sofa(parent, frame * CF(14.5, 0, 0) * WEST, 5, C.Leather)
		sofa(parent, frame * CF(-14.5, 0, 0) * EAST, 5, C.Leather)
		part(parent, "HotelProp", V3(11, 1.6, 5), frame * CF(0, 0.9, 0), C.Walnut, M.Wood, true)
	end

	function K.dining(parent, x, z)
		drum(parent, "HotelProp", x, z, 3, 0.5, 9, C.Walnut, M.Wood, true)
		drum(parent, "HotelProp", x, z, 0, 3, 1.6, C.Brass, M.Metal, false)
		for i = 0, 3 do
			local seat = at(x, 0, z) * ANG(0, (i + 0.5) * math.pi / 2, 0) * CF(0, 0, 6.4)
			part(parent, "HotelProp", V3(2.8, 2, 2.6), seat * CF(0, 1, 0), C.Leather, M.Fabric, true)
			part(parent, "HotelProp", V3(2.8, 2.6, 0.5), seat * CF(0, 3.3, 1.2), C.Leather, M.Fabric, false)
		end
	end

	-- Small tree in a stone pot.
	function K.pot(parent, x, z, tall)
		drum(parent, "HotelPot", x, z, 0, 4.6, 8.4, C.StoneDark, M.Plaster, true)
		drum(parent, "HotelPot", x, z, 4.6, 0.2, 7.4, C.Black, M.Slate, false)
		put(parent, "TreeA", at(x, 4.4, z) * ANG(0, x + z, 0), (tall or 16) / 18.9)
	end

	-- Long stone planter with three small trees and a seat along both sides. Breaks up the open floor.
	function K.planter(parent, x, z, turn)
		local frame = at(x, 0, z) * ANG(0, turn, 0)
		part(parent, "HotelWall", V3(56, 3.6, 9), frame * CF(0, 1.8, 0), C.Stone, M.Plaster, true)
		brass(part(parent, "HotelBrass", V3(56.6, 0.4, 9.6), frame * CF(0, 3.7, 0), C.Brass, M.Metal))
		part(parent, "HotelPot", V3(53, 0.3, 7), frame * CF(0, 3.9, 0), C.Black, M.Slate)
		for _, side in { -1, 1 } do
			part(parent, "HotelProp", V3(52, 1.8, 4), frame * CF(0, 1, side * 6.6), C.Walnut, M.Wood, true)
		end
		for i = -1, 1 do
			put(parent, "TreeA", frame * CF(i * 18, 3.8, 0) * ANG(0, i * 2 + x, 0), 0.95)
		end
	end

	-- Walnut screens in a row along z, half as high as a room: they close a place off without closing it in.
	function K.screens(parent, x, z1, z2)
		for z = z1, z2 - 20, 28 do
			box(parent, "HotelWall", x - 0.6, x + 0.6, 0.6, 13, z, z + 20, C.Walnut, M.Wood, true)
			brass(box(parent, "HotelBrass", x - 0.8, x + 0.8, 0, 0.6, z - 0.4, z + 20.4, C.Brass, M.Metal))
			brass(box(parent, "HotelBrass", x - 0.8, x + 0.8, 13, 13.5, z - 0.4, z + 20.4, C.Brass, M.Metal))
		end
	end

	-- Upright information screen.
	function K.totem(parent, x, z, turn)
		local frame = at(x, 0, z) * turn
		part(parent, "HotelProp", V3(5.4, 12, 1), frame * CF(0, 6, 0), C.Black, nil, true)
		part(parent, "HotelScreen", V3(4.6, 9, 0.1), frame * CF(0, 6.8, -0.55), C.Screen, M.Neon)
	end

	-- SGI's camera. `frame` = a place from K.at, the front is its -Z.
	function K.camera(parent, frame)
		part(parent, "HotelProp", V3(1.6, 1.6, 3), frame, C.Plaster)
		part(parent, "HotelEye", V3(0.8, 0.8, 0.2), frame * CF(0, 0, -1.6), C.Red, M.Neon)
	end

	return K
end

return HotelKit
