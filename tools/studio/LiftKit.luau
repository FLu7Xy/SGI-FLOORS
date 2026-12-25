--!nocheck
-- The lifts of the hotel: steel fronts with a floor display and a call button, a cabin with wood walls, steel handrail
-- and pale floor. After Fluxy's two pictures from 2026-12-25.
-- They stand inside the outer wall. Until then the cabins hung outside and looked like a box glued to the tower.
-- Every `frame` lies on the floor in the middle of the doors, on the front of the lift wall. -Z looks into the hall.
-- BuildMap makes the doors that move (LiftKit.doors), BuildLobby and BuildRooms build everything around them.

local LiftKit = {}

LiftKit.WALL = 520 -- the lift walls stand this far from the middle of a floor
LiftKit.WIDE, LiftKit.HIGH = 16, 16 -- doorway of a working lift
LiftKit.CABIN = { Wide = 22, From = 3.4, To = 23, High = 18.4 } -- inside of a cabin, From and To behind the front

local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local rgb, M = Color3.fromRGB, Enum.Material
local C = {
	Steel = rgb(134, 146, 174), -- bluer than it should look, the evening light pulls grey towards yellow
	SteelDark = rgb(80, 90, 112),
	Wall = rgb(84, 90, 110),
	Joint = rgb(36, 38, 52),
	Black = rgb(20, 22, 28),
	Wood = rgb(188, 142, 104),
	WoodDark = rgb(110, 78, 56),
	Tile = rgb(224, 232, 248),
	Lamp = rgb(255, 240, 214),
	Quiet = rgb(150, 200, 220),
	Goal = rgb(255, 205, 70), -- the way, nothing else is yellow
	Red = rgb(255, 44, 36), -- SGI locked it, nothing else is red
}
LiftKit.C = C

-- Block from corner to corner, seen from `frame`.
local function boxes(parent, frame)
	return function(name, x1, x2, y1, y2, z1, z2, color, material, solid)
		local p = Instance.new("Part")
		p.Name, p.Anchored, p.CastShadow = name, true, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Size = V3(math.abs(x2 - x1), y2 - y1, z2 - z1)
		p.CFrame = frame * CF((x1 + x2) / 2, (y1 + y2) / 2, (z1 + z2) / 2)
		p.Color, p.Material = color, material or M.SmoothPlastic
		p.CanCollide, p.CanQuery, p.CanTouch = solid == true, solid == true, false
		if material == M.Metal then
			p.Reflectance = 0.12
		end
		p.Parent = parent
		return p
	end
end

-- Small black screen over the doors.
function LiftKit.display(parent, frame, text, color)
	local y = LiftKit.HIGH + 1.7
	local board = boxes(parent, frame)("Display", -4, 4, y - 1.4, y + 1.4, -1.8, -1.4, C.Black)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 30
	gui.LightInfluence = 0
	gui.Parent = board
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(0.94, 0.9)
	label.Position = UDim2.fromScale(0.03, 0.05)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextColor3 = color
	label.Text = text
	label.Parent = gui
	return board
end

local function leaf(box, side, half, z)
	local a, b = side * 0.05, side * half
	local x1, x2 = math.min(a, b), math.max(a, b)
	return box("LiftDoor", x1, x2, 0.12, LiftKit.HIGH, z, z + 0.45, C.Steel, M.Metal)
end

-- The moving part of a working lift. `door` = the invisible marker that stops players, its children slide away.
-- See MapService.setOpen (attribute Slide) and MapService.setDisplay.
function LiftKit.doors(door, frame)
	local half = LiftKit.WIDE / 2
	local box = boxes(door, frame)
	for _, side in { -1, 1 } do
		leaf(box, side, half, 2.2):SetAttribute("Slide", side * (half - 0.4))
	end
	LiftKit.display(door, frame, "- -", C.Quiet)
	door.Transparency = 1
end

-- The lift wall: big dark panels from x1 to x2 with a hole for the working lift in the middle.
function LiftKit.wall(parent, frame, x1, x2, top)
	local box = boxes(parent, frame)
	local half, high = LiftKit.WIDE / 2, LiftKit.HIGH
	box("HotelCore", x1, -half, 0, top, 0, 2, C.Wall, M.Plaster, true)
	box("HotelCore", half, x2, 0, top, 0, 2, C.Wall, M.Plaster, true)
	box("HotelCore", -half, half, high, top, 0, 2, C.Wall, M.Plaster, true)
	for y = 21, math.min(top - 4, 52), 15 do
		box("LiftJoint", x1, x2, y, y + 0.3, -0.05, 0.05, C.Joint)
	end
	local count = math.round((x2 - x1) / 24)
	for i = 1, count - 1 do
		local x = x1 + (x2 - x1) * i / count
		if math.abs(x) > half + 1 then
			box("LiftJoint", x - 0.15, x + 0.15, 0, math.min(top, 52), -0.05, 0.04, C.Joint)
		end
	end
end

-- Steel front round a doorway of `wide` studs. look = { Goal = true: the lift to take, Closed = text on the display:
-- a lift that never opens }
function LiftKit.front(parent, frame, wide, look)
	local box = boxes(parent, frame)
	local half, high = wide / 2, LiftKit.HIGH
	local edge = half + 2.2
	for _, side in { -1, 1 } do
		box("LiftSteel", side * half, side * edge, 0, high + 3.4, -1.4, 0.1, C.Steel, M.Metal, true)
		box("LiftSteel", side * edge, side * (edge + 0.5), 0, high + 3.4, -0.9, 0.1, C.SteelDark, M.Metal)
		if look.Goal then
			box("HotelGoal", side * half, side * (half + 0.4), 0.1, high + 0.4, -1.55, -1.38, C.Goal, M.Neon)
		end
	end
	box("LiftSteel", -half, half, high, high + 3.4, -1.4, 0.1, C.Steel, M.Metal)
	box("LiftSteel", -edge - 0.7, edge + 0.7, high + 3.4, high + 4.1, -1.8, 0.1, C.SteelDark, M.Metal)
	if look.Goal then
		box("HotelGoal", -half, half, high, high + 0.4, -1.55, -1.38, C.Goal, M.Neon)
	end
	box("LiftSteel", -half, half, 0, 0.14, -1.6, 2.2, C.SteelDark, M.Metal)
	-- call button beside the doors
	box("LiftSteel", edge + 1.3, edge + 3, 4, 7, -0.3, 0, C.Steel, M.Metal)
	local lit = if look.Goal then C.Goal elseif look.Closed then C.Red else C.Quiet
	box("HotelLine", edge + 1.8, edge + 2.5, 5.2, 5.9, -0.42, -0.28, lit, M.Neon)
	if look.Closed then
		for _, side in { -1, 1 } do
			leaf(box, side, half, -0.5)
		end
		box("LiftJoint", -0.05, 0.05, 0.12, high, -0.42, -0.06, C.Black)
		LiftKit.display(parent, frame, look.Closed, C.Red)
	end
end

-- Inside of a working lift, solid on all sides but the front.
function LiftKit.cabin(parent, frame)
	local box = boxes(parent, frame)
	local cabin = LiftKit.CABIN
	local half, from, to, high = cabin.Wide / 2, cabin.From, cabin.To, cabin.High
	local door = LiftKit.WIDE / 2
	box("LiftFloor", -half, half, 0, 0.16, 2.2, to, C.Tile)
	for i = 1, 3 do
		local line = from + (to - from) * i / 4
		box("LiftJoint", -half, half, 0.1, 0.18, line - 0.08, line + 0.08, C.SteelDark)
		box("LiftJoint", (i - 2) * 5.5 - 0.08, (i - 2) * 5.5 + 0.08, 0.1, 0.18, from, to, C.SteelDark)
	end
	box("LiftWood", -half, half, 0, high, to, to + 0.7, C.Wood, M.Wood, true)
	box("LiftRoof", -half - 0.8, half + 0.8, high, high + 0.6, 2.7, to + 0.7, C.SteelDark, M.Metal, true)
	for _, side in { -1, 1 } do
		local wall = side * half
		box("LiftWood", wall, wall + side * 0.8, 0, high, from - 0.6, to + 0.7, C.Wood, M.Wood, true)
		-- the wall beside the doors, the leaves slide behind it
		box("LiftSteel", side * door, wall, 0, high, from - 0.6, from, C.Steel, M.Metal)
		box("LiftSteel", wall - side * 0.18, wall, 0.16, 1.7, from, to, C.SteelDark, M.Metal)
		for _, z in { 9.9, 16.4 } do
			box("LiftJoint", wall - side * 0.05, wall, 1.7, high, z - 0.12, z + 0.12, C.WoodDark)
		end
		box("LiftSteel", wall - side * 1.3, wall - side * 0.8, 4.3, 4.8, from + 1.6, to - 0.9, C.Steel, M.Metal)
		box("LiftJoint", side * 3.7 - 0.12, side * 3.7 + 0.12, 1.7, high, to - 0.05, to, C.WoodDark)
	end
	box("LiftSteel", -door, door, LiftKit.HIGH, high, from - 0.6, from, C.Steel, M.Metal)
	box("LiftSteel", -half, half, 0.16, 1.7, to - 0.18, to, C.SteelDark, M.Metal)
	box("LiftSteel", -half + 0.8, half - 0.8, 4.3, 4.8, to - 1.3, to - 0.8, C.Steel, M.Metal)
	-- buttons inside
	box("LiftJoint", door + 0.7, half - 0.7, 3.4, 8, from, from + 0.12, C.Black)
	box("HotelLine", door + 1.2, half - 1.2, 4, 7.4, from + 0.1, from + 0.2, C.Quiet, M.Neon)
	local lamp = box("LiftLamp", -5, 5, high - 0.25, high, from + 4, to - 4, C.Lamp, M.Neon)
	local glow = Instance.new("PointLight")
	glow.Color, glow.Range, glow.Brightness = C.Lamp, 26, 0.4
	glow.Parent = lamp
end

-- White pot with a big leafy plant, for the gaps between the lifts. `put` = Hall.tools.put
function LiftKit.pot(parent, frame, put)
	local box = boxes(parent, frame)
	box("HotelPot", -2.2, 2.2, 0, 3.6, -2.2, 2.2, C.Tile, M.Plaster, true)
	box("HotelPot", -1.9, 1.9, 3.5, 3.7, -1.9, 1.9, C.Black, M.Slate)
	put(parent, "BigPlant", frame * CF(0, 3.6, 0) * ANG(0, frame.X + frame.Z, 0), V3(0.5, 1.1, 0.5))
end

return LiftKit
