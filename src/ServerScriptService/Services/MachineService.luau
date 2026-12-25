--!strict
-- The fuse machines, one in every tech room. Solving the puzzle gives a machine power, a player has to start it.
-- Everything clients need to draw it stands on its marker (Charger1..3) as attributes, see MachineController:
--   State      "Off" -> "Armed" (has power, waits for a player) -> "Filling" -> "Full" (fuse ready) -> "Empty"
--   FillStart, FillEnd   server times of the filling

local MapService = require(script.Parent.MapService)
local PlayerService = require(script.Parent.PlayerService)

local MachineService = {}

local PRESS_DISTANCE = 16

local prompts: { [BasePart]: ProximityPrompt } = {}
local onStart: (() -> ())? = nil -- set while a machine waits for a player
local armed: BasePart? = nil

local function machine(floor: number, station: number): BasePart
	return MapService.marker(floor, "Charger" .. station)
end

local function press(marker: BasePart, player: Player)
	local root = PlayerService.root(player)
	local start = onStart
	if marker ~= armed or not start or not root or not PlayerService.isAlive(player) then
		return
	end
	if (root.Position - marker.Position).Magnitude > PRESS_DISTANCE then
		return
	end
	onStart, armed = nil, nil
	prompts[marker].Enabled = false
	start()
end

-- The machine has power now. `start` runs once, when a player switches it on.
function MachineService.arm(floor: number, station: number, start: () -> ())
	local marker = machine(floor, station)
	onStart, armed = start, marker
	marker:SetAttribute("State", "Armed")
	prompts[marker].Enabled = true
end

function MachineService.fill(floor: number, station: number, seconds: number)
	local marker = machine(floor, station)
	local now = workspace:GetServerTimeNow()
	marker:SetAttribute("FillStart", now)
	marker:SetAttribute("FillEnd", now + seconds)
	marker:SetAttribute("State", "Filling")
end

function MachineService.setState(floor: number, station: number, state: string)
	machine(floor, station):SetAttribute("State", state)
end

function MachineService.clear()
	onStart, armed = nil, nil
	for marker, prompt in prompts do
		prompt.Enabled = false
		marker:SetAttribute("State", "Off")
	end
end

-- Dev only: switch on the machine that waits.
function MachineService.startNow()
	local start, marker = onStart, armed
	if start and marker then
		onStart, armed = nil, nil
		prompts[marker].Enabled = false
		start()
	end
end

function MachineService.start(lastFloor: number)
	for floor = 1, lastFloor do
		for _, marker in MapService.markers(floor, "Charger") do
			local prompt = Instance.new("ProximityPrompt")
			prompt.ActionText = "Start refill"
			prompt.ObjectText = "Fuse machine"
			prompt.HoldDuration = 0.6
			prompt.MaxActivationDistance = 11
			prompt.RequiresLineOfSight = false
			prompt.Triggered:Connect(function(player: Player)
				press(marker, player)
			end)
			prompt.Parent = marker
			prompts[marker] = prompt
		end
	end
	MachineService.clear()
end

return MachineService
