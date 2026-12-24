--!nocheck
-- Turns every floor of BuildMap into Evergreen, a solarpunk colony around the water: rock waterfalls under a giant tree,
-- treehouses, farm towers, open rooms under timber balconies, plant columns, ring gardens and round ceiling windows.
-- After Fluxy's references from 2026-12-24. No walls full of windows, he does not like them. The floor is polished hotel
-- tile in white, gold and black, grass only grows in islands with a curb.
-- Pieces come from ServerStorage.Models (made in art/models, see BuildModels). Run in edit mode after BuildMap:
--   local Hall = require(game.ServerStorage.Tools.BuildHall:Clone())
--   Hall.materials() Hall.floor(0) ... Hall.floor(3) Hall.roof() Hall.light() Hall.shadows()
-- Every call replaces only its own Hall folder. Everything above the ground is scenery: nobody can get up there yet.
-- Kit pieces never collide, invisible blocks do. Hall.Inside is what players on far floors do not need to see
-- (FloorController hides it), the rest of Hall shows through the open middle.

local Hall = {}

local H, SLAB, OUT, IN, CUT, LAST = 192, 4, 640, 300, 176, 3 -- same numbers as BuildMap
local TOP = H - SLAB -- ceiling
local SILL, LINTEL = 44, 152 -- the glass of the outer walls, same as BuildMap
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
	Gold = rgb(222, 170, 76),
	Black = rgb(22, 22, 26),
	Haze = rgb(120, 178, 214),
	Star = rgb(120, 205, 255),
	Sun = rgb(255, 196, 112),
	Vein = rgb(110, 226, 214),
	Lamp = rgb(255, 226, 170),
	Pink = rgb(255, 170, 220),
	Day = rgb(236, 246, 252),
}
local FLOW = "rbxassetid://112002168517102"
local PICTURE = {
	Orb = "rbxassetid://114494469562904",
	Holo = "rbxassetid://126637901601388",
	Leaf = "rbxassetid://73383143745668",
	Butterfly = "rbxassetid://111046442962070",
	Mist = "rbxassetid://73079856581056",
	-- from Steal For AI
	Cloud = "rbxassetid://106853373990346",
	Flare = "rbxassetid://139495077011448",
	Comet = "rbxassetid://132867298664237",
	Shaft = "rbxassetid://96163539420702",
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
	return p
end

-- Polished tile, see Hall.materials(). The pattern repeats every 16 studs from the middle of a part.
local function tile(p, name)
	if kit and p then
		p.Material, p.MaterialVariant, p.Color = M.Marble, name, rgb(255, 255, 255)
	end
	return p
end

-- Round place: black rim, gold line, white tile and a flower of inlaid stone in the middle.
local function place(parent, frame, wide, flower)
	if not kit then
		return
	end
	disc(parent, frame, wide, 0.3, C.Black).Reflectance = 0.08
	disc(parent, frame, wide - 8, 0.34, C.Gold).Reflectance = 0.2
	tile(disc(parent, frame, wide - 10, 0.38, C.Day), "HotelWhite")
	if flower then
		local rose = kit.Medallion.Body:Clone()
		rose.Name, rose.Size = "Medallion", rose.Size * V3(flower / 100, 1, flower / 100)
		rose.CFrame, rose.Reflectance = frame * CF(0, 0.46, 0), 0.08
		rose.Parent = parent
	end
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
	local long = if color then 180 else 216 -- the floor reaches a little farther in than the ceiling
	w.Name, w.Anchored, w.Size = name, true, V3(0.3, long, long)
	w.Color, w.Material = color or C.Black, material or M.SmoothPlastic
	w.CanCollide, w.CanQuery, w.CanTouch, w.CastShadow = false, false, false, false
	local a, b = V3(-x, 0, 0), V3(0, 0, z)
	local middle = if color then 214 else 212
	w.CFrame = at * CF(x * middle, 0, z * middle) * CFrame.fromMatrix(Vector3.zero, a:Cross(b), a, b)
	if not color then
		tile(w, "HotelBlack")
	end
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

---------------------------------------------------------------- effects

-- Settings of one ParticleEmitter. Size and Fade are lists of { time, value }.
local function emitter(parent, picture, settings)
	local function curve(list)
		local keys = {}
		for i, k in list do
			keys[i] = NumberSequenceKeypoint.new(k[1], k[2])
		end
		return NumberSequence.new(keys)
	end
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.LightInfluence, e.Speed = picture, 0, NumberRange.new(0)
	e.Size, e.Transparency = curve(settings.Size), curve(settings.Fade)
	e.Color = ColorSequence.new(settings.Color or rgb(255, 255, 255))
	for name, value in settings do
		if name ~= "Size" and name ~= "Fade" and name ~= "Color" then
			e[name] = value
		end
	end
	e.Parent = parent
	return e
end

-- Invisible box to emit from, or to hold attachments.
local function host(parent, name, size, frame)
	return part(parent, name, size, frame, C.Lamp, nil, false, 1)
end

local function hook(holder, frame)
	local a = Instance.new("Attachment")
	a.Parent = holder
	a.WorldCFrame = frame
	return a
end

-- Beam between two world frames. X = the way it runs, Y = across it.
local function ribbon(holder, from, to, picture, settings)
	local b = Instance.new("Beam")
	b.Attachment0, b.Attachment1 = hook(holder, from), hook(holder, to)
	b.Texture, b.TextureMode, b.LightInfluence, b.FaceCamera = picture, Enum.TextureMode.Stretch, 0, false
	b.TextureLength, b.TextureSpeed, b.Segments = 1, 0, 1
	for name, value in settings do
		b[name] = value
	end
	b.Parent = holder
	return b
end

-- Light running round a place on the floor: two half circles, no script needed.
local function halo(folder, frame, radius, color, wide)
	if not kit then
		return
	end
	local holder = host(folder, "Pulse", V3(1, 1, 1), frame)
	local a = frame * CFrame.fromMatrix(V3(radius, 0.6, 0), V3(0, 0, 1), V3(1, 0, 0))
	local b = frame * CFrame.fromMatrix(V3(-radius, 0.6, 0), V3(0, 0, -1), V3(-1, 0, 0))
	for _, ends in { { a, b }, { b, a } } do
		ribbon(holder, ends[1], ends[2], PICTURE.Comet, {
			CurveSize0 = radius * 4 / 3,
			CurveSize1 = radius * 4 / 3,
			Width0 = wide,
			Width1 = wide,
			Segments = 24,
			TextureSpeed = 0.12,
			Color = ColorSequence.new(color),
			LightEmission = 0.6,
			Brightness = 2,
		})
	end
end

-- Upright hologram, `high` studs tall. Its front is -Z, it can be read from both sides.
local function hologram(folder, frame, high)
	if not kit then
		return
	end
	local holder = host(folder, if high > 10 then "HoloBig" else "Holo", V3(1, 1, 1), frame)
	ribbon(
		holder,
		frame * CFrame.fromMatrix(V3(0, high, 0), V3(0, -1, 0), V3(1, 0, 0)),
		frame * CFrame.fromMatrix(Vector3.zero, V3(0, -1, 0), V3(1, 0, 0)),
		PICTURE.Holo,
		{ Width0 = high * 4 / 3, Width1 = high * 4 / 3, LightEmission = 0.35, Brightness = 1.5, Segments = 2 }
	)
end

local ONE_FADE = { { 0, 1 }, { 0.25, 0 }, { 0.75, 0 }, { 1, 1 } }

local function butterflies(folder, frame, wide, rate)
	if kit then
		emitter(host(folder, "Butterflies", V3(wide, 7, wide), frame * CF(0, 7, 0)), PICTURE.Butterfly, {
			Rate = rate,
			Lifetime = NumberRange.new(6, 10),
			Speed = NumberRange.new(1, 2.6),
			SpreadAngle = Vector2.new(180, 60),
			Size = { { 0, 0 }, { 0.12, 1.5 }, { 0.85, 1.5 }, { 1, 0 } },
			Fade = ONE_FADE,
			Rotation = NumberRange.new(-25, 25),
			RotSpeed = NumberRange.new(-14, 14),
			FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2,
			FlipbookMode = Enum.ParticleFlipbookMode.Loop,
			FlipbookFramerate = NumberRange.new(9, 13),
			FlipbookStartRandom = true,
			LightEmission = 0.3,
			Brightness = 1.8,
		})
	end
end

-- Leaves falling out of a crown `high` studs up.
local function falling(folder, frame, wide, high)
	if kit then
		emitter(host(folder, "Leaves", V3(wide, 6, wide), frame * CF(0, high, 0)), PICTURE.Leaf, {
			Rate = 2.2,
			Lifetime = NumberRange.new(9, 13),
			Speed = NumberRange.new(0.5, 2),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = V3(0.5, -1.1, 0.2),
			Drag = 0.12,
			Size = { { 0, 0 }, { 0.06, 2 }, { 0.92, 2 }, { 1, 0 } },
			Fade = { { 0, 0 }, { 0.9, 0 }, { 1, 1 } },
			Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-70, 70),
			FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2,
			FlipbookMode = Enum.ParticleFlipbookMode.Random,
			FlipbookFramerate = NumberRange.new(1),
			FlipbookStartRandom = true,
			LightInfluence = 0.5,
		})
	end
end

-- The rest of the air on one floor: golden sun beams from the west windows, blue mist low over the floor.
-- The sun does not turn with the floors, so this uses world directions.
local function air(folder, y)
	if not kit then
		return
	end
	for _, z in { -470, -190, 150, 470 } do
		local from = V3(-625, y + 140, z)
		local along = V3(0.95, -0.17, -0.25).Unit
		local holder = host(folder, "Shaft", V3(1, 1, 1), CF(from))
		ribbon(holder, CF(from), CF(from + along * 760), PICTURE.Shaft, {
			FaceCamera = true,
			Width0 = 70,
			Width1 = 130,
			Color = ColorSequence.new(C.Sun),
			LightEmission = 1,
			Brightness = 0.9,
			Segments = 10,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.12, 0.64),
				NumberSequenceKeypoint.new(0.5, 0.8),
				NumberSequenceKeypoint.new(1, 1),
			}),
		})
	end
	for _, z in { -460, 460 } do
		-- high enough that no sprite touches the floor: it would be cut off there in a straight line
		emitter(host(folder, "Mist", V3(1080, 6, 240), CF(0, y + 34, z)), PICTURE.Mist, {
			Rate = 2,
			Lifetime = NumberRange.new(10, 14),
			Speed = NumberRange.new(1, 3),
			SpreadAngle = Vector2.new(90, 90),
			Size = { { 0, 20 }, { 1, 33 } },
			Fade = { { 0, 1 }, { 0.3, 0.72 }, { 0.7, 0.72 }, { 1, 1 } },
			Color = C.Haze,
			Rotation = NumberRange.new(-20, 20),
			RotSpeed = NumberRange.new(-3, 3),
			FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2,
			FlipbookMode = Enum.ParticleFlipbookMode.Random,
			FlipbookFramerate = NumberRange.new(1),
			FlipbookStartRandom = true,
			LightInfluence = 0.5,
		})
	end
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
	-- wood and a marble foot on the wall behind the rooms, not in the doorway
	for _, half in { -1, 1 } do
		local middle = door * CF(half * (OUT + 11) / 2, 0, 0)
		part(folder, "WallLow", V3(OUT - 11, SILL - 3, 1), middle * CF(0, (SILL - 3) / 2, -0.5), C.Plank, M.WoodPlanks)
		tile(part(folder, "WallFoot", V3(OUT - 11, 8, 1), middle * CF(0, 4, -1.1), C.Black), "HotelBlack")
		part(folder, "GoldLine", V3(OUT - 11, 0.8, 0.5), middle * CF(0, 8.4, -1.3), C.Gold).Reflectance = 0.2
	end
	if number == 0 and side == -1 then
		-- nobody arrives by lift on the ground floor: a closed door
		part(folder, "WallLow", V3(18, 20, 1), door * CF(0, 10, -0.6), C.Timber, M.WoodPlanks)
		part(folder, "GoldLine", V3(0.6, 20, 0.5), door * CF(0, 10, -1.2), C.Gold).Reflectance = 0.2
	end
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

-- The solid parts of one outer wall: black marble foot, wood and leaves below the glass, planks and hanging vines above
-- it. `frame` = middle of the wall on the floor, -Z into the hall. `low` = also dress the part below the glass,
-- `stairs` = the stairs up run along this wall (x 232 to 620), nothing may hang or grow there.
local function cladding(folder, inside, frame, low, stairs)
	local long = OUT * 2
	local function along(name, h, z, every, scale, turn)
		local count = math.round((long - 60) / every)
		for i = 1, count do
			local x = ((i - 0.5) / count - 0.5) * (long - 60)
			if not (stairs and x > 200) then
				put(inside, name, frame * CF(x, h, z) * ANG(0, turn and x or 0, 0), scale)
			end
		end
	end
	local over = TOP - LINTEL
	part(folder, "WallTop", V3(long, over, 1), frame * CF(0, LINTEL + over / 2, -0.5), C.Plank, M.WoodPlanks)
	part(folder, "WallBeam", V3(long, 5, 3), frame * CF(0, LINTEL + 1, -1.5), C.Timber, M.Wood)
	part(folder, "GoldLine", V3(long, 0.8, 0.4), frame * CF(0, LINTEL + 4.6, -1.2), C.Gold).Reflectance = 0.2
	part(folder, "WallBeam", V3(long, 4, 2.6), frame * CF(0, SILL - 1, -1.3), C.Timber, M.Wood)
	along("Garland", LINTEL - 1, -3.4, 78, V3(2.6, 1.7, 2.6))
	if not low then
		return
	end
	part(folder, "WallLow", V3(long, SILL - 3, 1), frame * CF(0, (SILL - 3) / 2, -0.5), C.Plank, M.WoodPlanks)
	tile(part(folder, "WallFoot", V3(long, 8, 1), frame * CF(0, 4, -1.1), C.Black), "HotelBlack")
	part(folder, "GoldLine", V3(long, 0.8, 0.5), frame * CF(0, 8.4, -1.3), C.Gold).Reflectance = 0.2
	for i = -4, 3 do
		-- between two arches
		local bay = frame * CF(i * 160 + 80, 0, 0)
		part(folder, "LeafWall", V3(118, 26, 1), bay * CF(0, 24.5, -1.2), C.Leaf, M.LeafyGrass)
		for _, x in { -60, 60 } do
			part(folder, "WallPost", V3(3, SILL - 11, 2), bay * CF(x, (SILL + 5) / 2, -1.4), C.Timber, M.Wood)
		end
	end
	along("Garland", SILL - 3, -3, 107, V3(2.2, 1.2, 2.2))
	along("BigPlant", 0, -8, 53, 1.7, true)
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

---------------------------------------------------------------- living extras

-- Blue glowing ball with a star cloud inside, on a root stand. Only the big ones carry a light.
local function orb(folder, frame, s)
	local shell = put(folder, "Orb", frame, s).Shell
	block(folder, frame, 7 * s, 15 * s, 7 * s)
	if not shell then
		return
	end
	-- Particles start late when the camera turns round, so the star cloud itself is a picture that is always there.
	local up = CFrame.fromMatrix(Vector3.zero, V3(0, -1, 0), V3(1, 0, 0))
	local top, low = shell.CFrame * CF(0, 4 * s, 0) * up, shell.CFrame * CF(0, -4 * s, 0) * up
	ribbon(shell, top, low, PICTURE.Orb, {
		FaceCamera = true,
		Width0 = 8 * s,
		Width1 = 8 * s,
		Segments = 2,
		LightEmission = 0.4,
		Brightness = 2.2,
		Transparency = NumberSequence.new(0.05),
	})
	local near = host(folder, "OrbAir", V3(6, 6, 6) * s, shell.CFrame) -- drawn only near the player, see ViewConfig
	local heart = hook(near, shell.CFrame)
	emitter(heart, PICTURE.Orb, {
		Rate = 0.9,
		Lifetime = NumberRange.new(3.4),
		LockedToPart = true,
		Size = { { 0, 4.9 * s }, { 0.5, 5.2 * s }, { 1, 4.9 * s } },
		Fade = { { 0, 1 }, { 0.5, 0.3 }, { 1, 1 } },
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-9, 9),
		LightEmission = 0.45,
		Brightness = 2.4,
	})
	emitter(heart, PICTURE.Cloud, {
		Rate = 0.8,
		Lifetime = NumberRange.new(3.6),
		LockedToPart = true,
		Size = { { 0, 8 * s }, { 1, 10 * s } },
		Fade = { { 0, 1 }, { 0.5, 0.68 }, { 1, 1 } },
		Color = rgb(70, 160, 255),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-6, 6),
		LightEmission = 0.5,
		Brightness = 1.6,
		ZOffset = -4 * s,
	})
	emitter(near, PICTURE.Flare, {
		Rate = 2.4,
		Lifetime = NumberRange.new(2, 3.6),
		Speed = NumberRange.new(0.6, 2),
		SpreadAngle = Vector2.new(60, 60),
		Size = { { 0, 0 }, { 0.2, 0.9 * s }, { 1, 0 } },
		Fade = ONE_FADE,
		Color = C.Star,
		LightEmission = 0.8,
		Brightness = 3,
	})
	if s >= 1.3 then
		lamp(shell, 30 * s, 0.9, rgb(96, 184, 255))
	end
end

local function globe(folder, frame, s)
	local shell = put(folder, "Globe", frame, s).Shell
	block(folder, frame, 10 * s, 14 * s, 10 * s)
	if shell then
		emitter(host(folder, "GlobeAir", V3(7, 7, 7) * s, shell.CFrame), PICTURE.Flare, {
			Rate = 1.6,
			Lifetime = NumberRange.new(2.5, 4),
			Speed = NumberRange.new(0.2, 0.8),
			SpreadAngle = Vector2.new(180, 180),
			Size = { { 0, 0 }, { 0.3, 0.8 * s }, { 1, 0 } },
			Fade = ONE_FADE,
			Color = rgb(190, 255, 170),
			LightEmission = 0.8,
			Brightness = 2,
		})
	end
end

-- Something hanging from the ceiling, its top `high` studs over the floor.
local function hanging(folder, at, name, x, z, high, s)
	part(folder, "Rod", V3(0.4, TOP - high, 0.4), at(x, (TOP + high) / 2, z), C.Gold)
	put(folder, name, at(x, high, z) * ANG(0, x + z, 0), s)
end

-- Garden island: grass inside a curb of white stone and gold. Low, so nobody trips over it.
local function island(folder, frame, wide, deep)
	local lawn = disc(folder, frame, wide * 0.98, 0.5, C.Lawn, M.Grass)
	if lawn then
		lawn.Size = V3(wide * 0.98, 0.3, deep * 0.98)
	end
	put(folder, "CurbBig", frame, V3(wide / 100, 0.6, deep / 100))
end

-- Work place in the green: three desks round an orb, terrariums between them, holograms over the desks.
local function studio(folder, at, x, z, turn)
	local middle = at(x, 0, z) * ANG(0, turn, 0)
	place(folder, middle, 66)
	halo(folder, middle, 30, C.Star, 3)
	orb(folder, middle * CF(0, 0.38, 0), 1.35)
	for i = 0, 2 do
		local desk = middle * ANG(0, i * math.pi * 2 / 3, 0) * CF(0, 0.38, -17)
		put(folder, "Desk", desk)
		block(folder, desk * CF(0, 0, 0.4), 18, 4, 7)
		hologram(folder, desk * CF(-0.5, 9.6, 3.4), 6)
		globe(folder, middle * ANG(0, (i + 0.5) * math.pi * 2 / 3, 0) * CF(0, 0.38, -23), 0.8)
	end
	for i, high in { 62, 78 } do
		hanging(folder, at, "Drop", x + ({ -13, 10 })[i], z + ({ 6, 11 })[i], high, 1.3)
	end
end

local ORBS = {
	{ -604, -36, 1 },
	{ -604, 36, 1 },
	{ 604, -44, 1 },
	{ 604, 44, 1 },
	{ -300, -302, 1.5 },
	{ 300, -302, 1.5 },
	{ -300, 302, 1.5 },
	{ 300, 302, 1.5 },
	{ -132, 396, 1.8 },
	{ 132, 396, 1.8 },
}
local STUDIOS = { { -546, -118, 0.4 }, { 330, -430, 1.2 }, { -330, -430, 2.1 } }
local DROPS =
	{ { 400, 40, 96 }, { 462, 60, 82 }, { 440, 112, 104 }, { -470, 128, 74 }, { -412, 140, 90 }, { -442, 186, 66 } }
local BASKETS = {
	{ -330, -330 },
	{ 330, -330 },
	{ -330, 330 },
	{ 330, 330 },
	{ -170, 356 },
	{ 170, 356 },
	{ -560, 60 },
	{ 560, -80 },
	{ -90, -500 },
	{ 90, -500 },
}

local function living(folder, at)
	for _, o in ORBS do
		orb(folder, at(o[1], 0.04, o[2]), o[3])
	end
	for _, w in STUDIOS do
		studio(folder, at, w[1], w[2], w[3])
	end
	for _, d in DROPS do
		hanging(folder, at, "Drop", d[1], d[2], d[3], 1.7)
	end
	for i, b in BASKETS do
		hanging(folder, at, "Basket", b[1], b[2], 128 + i % 3 * 12, 1.35)
	end
	for _, side in { -1, 1 } do
		hologram(folder, at(side * 150, 14, 404) * ANG(0, side * 0.35, 0), 15)
	end
end

---------------------------------------------------------------- ground

-- Polished floor: white tile with gold seams, a black border along the walls and in the corners of the pool, a timber
-- deck round the pool. Black marble paths like in Fluxy's drawing: one ring, with an arm out to every station. Light
-- runs along the paths, lamps stand on their outer side. All sizes fit the 16 stud pattern.
local function streets(folder, at, spot, number)
	for _, side in { -1, 1 } do
		tile(part(folder, "Tiles", V3(1216, 0.3, 288), at(0, -0.11, side * 464), C.Day), "HotelWhite")
		tile(part(folder, "Tiles", V3(288, 0.3, 640), at(side * 464, -0.11, 0), C.Day), "HotelWhite")
		tile(part(folder, "Border", V3(32, 0.3, 1216), at(side * 624, -0.11, 0), C.Black), "HotelBlack")
		-- the north edge leaves the hole of the stairs open
		local cutOff = side == -1 and number > 0
		local long, x = if cutOff then 1216 else 1280, if cutOff then 32 else 0
		tile(part(folder, "Border", V3(long, 0.3, 32), at(x, -0.12, side * 624), C.Black), "HotelBlack")
		for _, other in { -1, 1 } do
			corner(folder, "Border", at(0, -0.11, 0), side, other)
		end
	end
	for quarter = 0, 3 do
		local q = at(0, 0, 0) * ANG(0, quarter * math.pi / 2, 0)
		local slanted = q * CF(IN - CUT / 2, 0, -IN + CUT / 2) * ANG(0, -math.pi / 4, 0)
		part(folder, "Boardwalk", V3(270, 0.3, 26), q * CF(0, -0.08, -IN - 13), C.Plank, M.WoodPlanks)
		part(folder, "Boardwalk", V3(268, 0.3, 26), slanted * CF(0, -0.075, -13), C.Plank, M.WoodPlanks)
	end
	local count = 0
	-- first, last = where the lines along the edges start and end: Bend = tangent of half the turn into the next piece,
	-- Cut = so many studs earlier, where a path runs into another one.
	local function street(x1, z1, x2, z2, wide, lamps, first, last)
		local function line(side, inset)
			-- distance of the line from the middle, positive on the right
			local off = side * (wide / 2 - inset)
			local function more(stop)
				return if stop then off * (stop.Bend or 0) - (stop.Cut or 0) else 0
			end
			return off, more(first), more(last)
		end
		count += 1 -- every piece lies a little higher, so crossings do not flicker
		local a, b = spot(x1, count * 0.012 - 0.05, z1), spot(x2, count * 0.012 - 0.05, z2)
		local middle = CFrame.lookAt((a.Position + b.Position) / 2, b.Position)
		local long = (b.Position - a.Position).Magnitude
		tile(part(folder, "Street", V3(wide, 0.3, long + wide * 0.4), middle, C.Black), "HotelBlack")
		local pulse = if kit then host(folder, "Pulse", V3(1, 1, 1), middle) else nil
		for _, side in { -1, 1 } do
			-- -Z runs from the first point to the last
			local x, a1, b1 = line(side, 0.4)
			local gold = middle * CF(x, 0.02, (a1 - b1) / 2)
			part(folder, "GoldLine", V3(0.8, 0.3, long + a1 + b1), gold, C.Gold).Reflectance = 0.2
			local x2, a2, b2 = line(side, 3)
			local vein = middle * CF(x2, 0.03, (a2 - b2) / 2)
			part(folder, "Vein", V3(0.5, 0.3, long + a2 + b2), vein, C.Vein, M.Neon)
			if pulse then
				-- just over the path (its top is at 0.26 at most) and under the round places (0.3)
				local flat = middle * CF(x2, 0.33 - count * 0.012, 0)
				local run = CFrame.fromMatrix(Vector3.zero, V3(0, 0, -1), V3(1, 0, 0))
				local from, to = flat * CF(0, 0, long / 2 + a2) * run, flat * CF(0, 0, -long / 2 - b2) * run
				ribbon(pulse, from, to, PICTURE.Comet, {
					Width0 = 2.6,
					Width1 = 2.6,
					TextureMode = Enum.TextureMode.Wrap,
					TextureLength = 110,
					TextureSpeed = side * 0.3,
					Color = ColorSequence.new(rgb(170, 255, 246)),
					LightEmission = 0.7,
					Brightness = 2.6,
				})
			end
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
	local function bend(i)
		local before, here, after = ring[(i - 2) % #ring + 1], ring[i], ring[i % #ring + 1]
		local a = math.atan2(here[2] - before[2], here[1] - before[1])
		local b = math.atan2(after[2] - here[2], after[1] - here[1])
		return math.tan(math.abs((b - a + math.pi) % (math.pi * 2) - math.pi) / 2)
	end
	for i, p in ring do
		local n = ring[i % #ring + 1]
		street(p[1], p[2], n[1], n[2], 32, 2, { Bend = bend(i) }, { Bend = bend(i % #ring + 1) })
	end
	local join = { Cut = 17 } -- where an arm meets the ring
	street(-314, 0, -178, 0, 32, 2, nil, join)
	street(178, 0, 314, 0, 32, 0, join)
	if number == 0 then
		street(220, -130, 178, 0, 32, 2, nil, join)
		place(folder, spot(226, 0, -146), 210, 120)
		return
	end
	street(-128, -128, -240, -139, 32, 2, join)
	street(0, -178, 0, -268, 32, 2, join)
	street(128, -128, 240, -139, 32, 2, join)
	for _, s in { { -251, -145, 60 }, { 0, -280, 0 }, { 251, -145, -60 } } do
		local frame = spot(s[1], 0, s[2]) * ANG(0, math.rad(s[3]), 0)
		place(folder, frame, 108, 60)
		halo(folder, frame, 51.5, C.Vein, 4)
		-- the solar flower can be seen from anywhere on the floor
		put(folder, "SolarFlower", frame * CF(0, 0, -32) * BACK)
		block(folder, frame * CF(0, 0, -32), 8, 76, 8)
		for _, side in { -1, 1 } do
			planters(folder, frame * CF(side * 38, 0, -2) * ANG(0, math.pi / 2, 0), 40)
			put(folder, "SolarTree", frame * CF(side * 40, 0, -34))
			put(folder, "GiantFlower", frame * CF(side * 26, 0, -40), 1.3)
			orb(folder, frame * CF(side * 48, 0.3, 24), 1)
		end
	end
	local arena = spot(215, 0, 38) -- the boss
	place(folder, arena, 236, 130)
	halo(folder, arena, 115, C.Sun, 6)
end

-- One garden bed: a tree, a giant flower or rocks in the middle, big leaves and flowers around it, on dark moss.
local function bed(folder, frame, wide, r, kind)
	moss(folder, frame, wide * 0.96, 0.55)
	put(folder, "Curb", frame, V3(wide / 100, 0.7, wide / 100))
	frame *= CF(0, 0.45, 0)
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

-- Garden beds on the tiles, away from paths, stations and everything that was built.
-- x, z and how much room each thing needs, in studs.
local function wild(folder, at, number, r, planted)
	local taken = {
		{ 0, 440, 160 },
		{ 0, 510, 172 },
		{ -285, 490, 62 },
		{ 285, 490, 62 },
		{ -505, 480, 50 },
		{ 505, 480, 50 },
		{ -502, -290, 66 },
		{ 0, -560, 66 },
		{ 502, -290, 66 },
		{ 430, 76, 128 },
		{ -440, 150, 88 },
		{ -430, 306, 66 },
		{ 500, -500, 48 },
		{ -130, -480, 60 },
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
	for _, o in ORBS do
		table.insert(taken, { o[1], o[2], 12 })
	end
	for _, w in STUDIOS do
		table.insert(taken, { w[1], w[2], 40 })
	end
	if number == 0 then
		for _, p in { { -120, -480, 36 }, { -380, -340, 36 }, { 430, 80, 90 }, { 450, -290, 118 } } do
			table.insert(taken, p)
		end
	end
	local count = 0
	for try = 1, 2600 do
		if count >= 30 then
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
			local frame = at(x, 0.04, z) * ANG(0, x, 0)
			bed(folder, frame, wide, r, if wide < 30 then 3 - count % 2 else count % 3)
			if count % 3 == 0 then
				butterflies(folder, frame, wide, 0.45)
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
	cladding(folder, inside, at(0, 0, -OUT) * BACK, true)
	cladding(folder, inside, at(0, 0, OUT), true, number < LAST)
	for _, side in { -1, 1 } do
		cladding(folder, inside, at(side * OUT, 0, 0) * ANG(0, side * math.pi / 2, 0), false)
	end
	ribs(inside, at)
	skyBridge(folder, at, -410)
	streets(inside, at, spot, number)

	-- the south: waterfalls and the giant tree, treehouses beside them, a farm tower in each corner
	island(inside, at(0, 0, 514), 344, 200)
	falls(inside, at(0, 0, 430))
	falling(inside, at(0, 0, 540), 130, 118)
	for _, side in { -1, 1 } do
		island(inside, at(side * 285, 0, 490), 116, 116)
		island(inside, at(side * 505, 0, 480), 88, 88)
		falling(inside, at(side * 285, 0, 490), 100, 84)
		treehouse(inside, at(side * 285, 0, 490) * ANG(0, side * 0.5, 0), at(side * (OUT - 51), 52, 415))
		farmTower(inside, at(side * 505, 0, 480))
	end
	-- the west: a place to sit, with a pond. The north corners: greenhouse and pond
	local plaza = at(-440, 0, 150)
	place(inside, plaza, 152, 84)
	halo(inside, plaza, 73, C.Sun, 4)
	put(inside, "GiantFlower", plaza * CF(0, 0.4, 0), 2)
	butterflies(inside, plaza, 60, 0.9)
	block(inside, plaza, 6, 16, 6)
	for i = 0, 2 do
		lounge(inside, plaza * ANG(0, i * math.pi * 2 / 3 + 0.5, 0) * CF(0, 0.38, 44))
		globe(inside, plaza * ANG(0, (i + 0.5) * math.pi * 2 / 3 + 0.5, 0) * CF(0, 0.38, 58), 1.1)
	end
	island(inside, at(-430, 0, 306), 124, 104)
	put(inside, "Pond", at(-430, 0.4, 306), 1.15)
	island(inside, at(-130, 0, -480), 104, 112)
	put(inside, "Pond", at(-130, 0.4, -480) * ANG(0, 1.2, 0))
	living(inside, at)
	air(inside, y)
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

-- The two tiles (art/textures/floors.py). They live in MaterialService and are saved with the place.
function Hall.materials()
	local service = game:GetService("MaterialService")
	for name, map in
		{
			HotelWhite = { 108506963638284, 71573407116806, 83266328212983 },
			HotelBlack = { 122407891173581, 97878417573301, 88169520652975 },
		}
	do
		local variant = service:FindFirstChild(name) or Instance.new("MaterialVariant")
		variant.Name, variant.BaseMaterial = name, M.Marble
		variant.ColorMap = "rbxassetid://" .. map[1]
		variant.RoughnessMap = "rbxassetid://" .. map[2]
		variant.MetalnessMap = "rbxassetid://" .. map[3]
		variant.StudsPerTile, variant.MaterialPattern = 32, Enum.MaterialPattern.Regular
		variant.Parent = service
	end
end

-- Section 1: jungle in a soft yellow light, blue haze in the distance. A low sun in the west and a painted sky
-- (art/textures/sky.py) that the tiles mirror. The haze is plain distance fog: an Atmosphere has no exact colour at this
-- time of day, a strong one turns grey and covers the sky. So there must be no Atmosphere in Lighting, it switches fog off.
function Hall.light()
	local lighting = game:GetService("Lighting")
	lighting.ClockTime, lighting.GeographicLatitude = 17.3, 38
	lighting.Brightness, lighting.ExposureCompensation = 4, 0.2
	lighting.Ambient, lighting.OutdoorAmbient = rgb(150, 143, 120), rgb(156, 148, 122)
	lighting.EnvironmentDiffuseScale, lighting.EnvironmentSpecularScale = 0.15, 1
	lighting.ColorShift_Top, lighting.ShadowSoftness = rgb(96, 64, 0), 0.3
	local function get(class, name)
		local thing = lighting:FindFirstChildOfClass(class) or Instance.new(class)
		thing.Name = name or thing.Name
		thing.Parent = lighting
		return thing
	end
	local sky = get("Sky")
	for face, id in
		{
			SkyboxFt = 78967495898610,
			SkyboxBk = 99139687748401,
			SkyboxLf = 133644114156436,
			SkyboxRt = 116732745288426,
			SkyboxUp = 138129891308005,
			SkyboxDn = 76252833600882,
		}
	do
		sky[face] = "rbxassetid://" .. id
	end
	sky.StarCount, sky.SunAngularSize = 0, 14
	local old = lighting:FindFirstChildOfClass("Atmosphere")
	if old then
		old.Name = "_OldAtmosphere"
		old.Parent = game:GetService("ServerStorage")
	end
	lighting.FogColor, lighting.FogStart, lighting.FogEnd = rgb(96, 150, 196), 100, 4600
	local bloom = get("BloomEffect")
	bloom.Intensity, bloom.Size, bloom.Threshold = 0.7, 34, 1.5
	local rays = get("SunRaysEffect")
	rays.Intensity, rays.Spread = 0.1, 0.6
	local grade = get("ColorCorrectionEffect", "Grade")
	grade.TintColor, grade.Saturation, grade.Contrast = rgb(255, 250, 228), 0.12, 0.1
end

-- Only big things throw a shadow. Everything else, above all the window glass, must not: glass kept the sun out.
local SHADOW = {}
for _, name in
	{
		"GreatTree",
		"TreeHouse",
		"Falls",
		"FarmTower",
		"GroveEdge",
		"Grove",
		"Helix",
		"Bamboo",
		"Arch",
		"YPost",
		"Halo",
		"Basket",
		"Slab",
		"SlabCorner",
		"RoofSlab",
		"RoofSlabCorner",
		"Deck",
		"Bridge",
		"Mullion",
		"OuterWall",
	}
do
	SHADOW[name] = true
end
function Hall.shadows()
	local map = workspace.Map
	local count = 0
	for _, p in workspace:GetDescendants() do
		if p:IsA("BasePart") and not p:IsA("Terrain") then
			local cast = SHADOW[p.Name] == true and p:IsDescendantOf(map)
			if p.CastShadow ~= cast then
				p.CastShadow = cast
			end
			count += if cast then 1 else 0
		end
	end
	return count
end

return Hall
