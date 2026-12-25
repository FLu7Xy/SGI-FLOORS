--!nocheck
-- Turns floors 1-3 of BuildMap into Evergreen, a solarpunk colony around the water: rock waterfalls under a giant tree,
-- treehouses, farm towers, open rooms under timber balconies, plant columns, ring gardens and round ceiling windows.
-- After Fluxy's references from 2026-12-24. No walls full of windows, he does not like them. The floor is polished hotel
-- tile in white, gold and black, grass only grows in islands with a curb. The hotel rooms are built by BuildRooms, run it
-- after every Hall.floor(). The paths (Hall.tools.paths) are shared with the lobby.
-- Pieces come from ServerStorage.Models (made in art/models, see BuildModels). Run in edit mode after BuildMap:
--   local Hall = require(game.ServerStorage.Tools.BuildHall:Clone())
--   Hall.materials() Hall.floor(1) ... Hall.floor(3) Hall.roof() Hall.light() Hall.shadows()
-- The ground floor is not Evergreen, it has its own builder: BuildLobby.
-- Every call replaces only its own Hall folder. Everything above the ground is scenery: nobody can get up there yet.
-- Kit pieces never collide, invisible blocks do. Hall.Inside is what players on far floors do not need to see
-- (FloorController hides it), the rest of Hall shows through the open middle.

local Hall = {}

local H, SLAB, OUT, IN, CUT, LAST = 192, 4, 544, 256, 150, 3 -- same numbers as BuildMap
local FIELD = 136 -- the ceiling, the arches and the windows are laid out in fields of this size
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
	local long = if color then 154 else 192 -- the floor: its middle on the 16 stud pattern, the deck covers the rest
	w.Name, w.Anchored, w.Size = name, true, V3(0.3, long, long)
	w.Color, w.Material = color or C.Day, material or M.SmoothPlastic
	w.CanCollide, w.CanQuery, w.CanTouch, w.CastShadow = false, false, false, false
	local a, b = V3(-x, 0, 0), V3(0, 0, z)
	local middle = if color then 183 else 192
	w.CFrame = at * CF(x * middle, 0, z * middle) * CFrame.fromMatrix(Vector3.zero, a:Cross(b), a, b)
	if not color then
		tile(w, "HotelWhite")
	end
	w.Parent = parent
	return w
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
	for _, z in { -400, -160, 128, 400 } do
		local from = V3(-530, y + 140, z)
		local along = V3(0.95, -0.17, -0.25).Unit
		local holder = host(folder, "Shaft", V3(1, 1, 1), CF(from))
		ribbon(holder, CF(from), CF(from + along * 650), PICTURE.Shaft, {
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
	for _, z in { -390, 390 } do
		-- high enough that no sprite touches the floor: it would be cut off there in a straight line
		emitter(host(folder, "Mist", V3(920, 6, 200), CF(0, y + 34, z)), PICTURE.Mist, {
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
			column(folder, q * CF(side * 88, 0, -IN - 17) * BACK, "GroveEdge", 10)
		end
		local corner = CF(0, y, 0) * ANG(0, (quarter + 0.5) * math.pi / 2, 0)
		column(folder, corner * CF(0, 0, -IN - 18), "Helix", 17)
	end
	for _, side in { -1, 1 } do
		column(inside, at(side * 200, 0, -400), "Grove", 10)
		column(inside, at(side * 340, 0, -424), "Bamboo", 14)
	end
end

local ROSES = { { -340, -340 }, { 340, -340 }, { -340, 340 }, { 340, 340 }, { -340, 68 }, { 340, 68 }, { 68, -340 } }

-- Plank ceiling with timber triangles, in fields (see FIELD), and round windows in some of them. Crossing beams have
-- different depths, so nothing flickers.
local function ceiling(folder, at, number, r)
	-- the strip along the south window leaves the hole of the stairs open
	for _, p in
		{
			{ 0, -402, 1088, 284 },
			{ 0, 391, 1088, 262 },
			{ -402, 0, 284, 520 },
			{ 402, 0, 284, 520 },
			{ -29, 533, 1030, 22 },
		}
	do
		part(folder, "Ceiling", V3(p[3], 0.3, p[4]), at(p[1], TOP - 0.15, p[2]), C.Plank, M.WoodPlanks)
	end
	for _, side in { -1, 1 } do
		for _, other in { -1, 1 } do
			corner(folder, "Ceiling", at(0, TOP - 0.15, 0), side, other, C.Plank, M.WoodPlanks)
		end
	end
	for _, a in { -408, -272, 272, 408 } do
		beam(folder, "Beam", at(-OUT, TOP - 2.6, a), at(OUT, TOP - 2.6, a), 5, 5.2, C.Dark)
		beam(folder, "Beam", at(a, TOP - 2.4, -OUT), at(a, TOP - 2.4, OUT), 5, 4.8, C.Dark)
	end
	for _, side in { -1, 1 } do
		for _, a in { -FIELD, 0, FIELD } do
			beam(folder, "Beam", at(a, TOP - 2, side * 273), at(a, TOP - 2, side * OUT), 3, 4, C.Dark)
			beam(folder, "Beam", at(side * 273, TOP - 2, a), at(side * OUT, TOP - 2, a), 4, 4, C.Dark)
		end
	end
	for _, rose in ROSES do
		put(folder, "SkyRose", at(rose[1], TOP - 0.4, rose[2]) * ANG(0, rose[1], 0), 1)
	end
	for i = -4, 3 do
		for j = -4, 3 do
			local half = FIELD / 2
			local x, z = i * FIELD + half, j * FIELD + half
			local free = math.max(math.abs(x), math.abs(z)) > 272
			free = free and not (number < LAST and x == 476 and z == 476) -- the stairs go up through this field
			for _, rose in ROSES do
				free = free and not (rose[1] == x and rose[2] == z)
			end
			if free then
				local s = if (i + j) % 2 == 0 then 1 else -1
				local from, to = at(x - half, TOP - 1.8, z - half * s), at(x + half, TOP - 1.8, z + half * s)
				beam(folder, "Beam", from, to, 3.4, 3.6, C.Timber)
				if r:NextNumber() < 0.24 then
					local k = r:NextNumber(-42, 42)
					local turn = ANG(0, -s * math.pi / 4, 0)
					put(folder, "Garland", at(x + k, TOP - 3.4, z + k * s) * turn, V3(1.7, 1.5, 1.7))
				end
			end
		end
	end
	for _, h in { { 420, 0, 1.3 }, { -400, 150, 1.1 }, { 0, -420, 1 } } do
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
			row(folder, "Garland", e[1] * CF(0, -0.6, 2.2), e[2], 93, V3(2, 1.5, 1.6))
		end
	end
end

---------------------------------------------------------------- walls

local ROOMS = { "BayFood", "BayFarm", "BaySpring", "BayLab", "BayLibrary", "BayRest" }

-- An open room, 48 wide and 45 high. `frame` = middle of its back on the floor, -Z = into the hall.
local function room(folder, frame, name)
	local water = put(folder, name, frame).Water
	if name == "BaySpring" then
		flow(water, frame, V3(0, 31, -10.2), V3(0, 2.6, -11), 10)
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

-- One side of the hall. The guest rooms below the lower balcony are built by BuildRooms, up here are open garden rooms
-- and a second terrace.
local DECK, TERRACE = 56, 110 -- heights of the two balconies
local function wall(folder, at, side, number, r)
	local face = ANG(0, side * math.pi / 2, 0)
	local order = side + number + 1
	for _, z in { -400, -285, -115, 115, 230, 345 } do
		order += 1
		room(folder, at(side * (OUT - 1), DECK, z) * face, ROOMS[order % #ROOMS + 1])
	end
	balcony(folder, at(side * (OUT - 50), DECK, 0) * face, 970, 50, 97)
	balcony(folder, at(side * (OUT - 26), TERRACE, 0) * face, 765, 26, 153)
	-- timber posts where no guest wing carries the balcony
	for _, z in { -469, -388, 452 } do
		local foot = at(side * (OUT - 46), 0, z) * face
		put(folder, "YPost", foot, V3(1, (DECK - 3) / 48, 1))
		block(folder, foot, 6, DECK - 4, 6)
	end
	for _, z in { -323, -110, 34, 272 } do
		put(folder, "Banner", at(side * (OUT - 27.4), TERRACE - 4, z) * face, 1.25)
		tree(folder, at(side * (OUT - 14), TERRACE, z + 51), 24, r)
	end
	for _, z in { -196, 128 } do
		put(folder, "SolarRack", at(side * (OUT - 12), TERRACE, z) * face, 1.4)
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
	for _, x in { -10, 10 } do
		part(folder, "Gate", V3(3, 20, 3.4), door * CF(x, 10, -1.7), C.Timber, M.Wood)
	end
	part(folder, "Gate", V3(28, 3.4, 5), door * CF(0, 21, -2.5), C.Dark, M.Wood)
	part(folder, "DeckLight", V3(22, 0.5, 0.6), door * CF(0, 19, -3.6), C.Lamp, M.Neon)
	part(folder, "LeafWall", V3(64, 23, 1.4), door * CF(0, 35.5, -0.7), C.Leaf, M.LeafyGrass)
	part(folder, "LeafWall", V3(64, TOP - 60, 1.4), door * CF(0, (TOP + 60) / 2, -0.7), C.Leaf, M.LeafyGrass)
	for _, x in { -15, 15 } do
		put(folder, "Garland", door * CF(x, 45, -1.6), V3(1.5, 1, 1.5))
		put(folder, "Garland", door * CF(x, TOP - 6, -1.6), V3(1.5, 2, 1.5))
	end
end

-- The solid parts of one outer wall: black marble foot, wood and leaves below the glass, planks and hanging vines above
-- it. `frame` = middle of the wall on the floor, -Z into the hall. `low` = also dress the part below the glass,
-- `busy` = { from, to } along the wall where something else stands: nothing may hang or grow there.
local function cladding(folder, inside, frame, low, busy)
	local function free(x)
		for _, b in busy or {} do
			if x > b[1] and x < b[2] then
				return false
			end
		end
		return true
	end
	local long = OUT * 2
	local function along(name, h, z, every, scale, turn)
		local count = math.round((long - 60) / every)
		for i = 1, count do
			local x = ((i - 0.5) / count - 0.5) * (long - 60)
			if free(x) then
				put(inside, name, frame * CF(x, h, z) * ANG(0, turn and x or 0, 0), scale)
			end
		end
	end
	local over = TOP - LINTEL
	part(folder, "WallTop", V3(long, over, 1), frame * CF(0, LINTEL + over / 2, -0.5), C.Plank, M.WoodPlanks)
	part(folder, "WallBeam", V3(long, 5, 3), frame * CF(0, LINTEL + 1, -1.5), C.Timber, M.Wood)
	part(folder, "GoldLine", V3(long, 0.8, 0.4), frame * CF(0, LINTEL + 4.6, -1.2), C.Gold).Reflectance = 0.2
	part(folder, "WallBeam", V3(long, 4, 2.6), frame * CF(0, SILL - 1, -1.3), C.Timber, M.Wood)
	along("Garland", LINTEL - 1, -3.4, 104, V3(2.6, 1.7, 2.6))
	if not low then
		return
	end
	part(folder, "WallLow", V3(long, SILL - 3, 1), frame * CF(0, (SILL - 3) / 2, -0.5), C.Plank, M.WoodPlanks)
	tile(part(folder, "WallFoot", V3(long, 8, 1), frame * CF(0, 4, -1.1), C.Black), "HotelBlack")
	part(folder, "GoldLine", V3(long, 0.8, 0.5), frame * CF(0, 8.4, -1.3), C.Gold).Reflectance = 0.2
	for i = -4, 3 do
		-- between two arches
		local middle = i * FIELD + FIELD / 2
		local bay = frame * CF(middle, 0, 0)
		if free(middle) then
			part(folder, "LeafWall", V3(98, 26, 1), bay * CF(0, 24.5, -1.2), C.Leaf, M.LeafyGrass)
			for _, x in { -50, 50 } do
				part(folder, "WallPost", V3(3, SILL - 11, 2), bay * CF(x, (SILL + 5) / 2, -1.4), C.Timber, M.Wood)
			end
		end
	end
	along("Garland", SILL - 3, -3, 140, V3(2.2, 1.2, 2.2))
	along("BigPlant", 0, -8, 64, 1.7, true)
end

-- Curved timber ribs along the two glass walls. The stairs up stand in the south-east, the great tree in the south.
local function ribs(folder, at)
	for _, x in { -408, -272, -136, 136, 272, 408 } do
		put(folder, "Arch", at(x, 0, -OUT + 1) * BACK)
		block(folder, at(x, 0, -OUT + 5), 12, 60, 11)
	end
	for _, x in { -408, -340 } do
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
	bridge(folder, at(-x, DECK, z), at(x, DECK, z), 20, 220)
	for _, k in { -323, -110, 110, 323 } do
		for _, side in { -1, 1 } do
			part(folder, "Rod", V3(1.4, TOP - DECK, 1.4), at(k, (TOP + DECK) / 2, z + side * 10.4), C.Dark)
		end
	end
	row(folder, "Lantern", at(0, DECK - 2.6, z), x * 2 - 200, 210, 1.8)
end

---------------------------------------------------------------- landmarks

local function greatTree(folder, frame, s, tall)
	lamp(put(folder, "GreatTree", frame, V3(s, tall or s, s)).Glow, 60, 1.4)
	block(folder, frame, 52 * s, 7 * s, 52 * s)
	block(folder, frame, 22 * s, 90 * s, 22 * s)
end

-- The heart of the floor, looking at the pool: rock terraces with waterfalls, the giant tree behind them.
local function falls(folder, frame, s)
	local groups = put(folder, "Falls", frame, s)
	for _, f in
		{
			{ 0, 66, 43.4, 41.6, 42, 23 },
			{ 0, 41.6, 19.4, 21, 18, 29 },
			{ 0, 21, -5.6, 1.4, -6.6, 35 },
			{ 74, 20, -4.6, 1.4, -5.4, 16 },
			{ -70, 20, -4.6, 1.4, -5.4, 16 },
			{ 52, 39, 20.4, 20.4, 19.4, 14 },
		}
	do
		flow(groups.Water, frame, V3(f[1], f[2], f[3]) * s, V3(f[1], f[4], f[5]) * s, f[6] * s)
	end
	if groups.Water then
		lamp(groups.Cyan, 60, 1.2, C.Vein)
		local spot = Instance.new("Attachment")
		spot.Parent = groups.Water
		spot.WorldCFrame = frame * CF(0, 3, -10 * s)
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
		local air = part(folder, "Pollen", V3(440, 60, 200), frame * CF(0, 60, 0), C.Lamp, nil, false, 1)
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
	block(folder, frame * CF(0, 0, 41 * s), 216 * s, 19 * s, 82 * s)
	block(folder, frame * CF(0, 19 * s, 52 * s), 160 * s, 20 * s, 60 * s)
	block(folder, frame * CF(0, 39 * s, 64 * s), 104 * s, 28 * s, 36 * s)
	greatTree(folder, frame * CF(0, 0, 80), 0.92, 1.05)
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

-- No blue orbs near a station: there the yellow light has to be the brightest thing.
local ORBS = {
	{ -506, -27, 1 },
	{ -506, 27, 1 },
	{ 516, -27, 1 },
	{ 516, 27, 1 },
	{ -262, -262, 1.5 },
	{ 262, -262, 1.5 },
	{ -262, 262, 1.5 },
	{ 262, 262, 1.5 },
	{ -124, 346, 1.8 },
	{ 124, 346, 1.8 },
}
local STUDIOS = { { 236, -330, 1.2 }, { -236, -330, 2.1 } }
local DROPS =
	{ { 400, -14, 96 }, { 440, 8, 82 }, { 424, 40, 104 }, { -426, 130, 74 }, { -372, 140, 90 }, { -402, 180, 66 } }
local BASKETS = {
	{ -280, -280 },
	{ 280, -280 },
	{ -280, 280 },
	{ 280, 280 },
	{ -145, 310 },
	{ 145, 310 },
	{ -476, 51 },
	{ 476, -68 },
	{ -100, -390 },
	{ 100, -390 },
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
		hologram(folder, at(side * 140, 14, 352) * ANG(0, side * 0.35, 0), 15)
	end
end

---------------------------------------------------------------- ground

-- The paths: black marble, 32 wide, with a gold edge and a line of light on both sides. One ring runs parallel to the
-- edge of the pool. Wherever two pieces meet lies a round plate: the lines end at its rim and never cross each other.
local RING, WIDE, PLATE = 308, 32, 24 -- middle of the ring, width of a path, radius of a plate

-- Length of one side of an octagon like the pool, whose sides are `r` away from the middle.
local function flat(r)
	return r * 2 * math.tan(math.pi / 8)
end

-- Straight piece from `a` to `b` (positions). roundA, roundB = radius of the round place it runs into, nil = it just ends.
local function path(folder, a, b, look, lit, roundA, roundB)
	local middle, long = CFrame.lookAt((a + b) / 2, b), (b - a).Magnitude
	tile(part(folder, "Street", V3(WIDE, 0.3, long), middle * CF(0, -0.03, 0), C.Black), "HotelBlack")
	-- Where a line `x` beside the middle starts and ends (-Z runs from a to b).
	local function ends(x)
		local cutA = if roundA then math.sqrt(roundA ^ 2 - x ^ 2) else 0
		local cutB = if roundB then math.sqrt(roundB ^ 2 - x ^ 2) else 0
		return long / 2 - cutA, -long / 2 + cutB
	end
	local pulse = if kit and lit then host(folder, "Pulse", V3(1, 1, 1), middle) else nil
	for _, side in { -1, 1 } do
		local x = side * (WIDE / 2 - 0.4)
		local from, to = ends(x)
		local gold =
			part(folder, "GoldLine", V3(0.8, 0.3, from - to), middle * CF(x, -0.01, (from + to) / 2), look.Edge)
		gold.Reflectance = 0.2
		if lit then
			x = side * (WIDE / 2 - 3)
			from, to = ends(x)
			local vein = V3(0.9, 0.3, from - to)
			part(folder, look.Name, vein, middle * CF(x, 0.03, (from + to) / 2), look.Line, M.Neon)
			if pulse then
				local run = CFrame.fromMatrix(Vector3.zero, V3(0, 0, -1), V3(1, 0, 0))
				ribbon(pulse, middle * CF(x, 0.24, from) * run, middle * CF(x, 0.24, to) * run, PICTURE.Comet, {
					Width0 = 2.6,
					Width1 = 2.6,
					TextureMode = Enum.TextureMode.Wrap,
					TextureLength = 110,
					TextureSpeed = 0.3,
					Color = ColorSequence.new(look.Line:Lerp(rgb(255, 255, 255), 0.4)),
					LightEmission = 0.7,
					Brightness = 2.6,
				})
			end
		end
	end
end

-- Round plate on a joint: a rim of light, black marble, a gold ring, a white middle.
local function plate(folder, frame, look, lit)
	local rim = disc(folder, frame, PLATE * 2, 0.3, if lit then look.Line else look.Edge, if lit then M.Neon else nil)
	if not rim then
		return
	end
	disc(folder, frame, PLATE * 2 - 2, 0.35, C.Black).Reflectance = 0.08
	disc(folder, frame, 27.4, 0.4, look.Edge).Reflectance = 0.2
	tile(disc(folder, frame, 25.4, 0.45, look.Plate), "HotelWhite")
end

-- The whole ring with its arms. `base` = middle of the pool on the floor.
-- look = { Line, Edge, Plate (colours), Name (of the light lines) }
-- arms = list of { Side = 0 to 7, To = distance from the middle, Round = radius of a round place there, Lit }. Side 0 is
-- north, 2 west, 4 south, 6 east. Side 1.5 or 6.5 = from the corner between two sides, straight out at 45 degrees,
-- To = how far out from that corner.
-- isLit(side, half) = is this half of a side lit, half -1 = the left one looking out from the pool, 1 = the right one.
local function paths(folder, base, look, arms, isLit)
	local half = flat(RING) / 2
	local byside = {}
	for _, arm in arms do
		byside[arm.Side] = arm
	end
	for side = 0, 7 do
		local q = base * ANG(0, side * math.pi / 4, 0)
		local left, right = (q * CF(-half, 0, -RING)).Position, (q * CF(half, 0, -RING)).Position
		local arm = byside[side]
		if arm then
			local joint = q * CF(0, 0, -RING)
			path(folder, right, joint.Position, look, isLit(side, 1), PLATE, PLATE)
			path(folder, joint.Position, left, look, isLit(side, -1), PLATE, PLATE)
			path(folder, joint.Position, (q * CF(0, 0, -arm.To)).Position, look, arm.Lit, PLATE, arm.Round)
			plate(folder, joint, look, arm.Lit)
		else
			path(folder, right, left, look, isLit(side, 1), PLATE, PLATE)
		end
		local slanted = byside[side + 0.5]
		if slanted then
			-- 45 degrees: away from the side that faces the pool diagonally
			local turn = ANG(0, (if side % 2 == 1 then side else side + 1) * math.pi / 4, 0)
			local out = (base * turn * CF(0, 0, -slanted.To)).Position - base.Position
			path(folder, left, left + out, look, slanted.Lit, PLATE, slanted.Round)
		end
		plate(folder, CFrame.new(left) * base.Rotation, look, isLit(side, -1) and isLit((side + 1) % 8, 1))
	end
end

-- Polished floor: white tile with gold seams, a black border along the walls, a timber deck round the pool, and the
-- paths. Black next to a path hides where the path goes, so there is none. All sizes fit the 16 stud pattern.
local STATIONS = { { -427, -247, 45 }, { 0, -452, 0 }, { 427, -247, -45 } } -- same as BuildMap
local ARENA = { 420, 0, 80 } -- the boss: x, z, radius. In front of the lift
local function streets(folder, at, number)
	for _, side in { -1, 1 } do
		tile(part(folder, "Tiles", V3(1024, 0.3, 224), at(0, -0.11, side * 400), C.Day), "HotelWhite")
		tile(part(folder, "Tiles", V3(224, 0.3, 576), at(side * 400, -0.11, 0), C.Day), "HotelWhite")
		tile(part(folder, "Border", V3(32, 0.3, 1024), at(side * 528, -0.11, 0), C.Black), "HotelBlack")
		-- the north edge leaves the hole of the stairs open
		local cutOff = side == -1 and number > 0
		local long, x = if cutOff then 1024 else 1088, if cutOff then 32 else 0
		tile(part(folder, "Border", V3(long, 0.3, 32), at(x, -0.12, side * 528), C.Black), "HotelBlack")
		for _, other in { -1, 1 } do
			corner(folder, "Tiles", at(0, -0.11, 0), side, other)
		end
	end
	for i = 0, 7 do
		local q = at(0, 0, 0) * ANG(0, i * math.pi / 4, 0)
		local lift = -0.08 + i % 2 * 0.006
		part(folder, "Boardwalk", V3(flat(290), 0.3, 34), q * CF(0, lift, -IN - 17), C.Plank, M.WoodPlanks)
	end
	local look = { Line = C.Vein, Edge = C.Gold, Plate = C.Day, Name = "Vein" }
	paths(folder, at(0, 0, 0), look, {
		{ Side = 0, To = 452, Round = 33, Lit = true }, -- station 2
		{ Side = 1.5, To = 168.6, Round = 33, Lit = true }, -- station 1
		{ Side = 2, To = 540, Lit = true }, -- the lift players arrive with
		{ Side = 6, To = ARENA[1], Round = ARENA[3], Lit = true },
		{ Side = 6.5, To = 168.6, Round = 33, Lit = true }, -- station 3
	}, function()
		return true
	end)
	path(folder, at(ARENA[1], 0, 0).Position, at(540, 0, 0).Position, look, true, ARENA[3], nil)
	-- lamps on the outer side, always in the middle between two plates
	for _, side in { 0, 1, 2, 3, 5, 7 } do
		for _, x in { -64, 64 } do
			local post = at(0, 0.05, 0) * ANG(0, side * math.pi / 4, 0) * CF(x, 0, -RING - WIDE / 2 - 4)
			put(folder, "LampPost", post)
			block(folder, post, 3.8, 8, 3.8)
		end
	end
	for _, s in STATIONS do
		local frame = at(s[1], 0, s[2]) * ANG(0, math.rad(s[3]), 0)
		place(folder, frame, 66, 46)
		halo(folder, frame, 30, C.Vein, 4)
		-- the solar flower and the yellow light over the charger can be seen from anywhere on the floor
		put(folder, "SolarFlower", frame * CF(0, 0, -33) * BACK)
		block(folder, frame * CF(0, 0, -33), 8, 76, 8)
		if kit then
			local holder = host(folder, "Beacon", V3(1, 1, 1), frame * CF(0, 12, -19))
			local up = CFrame.fromMatrix(Vector3.zero, V3(0, 1, 0), V3(1, 0, 0))
			ribbon(holder, holder.CFrame * up, frame * CF(0, TOP - 1, -19) * up, PICTURE.Shaft, {
				FaceCamera = true,
				Width0 = 9,
				Width1 = 15,
				Color = ColorSequence.new(rgb(255, 205, 70)),
				LightEmission = 1,
				Brightness = 3,
				Segments = 2,
				Transparency = NumberSequence.new(0.25, 0.8),
			})
		end
	end
	local arena = at(ARENA[1], 0, ARENA[2])
	place(folder, arena, ARENA[3] * 2, 96)
	halo(folder, arena, ARENA[3] - 3, C.Sun, 6)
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
local BUSY = {
	-- x1, z1, x2, z2: rooms, stairs and doors
	{ -544, -190, -466, 410 }, -- guest wings and their galleries
	{ 466, -190, 544, 410 },
	{ -346, -544, -76, -484 }, -- service corridor
	{ 76, -544, 346, -484 }, -- library
	{ 176, 506, 544, 544 }, -- stairs up
	{ -544, -544, -466, -496 }, -- stairs down
	{ -544, -42, -290, 42 }, -- the ways to the lifts
	{ 290, -42, 544, 42 },
}
local function wild(folder, at, r, planted)
	local taken = {
		{ 0, 0, 336 }, -- pool and ring
		{ 0, 440, 156 },
		{ -250, 440, 54 },
		{ 250, 440, 54 },
		{ -429, 408, 44 },
		{ 429, 408, 44 },
		{ -427, -247, 116 },
		{ 0, -452, 116 },
		{ 427, -247, 116 },
		{ 420, 0, 96 },
		{ -400, 150, 70 },
		{ -404, 292, 58 },
		{ 425, -425, 42 },
		{ -200, -400, 20 },
		{ 200, -400, 20 },
		{ -340, -424, 20 },
		{ 340, -424, 20 },
	}
	for _, p in planted do
		table.insert(taken, { p[1], p[2], 26 })
	end
	for _, o in ORBS do
		table.insert(taken, { o[1], o[2], 12 })
	end
	for _, w in STUDIOS do
		table.insert(taken, { w[1], w[2], 40 })
	end
	local count = 0
	for try = 1, 2600 do
		if count >= 18 then
			return
		end
		local wide = if try < 1300 then r:NextNumber(32, 42) else r:NextNumber(20, 28)
		local x, z = r:NextNumber(-500, 500), r:NextNumber(-516, 516)
		local near = wide / 2
		local free = math.abs(x) + near < 506 and math.abs(z) + near < 518
		for _, b in BUSY do
			free = free and not (x > b[1] - near and x < b[3] + near and z > b[2] - near and z < b[4] + near)
		end
		for _, t in taken do
			free = free and (V3(x, 0, z) - V3(t[1], 0, t[2])).Magnitude > t[3] + near
		end
		if free then
			count += 1
			table.insert(taken, { x, z, near + 10 })
			local frame = at(x, 0.04, z) * ANG(0, x, 0)
			bed(folder, frame, wide, r, if wide < 30 then 3 - count % 2 else count % 3)
			if count % 3 == 0 then
				butterflies(folder, frame, wide, 0.45)
			end
		end
	end
end

function Hall.floor(number)
	assert(number > 0, "The ground floor is built by BuildLobby")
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
	columns(folder, inside, y, at)
	ceiling(folder, at, number, r)
	rim(folder, y)
	for _, side in { -1, 1 } do
		wall(inside, at, side, number, r)
	end
	-- the north wall looks back, so its x runs the other way: library, station 2, service corridor
	cladding(folder, inside, at(0, 0, -OUT) * BACK, true, { { -350, -80 }, { -66, 66 }, { 80, 350 } })
	cladding(folder, inside, at(0, 0, OUT), true, if number < LAST then { { 170, OUT } } else nil)
	for _, side in { -1, 1 } do
		cladding(folder, inside, at(side * OUT, 0, 0) * ANG(0, side * math.pi / 2, 0), false)
	end
	ribs(inside, at)
	skyBridge(folder, at, -372)
	streets(inside, at, number)

	-- the south: waterfalls and the giant tree, treehouses beside them, a farm tower in each corner
	island(inside, at(0, 0, 444), 296, 180)
	falls(inside, at(0, 0, 384), 0.88)
	falling(inside, at(0, 0, 470), 120, 118)
	for _, side in { -1, 1 } do
		island(inside, at(side * 250, 0, 440), 104, 104)
		island(inside, at(side * 429, 0, 408), 84, 84)
		falling(inside, at(side * 250, 0, 440), 90, 84)
		treehouse(inside, at(side * 250, 0, 440) * ANG(0, side * 0.5, 0), at(side * (OUT - 51), DECK, 353))
		farmTower(inside, at(side * 429, 0, 408))
	end
	-- the west: a place to sit, with a pond. The north-east corner: greenhouse
	local plaza = at(-400, 0, 150)
	place(inside, plaza, 124, 70)
	halo(inside, plaza, 59, C.Sun, 4)
	put(inside, "GiantFlower", plaza * CF(0, 0.4, 0), 2)
	butterflies(inside, plaza, 50, 0.9)
	block(inside, plaza, 6, 16, 6)
	for i = 0, 2 do
		lounge(inside, plaza * ANG(0, i * math.pi * 2 / 3 + 0.5, 0) * CF(0, 0.38, 36))
		globe(inside, plaza * ANG(0, (i + 0.5) * math.pi * 2 / 3 + 0.5, 0) * CF(0, 0.38, 49), 1.1)
	end
	island(inside, at(-404, 0, 292), 108, 92)
	put(inside, "Pond", at(-404, 0.4, 292))
	living(inside, at)
	air(inside, y)
	put(inside, "Dome", at(425, 0, -425), 1.7)
	block(inside, at(425, 0, -425), 52, 22, 52)

	-- low planters: cover in a fight. x, z, turn (in half turns), length
	local planted = {
		{ -400, -62, 0, 60 },
		{ -400, 62, 0, 60 },
		{ 362, 104, 0.15, 60 },
		{ 362, -104, -0.15, 60 },
		{ 440, 108, 0, 48 },
		{ 440, -108, 0, 48 },
		{ -112, -352, 0, 44 },
		{ 112, -352, 0, 44 },
		{ -376, -118, 0.25, 40 },
	}
	wild(inside, at, r, planted)
	for _, t in planted do
		planters(inside, at(t[1], 0, t[2]) * ANG(0, t[3] * math.pi, 0), t[4])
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
		local a = i * 94
		beam(folder, "Beam", CF(a, y - 1, -IN), CF(a, y - 1, IN), 3, 4, C.Dark)
		beam(folder, "Beam", CF(-IN, y - 1.2, a), CF(IN, y - 1.2, a), 3, 3.6, C.Dark)
	end
	for i = -1, 1 do
		local a = i * 188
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
		-- the hotel, see HotelKit
		"HotelWall",
		"HotelColumn",
		"HotelCore",
		"HotelDeck",
		"HotelHead",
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

-- Shared with HotelKit, BuildLobby and BuildRooms.
Hall.tools = {
	part = part,
	disc = disc,
	tile = tile,
	place = place,
	corner = corner,
	put = put,
	row = row,
	flat = flat,
	paths = paths,
	hasModels = kit ~= nil,
}

return Hall
