--!strict
-- Every robot that can be hit (bosses too), the brains of the small ones, and the waves.

local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EnemyConfig = require(Shared.Config.EnemyConfig)
local GameConfig = require(Shared.Config.GameConfig)
local Net = require(Shared.Net)
local WavePlanner = require(Shared.Util.WavePlanner)
local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)
local MapService = require(script.Parent.MapService)
local Mover = require(script.Parent.Mover)
local PlayerService = require(script.Parent.PlayerService)
local ProjectileService = require(script.Parent.ProjectileService)
local RobotBody = require(script.Parent.RobotBody)
local WaterService = require(script.Parent.WaterService)

local EnemyService = {}

export type Robot = {
	Kind: string,
	Model: Model,
	Humanoid: Humanoid,
	Root: BasePart,
	Mover: Mover.Mover,
	Health: number,
	MaxHealth: number,
	Radius: number,
	Color: Color3,
	Boss: boolean,
	Awake: boolean,
	Dead: boolean,
	OnDamaged: ((number) -> ())?,
	OnDeath: (() -> ())?,
	-- small robots only
	Config: EnemyConfig.Enemy?,
	NextThink: number,
	NextAttack: number,
	StrikeAt: number?,
	Target: Player?,
}

local THINK_SECONDS = 0.13
local SAME_FLOOR = 24 -- height difference that still counts as the same floor

local robots: { Robot } = {}
local queue: { { Kind: string, At: number } } = {}
-- Robots that keep coming until stopWaves(): waves while a machine fills, single robots on the way.
type Stream = { Points: number, Every: number, MaxAlive: number, NextAt: number }
local stream: Stream? = nil
local folder: Folder
local worldParams = RaycastParams.new() -- walls and floors only
local random = Random.new()
local currentFloor = 0
local currentArea = 1 -- the station the team is at, 4 = lift. See startStation in RunDirector

function EnemyService.worldParams(): RaycastParams
	return worldParams
end

-- Characters come and go, so the ignore list is refreshed often.
local function refreshParams()
	local ignore: { Instance } = { folder }
	for _, player in PlayerService.joined() do
		local root = PlayerService.root(player)
		if root and root.Parent then
			table.insert(ignore, root.Parent)
		end
	end
	worldParams.FilterDescendantsInstances = ignore
end

function EnemyService.start(runFolder: Folder)
	folder = Instance.new("Folder")
	folder.Name = "Robots"
	folder.Parent = runFolder
	worldParams.FilterType = Enum.RaycastFilterType.Exclude
	worldParams.RespectCanCollide = true
	worldParams.IgnoreWater = true
	refreshParams()
	if not PhysicsService:IsCollisionGroupRegistered("Robots") then
		PhysicsService:RegisterCollisionGroup("Robots")
	end
	PhysicsService:CollisionGroupSetCollidable("Robots", "Robots", false)
	ProjectileService.start(worldParams)
end

function EnemyService.setFloor(floor: number)
	currentFloor = floor
	currentArea = 1
end

-- Robots arrive around the current station or the one before it.
function EnemyService.setArea(area: number)
	currentArea = area
end

function EnemyService.add(kind: string, look: RobotBody.Look, health: number, position: Vector3, boss: boolean): Robot
	local model, humanoid, root = RobotBody.create(kind, look, boss)
	model:SetAttribute("Health", health)
	model:SetAttribute("MaxHealth", health)
	model:SetAttribute("DisplayName", look.DisplayName)
	model:SetAttribute("Boss", boss)
	model:PivotTo(CFrame.new(position + Vector3.new(0, RobotBody.standHeight(look.Size), 0)))
	root.Anchored = boss -- a sleeping boss does not move
	model.Parent = folder
	if not boss then
		root:SetNetworkOwner(nil)
	end
	model:AddTag("Robot")
	local robot: Robot = {
		Kind = kind,
		Model = model,
		Humanoid = humanoid,
		Root = root,
		Mover = Mover.new(humanoid, root, worldParams),
		Health = health,
		MaxHealth = health,
		Radius = math.max(look.Size.X, look.Size.Z) / 2,
		Color = look.Color,
		Boss = boss,
		Awake = not boss,
		Dead = false,
		OnDamaged = nil,
		OnDeath = nil,
		Config = nil,
		NextThink = os.clock() + random:NextNumber() * THINK_SECONDS,
		NextAttack = 0,
		StrikeAt = nil,
		Target = nil,
	}
	table.insert(robots, robot)
	return robot
end

function EnemyService.spawn(kind: string, position: Vector3): Robot
	local config = EnemyConfig.Enemies[kind]
	local robot = EnemyService.add(kind, config, config.Health, position, false)
	robot.Config = config
	Net.FastFx:FireAllClients("Spawn", { Position = position })
	return robot
end

-- "Sleep", "Calm" or "Attack". Clients show it with eyes, arms and a red outline (RobotController).
function EnemyService.setMood(robot: Robot, mood: string)
	robot.Model:SetAttribute("Mood", mood)
end

function EnemyService.remove(robot: Robot)
	if robot.Dead then
		return
	end
	robot.Dead = true
	local index = table.find(robots, robot)
	if index then
		table.remove(robots, index)
	end
	robot.Model:Destroy()
end

-- Robots a player can hit right now.
function EnemyService.targets(): { Robot }
	local list: { Robot } = {}
	for _, robot in robots do
		if robot.Awake and not robot.Dead then
			table.insert(list, robot)
		end
	end
	return list
end

function EnemyService.count(kind: string?): number
	local count = 0
	for _, robot in robots do
		if not robot.Boss and (kind == nil or robot.Kind == kind) then
			count += 1
		end
	end
	return count
end

function EnemyService.damage(robot: Robot, amount: number, attacker: Player?, push: Vector3?)
	if robot.Dead or not robot.Awake or amount <= 0 then
		return
	end
	robot.Health = math.max(0, robot.Health - amount)
	robot.Model:SetAttribute("Health", robot.Health)
	Net.FastFx:FireAllClients("Hit", { Position = robot.Root.Position, Amount = amount })
	if push and not robot.Boss then
		robot.Root:ApplyImpulse(push * robot.Root:GetMass()) -- all other parts are massless
	end
	if robot.OnDamaged then
		robot.OnDamaged(robot.Health)
	end
	if robot.Health <= 0 then
		Net.FastFx:FireAllClients("Break", { Position = robot.Root.Position, Color = robot.Color })
		if attacker then
			DataService.addStat(attacker, "Kills", 1)
		end
		if robot.Config then
			EconomyService.addTeam(robot.Config.Scrap)
		end
		local onDeath = robot.OnDeath
		EnemyService.remove(robot)
		if onDeath then
			onDeath()
		end
	end
end

-- The closest standing player on the same floor.
function EnemyService.closestPlayer(position: Vector3): (Player?, BasePart?, number)
	local best: Player? = nil
	local bestRoot: BasePart? = nil
	local bestDistance = math.huge
	for _, player in PlayerService.alive() do
		local root = PlayerService.root(player)
		if root and math.abs(root.Position.Y - position.Y) < SAME_FLOOR then
			local distance = (root.Position - position).Magnitude
			if distance < bestDistance then
				best, bestRoot, bestDistance = player, root, distance
			end
		end
	end
	return best, bestRoot, bestDistance
end

function EnemyService.face(robot: Robot, point: Vector3)
	local position = robot.Root.Position
	local flat = Vector3.new(point.X, position.Y, point.Z)
	if (flat - position).Magnitude > 0.5 then
		robot.Root.CFrame = CFrame.lookAt(position, flat)
	end
end

local function canSee(robot: Robot, target: Vector3): boolean
	return workspace:Raycast(robot.Root.Position, target - robot.Root.Position, worldParams) == nil
end

local function strike(robot: Robot, config: EnemyConfig.Enemy)
	robot.StrikeAt = nil
	robot.NextAttack = os.clock() + config.Cooldown
	EnemyService.setMood(robot, "Calm")
	local target = robot.Target
	local root = target and PlayerService.root(target)
	if not target or not root or not PlayerService.isAlive(target) then
		return
	end
	if config.ProjectileSpeed then
		local origin = robot.Root.Position + Vector3.new(0, robot.Root.Size.Y * 0.3, 0)
		ProjectileService.fire(origin, root.Position - origin, config.ProjectileSpeed, config.Damage)
	elseif (root.Position - robot.Root.Position).Magnitude <= config.Range + robot.Radius + 1.5 then
		PlayerService.damage(target, config.Damage)
	end
end

local function think(robot: Robot, config: EnemyConfig.Enemy, now: number)
	local position = robot.Root.Position
	-- Fell into the pool, or the water is over its head: short circuit.
	if
		position.Y < MapService.surfaceY(currentFloor) - 6
		or WaterService.isUnder(position + Vector3.new(0, config.Size.Y / 2, 0))
	then
		Net.FastFx:FireAllClients("Break", { Position = position, Color = robot.Color })
		EnemyService.remove(robot)
		return
	end
	if robot.StrikeAt then
		if now >= robot.StrikeAt then
			strike(robot, config)
		end
		return
	end
	local target, root, distance = EnemyService.closestPlayer(position)
	robot.Target = target
	if not target or not root then
		robot.Mover:stop()
		return
	end
	local reach = config.Range + robot.Radius
	if distance <= reach and canSee(robot, root.Position) then
		local keep = config.KeepDistance
		if keep and distance < keep then
			local away = (position - root.Position) * Vector3.new(1, 0, 1)
			if away.Magnitude > 0.1 then
				robot.Mover:goTo(position + away.Unit * 8, now)
			end
		else
			robot.Mover:stop()
		end
		if now >= robot.NextAttack then
			robot.StrikeAt = now + config.WindUp
			EnemyService.setMood(robot, "Attack")
			EnemyService.face(robot, root.Position)
		end
	else
		robot.Mover:goTo(root.Position, now)
	end
end

-- Queues a wave that arrives in groups.
local function queueWave(budget: number)
	local mix = EnemyConfig.FloorMix[currentFloor] or EnemyConfig.FloorMix[#EnemyConfig.FloorMix]
	local list = WavePlanner.plan(budget, mix, EnemyConfig.Enemies, random)
	local groups = WavePlanner.split(list, math.ceil(#list / 3))
	for index, group in groups do
		for _, kind in group do
			table.insert(queue, { Kind = kind, At = os.clock() + (index - 1) * EnemyConfig.SpawnGroupSeconds })
		end
	end
end

-- Waves without a break until stopWaves(). The next one only comes when there is room for it.
function EnemyService.startWaves(points: number, players: number)
	table.clear(queue)
	stream = {
		Points = WavePlanner.scaledBudget(points, players, GameConfig.CoopScaling.WaveBudget),
		Every = EnemyConfig.WaveEverySeconds,
		MaxAlive = EnemyConfig.MaxAlive,
		NextAt = os.clock(),
	}
end

-- One robot now and then, never many at once, until stopWaves().
function EnemyService.startTrickle(players: number)
	local trickle = EnemyConfig.Trickle
	table.clear(queue)
	stream = {
		Points = trickle.Points,
		Every = trickle.EverySeconds,
		MaxAlive = trickle.MaxAlive + (players - 1) * trickle.MorePerPlayer,
		NextAt = os.clock() + trickle.EverySeconds,
	}
end

-- Nobody new comes. Robots that are here stay.
function EnemyService.stopWaves()
	stream = nil
	table.clear(queue)
end

local function spawnPoint(): Vector3?
	local points: { BasePart } = {}
	for _, marker in MapService.markers(currentFloor, "EnemySpawn") do
		local area = marker:GetAttribute("Area")
		if area == currentArea or area == currentArea - 1 then
			table.insert(points, marker)
		end
	end
	if #points == 0 then
		return nil
	end
	-- Not right next to a player, and not so far away that the wave never arrives.
	local good: { BasePart } = {}
	local nearest, nearestDistance = points[1], math.huge
	for _, point in points do
		local _, _, distance = EnemyService.closestPlayer(point.Position)
		if distance > 35 and distance < 150 then
			table.insert(good, point)
		end
		if distance > 35 and distance < nearestDistance then
			nearest, nearestDistance = point, distance
		end
	end
	return (if #good > 0 then good[random:NextInteger(1, #good)] else nearest).Position
end

function EnemyService.step(_deltaTime: number)
	local now = os.clock()
	refreshParams()
	local coming = stream
	if coming and now >= coming.NextAt then
		if EnemyService.count() + #queue < coming.MaxAlive then
			coming.NextAt = now + coming.Every
			queueWave(coming.Points)
		else
			coming.NextAt = now + 1 -- full: look again soon
		end
	end
	for index = #queue, 1, -1 do
		if now >= queue[index].At and EnemyService.count() < EnemyConfig.MaxAlive then
			local entry = table.remove(queue, index) :: any
			local point = spawnPoint()
			if point then
				local spread = Vector3.new(random:NextNumber(-2, 2), 0, random:NextNumber(-2, 2))
				EnemyService.spawn(entry.Kind, point + spread)
			end
		end
	end
	for _, robot in table.clone(robots) do
		local config = robot.Config
		if config and not robot.Dead and now >= robot.NextThink then
			robot.NextThink = now + THINK_SECONDS
			think(robot, config, now)
		end
	end
end

function EnemyService.clear()
	EnemyService.stopWaves()
	for _, robot in table.clone(robots) do
		EnemyService.remove(robot)
	end
	ProjectileService.clear()
end

return EnemyService
