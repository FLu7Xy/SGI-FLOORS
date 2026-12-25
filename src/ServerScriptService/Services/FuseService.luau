--!strict
-- The three fuses of a floor: ready in the fuse machine -> carried on a player's back -> in the lift panel.
-- A fuse can never be lost: it drops on the last solid floor its carrier stood on.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local RunConfig = require(Shared.Config.RunConfig)
local RunState = require(Shared.RunState)
local MachineService = require(script.Parent.MachineService)
local MapService = require(script.Parent.MapService)
local ModelService = require(script.Parent.ModelService)
local PlayerService = require(script.Parent.PlayerService)

local FuseService = {}

type Fuse = { State: string, Carrier: Player?, Model: BasePart?, Prompt: ProximityPrompt? }

local FUSE_COLOR = Color3.fromRGB(255, 220, 80)
local TAKE_DISTANCE = 16

local fuses: { Fuse } = {}
local inserted = 0
local currentFloor = 0
local panelPrompts: { [number]: ProximityPrompt } = {}
local insertedListener: (number) -> () = function(_total) end
local folder: Folder

-- Stands upright at `spot`. Loose fuses are carried, the others float where they are.
local function makePart(spot: CFrame, loose: boolean): BasePart
	local part = Instance.new("Part")
	part.Name = "Fuse"
	part.Shape = Enum.PartType.Cylinder
	part.Size = Vector3.new(2.6, 1.1, 1.1)
	part.Color = FUSE_COLOR
	part.Material = Enum.Material.Neon
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.Anchored = not loose
	part.CFrame = spot * CFrame.Angles(0, 0, math.pi / 2)
	ModelService.dress("Fuse", part, CFrame.Angles(0, 0, -math.pi / 2))
	return part
end

local function carriedBy(player: Player): { Fuse }
	local list: { Fuse } = {}
	for _, fuse in fuses do
		if fuse.Carrier == player then
			table.insert(list, fuse)
		end
	end
	return list
end

local function clearModel(fuse: Fuse)
	if fuse.Model then
		fuse.Model:Destroy()
	end
	fuse.Model = nil
	fuse.Prompt = nil
end

local take: (Player, Fuse) -> ()

-- A fuse in the world with a "Take" button.
local function place(fuse: Fuse, state: string, position: Vector3)
	clearModel(fuse)
	fuse.State = state
	fuse.Carrier = nil
	local part = makePart(CFrame.new(position), false)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Take fuse"
	prompt.ObjectText = "Charged fuse"
	prompt.HoldDuration = 0.25
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Triggered:Connect(function(player: Player)
		take(player, fuse)
	end)
	prompt.Parent = part
	part:SetAttribute("FuseInWorld", true)
	part.Parent = folder
	fuse.Model = part
	fuse.Prompt = prompt
end

function take(player: Player, fuse: Fuse)
	local root = PlayerService.root(player)
	local model = fuse.Model
	if (fuse.State ~= "Ready" and fuse.State ~= "Dropped") or not root or not model then
		return
	end
	if not PlayerService.isAlive(player) or (root.Position - model.Position).Magnitude > TAKE_DISTANCE then
		return
	end
	clearModel(fuse)
	local station = if fuse.State == "Ready" then table.find(fuses, fuse) else nil
	if station then
		MachineService.setState(currentFloor, station, "Empty")
	end
	local slot = #carriedBy(player)
	fuse.State = "Carried"
	fuse.Carrier = player
	local part = makePart(root.CFrame * CFrame.new(-0.9 + slot * 0.9, 0.4, 1.1), true)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = part
	weld.Parent = part
	part.Parent = root.Parent
	fuse.Model = part
	player:SetAttribute("Fuses", slot + 1)
end

local function dropAll(player: Player)
	local list = carriedBy(player)
	if #list == 0 then
		return
	end
	player:SetAttribute("Fuses", 0)
	local spot = PlayerService.lastGround(player)
		or MapService.marker(currentFloor, "LiftPanel").Position - Vector3.new(0, 3, 0)
	for index, fuse in list do
		local angle = index / #list * math.pi * 2
		place(fuse, "Dropped", spot + Vector3.new(math.cos(angle) * 1.5, 2.5, math.sin(angle) * 1.5))
	end
end

local function insert(player: Player, floor: number, panel: BasePart)
	local root = PlayerService.root(player)
	if floor ~= currentFloor or not root or not PlayerService.isAlive(player) then
		return
	end
	if (root.Position - panel.Position).Magnitude > TAKE_DISTANCE then
		return
	end
	local list = carriedBy(player)
	if #list == 0 then
		Net.Toast:FireClient(player, "The lift needs charged fuses")
		return
	end
	for _, fuse in list do
		clearModel(fuse)
		fuse.State = "Inserted"
		fuse.Carrier = nil
		inserted += 1
	end
	player:SetAttribute("Fuses", 0)
	RunState.set("FusesInserted", inserted)
	insertedListener(inserted)
end

function FuseService.beginFloor(floor: number)
	FuseService.clear()
	currentFloor = floor
	for number, prompt in panelPrompts do
		prompt.Enabled = number == floor
	end
end

function FuseService.makeReady(station: number)
	local fuse: Fuse = { State = "Ready", Carrier = nil, Model = nil, Prompt = nil }
	fuses[station] = fuse
	place(fuse, "Ready", MapService.marker(currentFloor, "Charger" .. station).Position + Vector3.new(0, 1, 0))
end

function FuseService.insertedCount(): number
	return inserted
end

-- Dev only: put every missing fuse straight into the lift.
function FuseService.fillLift()
	for station = 1, RunConfig.FusesPerFloor do
		local fuse = fuses[station]
		if fuse then
			if fuse.Carrier then
				fuse.Carrier:SetAttribute("Fuses", 0)
			end
			clearModel(fuse)
			fuse.State = "Inserted"
			fuse.Carrier = nil
		else
			fuses[station] = { State = "Inserted", Carrier = nil, Model = nil, Prompt = nil }
		end
	end
	inserted = RunConfig.FusesPerFloor
	RunState.set("FusesInserted", inserted)
	insertedListener(inserted)
end

function FuseService.clear()
	for _, fuse in fuses do
		if fuse.Carrier then
			fuse.Carrier:SetAttribute("Fuses", 0)
		end
		clearModel(fuse)
	end
	fuses = {}
	inserted = 0
	RunState.set("FusesInserted", 0)
	for _, prompt in panelPrompts do
		prompt.Enabled = false
	end
end

function FuseService.start(lastFloor: number, runFolder: Folder, onInserted: (number) -> ())
	folder = runFolder
	insertedListener = onInserted
	for floor = 1, lastFloor do
		local panel = MapService.marker(floor, "LiftPanel")
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Insert fuses"
		prompt.ObjectText = "Lift"
		prompt.HoldDuration = 0.4
		prompt.MaxActivationDistance = 10
		prompt.RequiresLineOfSight = false
		prompt.Enabled = false
		prompt.Triggered:Connect(function(player: Player)
			insert(player, floor, panel)
		end)
		prompt.Parent = panel
		panelPrompts[floor] = prompt
	end
	PlayerService.onStateChanged(function(player, state)
		if state ~= "Alive" then
			dropAll(player)
		end
	end)
end

return FuseService
