--!nocheck
-- SGI's tech room with the fuse machine, one behind every station court. Fluxy's idea from 2026-12-25: a chunky sci-fi
-- machine like a battery, with neon lines and glass tubes that show the energy inside as a liquid.
-- BuildRooms calls TechRoom.build(folder, K, number) with K = HotelKit.at(station): the station is at 0, 0 and -Z leads
-- away from the pool. Room: x -44 to 44, z -79 to -35, 30 high. Ways out: the big front door and one door on each side.
-- Moving looks: parts with the attribute Role, played by MachineController from the state on the Charger marker.
--   Liquid (Full = height in studs)   Power (lit while there is power)   Alarm, AlarmLight (red while SGI is angry), RoomLight (dims)
--   Bubbles, CoreLight, Screen
-- Yellow = your goal: the energy. Red = SGI. White = SGI's normal light.

local Tools = game:GetService("ServerStorage").Tools
local HotelKit = require(Tools.HotelKit:Clone())
local sign = require(Tools.BuildMap:Clone()).sign
local C, Hall = HotelKit.C, HotelKit.Hall

local TechRoom = {}

TechRoom.WIDE, TechRoom.BACK, TechRoom.FRONT, TechRoom.HIGH = 44, -79, -35, 30
TechRoom.TOP = 33 -- top of the roof
TechRoom.MACHINE = -70 -- z of the middle of the machine. The fuse stands 4.8 in front of it, 3.9 high (BuildMap)

local V3, ANG = Vector3.new, CFrame.Angles
local rgb, M = Color3.fromRGB, Enum.Material
local SOUTH = ANG(0, math.pi, 0)
-- Bluer than they should look: the evening light pulls every grey towards yellow.
local T = {
	Wall = rgb(104, 118, 146),
	Dark = rgb(46, 54, 74),
	Steel = rgb(152, 168, 200),
	Black = rgb(20, 24, 34),
	Floor = rgb(70, 80, 102),
}
local SHOWN = 0.6 -- how full the tubes are in edit mode, the game sets its own level

local function role(p, name)
	p:SetAttribute("Role", name)
	return p
end

local function metal(p)
	p.Reflectance = 0.1
	return p
end

-- Glass tube with liquid energy between two steel caps, standing on y0. `full` = how high the liquid can get.
local function tube(folder, K, x, z, y0, full, wide, rings)
	local drum = K.drum
	metal(drum(folder, "TechSteel", x, z, y0, 1.6, wide + 1.8, T.Steel, M.Metal, true))
	drum(folder, "TechProp", x, z, y0 + 1.6, 0.5, wide + 0.9, T.Black, nil, false)
	drum(folder, "TechGlass", x, z, y0 + 2.1, full + 0.4, wide, C.Glass, M.Glass, true).Transparency = 0.72
	local liquid = role(drum(folder, "Liquid", x, z, y0 + 2.2, full * SHOWN, wide * 0.8, C.Goal, M.Neon), "Liquid")
	liquid:SetAttribute("Full", full)
	local top = y0 + 2.5 + full
	drum(folder, "TechProp", x, z, top, 0.5, wide + 0.9, T.Black, nil, false)
	metal(drum(folder, "TechSteel", x, z, top + 0.5, 1.6, wide + 1.8, T.Steel, M.Metal, true))
	for i = 1, rings do
		metal(drum(folder, "TechSteel", x, z, y0 + 2 + full * i / (rings + 1), 0.4, wide + 0.4, T.Steel, M.Metal))
	end
	return liquid
end

-- Lying tube along x with light inside.
local function pipe(folder, K, x1, x2, y, z, wide, color, lit)
	local p = Hall.part(
		folder,
		if lit then "TechPower" else "TechProp",
		V3(math.abs(x2 - x1), wide, wide),
		K.at((x1 + x2) / 2, y, z),
		color,
		if lit then M.Neon else M.Metal
	)
	p.Shape = Enum.PartType.Cylinder
	return p
end

---------------------------------------------------------------- the fuse machine. Front = +Z, back to the wall

function TechRoom.machine(folder, K, number)
	local box, at = K.box, K.at
	-- foot with four sloped feet
	box(folder, "TechProp", -10.5, 10.5, 0.1, 1.5, -6, 6, T.Dark, M.Metal, true)
	for _, side in { -1, 1 } do
		local foot = Instance.new("WedgePart")
		foot.Name, foot.Anchored, foot.Size = "TechProp", true, V3(5.4, 3.2, 4)
		foot.CFrame = at(side * 7.6, 1.7, 8) * SOUTH
		foot.Color, foot.Material, foot.CastShadow = T.Steel, M.Metal, false
		foot.CanTouch = false
		foot.Parent = folder
		box(folder, "TechLine", side * 7.6 - 1.7, side * 7.6 + 1.7, 0.6, 1, 9.95, 10.05, C.White, M.Neon)
		-- vents on the slope
		for i = 0, 3 do
			local slope = at(side * 7.6, 1.7, 8) * SOUTH * ANG(-math.atan2(3.2, 4), 0, 0)
			Hall.part(folder, "TechProp", V3(3.6, 0.12, 0.42), slope * CFrame.new(0, 0, -0.6 + i * 0.75), T.Black)
		end
	end
	-- body and the two shoulders
	box(folder, "TechProp", -9, 9, 1.5, 13.6, -6, -2.6, T.Dark, M.Metal, true)
	for _, side in { -1, 1 } do
		local x1, x2 = math.min(side * 5.6, side * 10), math.max(side * 5.6, side * 10)
		metal(box(folder, "TechSteel", x1, x2, 1.5, 14.4, -5.6, 2.4, T.Steel, M.Metal, true))
		-- energy line in a black groove: a thin battery gauge
		local x = side * 7.8
		box(folder, "TechProp", x - 0.95, x + 0.95, 2.4, 13.6, 2.4, 2.5, T.Black)
		local gauge = role(
			box(folder, "Liquid", x - 0.55, x + 0.55, 2.8, 2.8 + 10.4 * SHOWN, 2.46, 2.62, C.Goal, M.Neon),
			"Liquid"
		)
		gauge:SetAttribute("Full", 10.4)
		-- vents on the outside
		for i = 0, 3 do
			local y = 4 + i * 1.5
			box(folder, "TechProp", side * 10.05 - 0.1, side * 10.05 + 0.1, y, y + 0.7, -3.6, 0.6, T.Black)
		end
		box(folder, "TechLine", side * 10.05 - 0.12, side * 10.05 + 0.12, 11, 13.4, -3.6, -2.6, C.White, M.Neon)
	end
	-- hood with the screen on it, light bars under it and two cables on top
	box(folder, "TechProp", -11, 11, 14.4, 18, -6, 3.6, T.Dark, M.Metal, true)
	metal(box(folder, "TechSteel", -11.4, 11.4, 18, 18.6, -6, 4, T.Steel, M.Metal))
	for _, x in { -9.2, 9.2 } do
		role(box(folder, "TechLine", x - 0.9, x + 0.9, 15, 17.4, 3.58, 3.7, C.White, M.Neon), "Alarm")
	end
	for i = -1, 1 do
		box(folder, "TechLine", i * 3.4 - 1.2, i * 3.4 + 1.2, 14.25, 14.4, 2, 2.6, C.White, M.Neon)
	end
	for i = 0, 1 do
		pipe(folder, K, -7, 7, 19.4, -3.4 + i * 2.4, 1.1, T.Black)
		pipe(folder, K, -1.6, 1.6, 19.4, -3.4 + i * 2.4, 1.25, C.White, true)
	end
	local screen = sign(folder, "FUSE MACHINE " .. number, V3(15.4, 2.7, 0.3), at(0, 16.2, 3.7) * SOUTH, C.Goal)
	screen.Name, screen.CanCollide, screen.CanQuery, screen.CastShadow = "TechScreen", false, false, false
	role(screen, "Screen")
	-- the big battery in the middle
	local liquid = tube(folder, K, 0, -0.2, 1.5, 8.2, 5.8, 2)
	if Hall.hasModels then
		local bubbles = Instance.new("ParticleEmitter")
		bubbles.Color = ColorSequence.new(rgb(255, 244, 190))
		bubbles.Size = NumberSequence.new(0.35, 0.1)
		bubbles.Lifetime = NumberRange.new(1, 1.6)
		bubbles.Speed = NumberRange.new(3, 5)
		bubbles.SpreadAngle = Vector2.new(12, 12)
		bubbles.LightEmission, bubbles.Rate = 1, 0
		bubbles.EmissionDirection = Enum.NormalId.Right -- up: the tube is a lying cylinder stood on its end
		role(bubbles, "Bubbles")
		bubbles.Parent = liquid
	end
	local core = Instance.new("PointLight")
	core.Color, core.Range, core.Brightness = C.Goal, 30, 0.6
	role(core, "CoreLight")
	core.Parent = Hall.part(folder, "HotelLight", V3(1, 1, 1), at(0, 8, 4), C.Goal, nil, false, 1)
	-- shelf where the fuse comes out, with a hazard stripe
	metal(box(folder, "TechSteel", -2.8, 2.8, 1.5, 3, 3, 6.2, T.Steel, M.Metal, true))
	K.drum(folder, "TechProp", 0, 4.8, 3, 0.35, 2.6, T.Black)
	role(K.drum(folder, "TechPower", 0, 4.8, 3.3, 0.12, 1.9, C.Goal, M.Neon), "Power")
	for i = -2, 2 do
		local color = if i % 2 == 0 then C.Goal else T.Black
		Hall.part(folder, "TechStripe", V3(1, 1.5, 0.1), at(i * 1.8, 0.8, 6.02) * ANG(0, 0, -0.6), color)
	end
	-- desk with a laptop on the right
	box(folder, "TechProp", 6, 10.2, 1.5, 4.4, 3, 6.2, T.Dark, M.Metal, true)
	metal(Hall.part(folder, "TechSteel", V3(4, 0.25, 2.8), at(8.1, 4.7, 4.9), T.Steel, M.Metal))
	Hall.part(folder, "TechProp", V3(4, 2.7, 0.22), at(8.1, 6, 3.4) * ANG(-0.25, 0, 0), T.Black)
	Hall.part(folder, "HotelScreen", V3(3.5, 2.2, 0.1), at(8.1, 6.02, 3.54) * ANG(-0.25, 0, 0), C.Screen, M.Neon)
	-- spare batteries on the left
	for i = 0, 1 do
		local x = -9.2 + i * 2.7
		K.drum(folder, "TechProp", x, 4.6, 1.5, 3.4, 2.2, C.Plaster, nil, true)
		K.drum(folder, "TechPower", x, 4.6, 2.8, 0.8, 2.3, C.White, M.Neon)
		metal(K.drum(folder, "TechSteel", x, 4.6, 4.9, 0.7, 2.4, T.Steel, M.Metal))
	end
end

---------------------------------------------------------------- the room around it

-- Black cabinet with SGI's computers against a side wall.
local function rack(folder, K, side, z1, z2, seed)
	local x1, x2 = math.min(side * 38, side * 42.9), math.max(side * 38, side * 42.9)
	K.box(folder, "TechProp", x1, x2, 0, 15, z1, z2, T.Black, M.Metal, true)
	for i = 0, 3 do
		local y = 3 + i * 3.1
		local color = if (i + seed) % 5 == 2 then C.Red else C.White
		K.box(folder, "TechLine", side * 37.9 - 0.1, side * 37.9 + 0.1, y, y + 0.3, z1 + 1, z2 - 1, color, M.Neon)
	end
end

function TechRoom.build(folder, K, number)
	local box, at = K.box, K.at
	local wide, back, front, high = TechRoom.WIDE, TechRoom.BACK, TechRoom.FRONT, TechRoom.HIGH
	-- shell: back, sides with a door each, roof, floor
	K.wall(folder, "x", back, -wide - 1, wide + 1, 0, high, T.Wall, M.Metal)
	for _, side in { -1, 1 } do
		K.wall(folder, "z", side * wide, back + 1, front - 1, 0, high, T.Wall, M.Metal, { { -57, 12, 14 } })
	end
	box(
		folder,
		"HotelCore",
		-wide - 1.6,
		wide + 1.6,
		high,
		TechRoom.TOP,
		back - 1.6,
		front + 1.6,
		T.Dark,
		M.Metal,
		true
	)
	box(folder, "TechLine", -wide - 1.7, wide + 1.7, high + 1.2, high + 1.7, front + 1.55, front + 1.7, C.White, M.Neon)
	box(folder, "HotelFloor", -wide + 1, wide - 1, 0, 0.16, back + 1, front + 1.4, T.Floor, M.DiamondPlate)
	-- front: a wide door in the middle, a window on both sides. The machine can be seen from the path
	for _, side in { -1, 1 } do
		local function wall(from, to, y1, y2, color, material, see)
			local x1, x2 = math.min(side * from, side * to), math.max(side * from, side * to)
			return box(
				folder,
				if see then "HotelGlass" else "HotelWall",
				x1,
				x2,
				y1,
				y2,
				front - 1,
				front + 1,
				color,
				material,
				true,
				see
			)
		end
		wall(14, 19, 0, high, T.Wall, M.Metal)
		wall(19, 34, 0, 4, T.Wall, M.Metal)
		wall(19, 34, 4, 17, C.Glass, nil, 0.7).Size = V3(15, 13, 0.6)
		wall(19, 34, 17, high, T.Wall, M.Metal)
		wall(34, wide + 1, 0, high, T.Wall, M.Metal)
		for _, y in { 4, 17 } do
			box(
				folder,
				"TechProp",
				side * 26.5 - 7.6,
				side * 26.5 + 7.6,
				y - 0.3,
				y + 0.3,
				front - 1.2,
				front + 1.2,
				T.Dark,
				M.Metal
			)
		end
		-- portal
		local x1, x2 = math.min(side * 12, side * 14.6), math.max(side * 12, side * 14.6)
		box(folder, "TechProp", x1, x2, 0, 21, front - 2.6, front + 3, T.Dark, M.Metal, true)
		role(
			box(
				folder,
				"TechAlarm",
				side * 13.3 - 0.35,
				side * 13.3 + 0.35,
				0.8,
				19.6,
				front + 2.95,
				front + 3.1,
				C.White,
				M.Neon
			),
			"Alarm"
		)
	end
	box(folder, "HotelWall", -14, 14, 21, high, front - 1, front + 1, T.Wall, M.Metal, true)
	box(folder, "TechProp", -12, 12, 18, 21, front - 2.6, front + 3, T.Dark, M.Metal, true)
	role(box(folder, "TechAlarm", -12.95, 12.95, 19.2, 19.8, front + 2.96, front + 3.12, C.White, M.Neon), "Alarm")
	local title = sign(folder, "TECH ROOM " .. number, V3(27, 5, 0.5), at(0, 24.6, front + 1.4) * SOUTH, C.Goal)
	title.CanCollide, title.CanQuery, title.CastShadow = false, false, false

	-- ceiling: light bars, a cable tray and pipes
	for _, x in { -31, -11, 11, 31 } do
		role(box(folder, "TechLine", x - 0.7, x + 0.7, high - 0.3, high, -74, -40, C.White, M.Neon), "Alarm")
	end
	for _, z in { -76, -45 } do
		box(folder, "TechProp", -wide + 1, wide - 1, 26.4, 27.4, z - 1.2, z + 1.2, T.Dark, M.Metal)
	end
	for i = 0, 1 do
		pipe(folder, K, -wide + 1, wide - 1, 24 - i * 1.8, -77.2, 1.3, if i == 0 then T.Steel else T.Dark)
	end
	-- computers along the side walls, wall screens, SGI's eye over the machine
	for i, side in { -1, 1 } do
		rack(folder, K, side, -77.4, -65, i)
		rack(folder, K, side, -49, -37, i + 2)
		role(
			box(folder, "TechAlarm", side * 42.95 - 0.08, side * 42.95 + 0.08, 19, 19.6, -77, -37, C.White, M.Neon),
			"Alarm"
		)
		box(folder, "TechProp", side * 32 - 4.6, side * 32 + 4.6, 7, 14, -78, -77.5, T.Black)
		box(folder, "HotelScreen", side * 32 - 4.2, side * 32 + 4.2, 7.4, 13.6, -77.5, -77.4, C.Screen, M.Neon)
		-- work bench under the window
		metal(box(folder, "TechSteel", side * 26 - 6, side * 26 + 6, 3, 3.5, -40.4, -36.4, T.Steel, M.Metal, true))
		for _, x in { -5.4, 5.4 } do
			box(folder, "TechProp", side * 26 + x - 0.3, side * 26 + x + 0.3, 0, 3, -40, -36.8, T.Dark, M.Metal)
		end
	end
	local eye = at(0, 25, -77.6) * ANG(0, math.pi / 2, 0)
	for _, ring in { { 7.4, 0.5, T.Black }, { 5.8, 0.8, T.Dark }, { 5.2, 1, T.Black }, { 2.2, 1.4, C.Red } } do
		local p = Hall.part(
			folder,
			"TechEye",
			V3(ring[2], ring[1], ring[1]),
			eye,
			ring[3],
			if ring[3] == C.Red then M.Neon else nil
		)
		p.Shape = Enum.PartType.Cylinder
	end
	-- two big batteries beside the machine, pipes and floor lines carry the energy to it
	for _, side in { -1, 1 } do
		tube(folder, K, side * 19, -73, 0.1, 17.6, 5, 3)
		pipe(folder, K, side * 10.4, side * 16.4, 5, -73.4, 1.8, T.Steel)
		role(pipe(folder, K, side * 11.6, side * 15.4, 5, -73.4, 2, C.Goal, true), "Power")
		role(
			box(folder, "TechPower", side * 24.6 - 12.4, side * 24.6 + 12.4, 0.16, 0.3, -62.4, -61.6, C.Goal, M.Neon),
			"Power"
		)
		role(
			box(folder, "TechPower", side * 12.6 - 0.4, side * 12.6 + 0.4, 0.16, 0.3, -70, -61.6, C.Goal, M.Neon),
			"Power"
		)
	end
	TechRoom.machine(folder, HotelKit.at(at(0, 0, TechRoom.MACHINE), 1), number)
	-- light: calm white, and red while SGI is angry
	local calm, alarm = Instance.new("PointLight"), Instance.new("PointLight")
	calm.Color, calm.Range, calm.Brightness = C.White, 60, 0.45 -- more turns the walls white
	role(calm, "RoomLight")
	calm.Parent = Hall.part(folder, "HotelLight", V3(1, 1, 1), at(0, 25, -50), C.White, nil, false, 1)
	alarm.Color, alarm.Range, alarm.Brightness = rgb(255, 24, 16), 60, 0
	role(alarm, "AlarmLight")
	alarm.Parent = Hall.part(folder, "HotelLight", V3(1, 1, 1), at(0, 21, -58), C.Red, nil, false, 1)
end

return TechRoom
