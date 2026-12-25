--!nocheck
-- Builds the grey-box map (ground floor + Section 1) into Workspace.Map. Run it inside Studio, in edit mode.
-- Running it again replaces only the floors it is asked to build, so changes made by hand on them are lost.
--
-- Usage: local Build = <this module>; Build.shell(); Build.floor(0); Build.floor(1); ... ; Build.roof(); Build.light()
--
-- One floor plan is used for every floor and turned by 180 degrees each time, exactly like the drawing:
-- arrive on one side, walk around the pool past 3 stations, take the lift on the other side.
-- Local floor plan (north = -Z), numbers in studs. One floor around a huge pool, the rooms come from BuildRooms:
--      west  = arrival cabin        east = lift up, boss plaza in front of it
--      stations on three arms far out: north-west, north, north-east (Fluxy's drawing). Same places in BuildHall
--      south = waterfalls and treehouses (see BuildHall) and the stairs to the next floor along the window

local Build = {}

local H = 192 -- floor to floor. BuildHall fills it with the colony: rooms, gardens, columns, ceiling
local SLAB = 4
local OUT = 544 -- outer wall. 640 until 2026-12-25, Fluxy wanted the inside a little tighter
local IN = 256 -- edge of the hole in the middle
local CUT = 150 -- the corners of the hole are cut off: a regular octagon
local WALL = 4
local CABIN = 20 -- depth of a lift cabin
local CABIN_WIDTH = 22
local POOL = -40
local LAST = 3
local SILL, LINTEL = 44, 152 -- the outer walls are solid below and above, glass between these heights. Same in BuildHall

local C = {
	Floor = Color3.fromRGB(214, 204, 182),
	Ground = Color3.fromRGB(226, 216, 194),
	Wall = Color3.fromRGB(240, 234, 218),
	Dark = Color3.fromRGB(58, 64, 70),
	Timber = Color3.fromRGB(178, 118, 70),
	Glass = Color3.fromRGB(170, 215, 235),
	Gate = Color3.fromRGB(225, 130, 60),
	Lift = Color3.fromRGB(70, 156, 150),
	Charger = Color3.fromRGB(250, 205, 70),
	Med = Color3.fromRGB(230, 90, 90),
	Pool = Color3.fromRGB(96, 170, 176),
}

-- The models from art/models (see BuildModels). Without them, as in the headless test, plain blocks stay visible.
local kit = game:GetService("ServerStorage"):FindFirstChild("Models")
local HIDDEN = if kit then 1 else 0

local function put(folder, name, frame)
	local template = kit and kit:FindFirstChild(name)
	if template then
		local model = template:Clone()
		model:PivotTo(frame)
		model.Parent = folder
	end
end

local function getMap()
	local map = workspace:FindFirstChild("Map")
	if not map then
		map = Instance.new("Model")
		map.Name = "Map"
		map.Parent = workspace
	end
	return map
end

local function part(parent, name, size, cframe, color, extra)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	if extra then
		for k, v in extra do
			p[k] = v
		end
	end
	p.Parent = parent
	return p
end

-- Rectangles minus rectangles -> as few rectangles as possible, never overlapping (no flicker).
local function carve(area, holes)
	local xs, zs = { area[1], area[3] }, { area[2], area[4] }
	for _, h in holes do
		for _, x in { h[1], h[3] } do
			if x > area[1] and x < area[3] and not table.find(xs, x) then
				table.insert(xs, x)
			end
		end
		for _, z in { h[2], h[4] } do
			if z > area[2] and z < area[4] and not table.find(zs, z) then
				table.insert(zs, z)
			end
		end
	end
	table.sort(xs)
	table.sort(zs)
	local rects = {}
	local open = {}
	for j = 1, #zs - 1 do
		local row = {}
		local start = nil
		for i = 1, #xs do
			local solid = false
			if i < #xs then
				local mx, mz = (xs[i] + xs[i + 1]) / 2, (zs[j] + zs[j + 1]) / 2
				solid = true
				for _, h in holes do
					if mx > h[1] and mx < h[3] and mz > h[2] and mz < h[4] then
						solid = false
					end
				end
			end
			if solid and not start then
				start = xs[i]
			elseif not solid and start then
				table.insert(row, { start, zs[j], xs[i], zs[j + 1] })
				start = nil
			end
		end
		-- merge with the row above when the X range is the same
		local nextOpen = {}
		for _, r in row do
			local merged = false
			for _, o in open do
				if o[1] == r[1] and o[3] == r[3] and o[4] == r[2] then
					o[4] = r[4]
					table.insert(nextOpen, o)
					merged = true
					break
				end
			end
			if not merged then
				table.insert(rects, r)
				table.insert(nextOpen, r)
			end
		end
		open = nextOpen
	end
	return rects
end

local function slab(folder, turn, y, holes, color, name)
	table.insert(holes, { -IN, -IN, IN, IN })
	for _, r in carve({ -OUT, -OUT, OUT, OUT }, holes) do
		local w, d = r[3] - r[1], r[4] - r[2]
		part(
			folder,
			name,
			Vector3.new(w, SLAB, d),
			turn * CFrame.new((r[1] + r[3]) / 2, y - SLAB / 2, (r[2] + r[4]) / 2),
			color
		)
	end
	-- Cut corners make the hole an octagon.
	for quarter = 0, 3 do
		local wedge = Instance.new("WedgePart")
		wedge.Name = name .. "Corner"
		wedge.Anchored = true
		wedge.Material = Enum.Material.SmoothPlastic
		wedge.Color = color
		wedge.Size = Vector3.new(SLAB, CUT, CUT)
		-- The wedge's right angle goes into the hole's corner, its flat side up.
		local corner = CFrame.Angles(0, quarter * math.pi / 2, 0) * CFrame.new(IN - CUT / 2, 0, IN - CUT / 2)
		wedge.CFrame = turn
			* CFrame.new(0, y - SLAB / 2, 0)
			* corner
			* CFrame.fromMatrix(Vector3.zero, Vector3.new(0, 1, 0), Vector3.new(-1, 0, 0), Vector3.new(0, 0, 1))
		wedge.Parent = folder
	end
end

-- Low wall around the hole so nobody falls in by accident. Players can still jump over it.
local function railing(folder, y)
	local straight = (IN - CUT) * 2
	local diagonal = CUT * math.sqrt(2)
	for quarter = 0, 3 do
		local turn = CFrame.new(0, y, 0) * CFrame.Angles(0, quarter * math.pi / 2, 0)
		part(folder, "Rail", Vector3.new(straight, 3.4, 0.6), turn * CFrame.new(0, 1.7, -IN - 0.3), C.Glass, {
			Transparency = 0.55,
		})
		part(
			folder,
			"Rail",
			Vector3.new(diagonal, 3.4, 0.6),
			turn
				* CFrame.new(IN - CUT / 2, 1.7, -IN + CUT / 2)
				* CFrame.Angles(0, -math.pi / 4, 0)
				* CFrame.new(0, 0, -0.3),
			C.Glass,
			{ Transparency = 0.55 }
		)
	end
end

-- Wall along X at z = 0 of `frame`, from x1 to x2, with an optional door gap.
local function wall(folder, frame, x1, x2, height, color, gap, name)
	local pieces = { { x1, x2 } }
	if gap then
		pieces = { { x1, gap[1] }, { gap[2], x2 } }
		local top = height - gap[3]
		if top > 0 then
			part(
				folder,
				name,
				Vector3.new(gap[2] - gap[1], top, WALL),
				frame * CFrame.new((gap[1] + gap[2]) / 2, gap[3] + top / 2, 0),
				color
			)
		end
	end
	for _, p in pieces do
		if p[2] - p[1] > 0.1 then
			part(
				folder,
				name,
				Vector3.new(p[2] - p[1], height, WALL),
				frame * CFrame.new((p[1] + p[2]) / 2, height / 2, 0),
				color
			)
		end
	end
end

local function marker(markers, name, size, cframe)
	return part(markers, name, size, cframe, Color3.new(1, 0, 1), {
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Locked = true,
		CastShadow = false,
	})
end

local function sign(folder, text, size, cframe, color)
	local board = part(folder, "Sign", size, cframe, Color3.fromRGB(28, 32, 42))
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	-- TextScaled stops at 100 pixels, so big boards get fewer pixels per stud. Otherwise their letters stay tiny.
	local _, breaks = text:gsub("\n", "")
	gui.PixelsPerStud = math.clamp(100 * (breaks + 1) / size.Y, 5, 30)
	gui.Parent = board
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(0.94, 0.88)
	label.Position = UDim2.fromScale(0.03, 0.06)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextColor3 = color or Color3.fromRGB(240, 244, 250)
	label.Text = text
	label.Parent = gui
	return board
end

-- A lift cabin outside the building. `frame` sits on the outer wall line, looking (-Z) into the building.
local function cabin(folder, markers, frame, zoneName, doorName)
	local back = CABIN / 2 + WALL / 2
	local size = Vector3.new(CABIN_WIDTH, 1, CABIN)
	part(folder, "CabinFloor", size, frame * CFrame.new(0, -0.5, back), C.Lift)
	part(folder, "CabinRoof", size + Vector3.new(2, 0, 1), frame * CFrame.new(0, 18.5, back + 0.5), C.Dark)
	local rear = frame * CFrame.new(0, 9, back + CABIN / 2 + 0.5)
	part(folder, "CabinBack", Vector3.new(CABIN_WIDTH, 18, 1), rear, C.Glass, { Transparency = 0.6 })
	for _, side in { -1, 1 } do
		local flank = frame * CFrame.new(side * (CABIN_WIDTH / 2 + 0.5), 9, back + 0.5)
		part(folder, "CabinSide", Vector3.new(1, 18, CABIN + 1), flank, C.Lift)
	end
	local lampAt = frame * CFrame.new(0, 17.8, back)
	local lamp = part(folder, "CabinLamp", Vector3.new(8, 0.3, 8), lampAt, Color3.fromRGB(255, 246, 225), {
		Material = Enum.Material.Neon,
	})
	local glow = Instance.new("PointLight")
	glow.Range = 24
	glow.Brightness = 0.8
	glow.Parent = lamp
	marker(markers, zoneName, Vector3.new(CABIN_WIDTH - 1, 17, CABIN - 1), frame * CFrame.new(0, 8.5, back))
	-- Thinner than the wall, so the surfaces never share a plane.
	part(markers, doorName, Vector3.new(16, 16, 1), frame * CFrame.new(0, 8, 0), C.Gate, { Transparency = 0.15 })
end

local function gate(markers, name, frame, width, height)
	local size = Vector3.new(width, height, 1)
	part(markers, name, size, frame * CFrame.new(0, height / 2, 0), C.Gate, { Transparency = 0.35 })
end

local function newFloor(number)
	local map = getMap()
	local name = "Floor" .. number
	local old = map:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = name
	folder:SetAttribute("Floor", number)
	folder:SetAttribute("SurfaceY", number * H)
	local markers = Instance.new("Folder")
	markers.Name = "Markers"
	markers.Parent = folder
	return folder, markers, map
end

-- The grand stairs that lead up to this floor: a thin ramp along the north window (local plan), from x -228 up
-- to x -524. On the floor below, which is turned around, that is the south window of the arena.
local RAMP = { Low = -228, High = -524, Z = -534, Width = 20 }
local RAMP_HOLE = { -524, -OUT, -482, -524 }

local function ramp(folder, turn, y)
	local low, high = Vector3.new(RAMP.Low, y - H, RAMP.Z), Vector3.new(RAMP.High, y, RAMP.Z)
	local long = (high - low).Magnitude
	local frame = turn * CFrame.lookAt((low + high) / 2, high)
	part(folder, "StairRamp", Vector3.new(RAMP.Width, 3, long), frame * CFrame.new(0, -1.5, 0), C.Timber)
	-- Rail on the open side (left when walking up), up to where the ramp goes through the floor
	local see = { Transparency = 0.55 }
	local rail = CFrame.new(-RAMP.Width / 2 - 0.3, 1.7, long * 0.12)
	part(folder, "Rail", Vector3.new(0.6, 3.4, long * 0.76), frame * rail, C.Glass, see)
	-- Rail around the hole in the upper floor
	part(folder, "Rail", Vector3.new(42, 3.4, 0.6), turn * CFrame.new(-503, y + 1.7, -523.7), C.Glass, see)
	part(folder, "Rail", Vector3.new(0.6, 3.4, 20), turn * CFrame.new(-481.7, y + 1.7, -534), C.Glass, see)
end

-- Glass screen in front of the low end of the stairs up. Its gate opens when the next floor was reached.
local function stairRoom(folder, markers, at)
	local high = 30
	local see = { Transparency = 0.7 }
	-- landing x 192..228, then the ramp. Long enough that nobody can jump onto the ramp from the side.
	part(folder, "StairGlass", Vector3.new(68, high, 1), at(241, 523) * CFrame.new(0, high / 2, 0), C.Glass, see)
	part(folder, "StairGlass", Vector3.new(1, high, 19.5), at(192, 534) * CFrame.new(0, high / 2, 0), C.Glass, see)
	part(folder, "StairPost", Vector3.new(3, high, 2), at(193.5, 523) * CFrame.new(0, high / 2, 0), C.Timber)
	local over = at(201, 523) * CFrame.new(0, (14 + high) / 2, 0)
	part(folder, "StairTop", Vector3.new(12, high - 14, 2), over, C.Timber)
	gate(markers, "StairGate", at(201, 523), 12, 14)
	local board = at(201, 521.7) * CFrame.new(0, 18, 0)
	sign(folder, "STAIRS UP\nopen after the lift", Vector3.new(11, 4, 0.4), board, C.Gate)
end

-- `front` = half the width of a glass front in the north wall (local plan): the entrance of the hotel.
local function outerWalls(folder, turn, y, openings, front)
	-- sides: 0 = north, 1 = west, 2 = south, 3 = east (local plan)
	for side = 0, 3 do
		local frame = turn
			* CFrame.new(0, y, 0)
			* CFrame.Angles(0, side * math.pi / 2, 0)
			* CFrame.new(0, 0, -OUT - WALL / 2)
		local height = H - SLAB
		local long = OUT + (if side % 2 == 0 then WALL else 0)
		-- Solid below and above, one big band of glass in the middle. All solid around a lift door.
		local windows = { { -long, long } }
		if openings[side] then
			windows = { { -long, -32 }, { 32, long } }
			wall(folder, frame, -32, 32, height, C.Wall, { -8, 8, 16 }, "OuterWall")
		end
		for _, w in windows do
			local wide = w[2] - w[1]
			local middle = frame * CFrame.new((w[1] + w[2]) / 2, 0, 0)
			local top, glass = height - LINTEL, LINTEL - SILL
			local centre = middle * CFrame.new(0, SILL + glass / 2, 0)
			if front and side == 0 then
				local solid = wide / 2 - front
				for _, half in { -1, 1 } do
					local beside = middle * CFrame.new(half * (front + solid / 2), SILL / 2, 0)
					part(folder, "OuterWall", Vector3.new(solid, SILL, WALL), beside, C.Wall)
				end
				local door = middle * CFrame.new(0, SILL / 2, 0)
				part(folder, "Window", Vector3.new(front * 2, SILL, 0.6), door, C.Glass, { Transparency = 0.74 })
			else
				part(folder, "OuterWall", Vector3.new(wide, SILL, WALL), middle * CFrame.new(0, SILL / 2, 0), C.Wall)
			end
			part(folder, "Window", Vector3.new(wide, glass, 0.6), centre, C.Glass, { Transparency = 0.74 })
			part(folder, "OuterWall", Vector3.new(wide, top, WALL), middle * CFrame.new(0, LINTEL + top / 2, 0), C.Wall)
			local count = math.round(wide / 136) -- wide panes, the posts stand behind the timber arches
			for index = 1, count - 1 do
				local post = centre * CFrame.new((index / count - 0.5) * wide, 0, 0)
				part(folder, "Mullion", Vector3.new(4, glass, 3.4), post, C.Timber)
			end
		end
	end
	-- The strip that hides the slab from outside.
	for side = 0, 3 do
		local long = OUT + (if side % 2 == 0 then WALL else 0)
		part(
			folder,
			"Band",
			Vector3.new(long * 2, SLAB, WALL),
			turn
				* CFrame.new(0, y - SLAB / 2, 0)
				* CFrame.Angles(0, side * math.pi / 2, 0)
				* CFrame.new(0, 0, -OUT - WALL / 2),
			C.Dark
		)
	end
end

function Build.shell()
	local map = getMap()
	local old = map:FindFirstChild("Pool")
	if old then
		old:Destroy()
	end
	map:SetAttribute("WaterMin", Vector3.new(-OUT, POOL, -OUT))
	map:SetAttribute("WaterMax", Vector3.new(OUT, (LAST + 1) * H, OUT))
	-- The open middle always has real water. From far away its edge pulls back, so it reaches 52 studs under the floor.
	map:SetAttribute("WaterInner", IN + 52)
	map:SetAttribute("WaterCabins", Vector2.new(OUT + WALL + CABIN, CABIN_WIDTH / 2))
	-- Shape of the pool for the minimap: half its width, and how much of the corners is cut off.
	map:SetAttribute("HoleHalf", IN)
	map:SetAttribute("HoleCut", CUT)
	-- Always loaded: the far side of a floor is further away than the streaming radius.
	map.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local folder = Instance.new("Folder")
	folder.Name = "Pool"
	part(folder, "PoolBottom", Vector3.new(OUT * 2, 2, OUT * 2), CFrame.new(0, POOL - 1, 0), C.Pool)
	for quarter = 0, 3 do
		local turn = CFrame.Angles(0, quarter * math.pi / 2, 0)
		part(
			folder,
			"PoolWall",
			Vector3.new((IN - CUT) * 2, -POOL - SLAB, 1),
			turn * CFrame.new(0, (POOL - SLAB) / 2, -IN - 0.5),
			C.Pool
		)
		part(
			folder,
			"PoolWall",
			Vector3.new(CUT * math.sqrt(2) + 1, -POOL - SLAB, 1),
			turn
				* CFrame.new(IN - CUT / 2, (POOL - SLAB) / 2, -IN + CUT / 2)
				* CFrame.Angles(0, -math.pi / 4, 0)
				* CFrame.new(0, 0, -0.5),
			C.Pool
		)
		-- Steps out of the pool, so nobody is stuck on the ground floor.
		local step = Instance.new("WedgePart")
		step.Name = "PoolRamp"
		step.Anchored = true
		step.Color = C.Pool
		step.Material = Enum.Material.SmoothPlastic
		step.Size = Vector3.new(30, -POOL - 0.2, 70)
		step.CFrame = turn * CFrame.new(0, (POOL - 0.2) / 2, -IN + 35) * CFrame.Angles(0, math.pi, 0)
		step.Parent = folder
	end
	folder.Parent = map
end

function Build.floor(number)
	local folder, markers, map = newFloor(number)
	local y = number * H
	local turn = CFrame.Angles(0, math.pi * (number - 1), 0)
	local at = function(x, z)
		return turn * CFrame.new(x, y, z)
	end
	local ground = number == 0
	local open = H - SLAB

	-- Slab, stairs, walls, railing
	slab(folder, turn, y, if ground then {} else { RAMP_HOLE }, if ground then C.Ground else C.Floor, "Slab")
	if not ground then
		ramp(folder, turn, y)
	end
	-- Local west is side 1, east is side 3. The ground floor has no arrival cabin.
	outerWalls(folder, turn, y, { [1] = not ground, [3] = true }, if ground then 54 else nil)
	if not ground then
		railing(folder, y)
	else
		-- gaps in the ground floor railing are the pool ramps
		for quarter = 0, 3 do
			local q = CFrame.new(0, y, 0) * CFrame.Angles(0, quarter * math.pi / 2, 0)
			for _, side in { -1, 1 } do
				part(
					folder,
					"Rail",
					Vector3.new(IN - CUT - 15, 3.4, 0.6),
					q * CFrame.new(side * (IN - CUT + 15) / 2, 1.7, -IN - 0.3),
					C.Glass,
					{ Transparency = 0.55 }
				)
			end
			part(
				folder,
				"Rail",
				Vector3.new(CUT * math.sqrt(2), 3.4, 0.6),
				q
					* CFrame.new(IN - CUT / 2, 1.7, -IN + CUT / 2)
					* CFrame.Angles(0, -math.pi / 4, 0)
					* CFrame.new(0, 0, -0.3),
				C.Glass,
				{ Transparency = 0.55 }
			)
		end
	end

	-- Cabins: the frame looks into the building.
	cabin(folder, markers, at(OUT + WALL / 2, 0) * CFrame.Angles(0, math.pi / 2, 0), "DepartZone", "DepartDoor")
	if not ground then
		cabin(folder, markers, at(-OUT - WALL / 2, 0) * CFrame.Angles(0, -math.pi / 2, 0), "ArrivalZone", "ArrivalDoor")
	end

	if number < LAST then
		stairRoom(folder, markers, at)
	end

	if ground then
		-- Safe zone: the lobby, see BuildLobby. New players start at the entrance and look at the pool, everybody else
		-- starts closer to the lift and looks at it (RunDirector decides).
		marker(
			markers,
			"Entrance",
			Vector3.new(10, 1, 10),
			at(0, -466) * CFrame.new(0, 4, 0) * CFrame.Angles(0, math.pi, 0)
		)
		local again = CFrame.lookAt(Vector3.new(374, y + 4, -221), Vector3.new(544, y + 4, 0))
		marker(markers, "Spawn", Vector3.new(10, 1, 10), turn * again)
		local spawn = Instance.new("SpawnLocation")
		spawn.Name = "SpawnPad"
		spawn.Size = Vector3.new(24, 0.4, 24)
		spawn.CFrame = at(374, -221) * CFrame.new(0, 0.2, 0)
		spawn.Anchored = true
		spawn.Neutral = true
		spawn.Duration = 0
		spawn.Color = C.Lift
		spawn.Transparency = HIDDEN -- the floor rose of BuildLobby shows where players start
		spawn.Material = Enum.Material.SmoothPlastic
		spawn.TopSurface = Enum.SurfaceType.Smooth
		spawn.Parent = folder

		for index, item in
			{
				{ "KioskBaton", "SHOCK BATON\nclose range", Color3.fromRGB(90, 220, 255) },
				{ "KioskBlaster", "PULSE BLASTER\nlong range", Color3.fromRGB(255, 190, 70) },
			}
		do
			local x, z = 157 + index * 26, -478
			local size, middle = Vector3.new(8, 3, 4), at(x, z) * CFrame.new(0, 1.5, 0)
			part(folder, "KioskBase", size, middle, C.Dark, { Transparency = HIDDEN })
			put(folder, "Kiosk", at(x, z) * CFrame.Angles(0, math.pi, 0))
			local show = at(x, z) * CFrame.new(0, 4.6, 0) * CFrame.Angles(0, math.pi / 2, 0.5)
			put(folder, item[1]:gsub("Kiosk", ""), show)
			part(
				markers,
				item[1],
				Vector3.new(4, 1.2, 1.2),
				at(x, z) * CFrame.new(0, 4.4, 0),
				item[3],
				{ Material = Enum.Material.Neon, Transparency = HIDDEN }
			)
			sign(
				folder,
				item[2],
				Vector3.new(9, 3, 0.4),
				at(x, z - 5) * CFrame.new(0, 9, 0) * CFrame.Angles(0, math.pi, 0),
				item[3]
			)
		end
		sign(
			folder,
			"HOW TO ESCAPE\n1  Solve the puzzle at a station\n2  Survive while the fuse charges\n3  Carry 3 fuses to the lift\n4  Beat the boss, get in, go up\nStay above the water!",
			Vector3.new(50, 23, 0.6),
			at(303, -491.6) * CFrame.new(0, 17, 0) * CFrame.Angles(0, math.pi, 0)
		)
		sign(
			folder,
			"BUILDING MAP\nFloors 1-3   Evergreen\nFloors 4-6   Spark   (closed)\nFloors 7-9   Deep Freeze   (closed)",
			Vector3.new(50, 20, 0.6),
			at(141, -491.6) * CFrame.new(0, 17, 0) * CFrame.Angles(0, math.pi, 0)
		)
	else
		-- x, z and turn of each station. The turn points its back away from the pool, straight along its path.
		for index, spot in { { -427, -247, 45 }, { 0, -452, 0 }, { 427, -247, -45 } } do
			local station = at(spot[1], spot[2]) * CFrame.Angles(0, math.rad(spot[3]), 0)
			marker(markers, "Station" .. index, Vector3.new(4, 1, 4), station)
			local charger = station * CFrame.new(0, 0, -19)
			-- robots arrive in a half circle between the station and the pool
			for number2, away in { { -80, 30 }, { 80, 30 }, { -68, 76 }, { 68, 76 }, { 0, 106 } } do
				local spawnAt = station * CFrame.new(away[1], 0, away[2])
				local name = "EnemySpawn" .. (index - 1) * 5 + number2
				marker(markers, name, Vector3.new(3, 1, 3), spawnAt):SetAttribute("Area", index)
			end
			local see = { Transparency = HIDDEN }
			part(folder, "ChargerBase", Vector3.new(7, 2.2, 5), charger * CFrame.new(0, 1.1, 0), C.Dark, see)
			part(folder, "ChargerFrame", Vector3.new(7, 9, 1), charger * CFrame.new(0, 4.5, -2.4), C.Dark, see)
			put(folder, "Charger", charger * CFrame.Angles(0, math.pi, 0))
			marker(markers, "Charger" .. index, Vector3.new(2, 2, 2), charger * CFrame.new(0, 3.4, 0))
			sign(
				folder,
				"STATION " .. index,
				Vector3.new(20, 5.4, 0.4),
				charger * CFrame.new(0, 14.6, -3) * CFrame.Angles(0, math.pi, 0),
				C.Charger
			)
		end

		-- Lift panel beside the east door, boss in front of it
		local panel = at(540.6, -18)
		part(folder, "PanelBase", Vector3.new(2, 6, 6), panel * CFrame.new(0, 3, 0), C.Dark, { Transparency = HIDDEN })
		put(folder, "LiftPanel", panel * CFrame.Angles(0, math.pi / 2, 0))
		marker(markers, "LiftPanel", Vector3.new(2, 2, 2), panel * CFrame.new(-2, 3, 0))
		marker(markers, "BossSpawn", Vector3.new(6, 1, 6), at(400, 44))

		-- Heal station at the start of the floor
		local med = at(-540.4, 22)
		part(folder, "MedBase", Vector3.new(2.4, 6, 5), med * CFrame.new(0, 3, 0), C.Wall, { Transparency = HIDDEN })
		put(folder, "MedStation", med * CFrame.Angles(0, -math.pi / 2, 0))
		part(
			markers,
			"MedStation",
			Vector3.new(0.4, 2.6, 2.6),
			med * CFrame.new(1.5, 3.6, 0),
			C.Med,
			{ Material = Enum.Material.Neon }
		)

		for index, spot in { { 345, -62 }, { 455, -70 }, { 455, 78 }, { 400, 150 }, { 350, 140 } } do
			local lift = marker(markers, "EnemySpawn" .. 15 + index, Vector3.new(3, 1, 3), at(spot[1], spot[2]))
			lift:SetAttribute("Area", 4)
		end
	end

	folder.Parent = map
	return #folder:GetDescendants()
end

-- Closed ceiling over floor 3 with glass over the pool. Section 2 will replace it.
function Build.roof()
	local map = getMap()
	local old = map:FindFirstChild("Roof")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Roof"
	local y = (LAST + 1) * H
	local turn = CFrame.Angles(0, math.pi, 0)
	slab(folder, turn, y, {}, C.Dark, "RoofSlab")
	part(
		folder,
		"RoofGlass",
		Vector3.new(IN * 2, 0.6, IN * 2),
		CFrame.new(0, y + 0.3, 0),
		C.Glass,
		{ Transparency = 0.7 }
	)
	folder.Parent = map
end

Build.sign = sign -- BuildLobby writes with it

-- Plain light for the grey box. BuildHall's Hall.light() replaces it, only the water values stay.
function Build.light()
	local lighting = game:GetService("Lighting")
	lighting.ClockTime = 17.2
	lighting.Brightness = 1.6
	lighting.Ambient = Color3.fromRGB(92, 98, 108)
	lighting.OutdoorAmbient = Color3.fromRGB(110, 116, 126)
	lighting.ExposureCompensation = -0.35
	local depth = lighting:FindFirstChildOfClass("DepthOfFieldEffect")
	if depth then
		depth.Enabled = false
	end
	local terrain = workspace.Terrain
	terrain.WaterColor = Color3.fromRGB(30, 120, 140)
	terrain.WaterTransparency = 0.45
	terrain.WaterWaveSize = 0.12
	terrain.WaterWaveSpeed = 8
end

return Build
