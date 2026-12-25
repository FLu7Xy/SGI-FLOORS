--!strict
-- Player bodies: spawning, health, oxygen, going down, getting revived.
-- States (player attribute "State"): "Loading" | "Alive" | "Downed" | "Out"
--   Downed = lying on the floor, a teammate can revive. Out = watching until the lift reaches the next floor.
-- All damage goes through PlayerService.damage, so health never drops to 0 by itself during a run.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local WaterService = require(script.Parent.WaterService)

local PlayerService = {}

type Record = {
	State: string,
	Character: Model?,
	Humanoid: Humanoid?,
	Root: BasePart?,
	Head: BasePart?,
	Oxygen: number,
	LastDamage: number,
	LastGround: Vector3?,
	BackupsLeft: number,
	BleedoutAt: number?,
	BackupAt: number?,
	Prompt: ProximityPrompt?,
	Spawning: boolean,
}

local LONGEST_LOADING = 60

local records: { [Player]: Record } = {}
local stateListeners: { (Player, string, string) -> () } = {}
local spawnListeners: { (Player, Model) -> () } = {}
local reviveListeners: { (Player, Player) -> () } = {}
local runActive = false
local spawnAt: (Player) -> CFrame = function(_player)
	return CFrame.new(0, 5, 0)
end

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Exclude
groundParams.RespectCanCollide = true
groundParams.IgnoreWater = true

local function setState(player: Player, record: Record, state: string)
	local old = record.State
	if old == state then
		return
	end
	record.State = state
	player:SetAttribute("State", state)
	for _, listener in stateListeners do
		task.spawn(listener, player, state, old)
	end
end

local function clearDowned(record: Record)
	record.BleedoutAt = nil
	record.BackupAt = nil
	if record.Prompt then
		record.Prompt:Destroy()
		record.Prompt = nil
	end
end

local function setOxygen(player: Player, record: Record, value: number)
	record.Oxygen = math.clamp(value, 0, GameConfig.Oxygen.Seconds)
	-- Rounded, so the attribute only changes when the bar would move.
	player:SetAttribute("Oxygen", math.round(record.Oxygen / GameConfig.Oxygen.Seconds * 50) / 50)
end

local function applyMovement(record: Record, canMove: boolean)
	local humanoid = record.Humanoid
	if humanoid then
		humanoid.UseJumpPower = false
		humanoid.WalkSpeed = if canMove then GameConfig.Player.WalkSpeed else 0
		humanoid.JumpHeight = if canMove then GameConfig.Player.JumpHeight else 0
		humanoid.PlatformStand = not canMove
	end
end

local function goOut(player: Player, record: Record)
	clearDowned(record)
	setState(player, record, "Out")
	local character = record.Character
	record.Character, record.Humanoid, record.Root, record.Head = nil, nil, nil, nil
	if character then
		character:Destroy()
	end
end

local function setupCharacter(player: Player, record: Record, character: Model, health: number)
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	local root = character:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	local head = character:WaitForChild("Head", 10) :: BasePart?
	if not humanoid or not root or player.Character ~= character then
		return
	end
	record.Character, record.Humanoid, record.Root, record.Head = character, humanoid, root, head
	clearDowned(record)
	humanoid.MaxHealth = GameConfig.Player.MaxHealth
	humanoid.Health = health
	applyMovement(record, true)
	setOxygen(player, record, GameConfig.Oxygen.Seconds)

	-- Reset button or falling out of the world.
	humanoid.Died:Once(function()
		if record.Character ~= character or records[player] ~= record then
			return
		end
		if runActive then
			goOut(player, record)
		else
			setState(player, record, "Out")
			task.delay(2, function()
				if records[player] == record and record.State == "Out" and not runActive then
					PlayerService.spawn(player)
				end
			end)
		end
	end)

	local offset = Vector3.new(math.random(-3, 3), 0, math.random(-3, 3))
	character:PivotTo(spawnAt(player) + offset)
	setState(player, record, "Alive")
	for _, listener in spawnListeners do
		task.spawn(listener, player, character)
	end
end

-- Gives the player a fresh body at the current spawn point.
function PlayerService.spawn(player: Player, health: number?)
	local record = records[player]
	if not record or record.Spawning then
		return
	end
	record.Spawning = true
	local ok, message = pcall(function()
		player:LoadCharacterAsync()
	end)
	if not ok then
		record.Spawning = false
		warn(`PlayerService: could not spawn {player.Name}: {message}`)
		return
	end
	local character = player.Character
	if character and records[player] == record then
		setupCharacter(player, record, character, health or GameConfig.Player.MaxHealth)
	end
	record.Spawning = false -- only now: until here the team must not count as beaten
end

function PlayerService.onStateChanged(listener: (Player, string, string) -> ())
	table.insert(stateListeners, listener)
end

function PlayerService.onSpawned(listener: (Player, Model) -> ())
	table.insert(spawnListeners, listener)
end

function PlayerService.onRevived(listener: (Player, Player) -> ()) -- (revived, helper)
	table.insert(reviveListeners, listener)
end

function PlayerService.setSpawnProvider(provider: (Player) -> CFrame)
	spawnAt = provider
end

function PlayerService.setRunActive(active: boolean)
	runActive = active
	if active then
		for _, record in records do
			record.BackupsLeft = GameConfig.Downed.SoloBackups
		end
	end
end

function PlayerService.state(player: Player): string
	local record = records[player]
	return if record then record.State else "Loading"
end

function PlayerService.isAlive(player: Player): boolean
	return PlayerService.state(player) == "Alive"
end

function PlayerService.root(player: Player): BasePart?
	local record = records[player]
	local root = record and record.Root
	return if root and root.Parent then root else nil
end

function PlayerService.alive(): { Player }
	local list: { Player } = {}
	for player, record in records do
		if record.State == "Alive" and PlayerService.root(player) then
			table.insert(list, player)
		end
	end
	return list
end

-- Players who finished loading, whatever their state.
function PlayerService.joined(): { Player }
	local list: { Player } = {}
	for player, record in records do
		if record.State ~= "Loading" then
			table.insert(list, player)
		end
	end
	return list
end

-- Height of the lowest player, math.huge when nobody has a character.
function PlayerService.lowest(): number
	local lowest = math.huge
	for _, player in PlayerService.joined() do
		local root = PlayerService.root(player)
		if root then
			lowest = math.min(lowest, root.Position.Y)
		end
	end
	return lowest
end

-- True when nobody can continue the run.
function PlayerService.allDefeated(): boolean
	local any = false
	for _, record in records do
		if record.State == "Alive" or record.BackupAt or record.Spawning then
			return false
		end
		if record.State ~= "Loading" then
			any = true
		end
	end
	return any
end

-- Last spot where the player stood on solid floor. Dropped fuses land there, never in the water.
function PlayerService.lastGround(player: Player): Vector3?
	local record = records[player]
	return if record then record.LastGround else nil
end

function PlayerService.clearLastGround()
	for _, record in records do
		record.LastGround = nil
	end
end

local function revive(player: Player, record: Record, health: number)
	clearDowned(record)
	local humanoid = record.Humanoid
	if humanoid then
		humanoid.Health = health
	end
	setOxygen(player, record, GameConfig.Oxygen.Seconds)
	applyMovement(record, true)
	setState(player, record, "Alive")
end

local function goDown(player: Player, record: Record)
	local humanoid, root = record.Humanoid, record.Root
	if not humanoid or not root then
		return
	end
	humanoid.Health = 1
	applyMovement(record, false)
	local now = workspace:GetServerTimeNow()

	if #PlayerService.joined() == 1 then
		if record.BackupsLeft > 0 then
			record.BackupsLeft -= 1
			record.BackupAt = now + GameConfig.Downed.SoloBackupDelay
			player:SetAttribute("BleedoutEnd", record.BackupAt)
			setState(player, record, "Downed")
		else
			goOut(player, record)
		end
		return
	end

	record.BleedoutAt = now + GameConfig.Downed.BleedoutSeconds
	player:SetAttribute("BleedoutEnd", record.BleedoutAt)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "RevivePrompt"
	prompt.ActionText = "Revive"
	prompt.ObjectText = player.DisplayName
	prompt.HoldDuration = GameConfig.Downed.ReviveHoldSeconds
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.Triggered:Connect(function(helper: Player)
		if helper ~= player and record.State == "Downed" and PlayerService.isAlive(helper) then
			revive(player, record, GameConfig.Downed.ReviveHealth)
			for _, listener in reviveListeners do
				task.spawn(listener, player, helper)
			end
		end
	end)
	prompt.Parent = root
	record.Prompt = prompt
	setState(player, record, "Downed")
end

function PlayerService.damage(player: Player, amount: number)
	local record = records[player]
	if not runActive or not record or record.State ~= "Alive" or amount <= 0 then
		return
	end
	local humanoid = record.Humanoid
	if not humanoid or player:GetAttribute("God") then
		return
	end
	record.LastDamage = os.clock()
	if humanoid.Health - amount < 1 then
		goDown(player, record)
	else
		humanoid.Health -= amount
	end
end

-- Returns false when nothing was healed.
function PlayerService.heal(player: Player, amount: number): boolean
	local record = records[player]
	local humanoid = record and record.Humanoid
	if not record or not humanoid or record.State ~= "Alive" or humanoid.Health >= humanoid.MaxHealth then
		return false
	end
	humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + amount)
	return true
end

-- The lift arrived: everyone who is not standing joins the new floor.
function PlayerService.returnFallen()
	for player, record in records do
		if record.State == "Downed" or record.State == "Out" then
			clearDowned(record)
			task.spawn(PlayerService.spawn, player, GameConfig.Downed.ArrivalHealth)
		end
	end
end

function PlayerService.respawnAll()
	for player, record in records do
		if record.State ~= "Loading" then
			clearDowned(record)
			task.spawn(PlayerService.spawn, player, GameConfig.Player.MaxHealth)
		end
	end
end

function PlayerService.step(deltaTime: number, surfaceY: number)
	local now = workspace:GetServerTimeNow()
	for player, record in records do
		local humanoid, root = record.Humanoid, record.Root
		if record.State == "Downed" then
			if record.BackupAt and now >= record.BackupAt then
				revive(player, record, GameConfig.Downed.ReviveHealth)
			elseif record.BleedoutAt and now >= record.BleedoutAt then
				goOut(player, record)
			end
		elseif record.State == "Alive" and humanoid and root and root.Parent then
			local head = record.Head or root
			if WaterService.isUnder(head.Position) then
				setOxygen(player, record, record.Oxygen - deltaTime)
				if record.Oxygen <= 0 then
					PlayerService.damage(player, GameConfig.Oxygen.DamagePerSecond * deltaTime)
				end
			elseif record.Oxygen < GameConfig.Oxygen.Seconds then
				local refill = GameConfig.Oxygen.Seconds / GameConfig.Oxygen.RefillSeconds
				setOxygen(player, record, record.Oxygen + refill * deltaTime)
			end
			if
				record.State == "Alive"
				and humanoid.Health < humanoid.MaxHealth
				and os.clock() - record.LastDamage > GameConfig.Player.RegenDelay
			then
				humanoid.Health =
					math.min(humanoid.MaxHealth, humanoid.Health + GameConfig.Player.RegenPerSecond * deltaTime)
			end
			local character = record.Character
			if character and record.State == "Alive" then
				groundParams.FilterDescendantsInstances = { character }
				local hit = workspace:Raycast(root.Position, Vector3.new(0, -9, 0), groundParams)
				if hit and math.abs(hit.Position.Y - surfaceY) < 1 then
					record.LastGround = hit.Position
				end
			end
		elseif record.State == "Alive" and runActive and not record.Spawning then
			goOut(player, record) -- the body is gone (fell out of the world)
		end
	end
end

-- Some players still watch the loading screen or an ad when they join. Never wait forever.
local function waitUntilPresent(player: Player)
	local deadline = os.clock() + LONGEST_LOADING
	while player.Parent == Players and player.Presence ~= Enum.PlayerPresence.Connected and os.clock() < deadline do
		task.wait(0.25)
	end
end

-- Call when the save is loaded.
function PlayerService.admit(player: Player)
	if records[player] then
		return
	end
	local record: Record = {
		State = "Loading",
		Character = nil,
		Humanoid = nil,
		Root = nil,
		Head = nil,
		Oxygen = GameConfig.Oxygen.Seconds,
		LastDamage = 0,
		LastGround = nil,
		BackupsLeft = GameConfig.Downed.SoloBackups,
		BleedoutAt = nil,
		BackupAt = nil,
		Prompt = nil,
		Spawning = false,
	}
	records[player] = record
	player:SetAttribute("State", "Loading")
	waitUntilPresent(player)
	if player.Parent == Players and records[player] == record then
		PlayerService.spawn(player)
	end
end

function PlayerService.start()
	Players.CharacterAutoLoads = false
	Players.PlayerRemoving:Connect(function(player)
		local record = records[player]
		if record then
			setState(player, record, "Out") -- lets other services drop what the player carried
			clearDowned(record)
			records[player] = nil
		end
	end)
end

return PlayerService
