--!nocheck
-- Builds the rough outside of the hotel into Workspace.Exterior: tower shell, glass base, park and low-poly city.
-- Studio parts only, no uploads. Run in edit mode, one step per call:
--   local X = require(game.ServerStorage.Tools.BuildExterior:Clone())
--   X.ground() X.base() X.tower(1, 14) X.park() X.city() X.sky()
-- Every step replaces only its own model. Nothing here touches Workspace.Map. World south (+Z) is the front.
-- Everything is see-through at floors 0-3, so the park and the city show through the windows.

local X = {}

-- Ground, base, tower and city are written in an eighth of their size and scaled up around the middle of
-- the building, because the playable floors grew three times. The park keeps trees, lamps and cars life-size.
local SCALE = 8
local LEVELS, SEGMENTS = 14, 9 -- tower rows, and columns per half
local Y0, Y1 = 23.5, 640 -- the shell starts on the base's roof
local HOLE = 80.5 -- outer face of the playable building
local GRASS, ROAD, PAVE = -0.45, -0.28, -0.18 -- heights of the ground layers, never in one plane
local RING = 470 -- ring road around the park

local rgb = Color3.fromRGB
local C = {
	Glass = rgb(62, 112, 126),
	Glass2 = rgb(84, 140, 152),
	Lattice = rgb(168, 200, 206),
	Diamond = rgb(205, 244, 246),
	Edge = rgb(70, 160, 235),
	Warm = rgb(255, 196, 104),
	Gold = rgb(214, 160, 84),
	Dark = rgb(38, 48, 58),
	White = rgb(226, 230, 230),
	Stone = rgb(196, 188, 172),
	Grass = rgb(88, 128, 70),
	Lawn = rgb(110, 152, 80),
	Asphalt = rgb(66, 70, 76),
	City = rgb(104, 112, 116),
	Trunk = rgb(98, 76, 58),
	Lamp = rgb(255, 214, 150),
}
local M = Enum.Material
local V3, CF = Vector3.new, CFrame.new

local function step(name)
	local root = workspace:FindFirstChild("Exterior")
	if not root then
		root = Instance.new("Folder")
		root.Name = "Exterior"
		root.Parent = workspace
	end
	local old = root:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local model = Instance.new("Model")
	model.Name = name
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent -- a landmark must not pop in and out
	return model, root
end

-- solid = players can stand on it or bump into it
local function finish(model, root)
	model.WorldPivot = CFrame.identity
	model:ScaleTo(SCALE)
	model.Parent = root
end

local function part(parent, name, size, cf, color, material, solid, see, class)
	local p = Instance.new(class or "Part")
	p.Name, p.Anchored, p.Size, p.CFrame, p.Color = name, true, size, cf, color
	p.Material = material or M.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.CanCollide, p.CanQuery, p.CanTouch = solid == true, solid == true, false
	p.Transparency = see or 0
	p.CastShadow = solid == true and (see or 0) == 0
	p.Parent = parent
	return p
end

-- A part may be 2048 studs long at most, so big ground is laid in tiles.
local function tiles(m, name, size, cf, color, material)
	local nx, nz = math.ceil(size.X * SCALE / 2000), math.ceil(size.Z * SCALE / 2000)
	local one = V3(size.X / nx, size.Y, size.Z / nz)
	for x = 1, nx do
		for z = 1, nz do
			local spot = cf * CF((x - (nx + 1) / 2) * one.X, 0, (z - (nz + 1) / 2) * one.Z)
			part(m, name, one, spot, color, material, true)
		end
	end
end

local function beam(parent, name, a, b, thick, color, material, see)
	return part(
		parent,
		name,
		V3(thick, thick, (b - a).Magnitude),
		CFrame.lookAt(a, b) * CF(0, 0, -(b - a).Magnitude / 2),
		color,
		material,
		false,
		see
	)
end

-- Flat triangle between three points at one height, made of two wedges. `top` is the height of the upper face.
local function triangle(parent, name, a, b, c, top, thick, color, material, see)
	local ab, bc, ca = (b - a).Magnitude, (c - b).Magnitude, (a - c).Magnitude
	if bc >= ab and bc >= ca then
		a, b, c = b, c, a
	elseif ca >= ab and ca >= bc then
		a, b, c = c, a, b
	end
	local along = (b - a).Unit
	local foot = a + along * (c - a):Dot(along)
	local out = c - foot
	local height = out.Magnitude
	if height < 0.1 then
		return
	end
	out = out.Unit
	for _, side in { { a, -along }, { b, along } } do
		local length = (side[1] - foot).Magnitude
		if length > 0.05 then
			-- wedge: right angle at -Y/+Z. -Z points to the corner, +Y points to c
			local back = -side[2]
			local right = out:Cross(back)
			local middle = (side[1] + c) / 2
			part(
				parent,
				name,
				V3(thick, height, length),
				CFrame.fromMatrix(V3(middle.X, top - thick / 2, middle.Z), right, out, back),
				color,
				material,
				true,
				see,
				"WedgePart"
			)
		end
	end
end

-- Plate with the outline `points` and a square hole for the building.
local function plate(parent, name, points, top, thick, color, material, see)
	local inner = { V3(-HOLE, 0, HOLE), V3(HOLE, 0, HOLE), V3(HOLE, 0, -HOLE), V3(-HOLE, 0, -HOLE) }
	local function nearest(p)
		return (if p.Z > 0 then (if p.X < 0 then 1 else 2) else (if p.X > 0 then 3 else 4))
	end
	for i, p in points do
		local q = points[i % #points + 1]
		local k, l = nearest(p), nearest(q)
		triangle(parent, name, p, q, inner[k], top, thick, color, material, see)
		if k ~= l then
			triangle(parent, name, q, inner[k], inner[l], top, thick, color, material, see)
		end
	end
end

-- Front left, clockwise seen from above. Longer on one side and with slanted corners.
local BASE = {
	V3(-190, 0, 138),
	V3(-150, 0, 168),
	V3(-16, 0, 159), -- points in the middle of the long sides: a part may be 2048 studs long at most
	V3(118, 0, 150),
	V3(172, 0, 104),
	V3(175, 0, 10),
	V3(178, 0, -84),
	V3(120, 0, -132),
	V3(-15, 0, -132),
	V3(-150, 0, -132),
	V3(-196, 0, -80),
	V3(-193, 0, 29),
}

local function grown(points, by)
	local list = {}
	for i, p in points do
		list[i] = p + p.Unit * by
	end
	return list
end

function X.ground()
	local m, root = step("Ground")
	local far = 1000
	for _, side in { -1, 1 } do
		for _, r in
			{
				{ side * (far + HOLE) / 2, 0, far - HOLE, HOLE * 2 },
				{ -far / 2, side * (far + HOLE) / 2, far, far - HOLE },
				{ far / 2, side * (far + HOLE) / 2, far, far - HOLE },
			}
		do
			tiles(m, "Grass", V3(r[3], 1, r[4]), CF(r[1], GRASS - 0.5, r[2]), C.Grass, M.Grass)
		end
	end
	-- city ground outside the ring road
	local edge = RING + 40
	for _, side in { -1, 1 } do
		local sideways = CF(side * (far + edge) / 2, ROAD - 0.9, 0)
		tiles(m, "CityGround", V3(far - edge, 1, far * 2), sideways, C.City, M.Concrete)
		local ahead = CF(0, ROAD - 0.9, side * (far + edge) / 2)
		tiles(m, "CityGround", V3(edge * 2, 1, far - edge), ahead, C.City, M.Concrete)
		-- ring road and the avenues into the city
		tiles(m, "Road", V3(7, 1, RING * 2 + 7), CF(side * RING, ROAD - 0.5, 0), C.Asphalt, M.Asphalt)
		tiles(m, "Road", V3(RING * 2 - 7, 1, 7), CF(0, ROAD - 0.5, side * RING), C.Asphalt, M.Asphalt)
		for _, x in { -RING, RING } do
			tiles(m, "Road", V3(7, 1, 520), CF(x, ROAD - 0.5, side * (RING + 263.5)), C.Asphalt, M.Asphalt)
			tiles(m, "Road", V3(520, 1, 7), CF(side * (RING + 263.5), ROAD - 0.5, x), C.Asphalt, M.Asphalt)
		end
	end
	-- driveway: from the ring road to the entrance and along the front
	part(m, "Road", V3(6, 1, 241), CF(0, ROAD - 0.5, 346), C.Asphalt, M.Asphalt, true)
	tiles(m, "Road", V3(RING * 2 - 7, 1, 6), CF(0, ROAD - 0.5, 222), C.Asphalt, M.Asphalt)
	for i = 0, 5 do
		part(m, "Line", V3(0.2, 0.1, 5), CF(0, ROAD + 0.02, 258 + i * 34), C.White, nil, false)
	end
	for i = -8, 8 do
		if i ~= 0 then
			part(m, "Line", V3(5, 0.1, 0.2), CF(i * 50, ROAD + 0.02, RING), C.White, nil, false)
			part(m, "Line", V3(5, 0.1, 0.2), CF(i * 50, ROAD + 0.02, 222), C.White, nil, false)
		end
	end
	for i = -3, 3 do
		part(m, "Crossing", V3(0.5, 0.1, 2.6), CF(i * 0.85, ROAD + 0.03, 462), C.White, nil, false)
	end
	plate(m, "Plaza", grown(BASE, 26), PAVE, 2, C.Stone, M.Pavement)
	-- lawns in front, cut by diagonal paths
	for _, side in { -1, 1 } do
		part(m, "Lawn", V3(150, 1, 150), CF(side * 120, GRASS - 0.15, 345), C.Lawn, M.Grass, true)
		part(
			m,
			"Path",
			V3(2.5, 1, 250),
			CF(side * 262, PAVE - 0.6, 345) * CFrame.Angles(0, side * 0.62, 0),
			C.Stone,
			M.Pavement,
			true
		)
		part(m, "Path", V3(2.5, 1, 250), CF(side * 330, PAVE - 0.55, -120), C.Stone, M.Pavement, true)
	end
	part(m, "Path", V3(250, 1, 2.5), CF(0, PAVE - 0.65, -330), C.Stone, M.Pavement, true)
	finish(m, root)
end

function X.base()
	local m, root = step("Base")
	local top = 23.5
	plate(m, "BaseFloor", BASE, -0.1, 0.4, C.Stone, M.Marble)
	plate(m, "BaseRoof", grown(BASE, 5), top, 0.5, C.White)
	for i, p in BASE do
		local q = BASE[i % #BASE + 1]
		local length = (q - p).Magnitude
		local count = math.max(1, math.round(length / 46))
		for k = 1, count do
			local a, b = p:Lerp(q, (k - 1) / count), p:Lerp(q, k / count)
			local width = length / count
			local mid = CFrame.lookAt((a + b) / 2, b)
			part(
				m,
				"Glass",
				V3(0.15, top - 1, width),
				mid + V3(0, (top - 1) / 2 - 0.2, 0),
				rgb(255, 176, 74),
				M.Glass,
				true,
				0.5
			)
			-- two leaning lines per field = the big triangle pattern
			beam(m, "Line", a, (a + b) / 2 + V3(0, top - 0.8, 0), 0.5, C.White)
			beam(m, "Line", (a + b) / 2 + V3(0, top - 0.8, 0), b, 0.5, C.White)
		end
		beam(m, "Rim", p + V3(0, 0.3, 0), q + V3(0, 0.3, 0), 0.35, C.Warm, M.Neon)
		beam(m, "Rim", p + V3(0, 11, 0), q + V3(0, 11, 0), 0.4, C.Gold)
	end
	-- warm light panels and columns inside the hall
	for i, s in
		{
			{ -132, 60 },
			{ -132, -40 },
			{ 128, 50 },
			{ 128, -40 },
			{ -60, 118 },
			{ 50, 116 },
			{ -60, -108 },
			{ 60, -108 },
		}
	do
		local panel = part(m, "HallLight", V3(10, 0.2, 8), CF(s[1], top - 0.9, s[2]), C.Warm, M.Neon)
		if i <= 6 then
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness = rgb(255, 170, 80), 60, 2.6
			l.Parent = panel
		end
		part(m, "Column", V3(1, top - 0.6, 1), CF(s[1] + 24, top / 2 - 0.4, s[2]), C.White, nil, true)
	end
	-- entrance on the front, closed: SGI locked the building
	local door = CF(-14, 0, 160.5) * CFrame.Angles(0, math.rad(-3.8) + math.pi, 0)
	part(m, "Gate", V3(10, 6, 0.5), door * CF(0, 2.9, 0), C.Dark, M.Metal, true)
	part(m, "GateLight", V3(0.3, 5.4, 0.2), door * CF(0, 2.9, -0.3), rgb(255, 70, 60), M.Neon)
	part(m, "Canopy", V3(18, 0.6, 9), door * CF(0, 6.8, -3.4), C.White, nil, true)
	for _, side in { -1, 1 } do
		part(m, "CanopyPost", V3(0.5, 6.7, 0.5), door * CF(side * 8, 3.2, -6.5), C.White, nil, true)
	end
	local board = part(m, "Sign", V3(20, 6, 0.4), door * CF(0, 10.4, -4), C.Dark)
	local gui = Instance.new("SurfaceGui")
	gui.Face, gui.SizingMode, gui.PixelsPerStud = Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.PixelsPerStud, 5
	gui.LightInfluence, gui.MaxDistance = 0, 0
	gui.Parent = board
	local label = Instance.new("TextLabel")
	label.Size, label.BackgroundTransparency, label.Font = UDim2.fromScale(1, 1), 1, Enum.Font.GothamBold
	label.TextScaled, label.TextColor3, label.Text = true, C.Diamond, "SGI"
	label.Parent = gui
	finish(m, root)
end

---------------------------------------------------------------- tower

-- Half width of the tower at share t of its height: wide belly, narrow tip.
local function size(t)
	local s = 1 + 0.15 * math.sin(math.pi * math.min(t / 0.9, 1))
	if t > 0.5 then
		s *= math.sqrt(1 - ((t - 0.5) / 0.52) ^ 2.6)
	end
	return 108 * s
end

-- Points of one half (side = 1 east, -1 west) at one height, evenly spaced from the front slit to the back slit.
-- Low down the outline is a square with round corners (the playable floors must fit), higher up it gets round.
local function outline(t, side)
	local a = size(t)
	local b = a - 4
	local n = 4.4 - 2.2 * math.clamp((t - 0.1) / 0.6, 0, 1)
	local slit = (14 + 17 * math.sin(math.pi * math.clamp(t, 0.05, 1))) * math.min(1, a / 70)
	local fine = {}
	for i = 0, 200 do
		local angle = math.pi / 2 - math.pi * i / 200
		local c, s = math.cos(angle), math.sin(angle)
		local x = a * math.abs(c) ^ (2 / n)
		if x >= slit then
			table.insert(fine, V3(side * x, 0, b * math.sign(s) * math.abs(s) ^ (2 / n)))
		end
	end
	table.insert(fine, 1, V3(side * slit, 0, fine[1].Z))
	table.insert(fine, V3(side * slit, 0, fine[#fine].Z))
	local total = 0
	for i = 2, #fine do
		total += (fine[i] - fine[i - 1]).Magnitude
	end
	local points, walked, want = { fine[1] }, 0, total / SEGMENTS
	for i = 2, #fine do
		local length = (fine[i] - fine[i - 1]).Magnitude
		while #points < SEGMENTS and walked + length >= want * #points do
			table.insert(points, fine[i - 1]:Lerp(fine[i], (want * #points - walked) / length))
		end
		walked += length
	end
	points[SEGMENTS + 1] = fine[#fine]
	return points
end

function X.tower(from, to)
	local name = if from == 1 and to == LEVELS then "Tower" else `Tower{from}`
	local m, root = step(name)
	for level = from, to do
		local t0, t1 = (level - 1) / LEVELS, level / LEVELS
		local y0, y1 = V3(0, Y0 + (Y1 - Y0) * t0, 0), V3(0, Y0 + (Y1 - Y0) * t1, 0)
		local clear = level <= 2 -- floors 1 to 3 are behind these rows
		for _, side in { -1, 1 } do
			local low, high = outline(t0, side), outline(t1, side)
			for k = 1, SEGMENTS do
				local a, b, c, d = low[k] + y0, low[k + 1] + y0, high[k] + y1, high[k + 1] + y1
				local across = ((b - a) + (d - c)).Unit
				local up = ((c + d) - (a + b)) / 2
				local middle = (a + b + c + d) / 4
				local outward = across:Cross(up.Unit) * side
				if outward:Dot(V3(middle.X, 0, middle.Z)) < 0 then
					outward = -outward
				end
				local frame = CFrame.fromMatrix(middle, up.Unit:Cross(outward), up.Unit, outward)
				local width = math.max((b - a).Magnitude, (d - c).Magnitude)
				local color = if (k + level) % 2 == 0 then C.Glass else C.Glass2
				local pane = part(
					m,
					"Pane",
					V3(width + 0.6, up.Magnitude + 0.6, 0.6),
					frame,
					color,
					M.Glass,
					false,
					if clear then 0.7 else 0
				)
				pane.Reflectance = if clear then 0 else 0.12
				-- crossing lines and a bright diamond in every second field
				local lift = outward * 0.9
				if (k + level) % 2 == 0 then
					beam(m, "Lattice", a + lift, d + lift, 1.3, C.Lattice, M.Metal)
				else
					beam(m, "Lattice", b + lift, c + lift, 1.3, C.Lattice, M.Metal)
				end
				if not clear then
					local s = math.min(width, 34) * 0.42
					local spot = CF(0, 0, 2.3) * CFrame.Angles(0, 0, math.pi / 4)
					part(m, "Diamond", V3(s, s, 0.6), frame * spot, C.Diamond, M.Neon, false, 0.25)
				end
			end
			-- blue edges of the two slits
			for _, k in { 1, SEGMENTS + 1 } do
				beam(m, "SlitEdge", low[k] + y0, high[k] + y1, if clear then 0.5 else 3, C.Edge, M.Neon)
			end
		end
		-- the golden atrium behind the slits
		if not clear then
			local l0, l1 = outline(t0, 1), outline(t1, 1)
			for _, k in { 1, SEGMENTS + 1 } do
				local z0, z1 = l0[k].Z, l1[k].Z
				local inward = -math.sign(z0) * 9
				local p0, p1 = V3(0, y0.Y, z0 + inward), V3(0, y1.Y, z1 + inward)
				local wide = math.max(l0[k].X, l1[k].X) * 2 + 8
				local long = (p1 - p0).Magnitude + 1
				local up = (p1 - p0).Unit
				local frame = CFrame.fromMatrix((p0 + p1) / 2, V3(1, 0, 0), up, V3(1, 0, 0):Cross(up))
				part(
					m,
					"Atrium",
					V3(wide, long, 2),
					frame,
					C.Warm:Lerp(C.Gold, level / LEVELS * 0.7),
					M.Neon,
					false,
					0.05
				)
				local out = -inward / 9
				for f = 1, 2 do
					local y = y0.Y + (f - 0.5) * (y1.Y - y0.Y) / 2
					local z = z0 + (z1 - z0) * (f - 0.5) / 2 + inward
					part(m, "AtriumFloor", V3(wide - 7, 2, 8), CF(0, y, z + out * 4), C.Dark)
					if level >= 5 and level <= 11 then
						part(
							m,
							"SkyGarden",
							V3(wide * 0.45, 7, 5),
							CF((if f == 1 then -1 else 1) * wide * 0.12, y + 4, z + out * 4),
							C.Grass,
							M.Grass
						)
					end
				end
			end
		end
	end
	if to == LEVELS then
		local a = size(1)
		part(m, "Cap", V3(a * 1.5, 5, a * 1.5), CF(0, Y1 + 1, 0), C.Dark, M.Metal)
		part(m, "CapLight", V3(a * 0.5, 3, a * 1.6), CF(0, Y1 + 4, 0), C.Edge, M.Neon)
		for _, side in { -1, 1 } do -- the two shells end at different heights
			local h = if side == 1 then 34 else 22
			part(
				m,
				"Tip",
				V3(5, h, a * 1.2),
				CF(side * a * 0.72, Y1 + h / 2 - 4, 0) * CFrame.Angles(0, 0, side * 0.2),
				C.Glass,
				M.Glass
			)
		end
	end
	finish(m, root)
end

---------------------------------------------------------------- park and city

-- Two leaf blocks, turned against each other. x and z in ground size, s is the real height.
local function tree(m, x, z, s, r)
	local green =
		C.Grass:Lerp(if r:NextNumber() < 0.5 then rgb(52, 92, 58) else rgb(128, 150, 70), r:NextNumber() * 0.7)
	local at = CF(x * SCALE, GRASS * SCALE, z * SCALE) * CFrame.Angles(0, r:NextNumber() * 6, 0)
	part(m, "Trunk", V3(s * 0.12, s * 0.5, s * 0.12), at * CF(0, s * 0.25, 0), C.Trunk, nil, true)
	part(m, "Leaves", V3(s * 0.72, s * 0.42, s * 0.72), at * CF(0, s * 0.55, 0), green, M.Grass)
	part(
		m,
		"Leaves",
		V3(s * 0.56, s * 0.4, s * 0.56),
		at * CF(s * 0.05, s * 0.82, 0) * CFrame.Angles(0, 0.7, 0),
		green:Lerp(C.Lawn, 0.25),
		M.Grass
	)
end

-- True when a point is on a road, a path or the plaza.
local function busy(x, z, gap)
	local ax, az = math.abs(x), math.abs(z)
	return (ax < 206 + gap and z < 196 + gap and z > -160 - gap) -- plaza
		or math.abs(z - 222) < 18 + gap
		or (ax < 190 + gap and z > 200)
		or math.abs(ax - 330) < 8 + gap and z < 196 and z > -436
		or math.abs(z + 330) < 8 + gap and ax < 345
		or math.abs(ax - (262 + (z - 345) * 0.714)) < 12 + gap and z > 240 -- diagonal paths
		or ax > RING - 24 - gap
		or az > RING - 24 - gap
end

function X.park()
	local m, root = step("Park")
	local r = Random.new(7)
	local planted = 0
	for _ = 1, 1800 do
		if planted >= 260 then
			break
		end
		local x, z = r:NextNumber(-440, 440), r:NextNumber(-440, 440)
		if not busy(x, z, 12) then
			planted += 1
			tree(m, x, z, r:NextNumber(60, 140), r)
		end
	end
	for _, side in { -1, 1 } do
		for i = 0, 4 do -- hedges along the driveway
			part(
				m,
				"Hedge",
				V3(8, 8, 220),
				CF(side * 4.6 * SCALE, GRASS * SCALE + 2.5, (262 + i * 36) * SCALE),
				C.Grass:Lerp(rgb(40, 80, 50), 0.4),
				M.Grass,
				true
			)
		end
		for i = 0, 2 do -- row of trees in front of the glass
			tree(m, side * (62 + i * 26), 198, 70, r)
		end
	end
	local lamps = {}
	for i = -3, 3 do
		table.insert(lamps, { i * 62 + 31, 246, 0 })
		table.insert(lamps, { i * 120, RING - 30, 0 })
	end
	for i = 0, 3 do
		table.insert(lamps, { 316, 130 - i * 130, math.pi / 2 })
		table.insert(lamps, { -316, 130 - i * 130, -math.pi / 2 })
	end
	for i, l in lamps do
		local at = CF(l[1] * SCALE, GRASS * SCALE, l[2] * SCALE) * CFrame.Angles(0, l[3], 0)
		part(m, "LampPost", V3(1.2, 26, 1.2), at * CF(0, 13, 0), C.Dark, nil, true)
		part(m, "LampArm", V3(1, 1, 8), at * CF(0, 25.6, -4), C.Dark)
		local head = part(m, "LampHead", V3(2.4, 0.8, 4), at * CF(0, 24.8, -7), C.Lamp, M.Neon)
		if i % 2 == 1 then
			local light = Instance.new("PointLight")
			light.Color, light.Range, light.Brightness = C.Lamp, 60, 1.6
			light.Parent = head
		end
	end
	local paints = { rgb(200, 70, 60), rgb(225, 228, 232), rgb(60, 80, 110), rgb(230, 180, 70), rgb(50, 54, 60) }
	for i, c in
		{
			{ -150, 220.6, 1 },
			{ -60, 223.4, -1 },
			{ 90, 220.6, 1 },
			{ 190, 223.4, -1 },
			{ -300, 223.4, -1 },
			{ -1.5, 300, 2 },
			{ 1.5, 380, -2 },
			{ -200, RING - 1.7, 1 },
			{ 60, RING + 1.7, -1 },
			{ 260, RING - 1.7, 1 },
		}
	do
		local turn = if math.abs(c[3]) == 1 then c[3] * math.pi / 2 else (if c[3] > 0 then 0 else math.pi)
		local at = CF(c[1] * SCALE, ROAD * SCALE, c[2] * SCALE) * CFrame.Angles(0, turn, 0)
		part(m, "Car", V3(6.4, 2.4, 14), at * CF(0, 2, 0), paints[i % #paints + 1], nil, true)
		part(m, "CarTop", V3(5.6, 2, 7), at * CF(0, 4.2, 0.6), C.Dark, M.Glass)
		part(m, "CarFront", V3(5.6, 0.7, 0.3), at * CF(0, 2.2, -7.1), C.Lamp, M.Neon)
		part(m, "CarBack", V3(5.6, 0.7, 0.3), at * CF(0, 2.2, 7.1), rgb(255, 50, 40), M.Neon)
	end
	m.Parent = root
end

function X.city()
	local m, root = step("City")
	local r = Random.new(21)
	local haze = rgb(150, 176, 182)
	-- One block with floor slabs sticking out: reads as a building for 12 triangles per piece.
	local function building(x, z, w, d, h, far, bands)
		local color = rgb(96, 116, 126):Lerp(haze, far):Lerp(rgb(206, 178, 146), r:NextNumber() * 0.3)
		local at = CF(x, ROAD, z)
		part(m, "Building", V3(w, h, d), at * CF(0, h / 2, 0), color, nil, true)
		for i = 1, bands do
			local y = h * (i - 0.3) / bands
			local lit = r:NextNumber() < 0.22
			part(
				m,
				"Band",
				V3(w + 3, h / bands * 0.3, d + 3),
				at * CF(0, y, 0),
				if lit then C.Warm:Lerp(color, 0.45) else color:Lerp(C.White, 0.35)
			)
		end
		if bands > 3 then
			part(m, "RoofBox", V3(w * 0.4, 5, d * 0.4), at * CF(w * 0.1, h + 2.5, 0), color:Lerp(C.Dark, 0.3))
		end
	end
	local function free(x, z, w)
		local gap = 26 + w / 2
		return math.abs(math.abs(x) - RING) > gap
			and math.abs(math.abs(z) - RING) > gap
			and (math.abs(x) > RING + gap or math.abs(z) > RING + gap)
	end
	for x = -1020, 1020, 136 do
		for z = -1020, 1020, 136 do
			local distance = math.max(math.abs(x), math.abs(z))
			local w, d = r:NextNumber(62, 96), r:NextNumber(62, 96)
			local px, pz = x + r:NextNumber(-14, 14), z + r:NextNumber(-14, 14)
			local h, skip = r:NextNumber(), r:NextNumber()
			-- further out the city thins out, only what fills the skyline stays
			if free(px, pz, 96) and distance > 540 and skip > (if distance > 800 then 0.5 else 0.08) then
				local near = distance < 720
				building(
					px,
					pz,
					w,
					d,
					(if near then 60 else 80) + h * h * (if near then 120 else 160),
					if near then 0.15 else 0.5,
					if near then 5 else 3
				)
			end
		end
	end
	building(660, -640, 170, 110, 250, 0.35, 12) -- the big neighbour
	-- 2D skyline: thin cards far away
	for i = 1, 40 do
		local angle = i / 40 * math.pi * 2
		local distance = r:NextNumber(1250, 1400)
		local h, w = r:NextNumber(80, 150), r:NextNumber(110, 220)
		part(
			m,
			"Skyline",
			V3(w, h + 100, 2), -- reaches below the ground, which ends before the cards
			CFrame.lookAt(V3(math.cos(angle) * distance, h / 2 - 50, math.sin(angle) * distance), V3(0, h / 2 - 50, 0)),
			haze:Lerp(C.White, r:NextNumber() * 0.25)
		)
	end
	finish(m, root)
end

-- Early evening like the reference. The values from before are kept as attributes on Workspace.Exterior.
function X.sky()
	local lighting = game:GetService("Lighting")
	local root = workspace:FindFirstChild("Exterior")
	if root and not root:GetAttribute("OldClockTime") then
		for _, name in { "ClockTime", "Brightness", "ExposureCompensation", "Ambient", "OutdoorAmbient" } do
			root:SetAttribute("Old" .. name, lighting[name])
		end
	end
	lighting.ClockTime = 17.45
	lighting.GeographicLatitude = 10
	lighting.Brightness = 2.2
	lighting.ExposureCompensation = -0.05
	lighting.OutdoorAmbient = rgb(128, 146, 156)
	local sky = lighting:FindFirstChildOfClass("Sky")
	if sky then
		sky.StarCount = 0
	end
	local air = lighting:FindFirstChildOfClass("Atmosphere")
	if air then
		air.Density, air.Offset, air.Haze, air.Glare = 0.08, 0.1, 1.1, 0.2
		air.Color, air.Decay = rgb(176, 206, 212), rgb(236, 176, 112)
	end
end

return X
