--!strict
-- Player saving with ProfileStore: one session-locked profile per player, autosaved, saved on leave and shutdown.
-- In Studio without "Enable Studio Access to API Services" ProfileStore uses a mock store (nothing is kept).
-- Saved ids (Rare, Weapon, Stats.*) must never be renamed.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local WeaponConfig = require(Shared.Config.WeaponConfig)
local ProfileStore = require(ServerScriptService:WaitForChild("Packages"):WaitForChild("ProfileStore") :: any) :: any

local DataService = {}

export type SaveData = {
	Version: number,
	Rare: number, -- the "Super Rare Currency" (final name open)
	Weapon: string, -- last picked weapon id
	Stats: { Runs: number, Wins: number, BestFloor: number, Kills: number, Bosses: number, Revives: number },
}

local TEMPLATE: SaveData = {
	Version = 1,
	Rare = 0,
	Weapon = GameConfig.Saving.DefaultWeapon,
	Stats = { Runs = 0, Wins = 0, BestFloor = 0, Kills = 0, Bosses = 0, Revives = 0 },
}

-- MIGRATIONS[1] upgrades version 1 data to version 2, and so on.
local MIGRATIONS: { (any) -> () } = {}
local CURRENT_VERSION = #MIGRATIONS + 1

local store = ProfileStore.New(GameConfig.Saving.StoreName, TEMPLATE)
local profiles: { [Player]: any } = {}
local loadedListeners: { (Player, SaveData) -> () } = {}

local function cleanNumber(value: any): number
	if type(value) ~= "number" or value ~= value or value < 0 or value == math.huge then
		return 0
	end
	return math.floor(value)
end

local function migrate(data: any): boolean
	local version = if type(data.Version) == "number" then data.Version else 1
	if version > CURRENT_VERSION then
		return false -- saved by a newer server
	end
	while version < CURRENT_VERSION do
		MIGRATIONS[version](data)
		version += 1
	end
	data.Version = CURRENT_VERSION
	return true
end

local function sanitize(data: SaveData)
	data.Rare = cleanNumber(data.Rare)
	if not WeaponConfig.Weapons[data.Weapon] then
		data.Weapon = GameConfig.Saving.DefaultWeapon
	end
	local stats = data.Stats :: any
	for name in TEMPLATE.Stats :: any do
		stats[name] = cleanNumber(stats[name])
	end
end

local function publish(player: Player, data: SaveData)
	player:SetAttribute("Rare", data.Rare)
	player:SetAttribute("Weapon", data.Weapon)
	player:SetAttribute("BestFloor", data.Stats.BestFloor)
	player:SetAttribute("Wins", data.Stats.Wins)
end

local function load(player: Player)
	local profile = store:StartSessionAsync(`Player_{player.UserId}`, {
		Cancel = function()
			return player.Parent ~= Players
		end,
	})
	if not profile then
		if player.Parent == Players then
			player:Kick("Could not load your data. Please rejoin.")
		end
		return
	end
	profile:AddUserId(player.UserId) -- right to be forgotten
	profile:Reconcile()
	profile.OnSessionEnd:Connect(function()
		profiles[player] = nil
		if player.Parent == Players then
			player:Kick("Your data was opened on another server. Please rejoin.")
		end
	end)
	if player.Parent ~= Players then
		profile:EndSession()
		return
	end
	local ok, usable = pcall(migrate, profile.Data)
	if not ok or not usable then
		warn(`DataService: cannot use the save of {player.Name} (version {profile.Data.Version})`)
		profile:EndSession()
		player:Kick("Your data is from a newer version of the game. Please rejoin.")
		return
	end
	sanitize(profile.Data)
	profiles[player] = profile
	publish(player, profile.Data)
	for _, listener in loadedListeners do
		task.spawn(listener, player, profile.Data)
	end
	player:SetAttribute("DataLoaded", true)
end

-- Runs when a player's save is ready. Register before start().
function DataService.onLoaded(listener: (Player, SaveData) -> ())
	table.insert(loadedListeners, listener)
end

function DataService.get(player: Player): SaveData?
	local profile = profiles[player]
	return if profile then profile.Data else nil
end

function DataService.addStat(player: Player, name: string, amount: number)
	local data = DataService.get(player)
	if data then
		local stats = data.Stats :: any
		stats[name] = (stats[name] or 0) + amount
		publish(player, data)
	end
end

function DataService.reachedFloor(player: Player, floor: number)
	local data = DataService.get(player)
	if data and floor > data.Stats.BestFloor then
		data.Stats.BestFloor = floor
		publish(player, data)
	end
end

function DataService.addRare(player: Player, amount: number)
	local data = DataService.get(player)
	if data and amount > 0 then
		data.Rare += amount
		publish(player, data)
	end
end

function DataService.setWeapon(player: Player, weaponId: string)
	local data = DataService.get(player)
	if data and WeaponConfig.Weapons[weaponId] then
		data.Weapon = weaponId
		publish(player, data)
	end
end

function DataService.start()
	Players.PlayerAdded:Connect(load)
	Players.PlayerRemoving:Connect(function(player)
		local profile = profiles[player]
		profiles[player] = nil
		if profile then
			profile:EndSession() -- saves and frees the lock
		end
	end)
	for _, player in Players:GetPlayers() do
		task.spawn(load, player)
	end
end

return DataService
