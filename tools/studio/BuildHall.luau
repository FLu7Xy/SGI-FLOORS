--!nocheck
-- Turns every floor of BuildMap into a small colony around the water: homes with roof gardens, shops, four levels
-- of galleries, sky bridges, streets, station plazas, branching columns and a triangle lattice ceiling.
-- Idea from big real lobbies, no copy of one. Studio parts only. Run in edit mode after BuildMap:
--   local Hall = require(game.ServerStorage.Tools.BuildHall:Clone())
--   Hall.floor(0) ... Hall.floor(3) Hall.roof() Hall.light()
-- Every call replaces only its own Hall folder. Everything above the ground is scenery: nobody can get up there yet.
-- The first step of every home is 15 high, so it cannot be climbed.

local Hall = {}

local H, SLAB, OUT, IN, CUT, LAST = 192, 4, 640, 300, 176, 3 -- same numbers as BuildMap
local TOP = H - SLAB -- ceiling
local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local rgb, M = Color3.fromRGB, Enum.Material
local C = {
	White = rgb(226, 228, 226),
	Beam = rgb(206, 208, 204),
	Dark = rgb(48, 54, 60),
	Wood = rgb(150, 104, 68),
	Glass = rgb(170, 215, 235),
	Green = rgb(74, 128, 62),
	Moss = rgb(50, 96, 52),
	Lime = rgb(116, 160, 66),
	Lamp = rgb(255, 242, 214),
	Home = rgb(255, 206, 138),
	Path = rgb(132, 136, 138),
	Plaza = rgb(112, 118, 122),
	Fuse = rgb(250, 205, 70),
	Day = rgb(236, 246, 252),
}

local function part(parent, name, size, cframe, color, material, solid, see)
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.Size, p.CFrame, p.Color = name, true, size, cframe, color
	p.Material = material or M.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.CanCollide, p.CanQuery, p.CanTouch = solid == true, solid == true, false
	p.Transparency = see or 0
	p.CastShadow = false
	p.Parent = parent
	return p
end

local function beam(parent, name, a, b, wide, high, color)
	return part(
		parent,
		name,
		V3(wide, high, (b.Position - a.Position).Magnitude),
		CFrame.lookAt((a.Position + b.Position) / 2, b.Position),
		color
	)
end

local function lamp(parent, class, range, brightness)
	local l = Instance.new(class)
	l.Color, l.Range, l.Brightness = C.Lamp, range, brightness
	if class == "SurfaceLight" then
		l.Face, l.Angle = Enum.NormalId.Bottom, 150
	end
	l.Parent = parent
end

-- Dark trough with grass on top. `frame` = floor level in the middle, long side along X.
local function trough(folder, frame, long, wide, high, solid)
	part(folder, "Trough", V3(long, high, wide), frame * CF(0, high / 2, 0), C.Dark, nil, solid)
	part(folder, "Plants", V3(long - 0.8, 1.8, wide - 0.8), frame * CF(0, high + 0.7, 0), C.Lime, M.Grass)
end

-- Plants hanging down from an edge that runs along X.
local function vines(folder, frame, long, count, deepest, r)
	for i = 1, count do
		local down = r:NextNumber(0.25, 1) * deepest
		local x = ((i - 0.5) / count - 0.5) * long + r:NextNumber(-2, 2)
		local color = if i % 2 == 0 then C.Green else C.Moss
		part(folder, "Vine", V3(r:NextNumber(1, 3), down, 0.8), frame * CF(x, -down / 2, 0), color, M.Grass)
	end
end

local function tree(folder, frame, tall)
	part(folder, "Trunk", V3(1.2, tall * 0.6, 1.2), frame * CF(0, tall * 0.3, 0), C.Wood)
	part(folder, "Leaves", V3(tall * 0.6, tall * 0.34, tall * 0.6), frame * CF(0, tall * 0.68, 0), C.Green, M.Grass)
	local crown = frame * CF(0.5, tall * 0.94, 0) * ANG(0, 0.7, 0)
	part(folder, "Leaves", V3(tall * 0.42, tall * 0.26, tall * 0.42), crown, C.Lime, M.Grass)
end

local function column(folder, foot, out)
	part(folder, "Column", V3(10, TOP, 10), foot * CF(0, TOP / 2, 0), C.White, nil, true)
	for _, to in { V3(-60, 0, 0), V3(60, 0, 0), V3(0, 0, -out) } do
		beam(folder, "Branch", foot * CF(0, 124, 0), foot * CF(to + V3(0, TOP - 1, 0)), 4, 4, C.White)
	end
	local ring = part(folder, "ColumnLamp", V3(14, 1.6, 14), foot * CF(0, 46, 0), C.Lamp, M.Neon)
	lamp(ring, "PointLight", 60, 1.3)
end

local function columns(folder, y, spot)
	for quarter = 0, 3 do
		for _, side in { -1, 1 } do
			local q = CF(0, y, 0) * ANG(0, quarter * math.pi / 2, 0)
			column(folder, q * CF(side * 140, 0, -IN - 18), 60)
		end
		column(folder, CF(0, y, 0) * ANG(0, (quarter + 0.5) * math.pi / 2, 0) * CF(0, 0, -IN - 24), 60)
	end
	for _, side in { -1, 1 } do
		column(folder, spot(side * 120, 0, -225), 60)
		column(folder, spot(side * 225, 0, -225), 60)
		column(folder, spot(side * 240, 0, 70), 60)
		column(folder, spot(side * 120, 0, 225), -60)
	end
end

-- Steel triangles under the ceiling, fields of 160 studs. Crossing beams have different depths, so nothing flickers.
local function lattice(folder, at, number)
	for _, a in { -480, -320, 320, 480 } do
		beam(folder, "Beam", at(-OUT, TOP - 2.2, a), at(OUT, TOP - 2.2, a), 4, 4.4, C.Beam)
		beam(folder, "Beam", at(a, TOP - 2, -OUT), at(a, TOP - 2, OUT), 4, 4, C.Beam)
	end
	for _, side in { -1, 1 } do
		for _, a in { -160, 0, 160 } do
			beam(folder, "Beam", at(a, TOP - 1.8, side * 321), at(a, TOP - 1.8, side * OUT), 2, 3.6, C.Beam)
			beam(folder, "Beam", at(side * 321, TOP - 1.8, a), at(side * OUT, TOP - 1.8, a), 3.4, 3.6, C.Beam)
		end
	end
	for i = -4, 3 do
		for j = -4, 3 do
			local x, z = i * 160 + 80, j * 160 + 80
			local stairs = number < LAST and x == 560 and z == 560 -- the stairs go up through this field
			if math.max(math.abs(x), math.abs(z)) > 320 and not stairs then
				local s = if (i + j) % 2 == 0 then 1 else -1
				local from, to = at(x - 80, TOP - 1.6, z - 80 * s), at(x + 80, TOP - 1.6, z + 80 * s)
				beam(folder, "Beam", from, to, 3, 3.2, C.Beam)
				local panel = at(x + 34, TOP - 0.2, z - 34 * s) * ANG(0, math.pi / 4, 0)
				part(folder, "Skylight", V3(34, 0.4, 34), panel, C.Day, M.Neon)
			end
		end
	end
end

-- Four streets above each other on the wall at x = side * OUT, each one set back, with homes behind them.
local function galleries(folder, at, side, r)
	for level, t in { { 52, 70, 1040, 29 }, { 84, 52, 900, 29 }, { 116, 36, 740, 29 }, { 148, 24, 560, 29 } } do
		local height, depth, long, room = t[1], t[2], t[3], t[4]
		local middle = at(side * (OUT - depth / 2), height, 0)
		part(folder, "Gallery", V3(depth, 3, long), middle * CF(0, -1.5, 0), C.White)
		-- edge: X runs along the gallery, -Z points into the hall
		local edge = at(side * (OUT - depth), height, 0) * ANG(0, side * math.pi / 2, 0)
		part(folder, "GalleryEdge", V3(long + 1, 4.4, 1), edge * CF(0, -1.6, -0.5), C.Wood, M.Wood)
		part(folder, "GalleryRail", V3(long, 3.4, 0.4), edge * CF(0, 2.3, -0.5), C.Glass, M.Glass, false, 0.6)
		trough(folder, edge * CF(0, 0, 3), long - 6, 3, 2, false)
		vines(folder, edge * CF(0, -0.4, -1.3), long - 10, 9, 18, r)
		-- homes: a wall with lit windows and doors
		part(folder, "Homes", V3(long - 16, room, 2), edge * CF(0, room / 2, 15), C.White)
		for i = 1, 11 do
			local x = (i - 6) * (long - 40) / 11
			local lit = r:NextNumber() < 0.7
			local window = edge * CF(x, room * 0.42, 13.7)
			local color = if lit then C.Home else C.Dark
			part(folder, "Window", V3(36, room * 0.5, 0.8), window, color, if lit then M.Neon else nil)
		end
		for _, x in { -0.36, 0.02, 0.33 } do
			tree(folder, edge * CF(x * long, 0, 8), 18)
		end
		if level == 1 then
			for _, z in { -300, 300 } do
				local panel = part(folder, "GalleryLamp", V3(12, 0.4, 260), middle * CF(0, -3.2, z), C.Lamp, M.Neon)
				lamp(panel, "SurfaceLight", 60, 1.5)
			end
		end
	end
end

-- A row of shops under the lowest gallery.
local function shops(folder, at, side, r)
	local front = at(side * (OUT - 15), 0, 310) * ANG(0, side * math.pi / 2, 0)
	part(folder, "Shops", V3(400, 24, 14), front * CF(0, 12, 7.5), C.Dark, nil, true)
	for i = -4, 4 do
		local bay = front * CF(i * 44, 0, 0)
		part(folder, "ShopWindow", V3(33, 12, 0.8), bay * CF(0, 7.5, 0.4), C.Home, M.Neon)
		local color = if r:NextNumber() < 0.5 then C.Wood else C.Green
		part(folder, "Awning", V3(37, 1.2, 8), bay * CF(0, 15.5, -3.4) * ANG(-0.2, 0, 0), color)
	end
end

local function greenWall(folder, at, side)
	local wall = at(side * OUT, 0, 0) * ANG(0, side * math.pi / 2, 0)
	for i = 1, 8 do
		local thick = 0.8 + (i * 3 % 4) * 0.4
		local color = ({ C.Green, C.Moss, C.Lime, C.Moss })[i % 4 + 1]
		part(folder, "GreenWall", V3(7, 22 - i % 3, thick), wall * CF((i - 4.5) * 7, 32, -thick / 2), color, M.Grass)
	end
end

-- Bridge from gallery to gallery, hanging from the ceiling.
local function skyBridge(folder, at, z, r)
	local long = (OUT - 70) * 2 - 2
	part(folder, "Bridge", V3(long, 2.4, 20), at(0, 50.6, z), C.White)
	for _, side in { -1, 1 } do
		local edge = at(0, 52, z + side * 10)
		part(folder, "BridgeEdge", V3(long, 3.6, 0.8), edge * CF(0, -1.2, side * 0.4), C.Wood, M.Wood)
		part(folder, "BridgeRail", V3(long, 3.4, 0.4), edge * CF(0, 2.3, 0), C.Glass, M.Glass, false, 0.6)
		for _, x in { -380, -130, 130, 380 } do
			part(folder, "Rod", V3(1.2, TOP - 52, 1.2), edge * CF(x, (TOP - 52) / 2, side * 0.4), C.Beam)
		end
	end
	trough(folder, at(0, 51.8, z + 7), long - 20, 3.4, 1.6, false)
	vines(folder, at(0, 51, z + 11.2), long - 20, 16, 22, r)
end

-- Terraced homes: every storey is set back, with a garden on the edge. `frame` = middle of the front, -Z = view.
local function homes(folder, frame, w, d, storeys, r)
	for s = 1, storeys do
		local wide, deep, y = w - (s - 1) * 10, d - (s - 1) * 11, (s - 1) * 15
		local front = frame * CF(0, y, (s - 1) * 11)
		part(folder, "Home", V3(wide, 13.6, deep), front * CF(0, 6.8, deep / 2), C.White, nil, true)
		part(folder, "HomeEdge", V3(wide + 2, 1.4, deep + 2), front * CF(0, 14.3, deep / 2), C.Wood, M.Wood, true)
		for _, side in { -1, 1 } do
			local lit = r:NextNumber() < 0.75
			local window = front * CF(side * wide * 0.24, 6.6, -0.2)
			part(
				folder,
				"Window",
				V3(wide * 0.36, 8, 0.8),
				window,
				if lit then C.Home else C.Dark,
				lit and M.Neon or nil
			)
		end
		trough(folder, front * CF(0, 15, 2.4), wide - 4, 3.4, 1.6, false)
		vines(folder, front * CF(0, 14.6, -1.4), wide - 8, 2, 9, r)
	end
	local roof = frame * CF(0, storeys * 15, (storeys - 1) * 11 + 12)
	tree(folder, roof * CF(-w * 0.18, 0, 0), 22)
	tree(folder, roof * CF(w * 0.16, 0, 2), 17)
end

local function pavilion(folder, frame, foot)
	part(folder, "PavilionRoof", V3(40, 2, 26), frame * CF(0, 15, 0), C.Dark)
	part(folder, "PavilionTop", V3(26, 1.4, 14), frame * CF(0, 16.7, 0), C.Wood, M.Wood)
	for _, x in { -17, 17 } do
		for _, z in { -10, 10 } do
			part(folder, "PavilionPost", V3(1.4, 14, 1.4), frame * CF(x, 7, z), C.Wood, M.Wood, foot)
		end
	end
	part(folder, "Counter", V3(22, 4, 4), frame * CF(0, 2, 4), C.Wood, M.Wood, foot)
end

-- The garden hill in the south, looking at the pool. Steps are too high to climb.
local function hill(folder, frame)
	for s, t in { { 320, 124 }, { 260, 98 }, { 200, 72 }, { 140, 46 } } do
		local front = frame * CF(0, (s - 1) * 14, (s - 1) * 26)
		part(folder, "Hill", V3(t[1], 14, t[2]), front * CF(0, 7, t[2] / 2), C.Dark, nil, true)
		part(folder, "HillGrass", V3(t[1] - 3, 2, 20), front * CF(0, 14.6, 12), C.Lime, M.Grass)
		if s < 4 then
			tree(folder, front * CF(-t[1] * 0.38, 15, 12), 22)
			tree(folder, front * CF(t[1] * 0.38, 15, 12), 18)
		end
	end
	for i = 1, 10 do -- living wall on the front
		local thick = 0.8 + (i * 3 % 4) * 0.4
		local color = ({ C.Lime, C.Green, C.Lime, C.Moss })[i % 4 + 1]
		part(folder, "GreenWall", V3(26, 11 + i % 3, thick), frame * CF((i - 5.5) * 26, 7, -thick / 2), color, M.Grass)
	end
	pavilion(folder, frame * CF(0, 56, 98), false)
end

local function rim(folder, y, r)
	for quarter = 0, 3 do
		local q = CF(0, y, 0) * ANG(0, quarter * math.pi / 2, 0)
		local slanted = q * CF(IN - CUT / 2, 0, -IN + CUT / 2) * ANG(0, -math.pi / 4, 0) * CF(0, 0, 1.8)
		for _, e in { { q * CF(0, 0, -IN + 1.8), (IN - CUT) * 2 - 2 }, { slanted, CUT * math.sqrt(2) - 2 } } do
			trough(folder, e[1] * CF(0, -3.4, 0), e[2], 3, 3, false)
			vines(folder, e[1] * CF(0, -1, 1.8), e[2] - 4, 15, 58, r)
		end
	end
end

-- Streets like in Fluxy's drawing: along the pool, with an arm out to every station.
local function streets(folder, spot, number)
	local count = 0
	local function street(x1, z1, x2, z2, wide)
		count += 1 -- every piece lies a little higher, so crossings do not flicker
		local a, b = spot(x1, 0.04 + count * 0.02, z1), spot(x2, 0.04 + count * 0.02, z2)
		part(
			folder,
			"Street",
			V3(wide, 0.1, (b.Position - a.Position).Magnitude + wide * 0.4),
			CFrame.lookAt((a.Position + b.Position) / 2, b.Position),
			C.Path
		)
	end
	local ring =
		{ { -178, 0 }, { -128, -128 }, { 0, -178 }, { 128, -128 }, { 178, 0 }, { 128, 128 }, { 0, 172 }, { -128, 128 } }
	for i, p in ring do
		local n = ring[i % #ring + 1]
		street(p[1], p[2], n[1], n[2], 30)
	end
	street(-314, 0, -178, 0, 36)
	street(178, 0, 314, 0, 36)
	if number == 0 then
		street(220, -130, 178, 0, 30)
		return
	end
	street(-128, -128, -240, -139, 30)
	street(0, -178, 0, -268, 30)
	street(128, -128, 240, -139, 30)
	for i, s in { { -251, -145, 60 }, { 0, -280, 0 }, { 251, -145, -60 } } do
		local frame = spot(s[1], 0, s[2]) * ANG(0, math.rad(s[3]), 0)
		part(folder, "Plaza", V3(92, 0.1, 80), frame * CF(0, 0.32 + i * 0.02, 0), C.Plaza)
		-- a tall light, so the next station can be found from anywhere on the floor
		part(folder, "Mast", V3(4, 76, 4), frame * CF(0, 38, -24.6), C.Dark, nil, true)
		part(folder, "MastLight", V3(2, 58, 0.6), frame * CF(0, 46, -22.3), C.Fuse, M.Neon)
		for _, side in { -1, 1 } do
			trough(folder, frame * CF(side * 34, 0, -4) * ANG(0, math.pi / 2, 0), 36, 5, 3.4, true)
			tree(folder, frame * CF(side * 34, 3.4, -14), 17)
			tree(folder, frame * CF(side * 34, 3.4, 6), 14)
		end
	end
	part(folder, "Plaza", V3(200, 0.1, 200), spot(215, 0.42, 38), C.Plaza) -- the boss
end

local function bench(folder, frame)
	part(folder, "Bench", V3(14, 2, 4), frame * CF(0, 1, 0), C.Dark, nil, true)
	part(folder, "BenchBack", V3(14, 5, 1), frame * CF(0, 2.5, 2.5), C.Dark, nil, true)
	part(folder, "Table", V3(8, 0.6, 4), frame * CF(0, 2.9, -5), C.Wood, M.Wood, true)
	part(folder, "TableFoot", V3(1.4, 2.6, 1.4), frame * CF(0, 1.3, -5), C.Dark, nil, true)
end

function Hall.floor(number)
	local floor = workspace.Map:FindFirstChild("Floor" .. number)
	local old = floor:FindFirstChild("Hall")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Hall"
	local r = Random.new(40 + number)
	local y = number * H
	local turn = ANG(0, math.pi * (number - 1), 0)
	local at = function(x, h, z)
		return turn * CF(x, y + h, z)
	end
	-- The colony is laid out in half steps: everything stands twice as far apart as these numbers say.
	local spot = function(x, h, z)
		return turn * CF(x * 2, y + h, z * 2)
	end
	columns(folder, y, spot)
	lattice(folder, at, number)
	for _, side in { -1, 1 } do
		galleries(folder, at, side, r)
		shops(folder, at, side, r)
	end
	greenWall(folder, at, 1)
	if number > 0 then
		greenWall(folder, at, -1)
		rim(folder, y, r)
	end
	skyBridge(folder, at, -410, r)
	skyBridge(folder, at, 352, r)
	streets(folder, spot, number)

	-- the colony in the south, and one home in the north-east corner
	hill(folder, spot(0, 0, 192))
	homes(folder, spot(-205, 0, 150) * ANG(0, -math.pi / 2, 0), 150, 95, 5, r)
	homes(folder, spot(-245, 0, 236), 148, 100, 7, r)
	homes(folder, spot(-128, 0, 246), 130, 95, 5, r)
	homes(folder, spot(136, 0, 246), 140, 95, 6, r)
	homes(folder, spot(250, 0, 236), 130, 100, 7, r)
	homes(folder, spot(245, 0, -245) * ANG(0, math.pi, 0), 130, 100, 6, r)

	-- low troughs: cover in a fight. x, z, turn (in half turns), length
	local planted = {
		{ -235, -42, 0, 40 },
		{ -235, 42, 0, 40 },
		{ 168, 116, 0.25, 50 },
		{ 278, 122, 0.5, 44 },
		{ 160, -66, 0.5, 36 },
		{ 256, -62, 0, 40 },
	}
	if number > 0 then
		table.insert(planted, { -72, -236, 0, 40 })
		table.insert(planted, { 72, -236, 0, 40 })
	else
		pavilion(folder, spot(-60, 0, -240), true)
		pavilion(folder, spot(-190, 0, -170) * ANG(0, 0.8, 0), true)
		pavilion(folder, spot(215, 0, 40), true)
		for _, b in { { -120, -270 }, { -96, -270 }, { -230, -110 }, { -230, -80 }, { 150, -200 }, { 174, -200 } } do
			bench(folder, spot(b[1], 0, b[2]))
		end
	end
	for _, t in planted do
		local frame = spot(t[1], 0, t[2]) * ANG(0, t[3] * math.pi, 0)
		trough(folder, frame, t[4] * 1.5, 6, 3.4, true)
		tree(folder, frame * CF(-t[4] * 0.45, 3.4, 0), 22)
		tree(folder, frame * CF(t[4] * 0.45, 3.4, 0), 18)
	end
	folder.Parent = floor
	return #folder:GetDescendants()
end

-- Bright roof over the pool with steel triangles in front of it.
function Hall.roof()
	local roof = workspace.Map:FindFirstChild("Roof")
	local old = roof:FindFirstChild("Hall")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Hall"
	local y = (LAST + 1) * H
	part(folder, "Daylight", V3(IN * 2, 0.6, IN * 2), CF(0, y + 5, 0), C.Day, M.Neon, false, 0.1)
	for i = -2, 2 do
		local a = i * 110
		beam(folder, "Beam", CF(a, y - 1, -IN), CF(a, y - 1, IN), 2, 4, C.Beam)
		beam(folder, "Beam", CF(-IN, y - 1.2, a), CF(IN, y - 1.2, a), 2, 3.6, C.Beam)
	end
	for i = -1, 1 do
		local a = i * 220
		local from, to = math.max(-IN, -IN - a), math.min(IN, IN - a)
		beam(folder, "Beam", CF(from, y - 1.4, from + a), CF(to, y - 1.4, to + a), 1.4, 3.2, C.Beam)
		beam(folder, "Beam", CF(-from, y - 1.6, from + a), CF(-to, y - 1.6, to + a), 1.4, 2.8, C.Beam)
	end
	folder.Parent = roof
end

function Hall.light()
	local lighting = game:GetService("Lighting")
	lighting.Ambient = rgb(138, 140, 140)
end

return Hall
