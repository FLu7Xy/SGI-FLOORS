--!nocheck
-- Turns every floor of BuildMap into Evergreen, a solarpunk colony around the water: rock waterfalls under a giant tree,
-- treehouses, farm towers, open rooms under timber balconies, plant columns, ring gardens and round ceiling windows.
-- After Fluxy's references from 2026-12-24. No walls full of windows, he does not like them.
-- Pieces come from ServerStorage.Models (made in art/models, see BuildModels). Run in edit mode after BuildMap:
--   local Hall = require(game.ServerStorage.Tools.BuildHall:Clone())
--   Hall.floor(0) ... Hall.floor(3) Hall.roof() Hall.light()
-- Every call replaces only its own Hall folder. Everything above the ground is scenery: nobody can get up there yet.
-- Kit pieces never collide, invisible blocks do. Hall.Inside is what players on far floors do not need to see
-- (FloorController hides it), the rest of Hall shows through the open middle.

local Hall = {}

local H, SLAB, OUT, IN, CUT, LAST = 192, 4, 640, 300, 176, 3 -- same numbers as BuildMap
local TOP = H - SLAB -- ceiling
local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local ONE, BACK = V3(1, 1, 1), ANG(0, math.pi, 0)
local rgb, M = Color3.fromRGB, Enum.Material
local C = {
	Timber = rgb(178, 118, 70),
	Dark = rgb(122, 78, 48),
	Plank = rgb(214, 168, 118),
	Lawn = rgb(158, 208, 98),
	Moss = rgb(112, 164, 78),
	Leaf = rgb(110, 160, 72),
	Path = rgb(244, 226, 196),
	Teal = rgb(70, 156, 150),
	Vein = rgb(110, 226, 214),
	Lamp = rgb(255, 226, 170),
	Pink = rgb(255, 170, 220),
	Day = rgb(236, 246, 252),
}
local FLOW = "rbxassetid://112002168517102"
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

-- Something to bump into, for kit pieces that do not collide themselves. `frame` = floor in the middle.
local function block(parent, frame, wide, high, deep)
	return part(parent, "Block", V3(wide, high, deep), frame * CF(0, high / 2, 0), C.Dark, nil, true, 1)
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

-- Dark patch under a garden bed: 16 triangles.
local function moss(parent, frame, wide, top)
	local source = kit and kit:FindFirstChild("Moss")
	if source then
		local p = source.Body:Clone()
		p.Name, p.TextureID, p.Size = "Moss", "", V3(wide, source.Body.Size.Y, wide)
		p.CFrame, p.Color, p.Material = frame * CF(0, top, 0), C.Moss, M.Grass
		p.Parent = parent
	end
end

-- Flat triangle in a cut corner of the pool hole. `x`, `z` = which corner (-1 or 1), `at` = its height.
local function corner(parent, name, at, x, z, color, material)
	local w = Instance.new("WedgePart")
	w.Name, w.Anchored, w.Size, w.Color, w.Material = name, true, V3(0.3, 180, 180), color, material
	w.CanCollide, w.CanQuery, w.CanTouch, w.CastShadow = false, false, false, false
	local a, b = V3(-x, 0, 0), V3(0, 0, z)
	w.CFrame = at * CF(x * 214, 0, z * 214) * CFrame.fromMatrix(Vector3.zero, a:Cross(b), a, b)
	w.Parent = parent
end

-- One kit piece with its origin at `frame`. The pieces are kept flat, without models. Returns its parts by group.
local function put(folder, name, frame, scale)
	scale = if type(scale) == "number" then V3(scale, scale, scale) else scale or ONE
	local template = kit and kit:FindFirstChild(name)
	local groups = {}
	if not template then
		return groups -- the headless test has no models
	end
	for _, source in template:GetChildren() do
		local p = source:Clone()
		p.Name = if source.Name == "Body" then name else name .. source.Name
		p.Size = source.Size * scale
		p.CFrame = frame * CF(source.CFrame.Position * scale)
		p:SetAttribute("Pivot", nil)
		p.Parent = folder
		groups[source.Name] = p
	end
	return groups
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

local function lamp(parent, range, brightness, color)
	if parent then
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = color or C.Lamp, range, brightness
		l.Parent = parent
	end
end

-- Pieces side by side along the X axis of `frame`, about `every` studs apart.
local function row(folder, name, frame, long, every, scale, turn)
	local count = math.max(1, math.round(long / every))
	for i = 1, count do
		put(folder, name, frame * CF(((i - 0.5) / count - 0.5) * long, 0, 0) * (turn or CFrame.identity), scale)
	end
end

-- Moving streaks on a waterfall, from `top` down to `low`. `frame` looks to the front (-Z).
local function flow(holder, frame, top, low, wide)
	if not holder then
		return
	end
	local ends = {}
	for i, point in { top, low } do
		local a = Instance.new("Attachment")
		a.Parent = holder
		-- X runs down the water, Y across it
		a.WorldCFrame = frame * CFrame.fromMatrix(point, V3(0, -1, 0), V3(1, 0, 0), V3(0, 0, 1))
		ends[i] = a
	end
	local b = Instance.new("Beam")
	b.Attachment0, b.Attachment1 = ends[1], ends[2]
	b.Texture, b.TextureMode, b.TextureLength, b.TextureSpeed = FLOW, Enum.TextureMode.Wrap, 26, 0.9
	b.Width0, b.Width1, b.Segments, b.FaceCamera = wide, wide * 1.06, 10, false
	b.Transparency = NumberSequence.new(0.15)
	b.LightEmission, b.LightInfluence = 0.25, 0.6
	b.Parent = holder
end

-- Low planters in one line: cover in a fight. `frame` = floor in the middle, long side along X.
local function planters(folder, frame, long)
	local count = math.max(1, math.round(long / 34))
	local one = long / count
	for i = 1, count do
		put(folder, "PlantBox", frame * CF((i - (count + 1) / 2) * one, 0, 0), V3(one / 18.4, 1, 1))
	end
	block(folder, frame, long, 3.5, 6)
end

local TREES = { { "TreeA", 18.9 }, { "TreeB", 22.5 }, { "TreeA", 18.9 }, { "TreeC", 16.1 } }
local function tree(folder, frame, tall, r)
	local kind = TREES[r:NextInteger(1, #TREES)]
	put(folder, kind[1], frame * ANG(0, r:NextNumber() * 6, 0), tall / kind[2])
end

---------------------------------------------------------------- columns and ceiling

local function column(folder, foot, name, thick)
	lamp(put(folder, name, foot).Glow, 60, 1.4)
	block(folder, foot, thick, TOP, thick)
	block(folder, foot, 21, 4.6, 21)
end

-- The ones at the pool are seen from every floor, the others only from their own.
local function columns(folder, inside, y, at)
	for quarter = 0, 3 do
		for _, side in { -1, 1 } do
			local q = CF(0, y, 0) * ANG(0, quarter * math.pi / 2, 0)
			column(folder, q * CF(side * 140, 0, -IN - 18) * BACK, "GroveEdge", 10)
		end
		local corner = CF(0, y, 0) * ANG(0, (quarter + 0.5) * math.pi / 2, 0)
		column(folder, corner * CF(0, 0, -IN - 26), "Helix", 17)
	end
	for _, side in { -1, 1 } do
		column(inside, at(side * 240, 0, -450), "Grove", 10)
		column(inside, at(side * 420, 0, -470), "Bamboo", 14)
	end
	column(inside, at(-540, 0, 250), "Bamboo", 14)
end

local ROSES = { { -400, -400 }, { 400, -400 }, { -400, 400 }, { 400, 400 }, { -400, 80 }, { 400, 80 }, { 80, -400 } }

-- Plank ceiling with timber triangles, fields of 160 studs, and round windows in some of them. Crossing beams have
-- different depths, so nothing flickers.
local function ceiling(folder, at, number, r)
	-- the strip along the south window leaves the hole of the stairs open
	for _, p in
		{
			{ 0, -472, 1280, 336 },
			{ 0, 460, 1280, 312 },
			{ -472, 0, 336, 608 },
			{ 472, 0, 336, 608 },
			{ -34, 628, 1212, 24 },
		}
	do
		part(folder, "Ceiling", V3(p[3], 0.3, p[4]), at(p[1], TOP - 0.15, p[2]), C.Plank, M.WoodPlanks)
	end
	for _, side in { -1, 1 } do
		for _, other in { -1, 1 } do
			corner(folder, "Ceiling", at(0, TOP - 0.15, 0), side, other, C.Plank, M.WoodPlanks)
		end
	end
	for _, a in { -480, -320, 320, 480 } do
		beam(folder, "Beam", at(-OUT, TOP - 2.6, a), at(OUT, TOP - 2.6, a), 5, 5.2, C.Dark)
		beam(folder, "Beam", at(a, TOP - 2.4, -OUT), at(a, TOP - 2.4, OUT), 5, 4.8, C.Dark)
	end
	for _, side in { -1, 1 } do
		for _, a in { -160, 0, 160 } do
			beam(folder, "Beam", at(a, TOP - 2, side * 321), at(a, TOP - 2, side * OUT), 3, 4, C.Dark)
			beam(folder, "Beam", at(side * 321, TOP - 2, a), at(side * OUT, TOP - 2, a), 4, 4, C.Dark)
		end
	end
	for _, rose in ROSES do
		put(folder, "SkyRose", at(rose[1], TOP - 0.4, rose[2]) * ANG(0, rose[1], 0), 1.15)
	end
	for i = -4, 3 do
		for j = -4, 3 do
			local x, z = i * 160 + 80, j * 160 + 80
			local free = math.max(math.abs(x), math.abs(z)) > 320
			free = free and not (number < LAST and x == 560 and z == 560) -- the stairs go up through this field
			for _, rose in ROSES do
				free = free and not (rose[1] == x and rose[2] == z)
			end
			if free then
				local s = if (i + j) % 2 == 0 then 1 else -1
				local from, to = at(x - 80, TOP - 1.8, z - 80 * s), at(x + 80, TOP - 1.8, z + 80 * s)
				beam(folder, "Beam", from, to, 3.4, 3.6, C.Timber)
				if r:NextNumber() < 0.35 then
					local k = r:NextNumber(-50, 50)
					local turn = ANG(0, -s * math.pi / 4, 0)
					put(folder, "Garland", at(x + k, TOP - 3.4, z + k * s) * turn, V3(1.7, 1.5, 1.7))
				end
			end
		end
	end
	for _, h in { { 430, 76, 1.5 }, { -440, 150, 1.25 }, { 0, -440, 1.1 } } do
		lamp(put(folder, "Halo", at(h[1], TOP, h[2]), V3(h[3], 1, h[3])).Glow, 60, 1.6)
	end
end

-- Hanging gardens on the edge of the hole.
local function rim(folder, y)
	for quarter = 0, 3 do
		local q = CF(0, y, 0) * ANG(0, quarter * math.pi / 2, 0)
		local slanted = q * CF(IN - CUT / 2, 0, -IN + CUT / 2) * ANG(0, -math.pi / 4, 0) * CF(0, 0, 1.8)
		for _, e in { { q * CF(0, 0, -IN + 1.8), (IN - CUT) * 2 - 2 }, { slanted, CUT * math.sqrt(2) - 2 } } do
			part(folder, "Trough", V3(e[2], 3, 3), e[1] * CF(0, -1.9, 0), C.Dark, M.Wood)
			row(folder, "Ledge", e[1] * CF(0, -0.4, 0.4), e[2], 125, ONE, BACK)
			row(folder, "Garland", e[1] * CF(0, -0.6, 2.2), e[2], 62, V3(1.6, 1.5, 1.6))
		end
	end
end

---------------------------------------------------------------- walls

-- Walls of leaves between the rooms: middle and length along the side.
local LEAVES = { { -298, 206 }, { -68, 54 }, { 68, 54 }, { 215, 42 }, { 355, 42 }, { 488, 126 } }
local ROOMS = { "BayFood", "BayFarm", "BaySpring", "BayLab", "BayLibrary", "BayRest" }

-- An open room, 48 wide and 45 high. `frame` = middle of its back on the floor, -Z = into the hall.
local function room(folder, frame, name, solid)
	local water = put(folder, name, frame).Water
	if name == "BaySpring" then
		flow(water, frame, V3(0, 31, -10.2), V3(0, 2.6, -11), 10)
	end
	if solid then
		block(folder, frame * CF(0, 0, -7.5), 48, 44, 15)
	end
end

-- Timber balcony. `edge` = top of its front edge in the middle, X along it, -Z into the hall.
local function balcony(folder, edge, long, deep, every)
	part(folder, "Deck", V3(long, 2.4, deep), edge * CF(0, -1.2, deep / 2), C.Plank, M.WoodPlanks)
	part(folder, "DeckBeam", V3(long + 1, 5, 1.8), edge * CF(0, -2.2, -0.4), C.Timber, M.Wood)
	part(folder, "DeckLight", V3(long, 0.4, 0.7), edge * CF(0, -4.9, 0.4), C.Lamp, M.Neon)
	part(folder, "DeckRail", V3(long, 0.9, 1.5), edge * CF(0, 5.7, 0.6), C.Timber, M.Wood)
	part(folder, "DeckRail", V3(long, 0.7, 0.8), edge * CF(0, 3.2, 0.6), C.Dark, M.Wood)
	row(folder, "DeckVine", edge, long, every)
end

-- One side of the hall: rooms on the ground, a balcony with more rooms, a garden terrace above.
local function wall(folder, at, side, number, r)
	local face = ANG(0, side * math.pi / 2, 0)
	local order = side + number + 1
	local function nextRoom()
		order += 1
		return ROOMS[order % #ROOMS + 1]
	end
	for _, z in { -525, -475, -425, -170, -120, 120, 170, 260, 310, 400 } do
		room(folder, at(side * (OUT - 1), 0, z) * face, nextRoom(), true)
	end
	for _, z in { -470, -330, -280, 90, 230, 370 } do
		room(folder, at(side * (OUT - 1), 52, z) * face, nextRoom(), false)
	end
	for _, z in LEAVES do
		local panel = at(side * (OUT - 1.5), 0, z[1]) * face
		part(folder, "LeafWall", V3(z[2], 48, 2), panel * CF(0, 24, 0), C.Leaf, M.LeafyGrass)
		row(folder, "Garland", panel * CF(0, 45, -2), z[2], 56, V3(2.2, 1.7, 2.2))
	end
	balcony(folder, at(side * (OUT - 50), 52, 0) * face, 1140, 50, 76)
	balcony(folder, at(side * (OUT - 26), 106, 0) * face, 900, 26, 128)
	for _, z in { -552, -456, -360, -264, -168, -72, 72, 168, 264, 360, 456, 552 } do
		local foot = at(side * (OUT - 46), 0, z) * face
		put(folder, "YPost", foot, V3(1, 49 / 48, 1))
		block(folder, foot, 6, 48, 6)
	end
	for _, z in { -380, -130, 40, 320 } do
		put(folder, "Banner", at(side * (OUT - 27.4), 102, z) * face, 1.25)
		tree(folder, at(side * (OUT - 14), 106, z + 60), 24, r)
	end
	for _, z in { -230, 150 } do
		put(folder, "SolarRack", at(side * (OUT - 12), 106, z) * face, 1.4)
	end
	-- the lift on this side: a timber gate, the shaft above it is a vertical garden
	local door = at(side * OUT, 0, 0) * face
	for _, x in { -10, 10 } do
		part(folder, "Gate", V3(3, 20, 3.4), door * CF(x, 10, -1.7), C.Timber, M.Wood)
	end
	part(folder, "Gate", V3(28, 3.4, 5), door * CF(0, 21, -2.5), C.Dark, M.Wood)
	part(folder, "DeckLight", V3(22, 0.5, 0.6), door * CF(0, 19, -3.6), C.Lamp, M.Neon)
	part(folder, "LeafWall", V3(64, 23, 1.4), door * CF(0, 35.5, -0.7), C.Leaf, M.LeafyGrass)
	part(folder, "LeafWall", V3(64, TOP - 54, 1.4), door * CF(0, (TOP + 54) / 2, -0.7), C.Leaf, M.LeafyGrass)
	for _, x in { -15, 15 } do
		put(folder, "Garland", door * CF(x, 45, -1.6), V3(1.5, 1, 1.5))
		put(folder, "Garland", door * CF(x, TOP - 6, -1.6), V3(1.5, 2, 1.5))
	end
	for _, z in { -300, 300 } do
		local panel = part(folder, "DeckLamp", V3(10, 0.4, 240), at(side * (OUT - 26), 49.4, z), C.Lamp, M.Neon)
		local l = Instance.new("SurfaceLight")
		l.Color, l.Range, l.Brightness, l.Face, l.Angle = C.Lamp, 60, 1.5, Enum.NormalId.Bottom, 150
		l.Parent = panel
	end
end

-- Curved timber ribs along the two glass walls. The stairs up stand in the south-east, the great tree in the south.
local function ribs(folder, at)
	for _, x in { -480, -320, -160, 160, 320, 480 } do
		put(folder, "Arch", at(x, 0, -OUT + 1) * BACK)
		block(folder, at(x, 0, -OUT + 5), 12, 60, 11)
	end
	for _, x in { -480, -400 } do
		put(folder, "Arch", at(x, 0, OUT - 1))
		block(folder, at(x, 0, OUT - 5), 12, 60, 11)
	end
end

-- Timber bridge from `a` to `b` (positions on its walkway).
local function bridge(folder, a, b, wide, every)
	local long = (b.Position - a.Position).Magnitude
	local middle = CFrame.lookAt((a.Position + b.Position) / 2, b.Position)
	part(folder, "Bridge", V3(wide, 2.4, long), middle * CF(0, -1.4, 0), C.Plank, M.WoodPlanks)
	for _, side in { -1, 1 } do
		local edge = middle * CF(side * wide / 2, 0, 0) * ANG(0, -side * math.pi / 2, 0)
		part(folder, "DeckBeam", V3(long, 4.4, 1.4), edge * CF(0, -1.6, -0.5), C.Timber, M.Wood)
		part(folder, "DeckRail", V3(long, 0.9, 1.4), edge * CF(0, 5.7, 0.6), C.Timber, M.Wood)
		part(folder, "DeckRail", V3(long, 0.7, 0.8), edge * CF(0, 3.2, 0.6), C.Dark, M.Wood)
		row(folder, "DeckVine", edge, long - 40, every)
	end
end

-- From balcony to balcony, hanging from the ceiling.
local function skyBridge(folder, at, z)
	local x = OUT - 51
	bridge(folder, at(-x, 52, z), at(x, 52, z), 20, 180)
	for _, k in { -380, -130, 130, 380 } do
		for _, side in { -1, 1 } do
			part(folder, "Rod", V3(1.4, TOP - 52, 1.4), at(k, (TOP + 52) / 2, z + side * 10.4), C.Dark)
		end
	end
	row(folder, "Lantern", at(0, 49.4, z), x * 2 - 200, 210, 1.8)
end

---------------------------------------------------------------- landmarks

local function greatTree(folder, frame, s, tall)
	lamp(put(folder, "GreatTree", frame, V3(s, tall or s, s)).Glow, 60, 1.4)
	block(folder, frame, 52 * s, 7 * s, 52 * s)
	block(folder, frame, 22 * s, 90 * s, 22 * s)
end

-- The heart of the floor, looking at the pool: rock terraces with waterfalls, the giant tree behind them.
local function falls(folder, frame)
	local groups = put(folder, "Falls", frame)
	flow(groups.Water, frame, V3(0, 66, 43.4), V3(0, 41.6, 42), 23)
	flow(groups.Water, frame, V3(0, 41.6, 19.4), V3(0, 21, 18), 29)
	flow(groups.Water, frame, V3(0, 21, -5.6), V3(0, 1.4, -6.6), 35)
	flow(groups.Water, frame, V3(74, 20, -4.6), V3(74, 1.4, -5.4), 16)
	flow(groups.Water, frame, V3(-70, 20, -4.6), V3(-70, 1.4, -5.4), 16)
	flow(groups.Water, frame, V3(52, 39, 20.4), V3(52, 20.4, 19.4), 14)
	if groups.Water then
		lamp(groups.Cyan, 60, 1.2, C.Vein)
		local spot = Instance.new("Attachment")
		spot.Parent = groups.Water
		spot.WorldCFrame = frame * CF(0, 3, -10)
		local mist = Instance.new("ParticleEmitter")
		mist.Name, mist.Texture = "Mist", "rbxasset://textures/particles/smoke_main.dds"
		mist.Rate, mist.Lifetime, mist.Speed = 4, NumberRange.new(2.5, 4), NumberRange.new(2, 4)
		mist.Size = NumberSequence.new(9, 20)
		mist.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.3, 0.8),
			NumberSequenceKeypoint.new(1, 1),
		})
		mist.SpreadAngle, mist.LightInfluence, mist.Color = Vector2.new(60, 20), 1, ColorSequence.new(C.Day)
		mist.Parent = spot
		-- a few lights drifting through the air
		local air = part(folder, "Pollen", V3(520, 60, 260), frame * CF(0, 60, -20), C.Lamp, nil, false, 1)
		local pollen = Instance.new("ParticleEmitter")
		pollen.Texture, pollen.Rate = "rbxasset://textures/particles/sparkles_main.dds", 9
		pollen.Lifetime, pollen.Speed = NumberRange.new(6, 9), NumberRange.new(1, 3)
		pollen.Size, pollen.Color = NumberSequence.new(1.6), ColorSequence.new(C.Lamp)
		pollen.SpreadAngle, pollen.LightEmission = Vector2.new(180, 180), 0.8
		pollen.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.3, 0.25),
			NumberSequenceKeypoint.new(0.7, 0.25),
			NumberSequenceKeypoint.new(1, 1),
		})
		pollen.Parent = air
	end
	block(folder, frame * CF(0, 0, 41), 216, 19, 82)
	block(folder, frame * CF(0, 19, 52), 160, 20, 60)
	block(folder, frame * CF(0, 39, 64), 104, 28, 36)
	greatTree(folder, frame * CF(0, 0, 124), 0.95, 1.05)
end

local function farmTower(folder, frame)
	lamp(put(folder, "FarmTower", frame).Pink, 60, 1.6, C.Pink)
	block(folder, frame, 44, 112, 44)
end

-- Round deck in a great tree, with a bridge to the balcony at `from`.
local function treehouse(folder, frame, from)
	greatTree(folder, frame, 0.72)
	put(folder, "TreeHouse", frame)
	local rim = CFrame.lookAt(frame.Position + V3(0, 46, 0), from.Position) * CF(0, 0, -36)
	bridge(folder, from, CF(rim.Position.X, frame.Y + 46, rim.Position.Z), 12, 90)
end

local function lounge(folder, frame)
	put(folder, "Lounge", frame)
	block(folder, frame * CF(-1, 0, 12.4), 20, 6.6, 7)
	block(folder, frame * CF(13.4, 0, -1), 7, 6.6, 14)
	block(folder, frame * CF(-1, 0, 0), 12, 3.4, 7)
end

local function pavilion(folder, frame)
	put(folder, "Pavilion", frame)
	for _, x in { -17, 17 } do
		for _, z in { -10, 10 } do
			block(folder, frame * CF(x, 0, z), 1.8, 14, 1.8)
		end
	end
	block(folder, frame * CF(0, 0, 4), 22, 4.4, 4)
end

---------------------------------------------------------------- ground

-- Lawns with a timber boardwalk round the pool and stone paths like in Fluxy's drawing: one ring, with an arm out to
-- every station. Thin light veins run along the paths, lamps stand on their outer side.
local function streets(folder, at, spot, number)
	for _, side in { -1, 1 } do
		part(folder, "Lawn", V3(1264, 0.3, 312), at(0, -0.11, side * 460), C.Lawn, M.Grass)
		part(folder, "Lawn", V3(328, 0.3, 608), at(side * 468, -0.11, 0), C.Lawn, M.Grass)
		for _, other in { -1, 1 } do
			corner(folder, "Lawn", at(0, -0.11, 0), side, other, C.Lawn, M.Grass)
		end
	end
	for quarter = 0, 3 do
		local q = at(0, 0, 0) * ANG(0, quarter * math.pi / 2, 0)
		local slanted = q * CF(IN - CUT / 2, 0, -IN + CUT / 2) * ANG(0, -math.pi / 4, 0)
		part(folder, "Boardwalk", V3(270, 0.3, 26), q * CF(0, -0.08, -IN - 13), C.Plank, M.WoodPlanks)
		part(folder, "Boardwalk", V3(268, 0.3, 26), slanted * CF(0, -0.075, -13), C.Plank, M.WoodPlanks)
	end
	local count = 0
	local function street(x1, z1, x2, z2, wide, lamps)
		count += 1 -- every piece lies a little higher, so crossings do not flicker
		local a, b = spot(x1, count * 0.012 - 0.05, z1), spot(x2, count * 0.012 - 0.05, z2)
		local middle = CFrame.lookAt((a.Position + b.Position) / 2, b.Position)
		local long = (b.Position - a.Position).Magnitude
		part(folder, "Street", V3(wide, 0.3, long + wide * 0.4), middle, C.Path, M.Limestone)
		for _, side in { -1, 1 } do
			local vein = middle * CF(side * (wide / 2 - 2.4), 0.03, 0)
			part(folder, "Vein", V3(0.5, 0.3, long), vein, C.Vein, M.Neon)
		end
		for i = 1, lamps do
			local post = middle * CF(wide / 2 + 4, -count * 0.012 + 0.05, ((i - 0.5) / lamps - 0.5) * long)
			if (post.Position - spot(215, 0, 38).Position).Magnitude > 128 then -- not in the boss arena
				put(folder, "LampPost", post)
				block(folder, post, 3.8, 8, 3.8)
			end
		end
	end
	-- counter-clockwise, so that the right side of every piece points away from the pool
	local ring =
		{ { -178, 0 }, { -128, 128 }, { 0, 172 }, { 128, 128 }, { 178, 0 }, { 128, -128 }, { 0, -178 }, { -128, -128 } }
	for i, p in ring do
		local n = ring[i % #ring + 1]
		street(p[1], p[2], n[1], n[2], 30, 2)
	end
	street(-314, 0, -178, 0, 36, 2)
	street(178, 0, 314, 0, 36, 0)
	if number == 0 then
		street(220, -130, 178, 0, 30, 2)
		disc(folder, spot(226, 0, -146), 210, 0.3, C.Dark, M.WoodPlanks)
		disc(folder, spot(226, 0, -146), 198, 0.34, C.Path, M.Limestone)
		return
	end
	street(-128, -128, -240, -139, 30, 2)
	street(0, -178, 0, -268, 30, 2)
	street(128, -128, 240, -139, 30, 2)
	for _, s in { { -251, -145, 60 }, { 0, -280, 0 }, { 251, -145, -60 } } do
		local frame = spot(s[1], 0, s[2]) * ANG(0, math.rad(s[3]), 0)
		disc(folder, frame, 108, 0.3, C.Dark, M.WoodPlanks)
		disc(folder, frame, 98, 0.34, C.Path, M.Limestone)
		-- the solar flower can be seen from anywhere on the floor
		put(folder, "SolarFlower", frame * CF(0, 0, -32) * BACK)
		block(folder, frame * CF(0, 0, -32), 8, 76, 8)
		for _, side in { -1, 1 } do
			planters(folder, frame * CF(side * 38, 0, -2) * ANG(0, math.pi / 2, 0), 40)
			put(folder, "SolarTree", frame * CF(side * 40, 0, -34))
			put(folder, "GiantFlower", frame * CF(side * 26, 0, -40), 1.3)
		end
	end
	local arena = spot(215, 0, 38) -- the boss
	disc(folder, arena, 236, 0.3, C.Dark, M.WoodPlanks)
	disc(folder, arena, 224, 0.34, C.Path, M.Limestone)
	disc(folder, arena, 104, 0.38, C.Teal)
	disc(folder, arena, 94, 0.42, C.Path, M.Limestone)
end

-- One garden bed: a tree, a giant flower or rocks in the middle, big leaves and flowers around it, on dark moss.
local function bed(folder, frame, wide, r, kind)
	moss(folder, frame, wide, 0.08 + wide * 0.002)
	if kind == 1 then
		tree(folder, frame, r:NextNumber(42, 62), r)
	elseif kind == 2 then
		put(folder, "GiantFlower", frame, r:NextNumber(1.5, 2.1))
	else
		put(folder, "Rocks", frame, 1.7)
		put(folder, "Crystals", frame * CF(-8, 0, -7), 1.6)
	end
	local count = math.round(wide / 7)
	for i = 1, count do
		local around = frame * ANG(0, (i + r:NextNumber(-0.25, 0.25)) / count * math.pi * 2, 0)
		local out = CF(0, 0, wide * r:NextNumber(0.28, 0.42))
		if i % 2 == 0 then
			put(folder, "BigPlant", around * out, r:NextNumber(0.9, 1.7))
		else
			put(folder, if i % 4 == 1 then "Flowers" else "Tuft", around * out, r:NextNumber(1.4, 2.2))
		end
	end
end

-- Garden beds on the lawns, away from paths, stations and everything that was built.
-- x, z and how much room each thing needs, in studs.
local function wild(folder, at, number, r, planted)
	local taken = {
		{ 0, 440, 150 },
		{ 0, 560, 60 },
		{ -285, 490, 34 },
		{ 285, 490, 34 },
		{ -505, 480, 44 },
		{ 505, 480, 44 },
		{ -502, -290, 66 },
		{ 0, -560, 66 },
		{ 502, -290, 66 },
		{ 430, 76, 128 },
		{ -440, 150, 88 },
		{ -430, 300, 50 },
		{ 500, -500, 48 },
		{ -130, -480, 48 },
		{ 241, 610, 40 },
		{ -590, -620, 50 },
		{ 0, 0, 378 },
		{ -240, -450, 24 },
		{ 240, -450, 24 },
		{ -420, -470, 24 },
		{ 420, -470, 24 },
		{ -540, 250, 24 },
	}
	for _, p in planted do
		table.insert(taken, { p[1] * 2, p[2] * 2, 26 })
	end
	if number == 0 then
		for _, p in { { -120, -480, 36 }, { -380, -340, 36 }, { 430, 80, 90 }, { 450, -290, 118 } } do
			table.insert(taken, p)
		end
	end
	local count = 0
	for try = 1, 2600 do
		if count >= 40 then
			return
		end
		local wide = if try < 1300 then r:NextNumber(34, 46) else r:NextNumber(20, 28)
		local x, z = r:NextNumber(-586, 586), r:NextNumber(-606, 606)
		local near = wide / 2
		local free = math.abs(x) + near < 598 and math.abs(z) + near < 612
		free = free and math.abs(z) > 26 + near and (math.abs(x) > 22 + near or z > 0)
		free = free and not (math.abs(x) > 240 and math.abs(z + 268) < 24 + near and math.abs(x) < 500) -- arms to the stations
		for _, t in taken do
			free = free and (V3(x, 0, z) - V3(t[1], 0, t[2])).Magnitude > t[3] + near
		end
		if free then
			count += 1
			table.insert(taken, { x, z, near + 6 })
			bed(folder, at(x, 0, z) * ANG(0, x, 0), wide, r, if wide < 30 then 3 - count % 2 else count % 3)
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
	local inside = Instance.new("Folder")
	inside.Name = "Inside"
	inside.Parent = folder
	local r = Random.new(40 + number)
	local y = number * H
	local turn = ANG(0, math.pi * (number - 1), 0)
	local at = function(x, h, z)
		return turn * CF(x, y + h, z)
	end
	-- Fluxy's drawing is laid out in half steps: everything stands twice as far apart as these numbers say.
	local spot = function(x, h, z)
		return turn * CF(x * 2, y + h, z * 2)
	end
	columns(folder, inside, y, at)
	ceiling(folder, at, number, r)
	if number > 0 then
		rim(folder, y)
	end
	for _, side in { -1, 1 } do
		wall(inside, at, side, number, r)
	end
	ribs(inside, at)
	skyBridge(folder, at, -410)
	streets(inside, at, spot, number)

	-- the south: waterfalls and the giant tree, treehouses beside them, a farm tower in each corner
	falls(inside, at(0, 0, 430))
	for _, side in { -1, 1 } do
		treehouse(inside, at(side * 285, 0, 490) * ANG(0, side * 0.5, 0), at(side * (OUT - 51), 52, 415))
		farmTower(inside, at(side * 505, 0, 480))
	end
	-- the west: a place to sit, with a pond. The north corners: greenhouse and pond
	local plaza = at(-440, 0, 150)
	disc(inside, plaza, 152, 0.3, C.Dark, M.WoodPlanks)
	disc(inside, plaza, 142, 0.34, C.Path, M.Limestone)
	put(inside, "GiantFlower", plaza, 2)
	block(inside, plaza, 6, 16, 6)
	for i = 0, 2 do
		lounge(inside, plaza * ANG(0, i * math.pi * 2 / 3 + 0.5, 0) * CF(0, 0.34, 44))
	end
	put(inside, "Pond", at(-430, 0, 300), 1.15)
	put(inside, "Pond", at(-130, 0, -480) * ANG(0, 1.2, 0))
	put(inside, "Dome", at(500, 0, -500), 1.9)
	block(inside, at(500, 0, -500), 58, 24, 58)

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
		pavilion(inside, spot(-190, 0, -170) * ANG(0, 0.8, 0))
		pavilion(inside, spot(215, 0, 40))
		-- timber round the two big signs of BuildMap
		put(inside, "SignFrame", at(390, 15.2, -345) * BACK, V3(64 / 60, 30 / 26, 1))
		put(inside, "SignFrame", at(475, 12.2, -345) * BACK, V3(1, 24 / 26, 1))
	end
	wild(inside, at, number, r, planted)
	for _, t in planted do
		planters(inside, spot(t[1], 0, t[2]) * ANG(0, t[3] * math.pi, 0), t[4] * 1.5)
	end
	folder.Parent = floor
	return #folder:GetDescendants()
end

-- Bright roof over the pool with timber triangles in front of it.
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
		beam(folder, "Beam", CF(a, y - 1, -IN), CF(a, y - 1, IN), 3, 4, C.Dark)
		beam(folder, "Beam", CF(-IN, y - 1.2, a), CF(IN, y - 1.2, a), 3, 3.6, C.Dark)
	end
	for i = -1, 1 do
		local a = i * 220
		local from, to = math.max(-IN, -IN - a), math.min(IN, IN - a)
		beam(folder, "Beam", CF(from, y - 1.4, from + a), CF(to, y - 1.4, to + a), 2, 3.2, C.Timber)
		beam(folder, "Beam", CF(-from, y - 1.6, from + a), CF(-to, y - 1.6, to + a), 2, 2.8, C.Timber)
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
