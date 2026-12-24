--!nocheck
-- Turns every floor of BuildMap into Evergreen, a solarpunk colony around the water: terraced homes with roof gardens,
-- shops, four levels of galleries, sky bridges, tree-shaped columns, solar flowers and lawns.
-- Pieces come from ServerStorage.Models (made in art/models, see BuildModels). Run in edit mode after BuildMap:
--   local Hall = require(game.ServerStorage.Tools.BuildHall:Clone())
--   Hall.floor(0) ... Hall.floor(3) Hall.roof() Hall.light()
-- Every call replaces only its own Hall folder. Everything above the ground is scenery: nobody can get up there yet.
-- The first step of every home is 15 high, so it cannot be climbed. Kit pieces never collide, invisible blocks do.

local Hall = {}

local H, SLAB, OUT, IN, CUT, LAST = 192, 4, 640, 300, 176, 3 -- same numbers as BuildMap
local TOP = H - SLAB -- ceiling
local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local ONE, BACK = V3(1, 1, 1), ANG(0, math.pi, 0)
local rgb, M = Color3.fromRGB, Enum.Material
local C = {
	Cream = rgb(238, 230, 210),
	Beam = rgb(196, 152, 104),
	Dark = rgb(58, 64, 70),
	Wood = rgb(158, 106, 64),
	Brass = rgb(214, 164, 76),
	Glass = rgb(170, 226, 220),
	Green = rgb(74, 128, 62),
	Moss = rgb(50, 96, 52),
	Lime = rgb(116, 160, 66),
	Lawn = rgb(138, 184, 92),
	Lamp = rgb(255, 236, 196),
	Home = rgb(255, 200, 120),
	Path = rgb(255, 232, 188),
	Teal = rgb(70, 156, 150),
	Day = rgb(236, 246, 252),
}
local kit = game:GetService("ServerStorage"):FindFirstChild("Models")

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

-- Something to bump into, for kit pieces that do not collide themselves.
local function block(parent, size, cframe)
	return part(parent, "Block", size, cframe, C.Dark, nil, true, 1)
end

-- Flat round plate, `top` = height of its surface. Round Parts turn into corners from far away, the kit disc does not.
local function disc(parent, frame, wide, top, color, material)
	local source = kit and kit:FindFirstChild("Disc")
	if not source then
		return
	end
	local p = source.Body:Clone()
	p.Name, p.TextureID, p.Size = "Disc", "", V3(wide, 0.3, wide)
	p.CFrame = frame * CF(0, top - 0.15, 0)
	p.Color, p.Material = color, material or M.SmoothPlastic
	p.Parent = parent
end

-- One kit piece with its origin at `frame`. The pieces are kept flat, without models. Returns its glowing part.
local function put(folder, name, frame, scale)
	scale = scale or ONE
	local template = kit and kit:FindFirstChild(name)
	if not template then
		return nil -- the headless test has no models
	end
	local glow = nil
	for _, source in template:GetChildren() do
		local p = source:Clone()
		p.Name = if source.Name == "Body" then name else name .. source.Name
		p.Size = source.Size * scale
		p.CFrame = frame * CF(source.CFrame.Position * scale)
		p:SetAttribute("Pivot", nil)
		p.Parent = folder
		if source.Name == "Glow" then
			glow = p
		end
	end
	return glow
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
	if not parent then
		return
	end
	local l = Instance.new(class)
	l.Color, l.Range, l.Brightness = C.Lamp, range, brightness
	if class == "SurfaceLight" then
		l.Face, l.Angle = Enum.NormalId.Bottom, 150
	end
	l.Parent = parent
end

-- Pieces side by side along the X axis of `frame`, about `every` studs apart.
local function row(folder, name, frame, long, every, scale, turn)
	local count = math.max(1, math.round(long / every))
	for i = 1, count do
		put(folder, name, frame * CF(((i - 0.5) / count - 0.5) * long, 0, 0) * (turn or CFrame.identity), scale)
	end
end

-- Low planters in one line: cover in a fight. `frame` = floor in the middle, long side along X.
local function planters(folder, frame, long)
	local count = math.max(1, math.round(long / 26))
	local one = long / count
	for i = 1, count do
		put(folder, "Planter", frame * CF((i - (count + 1) / 2) * one, 0, 0), V3(one / 18.2, 1, 1))
	end
	block(folder, V3(long, 3.5, 6), frame * CF(0, 1.75, 0))
end

local TREES = { { "TreeA", 18.9 }, { "TreeB", 22.5 }, { "TreeA", 18.9 }, { "TreeC", 16.1 } }
local function tree(folder, frame, tall, r)
	local kind = TREES[r:NextInteger(1, #TREES)]
	local s = tall / kind[2]
	put(folder, kind[1], frame * ANG(0, r:NextNumber() * 6, 0), V3(s, s, s))
end

local function column(folder, foot, name)
	local ring = put(folder, name, foot)
	lamp(ring, "PointLight", 60, 1.3)
	block(folder, V3(10, TOP, 10), foot * CF(0, TOP / 2, 0))
	block(folder, V3(17, 3.6, 17), foot * CF(0, 1.8, 0))
end

local function columns(folder, y, spot)
	for quarter = 0, 3 do
		for _, side in { -1, 1 } do
			local q = CF(0, y, 0) * ANG(0, quarter * math.pi / 2, 0)
			column(folder, q * CF(side * 140, 0, -IN - 18) * BACK, "ColumnEdge")
		end
		local corner = CF(0, y, 0) * ANG(0, (quarter + 0.5) * math.pi / 2, 0)
		column(folder, corner * CF(0, 0, -IN - 24) * BACK, "ColumnEdge")
	end
	for _, side in { -1, 1 } do
		column(folder, spot(side * 120, 0, -225), "Column")
		column(folder, spot(side * 225, 0, -225), "Column")
		column(folder, spot(side * 240, 0, 70), "Column")
		column(folder, spot(side * 120, 0, 225) * BACK, "Column")
	end
end

-- Wooden triangles under the ceiling, fields of 160 studs. Crossing beams have different depths, so nothing flickers.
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
	for level, t in { { 52, 70, 1040 }, { 84, 52, 900 }, { 116, 36, 740 }, { 148, 24, 560 } } do
		local height, depth, long = t[1], t[2], t[3]
		local middle = at(side * (OUT - depth / 2), height, 0)
		part(folder, "Gallery", V3(depth, 3, long), middle * CF(0, -1.5, 0), C.Cream)
		-- edge: X runs along the gallery, -Z points into the hall
		local edge = at(side * (OUT - depth), height, 0) * ANG(0, side * math.pi / 2, 0)
		part(folder, "GalleryEdge", V3(long + 1, 4.4, 1), edge * CF(0, -1.6, -0.5), C.Wood, M.Wood)
		part(folder, "GalleryRail", V3(long, 3.4, 0.4), edge * CF(0, 2.3, -0.5), C.Glass, M.Glass, false, 0.6)
		row(folder, "Vines", edge * CF(0, -0.4, -1.4), long - 30, 120, V3(1.3, 0.62 + 0.1 * (level % 2), 1))
		if level <= 2 then
			row(folder, "Ledge", edge * CF(0, 0.2, 1.4), long - 20, 130)
			local count = math.floor(long / 46.5)
			row(folder, "GalleryFront", edge * CF(0, 0, 15), count * 46.5, 46.5, V3(1, 1.03, 1))
		else -- high up a lit wall is enough
			part(folder, "Homes", V3(long - 16, 29, 2), edge * CF(0, 14.5, 15), C.Cream)
			for i = 1, 9 do
				local window = edge * CF((i - 5) * (long - 40) / 9, 11, 13.7)
				part(folder, "Window", V3(30, 15, 0.8), window, C.Home, M.Neon)
			end
		end
		for _, x in { -0.36, 0.02, 0.33 } do
			tree(folder, edge * CF(x * long, 0, 8), 19, r)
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
local function shops(folder, at, side)
	local front = at(side * (OUT - 15), 0, 310) * ANG(0, side * math.pi / 2, 0)
	part(folder, "Shops", V3(400, 24, 14), front * CF(0, 12, 7.5), C.Cream, nil, true)
	row(folder, "Shop", front, 396, 44)
	row(folder, "Lantern", front * CF(0, 48.6, -26), 380, 95, V3(1.6, 1.6, 1.6))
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
local function skyBridge(folder, at, z)
	local long = (OUT - 70) * 2 - 2
	part(folder, "Bridge", V3(long, 2.4, 20), at(0, 50.6, z), C.Cream)
	for _, side in { -1, 1 } do
		local edge = at(0, 52, z + side * 10)
		part(folder, "BridgeEdge", V3(long, 3.6, 0.8), edge * CF(0, -1.2, side * 0.4), C.Wood, M.Wood)
		part(folder, "BridgeRail", V3(long, 3.4, 0.4), edge * CF(0, 2.3, 0), C.Glass, M.Glass, false, 0.6)
		for _, x in { -380, -130, 130, 380 } do
			part(folder, "Rod", V3(1.2, TOP - 52, 1.2), edge * CF(x, (TOP - 52) / 2, side * 0.4), C.Brass)
		end
	end
	row(folder, "Ledge", at(0, 52, z + 7.6), long - 20, 160, ONE, BACK)
	row(folder, "Vines", at(0, 51, z - 11.2), long - 20, 125, V3(1.2, 0.8, 1))
	row(folder, "Lantern", at(0, 49.4, z), long - 200, 210, V3(1.8, 1.8, 1.8))
end

-- Terraced homes: every storey is set back, with a garden on the edge. `frame` = middle of the front, -Z = view.
local function homes(folder, frame, w, d, storeys, r)
	for s = 1, storeys do
		local wide, deep, y = w - (s - 1) * 10, d - (s - 1) * 11, (s - 1) * 15
		local front = frame * CF(0, y, (s - 1) * 11)
		part(folder, "Home", V3(wide, 13.6, deep), front * CF(0, 6.8, deep / 2), C.Cream, nil, true)
		part(folder, "HomeRoof", V3(wide + 2, 1.4, deep + 2), front * CF(0, 14.3, deep / 2), C.Lawn, M.Grass, true)
		put(folder, "HomeFront", front, V3((wide + 3) / 103, 1.06, 1))
		local side = if s % 2 == 0 then 1 else -1
		put(folder, "Vines", front * CF(side * wide * 0.3, 14.2, -4.8), V3(0.9, 0.36, 1))
	end
	local roof = frame * CF(0, storeys * 15, (storeys - 1) * 11 + 14)
	tree(folder, roof * CF(-w * 0.2, 0, 4), 22, r)
	put(folder, "SolarTree", roof * CF(w * 0.04, 0, 8))
	put(folder, "Turbine", roof * CF(w * 0.22, 0, 0), V3(1.3, 1.3, 1.3))
end

local function pavilion(folder, frame, foot)
	put(folder, "Pavilion", frame)
	if foot then
		for _, x in { -17, 17 } do
			for _, z in { -10, 10 } do
				block(folder, V3(1.8, 14, 1.8), frame * CF(x, 7, z))
			end
		end
		block(folder, V3(22, 4.4, 4), frame * CF(0, 2.2, 4))
	end
end

-- The garden hill in the south, looking at the pool, with a greenhouse on top. Steps are too high to climb.
local function hill(folder, frame, r)
	for s, t in { { 320, 124 }, { 260, 98 }, { 200, 72 }, { 140, 46 } } do
		local front = frame * CF(0, (s - 1) * 14, (s - 1) * 26)
		part(folder, "Hill", V3(t[1], 14, t[2]), front * CF(0, 7, t[2] / 2), C.Wood, M.Wood, true)
		part(folder, "HillGrass", V3(t[1] - 1, 1, t[2] - 1), front * CF(0, 14, t[2] / 2), C.Lawn, M.Grass)
		row(folder, "Ledge", front * CF(0, 14.4, 1.2), t[1] - 10, 78)
		if s < 4 then
			tree(folder, front * CF(-t[1] * 0.4, 14.4, 13), 24, r)
			tree(folder, front * CF(-t[1] * 0.12, 14.4, 15), 17, r)
			tree(folder, front * CF(t[1] * 0.38, 14.4, 13), 21, r)
		end
	end
	for i = 1, 10 do -- living wall on the front
		local thick = 0.8 + (i * 3 % 4) * 0.4
		local color = ({ C.Lime, C.Green, C.Lime, C.Moss })[i % 4 + 1]
		part(folder, "GreenWall", V3(26, 11 + i % 3, thick), frame * CF((i - 5.5) * 26, 7, -thick / 2), color, M.Grass)
	end
	put(folder, "Dome", frame * CF(0, 56.4, 101), V3(1.15, 1.3, 1.15))
end

-- Hanging gardens on the edge of the hole.
local function rim(folder, y)
	for quarter = 0, 3 do
		local q = CF(0, y, 0) * ANG(0, quarter * math.pi / 2, 0)
		local slanted = q * CF(IN - CUT / 2, 0, -IN + CUT / 2) * ANG(0, -math.pi / 4, 0) * CF(0, 0, 1.8)
		for _, e in { { q * CF(0, 0, -IN + 1.8), (IN - CUT) * 2 - 2 }, { slanted, CUT * math.sqrt(2) - 2 } } do
			part(folder, "Trough", V3(e[2], 3, 3), e[1] * CF(0, -1.9, 0), C.Wood, M.Wood)
			row(folder, "Ledge", e[1] * CF(0, -0.4, 0.4), e[2], 82, ONE, BACK)
			row(folder, "Vines", e[1] * CF(0, -1, 1.9), e[2], 62, V3(1.4, 1.8, 1))
		end
	end
end

-- Lawns with stone paths like in Fluxy's drawing: along the pool, with an arm out to every station.
local function streets(folder, at, spot, number)
	for _, side in { -1, 1 } do
		part(folder, "Lawn", V3(1264, 0.3, 264), at(0, -0.11, side * 484), C.Lawn, M.Grass)
		part(folder, "Lawn", V3(280, 0.3, 704), at(side * 492, -0.11, 0), C.Lawn, M.Grass)
	end
	local count = 0
	local function street(x1, z1, x2, z2, wide)
		count += 1 -- every piece lies a little higher, so crossings do not flicker
		local a, b = spot(x1, count * 0.012 - 0.05, z1), spot(x2, count * 0.012 - 0.05, z2)
		part(
			folder,
			"Street",
			V3(wide, 0.3, (b.Position - a.Position).Magnitude + wide * 0.4),
			CFrame.lookAt((a.Position + b.Position) / 2, b.Position),
			C.Path,
			M.Pavement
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
		disc(folder, spot(226, 0, -146), 210, 0.3, C.Wood, M.WoodPlanks)
		disc(folder, spot(226, 0, -146), 198, 0.34, C.Path, M.Pavement)
		return
	end
	street(-128, -128, -240, -139, 30)
	street(0, -178, 0, -268, 30)
	street(128, -128, 240, -139, 30)
	for _, s in { { -251, -145, 60 }, { 0, -280, 0 }, { 251, -145, -60 } } do
		local frame = spot(s[1], 0, s[2]) * ANG(0, math.rad(s[3]), 0)
		disc(folder, frame, 108, 0.3, C.Wood, M.WoodPlanks)
		disc(folder, frame, 98, 0.34, C.Path, M.Pavement)
		-- the solar flower can be seen from anywhere on the floor
		put(folder, "SolarFlower", frame * CF(0, 0, -32) * BACK)
		block(folder, V3(8, 76, 8), frame * CF(0, 38, -32))
		for _, side in { -1, 1 } do
			planters(folder, frame * CF(side * 38, 0, -2) * ANG(0, math.pi / 2, 0), 40)
			put(folder, "SolarTree", frame * CF(side * 40, 0, -34))
		end
	end
	local arena = spot(215, 0, 38) -- the boss
	disc(folder, arena, 236, 0.3, C.Wood, M.WoodPlanks)
	disc(folder, arena, 224, 0.34, C.Path, M.Pavement)
	disc(folder, arena, 104, 0.38, C.Teal)
	disc(folder, arena, 94, 0.42, C.Path, M.Pavement)
end

local function bench(folder, frame)
	put(folder, "Bench", frame)
	block(folder, V3(14, 2.2, 4), frame * CF(0, 1.1, 0))
	block(folder, V3(14, 5, 1), frame * CF(0, 2.5, 2.5))
	block(folder, V3(8, 3.2, 4), frame * CF(0, 1.6, -5))
end

-- Trees, flower patches and grass on the lawns, away from paths, stations and everything that was built.
local function grove(folder, spot, number, r)
	local taken = { { 0, 252, 100 }, { -251, -145, 42 }, { 0, -280, 42 }, { 251, -145, 42 }, { 215, 38, 74 } }
	for _, home in { { -250, 150, 62 }, { -245, 262, 58 }, { -128, 262, 50 }, { 136, 262, 52 }, { 250, 262, 52 } } do
		table.insert(taken, home)
	end
	table.insert(taken, { 245, -262, 52 })
	if number == 0 then
		for _, p in { { -60, -240, 24 }, { -190, -170, 24 }, { 215, 40, 24 }, { 220, -146, 62 } } do
			table.insert(taken, p)
		end
	end
	local planted = 0
	for _ = 1, 900 do
		if planted >= 66 then
			return
		end
		local x, z = r:NextNumber(-300, 300), r:NextNumber(-300, 300)
		local free = math.max(math.abs(x), math.abs(z)) > 206 and math.abs(z) > 18
		free = free and math.abs(math.abs(x) - 128) > 16 and math.abs(x) > 16
		for _, t in taken do
			free = free and (V3(x, 0, z) - V3(t[1], 0, t[2])).Magnitude > t[3]
		end
		if free then
			planted += 1
			table.insert(taken, { x, z, 13 })
			local kind = planted % 3
			if kind == 0 then
				tree(folder, spot(x, 0, z), r:NextNumber(20, 34), r)
			elseif kind == 1 then
				local s = r:NextNumber(1, 1.6)
				put(folder, "Patch", spot(x, 0.05, z) * ANG(0, x, 0), V3(s, 1.1, s))
			else
				for i = 1, 3 do
					local s = r:NextNumber(0.9, 1.6)
					put(folder, "Tuft", spot(x + i * 3 - 6, 0.05, z + (i % 2) * 4) * ANG(0, x + i, 0), V3(s, s, s))
				end
			end
		end
	end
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
		shops(folder, at, side)
	end
	greenWall(folder, at, 1)
	if number > 0 then
		greenWall(folder, at, -1)
		rim(folder, y)
	end
	skyBridge(folder, at, -410)
	skyBridge(folder, at, 352)
	streets(folder, at, spot, number)

	-- the colony in the south, and one home in the north-east corner
	hill(folder, spot(0, 0, 192), r)
	homes(folder, spot(-205, 0, 150) * ANG(0, -math.pi / 2, 0), 150, 95, 5, r)
	homes(folder, spot(-245, 0, 236), 148, 100, 7, r)
	homes(folder, spot(-128, 0, 246), 130, 95, 5, r)
	homes(folder, spot(136, 0, 246), 140, 95, 6, r)
	homes(folder, spot(250, 0, 236), 130, 100, 7, r)
	homes(folder, spot(245, 0, -245) * BACK, 130, 100, 6, r)
	grove(folder, spot, number, r)

	-- low planters: cover in a fight. x, z, turn (in half turns), length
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
		planters(folder, spot(t[1], 0, t[2]) * ANG(0, t[3] * math.pi, 0), t[4] * 1.5)
	end
	folder.Parent = floor
	return #folder:GetDescendants()
end

-- Bright roof over the pool with wooden triangles in front of it.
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
	lighting.Ambient = rgb(178, 173, 160)
	local grade = lighting:FindFirstChild("Grade")
	if not grade then
		grade = Instance.new("ColorCorrectionEffect")
		grade.Name = "Grade"
		grade.Parent = lighting
	end
	grade.TintColor, grade.Saturation, grade.Contrast = rgb(255, 250, 240), 0.08, 0.04
end

return Hall
