--!strict
-- Player weapons. The client only sends where it aims; the server decides what was hit.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local WeaponConfig = require(Shared.Config.WeaponConfig)
local DataService = require(script.Parent.DataService)
local EnemyService = require(script.Parent.EnemyService)
local MapService = require(script.Parent.MapService)
local ModelService = require(script.Parent.ModelService)
local PlayerService = require(script.Parent.PlayerService)

local CombatService = {}

type Arms = {
	Weapon: string,
	NextAttack: number,
	NextHeavy: number,
	ChargeFrom: number?, -- since when a "Charge" weapon is loading up
	Ammo: number,
	ReloadAt: number?,
}
-- What a normal and a strong attack have in common
type Blow = { Damage: number, Range: number, Arc: number?, Knockback: number }

local AIM_HELP = 1.2 -- extra studs around a robot that still count as a hit
local STRONG_HELP = 2.4 -- the same for a loaded shot, its beam is thick
local LEVEL_WITHIN = 8 -- a loaded shot at something this much lower or higher flies level, else the floor stops it
local COOLDOWN_SLACK = 0.04 -- network jitter
local HEAVY_SLACK = 0.15 -- the same for strong attacks: start and release travel one after the other

local arms: { [Player]: Arms } = {}

local function showWeapon(player: Player, character: Model, weaponId: string)
	local old = character:FindFirstChild("Weapon")
	if old then
		old:Destroy()
	end
	local weapon = WeaponConfig.Weapons[weaponId]
	local hand = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
	if not hand or not hand:IsA("BasePart") then
		return
	end
	local part = Instance.new("Part")
	part.Name = "Weapon"
	part.Size = weapon.Size
	part.Color = weapon.Color
	part.Material = Enum.Material.Neon
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.CFrame = hand.CFrame * CFrame.Angles(-math.pi / 2, 0, 0) * CFrame.new(0, 0, -weapon.Size.Z / 2 + 0.4)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = hand
	weld.Part1 = part
	weld.Parent = part
	ModelService.dress(weaponId, part, CFrame.new(weapon.Hold or Vector3.zero))
	part.Parent = character
	player:SetAttribute("Weapon", weaponId)
end

local function setAmmo(player: Player, state: Arms, ammo: number)
	state.Ammo = ammo
	player:SetAttribute("Ammo", ammo)
end

local function equip(player: Player, weaponId: string)
	local weapon = WeaponConfig.Weapons[weaponId]
	if not weapon then
		return
	end
	-- A new table also cancels a strong attack that is on its way (see onHeavy).
	local state: Arms = { Weapon = weaponId, NextAttack = 0, NextHeavy = 0, ChargeFrom = nil, Ammo = 0, ReloadAt = nil }
	arms[player] = state
	player:SetAttribute("Charging", nil)
	setAmmo(player, state, weapon.Magazine or 0)
	player:SetAttribute("Reloading", false)
	if player.Character then
		showWeapon(player, player.Character, weaponId)
	end
end

local function flatUnit(vector: Vector3): Vector3?
	local flat = Vector3.new(vector.X, 0, vector.Z)
	return if flat.Magnitude > 0.05 then flat.Unit else nil
end

local function swing(player: Player, root: BasePart, blow: Blow, aimPoint: Vector3)
	local facing = flatUnit(aimPoint - root.Position) or flatUnit(root.CFrame.LookVector)
	if not facing then
		return
	end
	local minDot = math.cos(math.rad((blow.Arc or 90) / 2))
	for _, robot in EnemyService.targets() do
		local offset = robot.Root.Position - root.Position
		local direction = flatUnit(offset)
		local flatDistance = Vector3.new(offset.X, 0, offset.Z).Magnitude
		local reachable = flatDistance <= blow.Range + robot.Radius and math.abs(offset.Y) < robot.Root.Size.Y / 2 + 6
		local close = flatDistance <= robot.Radius + 2.5 -- hugging a big boss always hits
		if reachable and (close or (direction and direction:Dot(facing) >= minDot)) then
			local push = (direction or facing) * blow.Knockback + Vector3.new(0, 6, 0)
			EnemyService.damage(robot, blow.Damage, player, push)
		end
	end
end

-- A normal shot stops at the first robot. A strong one goes through every robot up to the first wall.
local function shoot(player: Player, root: BasePart, blow: Blow, aimPoint: Vector3, strong: boolean)
	local origin = root.Position + Vector3.new(0, if strong then 0.4 else 1.4, 0)
	local help = if strong then STRONG_HELP else AIM_HELP
	local offset = aimPoint - origin
	if strong and math.abs(offset.Y) < LEVEL_WITHIN then
		offset = Vector3.new(offset.X, 0, offset.Z)
	end
	if offset.Magnitude < 0.1 then
		return
	end
	local direction = offset.Unit
	local wall = workspace:Raycast(origin, direction * blow.Range, EnemyService.worldParams())
	local reach = if wall then (wall.Position - origin).Magnitude else blow.Range
	local hits: { EnemyService.Robot } = {}
	local stopsAt = reach
	for _, robot in EnemyService.targets() do
		local toRobot = robot.Root.Position - origin
		local along = toRobot:Dot(direction)
		if along > 0 and along - robot.Radius < stopsAt then
			local miss = toRobot - direction * along
			local side = Vector3.new(miss.X, 0, miss.Z).Magnitude
			local up = math.abs(miss.Y)
			if side <= robot.Radius + help and up <= robot.Root.Size.Y / 2 + help then
				if not strong then
					table.clear(hits)
					stopsAt = along
				end
				table.insert(hits, robot)
			end
		end
	end
	Net.FastFx:FireAllClients(
		"Tracer",
		{ Player = player, From = origin, To = origin + direction * stopsAt, Strong = strong }
	)
	for _, robot in hits do
		EnemyService.damage(robot, blow.Damage, player, direction * blow.Knockback)
	end
end

local function useAmmo(player: Player, state: Arms, weapon: WeaponConfig.Weapon, amount: number)
	setAmmo(player, state, math.max(0, state.Ammo - amount))
	if state.Ammo <= 0 then
		state.ReloadAt = os.clock() + (weapon.ReloadSeconds or 1)
		player:SetAttribute("Reloading", true)
	end
end

-- The aim point from a client, or nil when it is nonsense.
local function checked(root: BasePart, aimPoint: unknown): Vector3?
	if typeof(aimPoint) ~= "Vector3" then
		return nil
	end
	local point = aimPoint :: Vector3
	if point ~= point or (point - root.Position).Magnitude > 2000 then
		return nil
	end
	return point
end

local function onAttack(player: Player, aimPoint: unknown)
	local state = arms[player]
	local root = PlayerService.root(player)
	if not state or not root or not PlayerService.isAlive(player) then
		return
	end
	local point = checked(root, aimPoint)
	local now = os.clock()
	if not point or now < state.NextAttack - COOLDOWN_SLACK or state.ReloadAt or state.ChargeFrom then
		return
	end
	local weapon = WeaponConfig.Weapons[state.Weapon]
	state.NextAttack = math.max(now, state.NextAttack) + weapon.Cooldown
	if weapon.Kind == "Melee" then
		Net.FastFx:FireAllClients("Swing", { Player = player })
		swing(player, root, weapon, point)
	else
		useAmmo(player, state, weapon, 1)
		shoot(player, root, weapon, point, false)
	end
end

local function stopCharge(player: Player, state: Arms)
	state.ChargeFrom = nil
	player:SetAttribute("Charging", nil)
end

-- "Swing" weapons: Start hits after the wind-up. "Charge" weapons: Start loads up, Release shoots when it is full.
local function onHeavy(player: Player, step: unknown, aimPoint: unknown)
	local state = arms[player]
	local root = PlayerService.root(player)
	if not state or not root or not PlayerService.isAlive(player) then
		return
	end
	local weapon = WeaponConfig.Weapons[state.Weapon]
	local heavy = weapon.Heavy
	local now = os.clock()
	local from = state.ChargeFrom

	if step == "Cancel" then
		stopCharge(player, state)
	elseif step == "Release" and from then
		stopCharge(player, state)
		local point = checked(root, aimPoint)
		if point and now - from >= heavy.WindUp - HEAVY_SLACK then
			state.NextHeavy = now + heavy.Cooldown
			state.NextAttack = now + heavy.Recover
			useAmmo(player, state, weapon, heavy.Ammo or 0)
			shoot(player, root, heavy, point, true)
		end
	elseif step == "Start" and not from and now >= state.NextHeavy - HEAVY_SLACK and not state.ReloadAt then
		if heavy.Mode == "Charge" then
			state.ChargeFrom = now
			player:SetAttribute("Charging", workspace:GetServerTimeNow())
			return
		end
		local point = checked(root, aimPoint)
		if not point or now < state.NextAttack - HEAVY_SLACK then
			return
		end
		state.NextHeavy = now + heavy.Cooldown
		state.NextAttack = now + heavy.WindUp + heavy.Recover
		Net.FastFx:FireAllClients("HeavySwing", { Player = player })
		task.delay(heavy.WindUp, function()
			local body = PlayerService.root(player)
			-- Another weapon, down or gone in the meantime: no hit.
			if arms[player] ~= state or not body or not PlayerService.isAlive(player) then
				return
			end
			Net.FastFx:FireAllClients("Slam", { Player = player })
			swing(player, body, heavy, point)
		end)
	end
end

function CombatService.step()
	local now = os.clock()
	for player, state in arms do
		if state.ReloadAt and now >= state.ReloadAt then
			state.ReloadAt = nil
			player:SetAttribute("Reloading", false)
			setAmmo(player, state, WeaponConfig.Weapons[state.Weapon].Magazine or 0)
		end
	end
end

function CombatService.start()
	Net.Attack.OnServerEvent:Connect(onAttack)
	Net.Heavy.OnServerEvent:Connect(onHeavy)
	PlayerService.onStateChanged(function(player, state)
		local current = arms[player]
		if current and state ~= "Alive" then
			stopCharge(player, current)
		end
	end)

	PlayerService.onSpawned(function(player, character)
		local state = arms[player]
		if state then
			showWeapon(player, character, state.Weapon)
		else
			local data = DataService.get(player)
			equip(player, if data then data.Weapon else "Baton")
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		arms[player] = nil
	end)

	for weaponId, weapon in WeaponConfig.Weapons do
		local kiosk = MapService.findMarker(0, "Kiosk" .. weaponId)
		if kiosk then
			local prompt = Instance.new("ProximityPrompt")
			prompt.ActionText = "Equip"
			prompt.ObjectText = weapon.DisplayName
			prompt.MaxActivationDistance = 9
			prompt.RequiresLineOfSight = false
			prompt.Triggered:Connect(function(player: Player)
				local root = PlayerService.root(player)
				if root and (root.Position - kiosk.Position).Magnitude < 16 then
					equip(player, weaponId)
					DataService.setWeapon(player, weaponId)
				end
			end)
			prompt.Parent = kiosk
		end
	end
end

return CombatService
