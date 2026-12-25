--!nocheck
--!native
-- Headless test: runs the REAL server scripts outside Studio with bot players and a fake clock.
--   rojo build default.project.json -o build/test.rbxl
--   lune run tools/tests/run            (all scenarios)
--   lune run tools/tests/run solo       (one scenario)
-- It checks the game rules, not how things look or feel. Physics is simplified: robots and bots slide over
-- the floor, stairs are not walked, and the client scripts are not part of it.

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local Vector3, CFrame, Instance = roblox.Vector3, roblox.CFrame, roblox.Instance

---------------------------------------------------------------- clock and tasks

local clock = 1000
local timers = {}
local realCoroutine = coroutine

local function resume(thread, ...)
	local ok, message = realCoroutine.resume(thread, ...)
	if not ok then
		error(`{message}\n{debug.traceback(thread)}`, 0)
	end
end

local fakeTask = {}
function fakeTask.spawn(f, ...)
	local thread = if type(f) == "thread" then f else realCoroutine.create(f)
	resume(thread, ...)
	return thread
end
function fakeTask.delay(seconds, f, ...)
	table.insert(timers, { At = clock + (seconds or 0), Run = f, Args = table.pack(...) })
end
function fakeTask.defer(f, ...)
	fakeTask.delay(0, f, ...)
end
function fakeTask.wait(seconds)
	table.insert(timers, { At = clock + math.max(seconds or 0, 1 / 60), Thread = realCoroutine.running() })
	realCoroutine.yield()
	return seconds
end

local function runTimers()
	local due = {}
	for index = #timers, 1, -1 do
		if timers[index].At <= clock then
			table.insert(due, 1, table.remove(timers, index))
		end
	end
	for _, timer in due do
		if timer.Thread then
			resume(timer.Thread)
		else
			fakeTask.spawn(timer.Run, table.unpack(timer.Args, 1, timer.Args.n))
		end
	end
end

---------------------------------------------------------------- signals

local Signal = {}
Signal.__index = Signal
function Signal.new()
	return setmetatable({ List = {} }, Signal)
end
function Signal:Connect(f)
	local entry = { F = f }
	table.insert(self.List, entry)
	return {
		Disconnect = function()
			entry.Gone = true
		end,
	}
end
function Signal:Once(f)
	local connection
	connection = self:Connect(function(...)
		connection.Disconnect()
		f(...)
	end)
	return connection
end
function Signal:Wait()
	local thread = realCoroutine.running()
	self:Once(function(...)
		resume(thread, ...)
	end)
	return realCoroutine.yield()
end
function Signal:Fire(...)
	for _, entry in table.clone(self.List) do
		if not entry.Gone then
			fakeTask.spawn(entry.F, ...)
		end
	end
end

-- Extra data per instance, found by a hidden id attribute (instances are new userdata every time).
local nextId = 0
local extras = {}
local function extra(instance)
	local id = instance:GetAttribute("__id")
	if not id then
		nextId += 1
		id = nextId
		instance:SetAttribute("__id", id)
		extras[id] = {}
	end
	return extras[id]
end
local function signalOf(instance, name)
	local data = extra(instance)
	data[name] = data[name] or Signal.new()
	return data[name]
end
local function implementSignal(class, name)
	roblox.implementProperty(class, name, function(self)
		return signalOf(self, name)
	end)
end
local function implementValue(class, name, default)
	roblox.implementProperty(class, name, function(self)
		local value = extra(self)["v_" .. name]
		return if value == nil then default else value
	end, function(self, value)
		extra(self)["v_" .. name] = value
	end)
end

---------------------------------------------------------------- world

local game = roblox.deserializePlace(fs.readFile("build/test.rbxl"))
local workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local solids = {} -- { part, centre, axes, half }
local moving = {} -- doors and gates, refreshed every step
local function readSolid(entry)
	local cf = entry.Part.CFrame
	entry.C, entry.X, entry.Y, entry.Z = cf.Position, cf.XVector, cf.YVector, cf.ZVector
	entry.H = entry.Part.Size / 2
	entry.On = entry.Part.CanCollide
	local reach = math.abs(entry.X.Y) * entry.H.X + math.abs(entry.Y.Y) * entry.H.Y + math.abs(entry.Z.Y) * entry.H.Z
	entry.Low, entry.High = entry.C.Y - reach, entry.C.Y + reach
	local wide = math.abs(entry.X.X) * entry.H.X + math.abs(entry.Y.X) * entry.H.Y + math.abs(entry.Z.X) * entry.H.Z
	local deep = math.abs(entry.X.Z) * entry.H.X + math.abs(entry.Y.Z) * entry.H.Y + math.abs(entry.Z.Z) * entry.H.Z
	entry.Left, entry.Right = entry.C.X - wide, entry.C.X + wide
	entry.Back, entry.Front = entry.C.Z - deep, entry.C.Z + deep
end

-- The same list again by height, so a ray only looks at its own floor.
local BAND = 96
local bands = {}
local function fillBands()
	for _, entry in solids do
		for band = entry.Low // BAND, entry.High // BAND do
			bands[band] = bands[band] or {}
			table.insert(bands[band], entry)
		end
	end
end

local rays = 0
local function raycast(_, origin, direction, _params)
	rays += 1
	local low, high = math.min(origin.Y, origin.Y + direction.Y), math.max(origin.Y, origin.Y + direction.Y)
	local left, right = math.min(origin.X, origin.X + direction.X), math.max(origin.X, origin.X + direction.X)
	local back, front = math.min(origin.Z, origin.Z + direction.Z), math.max(origin.Z, origin.Z + direction.Z)
	local best, bestEntry = 1.0000001, nil
	local list = if low // BAND == high // BAND then bands[low // BAND] or {} else solids
	for _, entry in list do
		if
			entry.Left <= right
			and entry.Right >= left
			and entry.Back <= front
			and entry.Front >= back
			and entry.On
			and entry.High >= low
			and entry.Low <= high
		then
			local d = origin - entry.C
			local enter, leave = 0, best
			local ok = true
			for _, axis in { { entry.X, entry.H.X }, { entry.Y, entry.H.Y }, { entry.Z, entry.H.Z } } do
				local e, f = d:Dot(axis[1]), direction:Dot(axis[1])
				if math.abs(f) < 1e-9 then
					if math.abs(e) > axis[2] then
						ok = false
						break
					end
				else
					local a, b = (-e - axis[2]) / f, (-e + axis[2]) / f
					if a > b then
						a, b = b, a
					end
					enter, leave = math.max(enter, a), math.min(leave, b)
					if enter > leave then
						ok = false
						break
					end
				end
			end
			if ok and enter > 0 and enter < best then
				best, bestEntry = enter, entry
			end
		end
	end
	if bestEntry then
		return { Position = origin + direction * best, Instance = bestEntry.Part, Distance = direction.Magnitude * best }
	end
	return nil
end

-- The path around the pool in local floor coordinates. Only the bots use it.
local ROUTE = {
	{ -533, 0 },
	{ -400, -16 },
	{ -414, -236 },
	{ -221, -330 },
	{ 0, -434 },
	{ 221, -330 },
	{ 414, -236 },
	{ 374, 20 },
	{ 533, 0 },
}
local floorNow = 0
local function turned(point, floor)
	local side = if floor % 2 == 1 then 1 else -1
	return Vector3.new(point[1] * side, floor * 192, point[2] * side)
end
local function flatDistance(a, b)
	return ((a - b) * Vector3.new(1, 0, 1)).Magnitude
end
local function nearestRoute(position, floor)
	local best, index = math.huge, 1
	for i, point in ROUTE do
		local distance = flatDistance(turned(point, floor), position)
		if distance < best then
			best, index = distance, i
		end
	end
	return index
end
-- Robots walk around walls like in Roblox: a grid of the floor, and per goal the walking distance of every cell to it.
local CELL, SIDE = 6, 92 -- the grid reaches from -SIDE to SIDE cells
local WIDTH = 2 * SIDE + 1
local grids, fields, fieldCount = {}, {}, 0
local function cellOf(value)
	return math.clamp(math.round(value / CELL), -SIDE, SIDE) + SIDE
end
local function gridOf(floor)
	if grids[floor] then
		return grids[floor]
	end
	local y = floor * 192
	local ground, blocked = {}, {}
	for _, entry in solids do
		local isGround = entry.High > y - 1.5 and entry.High <= y + 2.6
		local isWall = entry.High > y + 2.6 and entry.Low < y + 7
		if entry.On and (isGround or isWall) then
			local room = if isWall then 2 else 0 -- half a robot
			local reachX = math.abs(entry.X.X) * entry.H.X
				+ math.abs(entry.Y.X) * entry.H.Y
				+ math.abs(entry.Z.X) * entry.H.Z
			local reachZ = math.abs(entry.X.Z) * entry.H.X
				+ math.abs(entry.Y.Z) * entry.H.Y
				+ math.abs(entry.Z.Z) * entry.H.Z
			for i = cellOf(entry.C.X - reachX - room), cellOf(entry.C.X + reachX + room) do
				for j = cellOf(entry.C.Z - reachZ - room), cellOf(entry.C.Z + reachZ + room) do
					local d = Vector3.new((i - SIDE) * CELL - entry.C.X, 0, (j - SIDE) * CELL - entry.C.Z)
					local inside = true
					for _, axis in { { entry.X, entry.H.X }, { entry.Y, entry.H.Y }, { entry.Z, entry.H.Z } } do
						-- axes that point up do not count: the height was checked above
						if math.abs(axis[1].Y) < 0.7 and math.abs(d:Dot(axis[1])) > axis[2] + room then
							inside = false
						end
					end
					if inside then
						(if isWall then blocked else ground)[i * WIDTH + j] = true
					end
				end
			end
		end
	end
	local free = {}
	for cell in ground do
		free[cell] = not blocked[cell] or nil
	end
	grids[floor] = free
	return free
end
local STEPS = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }
local function freeCell(free, position)
	local i, j = cellOf(position.X), cellOf(position.Z)
	local best, cell = math.huge, nil
	for a = math.max(0, i - 3), math.min(2 * SIDE, i + 3) do
		for b = math.max(0, j - 3), math.min(2 * SIDE, j + 3) do
			local far = (a - i) ^ 2 + (b - j) ^ 2
			if far < best and free[a * WIDTH + b] then
				best, cell = far, a * WIDTH + b
			end
		end
	end
	return cell
end
local function fieldTo(free, floor, goal)
	local key = floor * 100000 + goal
	if fields[key] then
		return fields[key]
	end
	if fieldCount > 60 then
		fields, fieldCount = {}, 0
	end
	local far = { [goal] = 0 }
	local list, at = { goal }, 1
	while at <= #list do
		local cell = list[at]
		at += 1
		local i, j = cell // WIDTH, cell % WIDTH
		for index, move in STEPS do
			local a, b = i + move[1], j + move[2]
			local other = a * WIDTH + b
			if a >= 0 and b >= 0 and a <= 2 * SIDE and b <= 2 * SIDE and free[other] and not far[other] then
				if index <= 4 or (free[a * WIDTH + j] and free[i * WIDTH + b]) then
					far[other] = far[cell] + 1
					table.insert(list, other)
				end
			end
		end
	end
	fields[key] = far
	fieldCount += 1
	return far
end
local function routeBetween(from, to, floor)
	local free = gridOf(floor)
	local cell, goal = freeCell(free, from), freeCell(free, to)
	if not cell or not goal then
		return nil
	end
	local far = fieldTo(free, floor, goal)
	if not far[cell] then
		return nil
	end
	local list = {}
	while cell ~= goal do
		local i, j = cell // WIDTH, cell % WIDTH
		local best, nextCell = far[cell], cell
		for index, move in STEPS do
			local other = (i + move[1]) * WIDTH + j + move[2]
			local open = index <= 4 or (free[(i + move[1]) * WIDTH + j] and free[i * WIDTH + j + move[2]])
			if open and far[other] and far[other] < best then
				best, nextCell = far[other], other
			end
		end
		cell = nextCell
		table.insert(list, Vector3.new((cell // WIDTH - SIDE) * CELL, floor * 192, (cell % WIDTH - SIDE) * CELL))
	end
	table.insert(list, to)
	return list
end

---------------------------------------------------------------- engine pieces the scripts use

roblox.implementMethod("Instance", "WaitForChild", function(self, name)
	return self:FindFirstChild(name) or error(`{self.Name} has no child {name}`)
end)
roblox.implementMethod("Instance", "GetPropertyChangedSignal", function(self, name)
	return signalOf(self, "Changed_" .. name)
end)
implementSignal("RunService", "Heartbeat")
roblox.implementMethod("RunService", "IsServer", function()
	return true
end)
roblox.implementMethod("RunService", "IsStudio", function()
	return true
end)
implementSignal("Players", "PlayerAdded")
implementSignal("Players", "PlayerRemoving")
roblox.implementMethod("Players", "GetPlayers", function(self)
	local list = {}
	for _, child in self:GetChildren() do
		if child.ClassName == "Player" then
			table.insert(list, child)
		end
	end
	return list
end)
implementSignal("Player", "CharacterAdded")
implementValue("Player", "Character", nil)
implementValue("Player", "Presence", "Connected")
implementValue("Player", "UserId", 0)
implementValue("Player", "DisplayName", "Bot")
roblox.implementMethod("Player", "Kick", function(self, message)
	error(`{self.Name} was kicked: {message}`)
end)
implementSignal("ProximityPrompt", "Triggered")
implementSignal("Humanoid", "Died")
implementSignal("RemoteEvent", "OnServerEvent")
implementValue("BindableFunction", "OnInvoke", nil)
local messages = {}
for _, class in { "RemoteEvent", "UnreliableRemoteEvent" } do
	roblox.implementMethod(class, "FireAllClients", function(self, ...)
		table.insert(messages, { At = clock, Name = self.Name, Args = { ... } })
	end)
	roblox.implementMethod(class, "FireClient", function(self, _player, ...)
		table.insert(messages, { At = clock, Name = self.Name, Args = { ... } })
	end)
end
implementValue("BasePart", "AssemblyLinearVelocity", Vector3.zero)
roblox.implementMethod("BasePart", "SetNetworkOwner", function() end)
roblox.implementMethod("BasePart", "ApplyImpulse", function() end)
roblox.implementMethod("BasePart", "GetMass", function()
	return 1
end)
roblox.implementMethod("Humanoid", "SetStateEnabled", function() end)
roblox.implementMethod("Humanoid", "MoveTo", function(self, goal)
	extra(self).Goal = goal
end)
roblox.implementMethod("Model", "GetPivot", function(self)
	return self.PrimaryPart.CFrame
end)
roblox.implementMethod("Model", "PivotTo", function(self, cframe)
	self.PrimaryPart.CFrame = cframe
end)
roblox.implementMethod("Workspace", "Raycast", raycast)
roblox.implementMethod("Workspace", "GetServerTimeNow", function()
	return clock
end)
roblox.implementMethod("PhysicsService", "RegisterCollisionGroup", function() end)
roblox.implementMethod("PhysicsService", "IsCollisionGroupRegistered", function()
	return false
end)
roblox.implementMethod("PhysicsService", "CollisionGroupSetCollidable", function() end)
roblox.implementMethod("CollectionService", "AddTag", function(_, instance, tag)
	instance:AddTag(tag)
end)
roblox.implementMethod("TweenService", "Create", function(_, instance, _info, goal)
	return {
		Play = function()
			for name, value in goal do
				instance[name] = value
			end
		end,
	}
end)
roblox.implementMethod("PathfindingService", "CreatePath", function()
	local path = { Status = "NoPath", Points = {} }
	function path:ComputeAsync(from, to)
		local list = routeBetween(from, to, floorNow)
		self.Status = if list then "Success" else "NoPath"
		self.Points = { { Position = from } }
		for _, point in list or {} do
			table.insert(self.Points, { Position = point })
		end
	end
	function path:GetWaypoints()
		return self.Points
	end
	return path
end)
local waterWrites, waterHeight = 0, 0
roblox.implementMethod("Terrain", "WriteVoxels", function(_, region, resolution, materials, fills)
	waterWrites += 1
	local size = region.Size
	local nx, ny, nz = size.X / resolution, size.Y / resolution, size.Z / resolution
	assert(nx % 1 == 0 and ny % 1 == 0 and nz % 1 == 0, "water region is not on the voxel grid")
	local corner = region.CFrame.Position - size / 2
	assert(corner.X % 4 == 0 and corner.Y % 4 == 0 and corner.Z % 4 == 0, "water region is not aligned")
	assert(#materials == nx and #materials[1] == ny and #materials[1][1] == nz, "wrong material table size")
	assert(#fills == nx and #fills[nx] == ny and #fills[nx][ny] == nz, "wrong occupancy table size")
	if corner.X >= 0 or corner.Z >= 0 or corner.X + size.X <= 0 or corner.Z + size.Z <= 0 then
		return -- not the middle
	end
	for y = 1, ny do
		local middle = fills[nx // 2][y][1]
		if middle > 0 then
			waterHeight = corner.Y + (y - 1 + middle) * 4
		end
	end
end)

local FakeEnum = setmetatable({}, {
	__index = function(_, name)
		if name == "PlayerPresence" then
			return { Connected = "Connected", Loading = "Loading" }
		elseif name == "PathStatus" then
			return { Success = "Success", NoPath = "NoPath" }
		end
		return roblox.Enum[name]
	end,
})
local FakeRandom = {
	new = function()
		return {
			NextInteger = function(_, a, b)
				return math.random(a, b)
			end,
			NextNumber = function(_, a, b)
				return if a then a + math.random() * (b - a) else math.random()
			end,
		}
	end,
}
local fakeOs = setmetatable({
	clock = function()
		return clock
	end,
}, { __index = os })

---------------------------------------------------------------- module loader

local saves = {}
local fakeProfileStore = {
	New = function(_name, template)
		return {
			StartSessionAsync = function(_, key)
				local data = saves[key]
				if not data then
					data = table.clone(template)
					data.Stats = table.clone(template.Stats)
					saves[key] = data
				end
				return {
					Data = data,
					OnSessionEnd = Signal.new(),
					AddUserId = function() end,
					Reconcile = function() end,
					EndSession = function() end,
				}
			end,
		}
	end,
}

-- Lune does not know that a part's Position is part of its CFrame, so reads of `x.Position` go through this.
local function positionOf(object)
	if typeof(object) == "Instance" then
		return object.CFrame.Position
	end
	return object.Position
end

local function rewritePositions(source)
	local out = {}
	local from = 1
	while true do
		local at, last = source:find("%.Position%f[^%w_]", from)
		if not at then
			break
		end
		local assigned = source:match("^%s*[%+%-]?=[^=]", last + 1)
		-- Walk back over names, dots, colons and balanced brackets.
		local start = at - 1
		while start >= from do
			local char = source:sub(start, start)
			if char == ")" or char == "]" then
				local depth = 0
				repeat
					local c = source:sub(start, start)
					if c == ")" or c == "]" then
						depth += 1
					elseif c == "(" or c == "[" then
						depth -= 1
					end
					start -= 1
				until depth == 0
			elseif char:match("[%w_%.:]") then
				start -= 1
			else
				break
			end
		end
		if assigned or start < from - 1 then
			table.insert(out, source:sub(from, last))
		else
			table.insert(out, source:sub(from, start))
			table.insert(out, `__pos({rewritePositions(source:sub(start + 1, at - 1))})`)
		end
		from = last + 1
	end
	table.insert(out, source:sub(from))
	return table.concat(out)
end

local loaded = {}
local env
local function requireModule(module)
	if module.Name == "ProfileStore" then
		return fakeProfileStore
	end
	local path = module:GetFullName()
	if loaded[path] == nil then
		loaded[path] = false
		loaded[path] = env(module)
	elseif loaded[path] == false then
		error(`circular require: {path}`)
	end
	return loaded[path]
end
function env(module)
	local chunk = luau.load(rewritePositions(module.Source), {
		debugName = module.Name,
		injectGlobals = true,
		environment = {
			game = game,
			__pos = positionOf,
			workspace = workspace,
			script = module,
			require = requireModule,
			task = fakeTask,
			os = fakeOs,
			Enum = FakeEnum,
			Instance = Instance,
			Vector3 = Vector3,
			CFrame = CFrame,
			Vector2 = roblox.Vector2,
			Color3 = roblox.Color3,
			Region3 = roblox.Region3,
			Random = FakeRandom,
			RaycastParams = {
				new = function()
					return {}
				end,
			},
			TweenInfo = {
				new = function(...)
					return { ... }
				end,
			},
			UDim2 = roblox.UDim2,
			warn = function(...)
				error("warn: " .. table.concat({ ... }, " "))
			end,
		},
	})
	return chunk()
end

---------------------------------------------------------------- build the map with the same tool Studio uses

local BuildMap = env(game:GetService("ServerStorage").Tools.BuildMap)
BuildMap.shell()
for floor = 0, 3 do
	BuildMap.floor(floor)
end
BuildMap.roof()
local BuildHall = env(game:GetService("ServerStorage").Tools.BuildHall)
for floor = 1, 3 do
	BuildHall.floor(floor)
end
local BuildRooms = env(game:GetService("ServerStorage").Tools.BuildRooms)
for floor = 1, 3 do
	BuildRooms.floor(floor)
end
env(game:GetService("ServerStorage").Tools.BuildLobby).floor()
BuildHall.roof()
local partCount = 0
for _, item in workspace.Map:GetDescendants() do
	if item:IsA("BasePart") then
		partCount += 1
		if item.CanCollide then
			local entry = { Part = item }
			readSolid(entry)
			table.insert(solids, entry)
			if item.Parent.Name == "Markers" then
				table.insert(moving, entry)
			end
		end
	end
end
fillBands()
print(`Map: {partCount} parts, {#solids} solid`)

---------------------------------------------------------------- players

local function newPlayer(name, id)
	local player = Instance.new("Player")
	player.Name = name
	player.UserId = id
	player.DisplayName = name
	player.Parent = Players
	signalOf(Players, "PlayerAdded"):Fire(player)
	return player
end
roblox.implementMethod("Player", "LoadCharacterAsync", function(self)
	if self.Character then
		pcall(function()
			self.Character:Destroy()
		end)
	end
	local character = Instance.new("Model")
	character.Name = self.Name
	for _, name in { "HumanoidRootPart", "Head", "RightHand" } do
		local part = Instance.new("Part")
		part.Name = name
		part.Size = Vector3.new(2, 2, 1)
		part.Parent = character
	end
	character.PrimaryPart = character:FindFirstChild("HumanoidRootPart")
	local humanoid = Instance.new("Humanoid")
	humanoid.Parent = character
	humanoid.HipHeight = 2
	character.Parent = workspace
	self.Character = character
end)

---------------------------------------------------------------- start the real server

env(ServerScriptService.Server)
local RunState = requireModule(ReplicatedStorage.Shared.RunState)
local PlayerService = requireModule(ServerScriptService.Services.PlayerService)
local EnemyService = requireModule(ServerScriptService.Services.EnemyService)
local WaterService = requireModule(ServerScriptService.Services.WaterService)
local RunDirector = requireModule(ServerScriptService.Services.RunDirector)
local WeaponConfig = requireModule(ReplicatedStorage.Shared.Config.WeaponConfig)
local remotes = ReplicatedStorage.Remotes

---------------------------------------------------------------- bots

local bots = {}
local log = {}
local function note(text)
	table.insert(log, string.format("  %6.1fs  %s", clock - log.Start, text))
end

local function addBot(name, id, options)
	local bot = { Player = newPlayer(name, id), Options = options or {}, NextPress = 0, Wait = 0 }
	table.insert(bots, bot)
	return bot
end
local function removeBot(bot)
	table.remove(bots, table.find(bots, bot))
	signalOf(Players, "PlayerRemoving"):Fire(bot.Player)
	pcall(function()
		bot.Player.Character:Destroy()
	end)
	bot.Player.Parent = nil
end

local function marker(floor, name)
	return workspace.Map:FindFirstChild("Floor" .. floor).Markers:FindFirstChild(name)
end

local function press(bot, part)
	local prompt = part:FindFirstChildOfClass("ProximityPrompt")
	if prompt and prompt.Enabled and clock >= bot.NextPress then
		bot.NextPress = clock + 0.7
		signalOf(prompt, "Triggered"):Fire(bot.Player)
		return true
	end
	return false
end

-- Shortest way to turn all breakers on.
local function breakerPlan(lamps)
	local best = nil
	for mask = 0, 2 ^ #lamps - 1 do
		local state, moves = table.clone(lamps), {}
		for i = 1, #lamps do
			if bit32.btest(mask, bit32.lshift(1, i - 1)) then
				table.insert(moves, i)
				for j = i - 1, i + 1 do
					if state[j] ~= nil then
						state[j] = not state[j]
					end
				end
			end
		end
		if not table.find(state, false) and (not best or #moves < #best) then
			best = moves
		end
	end
	return best
end

local seen = {} -- sequence puzzle: what the lights showed
local function watchSequence(puzzle)
	local any = nil
	for index = 1, 4 do
		local top = puzzle:FindFirstChild("Top" .. index)
		if top and top.Transparency == 0 then
			any = index
		end
	end
	if any and seen.Last ~= any then
		table.insert(seen, any)
	end
	seen.Last = any
end

local function solveGoal(bot, index)
	local puzzle = workspace.RunObjects:FindFirstChild("Puzzle")
	if not puzzle then
		return nil
	end
	if puzzle:FindFirstChild("Breaker1") then
		local lamps = {}
		for i = 1, 5 do
			local lamp = puzzle:FindFirstChild("Lamp" .. i)
			lamps[i] = lamp.Color.G > lamp.Color.R
		end
		local plan = breakerPlan(lamps)
		assert(plan, "breaker puzzle cannot be solved")
		if index == 1 and #plan > 0 then
			local stand = puzzle:FindFirstChild("Breaker" .. plan[1])
			return positionOf(stand), function()
				press(bot, stand)
			end
		end
	elseif puzzle:FindFirstChild("Pillar1") then
		if index == 1 then
			local ready = puzzle.Pillar1:FindFirstChildOfClass("ProximityPrompt").Enabled
			if ready then
				bot.Step = bot.Step or 1
				local stand = puzzle:FindFirstChild("Pillar" .. (seen[bot.Step] or 1))
				return positionOf(stand), function()
					if press(bot, stand) then
						bot.Step += 1
					end
				end
			end
			bot.Step = nil
		end
	else
		local plates = {}
		for i = 1, 3 do
			local plate = puzzle:FindFirstChild("Plate" .. i)
			if plate.Color.R > plate.Color.G then
				table.insert(plates, plate)
			end
		end
		local plate = plates[(index - 1) % math.max(#plates, 1) + 1]
		if plate then
			return positionOf(plate)
		end
	end
	return positionOf(marker(floorNow, "Station" .. bot.Station))
end

local function think(bot, index, dt)
	local player = bot.Player
	local root = PlayerService.root(player)
	if PlayerService.state(player) ~= "Alive" or not root then
		return nil
	end
	if bot.Options.Idle then
		return nil
	end
	local phase = RunState.get("Phase")

	-- People catch their breath before they start a machine or wake the boss, but not for ever: the water rises.
	local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
	local function rested()
		bot.Rest = (bot.Rest or 0) + dt
		if humanoid.Health >= 90 or bot.Rest > 25 then
			bot.Rest = 0
			return true
		end
		return false
	end

	-- Help a friend first.
	for _, other in bots do
		if other ~= bot and PlayerService.state(other.Player) == "Downed" then
			local body = PlayerService.root(other.Player)
			if body and math.abs(positionOf(body).Y - positionOf(root).Y) < 10 then
				return positionOf(body),
					function()
						bot.Hold = (bot.Hold or 0) + 0.05
						if bot.Hold >= 3 then
							bot.Hold = 0
							signalOf(body:FindFirstChildOfClass("ProximityPrompt"), "Triggered"):Fire(player)
						end
					end
			end
		end
	end

	if phase == "Riding" then
		return nil
	elseif phase == "Lobby" then
		local weapon = bot.Options.Weapon
		if weapon and player:GetAttribute("Weapon") ~= weapon then
			local kiosk = marker(0, "Kiosk" .. weapon)
			return positionOf(kiosk), function()
				press(bot, kiosk)
			end
		end
		return positionOf(marker(0, "DepartZone"))
	elseif phase == "LiftReady" then
		return positionOf(marker(floorNow, "DepartZone"))
	elseif phase == "Stations" then
		local free = nil
		for _, object in workspace.RunObjects:GetChildren() do
			if object.Name == "Fuse" and object:GetAttribute("FuseInWorld") then
				free = object
			end
		end
		local inserted = RunState.get("FusesInserted")
		local label = RunState.get("TimerLabel")
		if free and index == 1 and label == "" then
			return positionOf(free), function()
				press(bot, free)
			end
		end
		if RunState.get("BeaconText") == "LIFT" and inserted < 3 then
			local panel = marker(floorNow, "LiftPanel")
			return positionOf(panel),
				function()
					if (player:GetAttribute("Fuses") or 0) > 0 and (inserted + 1 < 3 or rested()) then
						press(bot, panel)
					end
				end
		end
		local machine = marker(floorNow, "Charger" .. bot.Station)
		if machine:GetAttribute("State") == "Armed" and index == 1 then
			return positionOf(machine), function()
				if rested() then
					press(bot, machine)
				end
			end
		end
		if label == "" then
			return solveGoal(bot, index)
		end
		return positionOf(marker(floorNow, "Station" .. bot.Station))
	end
	return positionOf(marker(floorNow, "BossSpawn"))
end

local function fight(bot)
	local player = bot.Player
	local root = PlayerService.root(player)
	if not root or bot.Options.Pacifist then
		return nil
	end
	local weapon = WeaponConfig.Weapons[player:GetAttribute("Weapon")]
	local best, distance = nil, 60
	for _, robot in EnemyService.targets() do
		local gap = flatDistance(positionOf(robot.Root), positionOf(root))
		if gap < distance then
			best, distance = robot, gap
		end
	end
	if best then
		if distance < weapon.Range + best.Radius then
			bot.NextShot = bot.NextShot or 0
			if clock >= bot.NextShot then
				bot.NextShot = clock + weapon.Cooldown * 1.35 -- people are not perfect
				signalOf(remotes.Attack, "OnServerEvent"):Fire(player, positionOf(best.Root))
			end
		end
		return best, distance
	end
	return nil
end

local function groundAt(position)
	return raycast(nil, position + Vector3.new(0, 1, 0), Vector3.new(0, -12, 0))
end

local function slide(root, goal, speed, height, dt)
	local offset = (goal - positionOf(root)) * Vector3.new(1, 0, 1)
	local position = positionOf(root)
	if offset.Magnitude > 0.2 then
		position += offset.Unit * math.min(speed * dt, offset.Magnitude)
	end
	local hit = groundAt(position)
	if hit then
		position = Vector3.new(position.X, positionOf(hit).Y + height, position.Z)
	else
		position -= Vector3.new(0, 30 * dt, 0)
	end
	root.CFrame = CFrame.new(position)
end

local DT = 1 / 20
local stationNow = 1
local function step()
	clock += DT
	runTimers()
	for _, entry in moving do
		readSolid(entry)
	end
	floorNow = RunState.get("Floor")
	local puzzle = workspace.RunObjects:FindFirstChild("Puzzle")
	if puzzle ~= seen.Puzzle then
		seen = { Puzzle = puzzle }
	end
	if
		puzzle
		and puzzle:FindFirstChild("Pillar1")
		and not puzzle.Pillar1:FindFirstChildOfClass("ProximityPrompt").Enabled
	then
		watchSequence(puzzle)
	end
	local current = string.match(RunState.get("BeaconText") or "", "TECH ROOM (%d)")
	stationNow = if current then tonumber(current) else stationNow
	local standing = 0
	for _, bot in table.clone(bots) do
		bot.Station = stationNow
		if PlayerService.isAlive(bot.Player) and not bot.Options.Idle then
			standing += 1 -- the first one standing does the puzzles
		end
		local goal, act = think(bot, standing, DT)
		local root = PlayerService.root(bot.Player)
		if goal and root then
			local target, gap = fight(bot)
			local busy = RunState.get("TimerLabel") ~= ""
			if target and not target.Dead and busy and bot.Options.Weapon == "Baton" then
				goal, act = positionOf(target.Root), nil -- run to the robot
			end
			-- Step out of red circles most of the time.
			for index2 = #messages, math.max(1, #messages - 12), -1 do
				local message = messages[index2]
				if
					message.Name == "Fx"
					and message.Args[1] == "Circle"
					and clock - message.At < message.Args[2].Seconds
				then
					local circle = message.Args[2]
					if
						clock - message.At > 0.35
						and flatDistance(positionOf(circle), positionOf(root)) < circle.Radius + 1
					then
						local away = (positionOf(root) - positionOf(circle)) * Vector3.new(1, 0, 1)
						local out = if away.Magnitude > 0.1 then away.Unit else Vector3.new(0, 0, 1)
						local spot = positionOf(root) + out * 5
						if groundAt(spot) then
							goal, act = spot, nil
						end
					end
				end
			end
			local _ = gap
			-- Follow the path around the pool one point at a time; go straight inside the same area.
			local here, there = nearestRoute(positionOf(root), floorNow), nearestRoute(goal, floorNow)
			local nextPoint = goal
			if here ~= there then
				bot.Leg = if there > here then here + 1 else here - 1
				nextPoint = turned(ROUTE[bot.Leg], floorNow)
			end
			slide(root, nextPoint, bot.Player.Character:FindFirstChildOfClass("Humanoid").WalkSpeed, 3, DT)
			if act and flatDistance(positionOf(root), goal) < 5 then
				act()
			end
		end
		root = PlayerService.root(bot.Player) -- acting can end with a new body
		if root then
			local head = bot.Player.Character:FindFirstChild("Head")
			-- Swimming: people keep their head up as long as there is air under the ceiling.
			local level = WaterService.level()
			if level > positionOf(root).Y + 1 and PlayerService.isAlive(bot.Player) and not bot.Options.Sinks then
				root.CFrame += Vector3.new(0, level - 1 - positionOf(root).Y, 0)
			end
			head.CFrame = root.CFrame + Vector3.new(0, 1.5, 0)
		end
	end
	for _, model in workspace.RunObjects.Robots:GetChildren() do
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		local root = model.PrimaryPart
		local goal = extra(humanoid).Goal
		if not root.Anchored then
			slide(root, goal or positionOf(root), humanoid.WalkSpeed, humanoid.HipHeight + root.Size.Y / 2, DT)
		end
	end
	signalOf(game:GetService("RunService"), "Heartbeat"):Fire(DT)
end

---------------------------------------------------------------- scenarios

local function check(condition, text)
	if not condition then
		for _, line in log do
			print(line)
		end
		error("FAILED: " .. text, 0)
	end
end

local lastPhase
local function runUntil(limit, stop, each)
	local ending = clock + limit
	while clock < ending do
		step()
		local phase = `{RunState.get("Phase")} floor {RunState.get("Floor")}`
		if phase ~= lastPhase then
			lastPhase = phase
			note(string.format("%-22s water %.1f  robots %d", phase, WaterService.level(), EnemyService.count()))
		end
		if each then
			each()
		end
		if stop() then
			return true
		end
	end
	return false
end

local function fresh()
	for _, bot in table.clone(bots) do
		removeBot(bot)
	end
	table.clear(messages)
	log = { Start = clock }
	lastPhase = nil
	RunDirector.devReset()
	runUntil(1, function()
		return false
	end)
end

local function lowest()
	local value = 100
	for _, bot in bots do
		local character = bot.Player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			value = math.min(value, humanoid.Health)
		end
	end
	return value
end

local RUN_LIMIT = 2400
local scenarios = {}

local function fullRun(names, weapon, god)
	fresh()
	for index, name in names do
		local bot = addBot(name, 100 + index, { Weapon = weapon[index] })
		if god then
			bot.Player:SetAttribute("God", true)
		end
	end
	local downs, worst = 0, 100
	local before = {}
	local arrived = {}
	local done = runUntil(RUN_LIMIT, function()
		local phase = RunState.get("Phase")
		return phase == "Victory" or phase == "Defeat"
	end, function()
		worst = math.min(worst, lowest())
		local floor = RunState.get("Floor")
		arrived[floor] = arrived[floor] or clock
		for _, bot in bots do
			local state = PlayerService.state(bot.Player)
			if state ~= before[bot] and state ~= "Alive" and before[bot] == "Alive" then
				downs += 1
			end
			before[bot] = state
		end
		check(EnemyService.count() <= 16, "too many robots at once")
	end)
	if not done then
		for _, bot in bots do
			local root = PlayerService.root(bot.Player)
			note(
				`{bot.Player.Name} {PlayerService.state(bot.Player)} at {if root then positionOf(root) else "-"} weapon {bot.Player:GetAttribute(
					"Weapon"
				)}`
			)
		end
	end
	check(done, `run did not end (phase {RunState.get("Phase")}, objective {RunState.get("Objective")})`)
	return {
		Result = RunState.get("Phase"),
		Floor = RunState.get("Floor"),
		Seconds = clock - log.Start,
		Downs = downs,
		Worst = worst,
		Arrived = arrived,
	}
end

function scenarios.solo()
	local result = fullRun({ "Solo" }, { "Blaster" }, true)
	check(result.Result == "Victory", "one player who cannot be hurt must be able to finish")
	check(math.abs(waterHeight - WaterService.level()) < 0.2, "drawn water and real water height differ")
	local data = saves.Player_101
	check(data.Stats.Runs == 1 and data.Stats.Wins == 1 and data.Stats.BestFloor == 3, "stats were not saved")
	check(data.Stats.Bosses >= 1 and data.Rare == 1, "section boss reward missing")
	check(data.Weapon == "Blaster", "weapon choice was not saved")
	check(
		runUntil(20, function()
			return RunState.get("Phase") == "Lobby"
		end),
		"no return to the ground floor after a win"
	)
	check(math.abs(WaterService.level() + 2.5) < 0.01, "water was not reset")
	return string.format("finished in %.1f minutes", result.Seconds / 60)
end

function scenarios.balance()
	-- Not pass or fail: how do average bots do without protection?
	local lines = {}
	for _, team in
		{
			{ { "A" }, { "Baton" } },
			{ { "A" }, { "Blaster" } },
			{ { "A", "B" }, { "Baton", "Blaster" } },
			{ { "A", "B", "C", "D" }, { "Baton", "Blaster", "Baton", "Blaster" } },
		}
	do
		local wins, floors, minutes, downs = 0, 0, 0, 0
		local rounds = 2
		for _ = 1, rounds do
			local result = fullRun(team[1], team[2], false)
			wins += if result.Result == "Victory" then 1 else 0
			floors += result.Floor
			minutes += result.Seconds / 60
			downs += result.Downs
		end
		table.insert(
			lines,
			string.format(
				"\n    %d player(s) %-28s wins %d/%d, average floor %.1f, %.1f min, %.1f downs",
				#team[1],
				table.concat(team[2], "+"),
				wins,
				rounds,
				floors / rounds,
				minutes / rounds,
				downs / rounds
			)
		)
	end
	return table.concat(lines)
end

function scenarios.revive()
	fresh()
	local a = addBot("Ann", 1, { Weapon = "Blaster" })
	local b = addBot("Ben", 2, { Weapon = "Baton" })
	b.Player:SetAttribute("God", true)
	check(
		runUntil(60, function()
			return RunState.get("Phase") == "Stations"
		end),
		"run did not start"
	)
	PlayerService.damage(a.Player, 999)
	check(PlayerService.state(a.Player) == "Downed", "a hit player must go down")
	check(
		runUntil(29, function()
			return PlayerService.state(a.Player) == "Alive"
		end),
		"teammate could not revive"
	)
	PlayerService.damage(a.Player, 999)
	b.Options.Idle = true
	check(
		runUntil(40, function()
			return PlayerService.state(a.Player) == "Out"
		end),
		"bleeding out does not work"
	)
	b.Options.Idle = false
	check(
		runUntil(500, function()
			return RunState.get("Floor") == 2 and PlayerService.state(a.Player) == "Alive"
		end),
		"the fallen player did not return on the next floor"
	)
	return "down, revive, bleed out, back on the next floor"
end

function scenarios.drown()
	fresh()
	addBot("Idle", 3, { Weapon = "Blaster" })
	local bot = bots[1]
	check(
		runUntil(60, function()
			return RunState.get("Phase") == "Stations"
		end),
		"run did not start"
	)
	bot.Options.Idle = true
	bot.Options.Sinks = true
	WaterService.riseTo(192 + 186, 5)
	check(RunState.get("WaterWet") == false, "expensive water is drawn although nobody can reach it")
	local tookAir, wet = false, false
	check(
		runUntil(120, function()
			tookAir = tookAir or (bot.Player:GetAttribute("Oxygen") or 1) < 0.5
			wet = wet or RunState.get("WaterWet") == true
			return RunState.get("Phase") == "Defeat"
		end),
		"drowning does not end the run"
	)
	check(tookAir, "oxygen never went down")
	check(wet, "a sinking player has no water to swim in")
	check(
		runUntil(20, function()
			return RunState.get("Phase") == "Lobby" and PlayerService.isAlive(bot.Player)
		end),
		"no fresh start after losing"
	)
	return "air runs out, backup used, run lost, back in the lobby"
end

function scenarios.leaving()
	fresh()
	local a = addBot("Carrier", 5, { Weapon = "Blaster" })
	local b = addBot("Stays", 6, { Weapon = "Blaster" })
	a.Player:SetAttribute("God", true)
	b.Player:SetAttribute("God", true)
	check(
		runUntil(200, function()
			return (a.Player:GetAttribute("Fuses") or 0) >= 1
		end),
		"nobody picked up a fuse"
	)
	removeBot(a)
	step()
	local dropped = false
	for _, object in workspace.RunObjects:GetChildren() do
		if object.Name == "Fuse" and object:GetAttribute("FuseInWorld") then
			dropped = true
			check(math.abs(positionOf(object).Y - 194.5) < 2, "the dropped fuse is not on the floor")
		end
	end
	check(dropped, "the fuse vanished with the player who left")
	local late = addBot("Late", 7, { Weapon = "Blaster" })
	late.Player:SetAttribute("God", true)
	check(
		runUntil(900, function()
			return RunState.get("Floor") == 2
		end),
		"the team could not continue after somebody left"
	)
	check(PlayerService.isAlive(late.Player), "the late joiner is not playing")
	return "fuse dropped safely, late joiner joined, run went on"
end

function scenarios.misuse()
	fresh()
	local bot = addBot("Cheater", 8, { Weapon = "Blaster", Idle = true })
	runUntil(1, function()
		return false
	end)
	local attack = signalOf(remotes.Attack, "OnServerEvent")
	for _, value in { "text", 5, true, {}, Vector3.new(0 / 0, 0, 0), Vector3.new(1e9, 0, 0) } do
		attack:Fire(bot.Player, value)
	end
	attack:Fire(bot.Player, nil)
	RunDirector.devGoToFloor(1)
	runUntil(4, function()
		return false
	end)
	-- Take and insert from far away.
	local panel = marker(1, "LiftPanel"):FindFirstChildOfClass("ProximityPrompt")
	signalOf(panel, "Triggered"):Fire(bot.Player)
	check(RunState.get("FusesInserted") == 0, "fuses can be inserted from far away")
	local robot = EnemyService.spawn("Trimmer", positionOf(marker(1, "EnemySpawn3")))
	local health = robot.Health
	for _ = 1, 50 do
		attack:Fire(bot.Player, positionOf(robot.Root))
	end
	check(health - robot.Health <= 11, "attack cooldown can be skipped")
	return "bad remote arguments, far prompts and attack spam are refused"
end

-- Strong attacks and the dash: what counts, what is refused.
function scenarios.moves()
	fresh()
	local bot = addBot("Mover", 9, { Weapon = "Baton", Idle = true })
	bot.Player:SetAttribute("God", true)
	runUntil(1, function()
		return false
	end)
	local heavy = signalOf(remotes.Heavy, "OnServerEvent")
	local attack = signalOf(remotes.Attack, "OnServerEvent")
	local dash = signalOf(remotes.Dash, "OnServerEvent")
	local function wait(seconds)
		runUntil(seconds, function()
			return false
		end)
	end
	local function seenFx(kind)
		local count = 0
		for _, message in messages do
			if message.Args[1] == kind then
				count += 1
			end
		end
		return count
	end
	local function equip(id)
		signalOf(marker(0, "Kiosk" .. id):FindFirstChildOfClass("ProximityPrompt"), "Triggered"):Fire(bot.Player)
	end
	-- A robot that stands still, right in front of the player.
	local function target(away)
		local root = PlayerService.root(bot.Player)
		local robot = EnemyService.spawn("Mower", positionOf(root) + Vector3.new(away, 0, 0)) -- into the hall
		robot.NextThink = math.huge
		robot.Root.Anchored = true
		return robot
	end
	RunDirector.devGoToFloor(1)
	wait(4)

	-- Baton: hits after the wind-up, once, and blocks normal attacks meanwhile
	local blow = WeaponConfig.Weapons.Baton.Heavy
	local robot = target(5)
	local full = robot.Health
	local point = positionOf(robot.Root)
	for _, value in { "text", 5, {}, Vector3.new(0 / 0, 0, 0), Vector3.new(1e9, 0, 0) } do
		heavy:Fire(bot.Player, "Start", value)
		heavy:Fire(bot.Player, value, point)
	end
	heavy:Fire(bot.Player, "Start", nil)
	wait(1)
	check(robot.Health == full, "nonsense starts a strong attack")
	for _ = 1, 20 do
		heavy:Fire(bot.Player, "Start", point)
		attack:Fire(bot.Player, point)
	end
	check(robot.Health == full, "the strong swing hits without a wind-up")
	wait(blow.WindUp + 0.2)
	check(full - robot.Health == blow.Damage, `strong swing did {full - robot.Health} instead of {blow.Damage}`)
	heavy:Fire(bot.Player, "Start", point)
	wait(blow.WindUp + 0.2)
	check(full - robot.Health == blow.Damage, "strong swing cooldown can be skipped")
	EnemyService.remove(robot)

	-- Blaster: only a full charge shoots, it goes through a row of robots and costs ammo
	bot.Player:SetAttribute("God", true)
	RunDirector.devReset()
	wait(1)
	local root = PlayerService.root(bot.Player)
	root.CFrame = CFrame.new(positionOf(marker(0, "KioskBlaster")) + Vector3.new(0, 0, 4))
	equip("Blaster")
	check(bot.Player:GetAttribute("Weapon") == "Blaster", "could not pick the blaster")
	RunDirector.devGoToFloor(1)
	wait(4)
	local shot = WeaponConfig.Weapons.Blaster.Heavy
	local first, second = target(10), target(20)
	full = first.Health
	point = positionOf(first.Root)
	heavy:Fire(bot.Player, "Release", point)
	heavy:Fire(bot.Player, "Start", nil)
	check(bot.Player:GetAttribute("Charging") ~= nil, "charging is not shown to the others")
	attack:Fire(bot.Player, point)
	wait(0.3)
	heavy:Fire(bot.Player, "Release", point)
	check(first.Health == full, "a shot that was not loaded does damage")
	check(bot.Player:GetAttribute("Charging") == nil, "charging does not end")
	check(bot.Player:GetAttribute("Ammo") == 16, "a cancelled charge costs ammo")
	heavy:Fire(bot.Player, "Start", nil)
	wait(shot.WindUp + 0.05)
	heavy:Fire(bot.Player, "Release", point)
	heavy:Fire(bot.Player, "Release", point)
	check(full - first.Health == shot.Damage, `loaded shot did {full - first.Health} instead of {shot.Damage}`)
	check(full - second.Health == shot.Damage, "the loaded shot does not go through robots")
	check(bot.Player:GetAttribute("Ammo") == 16 - shot.Ammo, "the loaded shot costs the wrong ammo")
	heavy:Fire(bot.Player, "Start", nil)
	check(bot.Player:GetAttribute("Charging") == nil, "loaded shot cooldown can be skipped")

	-- Going down ends a charge
	wait(shot.Cooldown)
	heavy:Fire(bot.Player, "Start", nil)
	bot.Player:SetAttribute("God", nil)
	PlayerService.damage(bot.Player, 999)
	check(bot.Player:GetAttribute("Charging") == nil, "a player who is down keeps charging")
	dash:Fire(bot.Player)
	check(seenFx("Dash") == 0, "a player who is down can dash")

	runUntil(8, function()
		return PlayerService.isAlive(bot.Player)
	end)
	for _ = 1, 10 do
		dash:Fire(bot.Player)
	end
	check(seenFx("Dash") == 1, "dash cooldown can be skipped")
	return "strong swing, loaded shot and dash: damage, wind-up, ammo and cooldowns hold"
end

local wanted = process.args[1]
local failed = false
for _, name in { "solo", "revive", "drown", "leaving", "misuse", "moves", "balance" } do
	if not wanted or wanted == name then
		local before = os.clock()
		local ok, result = xpcall(scenarios[name], function(message)
			return if tostring(message):find("FAILED") then message else debug.traceback(tostring(message))
		end)
		print(
			string.format(
				"%s %-8s %s  (%.0fs)",
				if ok then "PASS" else "FAIL",
				name,
				tostring(result),
				os.clock() - before
			)
		)
		if wanted then
			for _, line in log do
				print(line)
			end
		end
		failed = failed or not ok
	end
end
print(`rays {rays}, water redraws {waterWrites}`)
process.exit(if failed then 1 else 0)
