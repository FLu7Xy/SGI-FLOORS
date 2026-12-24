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

type Arms = { Weapon: string, NextAttack: number, Ammo: number, ReloadAt: number? }

local AIM_HELP = 1.2 -- extra studs around a robot that still count as a hit
local COOLDOWN_SLACK = 0.04 -- network jitter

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
	local state: Arms = { Weapon = weaponId, NextAttack = 0, Ammo = 0, ReloadAt = nil }
	arms[player] = state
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

local function swing(player: Player, root: BasePart, weapon: WeaponConfig.Weapon, aimPoint: Vector3)
	local facing = flatUnit(aimPoint - root.Position) or flatUnit(root.CFrame.LookVector)
	Net.FastFx:FireAllClients("Swing", { Player = player })
	if not facing then
		return
	end
	local minDot = math.cos(math.rad((weapon.Arc or 90) / 2))
	for _, robot in EnemyService.targets() do
		local offset = robot.Root.Position - root.Position
		local direction = flatUnit(offset)
		local flatDistance = Vector3.new(offset.X, 0, offset.Z).Magnitude
		local reachable = flatDistance <= weapon.Range + robot.Radius and math.abs(offset.Y) < robot.Root.Size.Y / 2 + 6
		local close = flatDistance <= robot.Radius + 2.5 -- hugging a big boss always hits
		if reachable and (close or (direction and direction:Dot(facing) >= minDot)) then
			local push = (direction or facing) * weapon.Knockback + Vector3.new(0, 6, 0)
			EnemyService.damage(robot, weapon.Damage, player, push)
		end
	end
end

local function shoot(player: Player, root: BasePart, weapon: WeaponConfig.Weapon, aimPoint: Vector3)
	local origin = root.Position + Vector3.new(0, 1.4, 0)
	local offset = aimPoint - origin
	if offset.Magnitude < 0.1 then
		return
	end
	local direction = offset.Unit
	local wall = workspace:Raycast(origin, direction * weapon.Range, EnemyService.worldParams())
	local reach = if wall then (wall.Position - origin).Magnitude else weapon.Range
	local best: EnemyService.Robot? = nil
	local bestAlong = reach
	for _, robot in EnemyService.targets() do
		local toRobot = robot.Root.Position - origin
		local along = toRobot:Dot(direction)
		if along > 0 and along - robot.Radius < bestAlong then
			local miss = toRobot - direction * along
			local side = Vector3.new(miss.X, 0, miss.Z).Magnitude
			local up = math.abs(miss.Y)
			if side <= robot.Radius + AIM_HELP and up <= robot.Root.Size.Y / 2 + AIM_HELP then
				best = robot
				bestAlong = along
			end
		end
	end
	Net.FastFx:FireAllClients("Tracer", { Player = player, From = origin, To = origin + direction * bestAlong })
	if best then
		EnemyService.damage(best, weapon.Damage, player, direction * weapon.Knockback)
	end
end

local function onAttack(player: Player, aimPoint: unknown)
	local state = arms[player]
	local root = PlayerService.root(player)
	if not state or not root or not PlayerService.isAlive(player) then
		return
	end
	if typeof(aimPoint) ~= "Vector3" then
		return
	end
	local point = aimPoint :: Vector3
	if point ~= point or (point - root.Position).Magnitude > 2000 then
		return -- NaN or nonsense
	end
	local now = os.clock()
	if now < state.NextAttack - COOLDOWN_SLACK or state.ReloadAt then
		return
	end
	local weapon = WeaponConfig.Weapons[state.Weapon]
	state.NextAttack = math.max(now, state.NextAttack) + weapon.Cooldown
	if weapon.Kind == "Melee" then
		swing(player, root, weapon, point)
		return
	end
	setAmmo(player, state, state.Ammo - 1)
	shoot(player, root, weapon, point)
	if state.Ammo <= 0 then
		state.ReloadAt = now + (weapon.ReloadSeconds or 1)
		player:SetAttribute("Reloading", true)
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
