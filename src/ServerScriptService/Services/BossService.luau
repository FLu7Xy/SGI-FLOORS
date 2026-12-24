--!strict
-- One boss per floor. It sleeps by the lift, wakes when the lift powers up and uses warned attacks:
-- every attack first shows a red area (client effect) and hits only after the warning time.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BossConfig = require(Shared.Config.BossConfig)
local GameConfig = require(Shared.Config.GameConfig)
local Net = require(Shared.Net)
local RunState = require(Shared.RunState)
local EnemyService = require(script.Parent.EnemyService)
local MapService = require(script.Parent.MapService)
local Mover = require(script.Parent.Mover)
local PlayerService = require(script.Parent.PlayerService)
local ProjectileService = require(script.Parent.ProjectileService)
local SGIService = require(script.Parent.SGIService)

local BossService = {}

type Fight = {
	Robot: EnemyService.Robot,
	Config: BossConfig.Boss,
	SurfaceY: number,
	NextAbility: number,
	LastAbility: string?,
	NextContact: number,
	ResolveAt: number?,
	Resolve: (() -> ())?,
	DashUntil: number?,
	DashHit: { [Player]: boolean },
	Enraged: boolean,
}

local abilities = BossConfig.Abilities
local fight: Fight? = nil
local defeatedListener: (BossConfig.Boss) -> () = function(_boss) end
local random = Random.new()

-- Bosses are tall, so every distance to a player is measured flat on the floor.
local function flatDistance(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function onFloor(current: Fight, position: Vector3): Vector3
	return Vector3.new(position.X, current.SurfaceY + 0.1, position.Z)
end

local function hurtCircle(center: Vector3, radius: number, damage: number)
	for _, player in PlayerService.alive() do
		local root = PlayerService.root(player)
		if root then
			local offset = root.Position - center
			if Vector3.new(offset.X, 0, offset.Z).Magnitude <= radius and math.abs(offset.Y) < 10 then
				PlayerService.damage(player, damage)
			end
		end
	end
end

local function warnCircle(center: Vector3, radius: number, seconds: number)
	Net.Fx:FireAllClients("Circle", { Position = center, Radius = radius, Seconds = seconds })
end

-- Each cast returns its warning time and what happens afterwards, or nil when it makes no sense right now.
local casts: { [string]: (Fight, BasePart) -> (number?, (() -> ())?) } = {}

function casts.Slam(current: Fight, target: BasePart): (number?, (() -> ())?)
	local data = abilities.Slam
	local center = onFloor(current, current.Robot.Root.Position)
	if flatDistance(target.Position, current.Robot.Root.Position) > data.Radius + 4 then
		return nil, nil
	end
	warnCircle(center, data.Radius, data.Warning)
	return data.Warning, function()
		hurtCircle(center, data.Radius, data.Damage)
	end
end

function casts.Roots(current: Fight, _target: BasePart): (number?, (() -> ())?)
	local data = abilities.Roots
	local centers: { Vector3 } = {}
	for _, player in PlayerService.alive() do
		local root = PlayerService.root(player)
		if root then
			local center = onFloor(current, root.Position)
			table.insert(centers, center)
			warnCircle(center, data.Radius, data.Warning)
		end
	end
	return data.Warning,
		function()
			for _, center in centers do
				hurtCircle(center, data.Radius, data.Damage)
			end
		end
end

function casts.Charge(current: Fight, target: BasePart): (number?, (() -> ())?)
	local data = abilities.Charge
	local robot = current.Robot
	local from = robot.Root.Position
	local flat = Vector3.new(target.Position.X - from.X, 0, target.Position.Z - from.Z)
	if flat.Magnitude < 6 then
		return nil, nil
	end
	-- Never through a wall or into the pool.
	local mover = robot.Mover
	local clear =
		Mover.clearDistance(from, from + flat.Unit * data.Length, EnemyService.worldParams(), mover.Stand, robot.Radius)
	local length = clear - robot.Radius
	if length < 10 then
		return nil, nil
	end
	local goal = from + flat.Unit * length
	EnemyService.face(robot, goal)
	Net.Fx:FireAllClients("Line", {
		From = onFloor(current, from),
		To = onFloor(current, goal),
		Width = data.Width,
		Seconds = data.Warning,
	})
	return data.Warning,
		function()
			table.clear(current.DashHit)
			current.DashUntil = os.clock() + length / data.Speed + 0.35
			robot.Humanoid.WalkSpeed = data.Speed
			robot.Humanoid:MoveTo(goal)
		end
end

function casts.Spray(current: Fight, target: BasePart): (number?, (() -> ())?)
	local data = abilities.Spray
	local robot = current.Robot
	EnemyService.face(robot, target.Position)
	Net.Fx:FireAllClients("Charge", { Position = robot.Root.Position, Seconds = data.Warning })
	return data.Warning,
		function()
			-- Chest height of a player, however tall the boss is.
			local origin = onFloor(current, robot.Root.Position) + Vector3.new(0, 3, 0)
			local aim = if target.Parent then target.Position else origin + robot.Root.CFrame.LookVector * 10
			local forward = Vector3.new(aim.X - origin.X, 0, aim.Z - origin.Z)
			if forward.Magnitude < 0.1 then
				return
			end
			for shot = 1, data.Shots do
				local angle = math.rad(data.Arc) * ((shot - 1) / (data.Shots - 1) - 0.5)
				ProjectileService.fire(
					origin,
					CFrame.Angles(0, angle, 0):VectorToWorldSpace(forward),
					data.Speed,
					data.Damage
				)
			end
		end
end

function casts.Summon(current: Fight, _target: BasePart): (number?, (() -> ())?)
	local data = abilities.Summon
	if EnemyService.count(data.Kind) >= data.MaxAlive then
		return nil, nil
	end
	local robot = current.Robot
	Net.Fx:FireAllClients("Charge", { Position = robot.Root.Position, Seconds = data.Warning })
	return data.Warning,
		function()
			for index = 1, data.Count do
				local side = if index % 2 == 0 then 1 else -1
				local spot = robot.Root.CFrame * CFrame.new(side * (robot.Radius + 4), 0, 0)
				local clear = Mover.clearDistance(
					robot.Root.Position,
					spot.Position,
					EnemyService.worldParams(),
					robot.Mover.Stand,
					0
				)
				local place = if clear >= robot.Radius + 2 then spot.Position else robot.Root.Position
				EnemyService.spawn(data.Kind, onFloor(current, place))
			end
		end
end

-- Puts the floor's boss to sleep next to the lift.
function BossService.place(floor: number, bossId: string, players: number)
	BossService.clear()
	local config = BossConfig.Bosses[bossId]
	local health = math.floor(config.Health * (1 + math.max(0, players - 1) * GameConfig.CoopScaling.BossHealth))
	local marker = MapService.marker(floor, "BossSpawn")
	local surfaceY = MapService.surfaceY(floor)
	local spot = Vector3.new(marker.Position.X, surfaceY, marker.Position.Z)
	local robot = EnemyService.add(bossId, config, health, spot, true)
	EnemyService.face(robot, robot.Root.Position + marker.CFrame.LookVector * 10)
	EnemyService.setMood(robot, "Sleep")
	local current: Fight = {
		Robot = robot,
		Config = config,
		SurfaceY = surfaceY,
		NextAbility = 0,
		LastAbility = nil,
		NextContact = 0,
		ResolveAt = nil,
		Resolve = nil,
		DashUntil = nil,
		DashHit = {},
		Enraged = false,
	}
	fight = current
	robot.OnDamaged = function(left: number)
		RunState.set("BossHealth", left)
		if config.EnrageAt and not current.Enraged and left > 0 and left <= health * config.EnrageAt then
			current.Enraged = true
			SGIService.say("Enrage")
		end
	end
	robot.OnDeath = function()
		if fight == current then
			fight = nil
		end
		RunState.set("BossName", "")
		defeatedListener(config)
	end
end

function BossService.wake()
	local current = fight
	if not current or current.Robot.Awake then
		return
	end
	local robot = current.Robot
	robot.Awake = true
	EnemyService.setMood(robot, "Calm")
	robot.Root.Anchored = false
	robot.Root:SetNetworkOwner(nil)
	robot.Model:SetAttribute("Awake", true)
	current.NextAbility = os.clock() + 3
	RunState.set("BossName", current.Config.DisplayName)
	RunState.set("BossMaxHealth", robot.MaxHealth)
	RunState.set("BossHealth", robot.Health)
	Net.Fx:FireAllClients("Wake", { Position = robot.Root.Position })
end

function BossService.isAlive(): boolean
	return fight ~= nil
end

local function startCast(current: Fight, target: BasePart, now: number)
	local names = table.clone(current.Config.Abilities)
	for _ = 1, #names do
		local name = table.remove(names, random:NextInteger(1, #names)) :: string
		if name ~= current.LastAbility or #names == 0 then
			local warning, resolve = casts[name](current, target)
			if warning and resolve then
				current.LastAbility = name
				current.ResolveAt = now + warning
				current.Resolve = resolve
				current.Robot.Mover:stop()
				EnemyService.setMood(current.Robot, "Attack")
				return
			end
		end
	end
	current.NextAbility = now + 0.8 -- nothing fits right now, walk closer first
end

function BossService.step(_deltaTime: number)
	local current = fight
	if not current or not current.Robot.Awake then
		return
	end
	local robot = current.Robot
	local now = os.clock()
	local position = robot.Root.Position

	-- Safety: a boss pushed off the floor comes back to its post.
	if position.Y < current.SurfaceY - 5 then
		robot.Model:PivotTo(
			MapService.marker(RunState.number("Floor"), "BossSpawn").CFrame + Vector3.new(0, robot.Root.Size.Y / 2, 0)
		)
		return
	end

	if current.DashUntil then
		for _, player in PlayerService.alive() do
			local root = PlayerService.root(player)
			if root and not current.DashHit[player] then
				if flatDistance(root.Position, position) < robot.Radius + abilities.Charge.Reach then
					current.DashHit[player] = true
					PlayerService.damage(player, abilities.Charge.Damage)
				end
			end
		end
		if now >= current.DashUntil then
			current.DashUntil = nil
			robot.Humanoid.WalkSpeed = current.Config.Speed
			robot.Mover:stop()
		end
		return
	end

	if current.ResolveAt then
		if now >= current.ResolveAt then
			local resolve = current.Resolve
			current.ResolveAt, current.Resolve = nil, nil
			EnemyService.setMood(robot, "Calm")
			local rate = if current.Enraged then current.Config.EnrageRate or 1 else 1
			current.NextAbility = now + current.Config.AbilityEvery * rate
			if resolve then
				resolve()
			end
		end
		return
	end

	local target, root = EnemyService.closestPlayer(position)
	if not target or not root then
		robot.Mover:stop()
		return
	end
	if now >= current.NextAbility then
		startCast(current, root, now)
		return
	end
	local reach = robot.Radius + BossConfig.ContactRange
	if flatDistance(root.Position, position) > reach - 1 then
		robot.Mover:goTo(root.Position, now)
	else
		robot.Mover:stop()
		if now >= current.NextContact then
			current.NextContact = now + BossConfig.ContactCooldown
			EnemyService.face(robot, root.Position)
			PlayerService.damage(target, BossConfig.ContactDamage)
		end
	end
end

function BossService.clear()
	local current = fight
	fight = nil
	if current then
		EnemyService.remove(current.Robot)
	end
	RunState.set("BossName", "")
end

function BossService.start(onDefeated: (BossConfig.Boss) -> ())
	defeatedListener = onDefeated
end

return BossService
