--!strict
-- The whole run, step by step:
--   Lobby -> Riding -> Stations (3 times: puzzle, start the fuse machine, survive while it fills) -> LiftCharging
--   -> LiftReady
--   -> Riding -> next floor ... -> Victory, or Defeat when nobody can stand up any more -> Lobby
-- Other services do the work; this one decides when.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BossConfig = require(Shared.Config.BossConfig)
local PuzzleConfig = require(Shared.Config.PuzzleConfig)
local RunConfig = require(Shared.Config.RunConfig)
local WaterConfig = require(Shared.Config.WaterConfig)
local Net = require(Shared.Net)
local RunState = require(Shared.RunState)
local BossService = require(script.Parent.BossService)
local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)
local EnemyService = require(script.Parent.EnemyService)
local FuseService = require(script.Parent.FuseService)
local LiftService = require(script.Parent.LiftService)
local MachineService = require(script.Parent.MachineService)
local MapService = require(script.Parent.MapService)
local PlayerService = require(script.Parent.PlayerService)
local PuzzleService = require(script.Parent.PuzzleService)
local SGIService = require(script.Parent.SGIService)
local WaterService = require(script.Parent.WaterService)

local RunDirector = {}

local LAST_FLOOR = #RunConfig.Floors
local ROOM_REACHED = 45 -- studs from the middle of the next tech room: the robots on the way stop coming

local phase = "Lobby"
local floor = 0
local station = 0
local kinds: { string } = {}
local chargeEnd: number? = nil
local goingTo: number? = nil -- the next tech room, 0 = the lift. A few robots keep coming until somebody is there
local liftEnd: number? = nil
local rideMoveAt: number? = nil
local rideEnd: number? = nil
local resultEnd: number? = nil
local riders: { Player } = {}

local function now(): number
	return workspace:GetServerTimeNow()
end

local function setPhase(value: string)
	phase = value
	RunState.set("Phase", value)
end

local function setObjective(text: string)
	RunState.set("Objective", text)
end

local function setTimer(label: string, seconds: number)
	RunState.set("TimerTotal", seconds)
	RunState.set("TimerEnd", now() + seconds)
	RunState.set("TimerLabel", label)
end

local function clearTimer()
	RunState.set("TimerLabel", "")
end

-- The marker players follow through walls.
local function setBeacon(text: string, position: Vector3?)
	RunState.set("BeaconPosition", position or Vector3.zero)
	RunState.set("BeaconText", if position then text else "")
end

local function config(): RunConfig.Floor
	return RunConfig.Floors[floor]
end

local function surfaceY(): number
	return MapService.surfaceY(floor)
end

local startStation: (number) -> ()

local function teamSize(): number
	return math.max(1, #PlayerService.joined())
end

local function finishCharge()
	chargeEnd = nil
	clearTimer()
	MachineService.setState(floor, station, "Full")
	FuseService.makeReady(station)
	EnemyService.startTrickle(teamSize())
	goingTo = if station < RunConfig.FusesPerFloor then station + 1 else 0
	WaterService.creep(WaterConfig.CreepPerSecond, surfaceY() + WaterConfig.CreepLimit)
	SGIService.say("FuseReady")
	if station < RunConfig.FusesPerFloor then
		PuzzleService.clear()
		startStation(station + 1)
	else
		setObjective("Put all 3 fuses into the lift")
		setBeacon("LIFT", MapService.marker(floor, "LiftPanel").Position)
	end
end

-- A player switched the fuse machine on: SGI notices, the water rises and waves come until the fuse is full.
local function startCharge()
	local current = config()
	chargeEnd = now() + current.ChargeSeconds
	goingTo = nil
	PuzzleService.clear()
	MachineService.fill(floor, station, current.ChargeSeconds)
	setTimer(`Filling fuse {station} / {RunConfig.FusesPerFloor}`, current.ChargeSeconds)
	setObjective("SGI noticed the power! Survive while the fuse fills up")
	setBeacon("FUSE MACHINE", MapService.marker(floor, "Charger" .. station).Position)
	WaterService.riseTo(surfaceY() + WaterConfig.AfterCharge[station], current.ChargeSeconds)
	EnemyService.startWaves(current.WaveBudgets[station], teamSize())
	SGIService.say(if station == 1 then "Noticed" else "Wave")
end

function startStation(index: number)
	station = index
	EnemyService.setArea(index)
	local kind = kinds[index]
	local anchor = MapService.marker(floor, "Station" .. index).CFrame
	setObjective(PuzzleConfig.Objectives[kind])
	setBeacon(`TECH ROOM {index}`, anchor.Position)
	-- Only the current station of a running floor may start charging.
	local function mayStart(): boolean
		return phase == "Stations" and station == index and not chargeEnd
	end
	PuzzleService.begin(kind, anchor, config().SequenceLength, function()
		if not mayStart() then
			return
		end
		setObjective("The fuse machine has power. Get ready, then start it")
		setBeacon("START THE MACHINE", MapService.marker(floor, "Charger" .. index).Position)
		MachineService.arm(floor, index, function()
			if mayStart() then
				startCharge()
			end
		end)
	end)
end

local function enterFloor(number: number)
	floor = number
	station = 0
	chargeEnd, liftEnd = nil, nil
	goingTo = nil
	MachineService.clear()
	LiftService.resetDisplays(number)
	RunState.set("Floor", number)
	RunState.set("FloorName", config().Name)
	RunState.set("FloorY", surfaceY())
	PlayerService.clearLastGround()
	EnemyService.setFloor(number)
	FuseService.beginFloor(number)
	BossService.place(number, config().Boss, teamSize())
	kinds = PuzzleService.shuffledKinds()
	for _, player in PlayerService.joined() do
		DataService.reachedFloor(player, number)
	end
end

local function openFloor()
	setPhase("Stations")
	MapService.setOpen(floor, "ArrivalDoor", true)
	MapService.setOpen(floor - 1, "StairGate", true) -- for anybody who missed the lift
	if floor > 1 then
		SGIService.say("FloorArrive")
	end
	startStation(1)
end

local function startLiftPower()
	local current = config()
	setPhase("LiftCharging")
	goingTo = nil
	EnemyService.stopWaves()
	liftEnd = now() + current.LiftSeconds
	setTimer("Lift powering up", current.LiftSeconds)
	setObjective(
		if current.BossMustDie
			then `{BossConfig.Bosses[current.Boss].DisplayName} woke up! Beat it to unlock the lift`
			else "The boss woke up! Survive until the lift is ready"
	)
	setBeacon("", nil)
	WaterService.riseTo(surfaceY() + WaterConfig.LiftReady, current.LiftSeconds)
	EnemyService.setArea(4)
	BossService.wake()
	SGIService.say("LiftPower")
end

local function liftReady()
	setPhase("LiftReady")
	liftEnd = nil
	clearTimer()
	setObjective("GET IN THE LIFT!")
	setBeacon("LIFT", MapService.marker(floor, "DepartZone").Position)
	LiftService.openDeparture(floor)
	SGIService.say("LiftReady")
end

local function startRide(inside: { Player })
	riders = inside
	if floor == 0 then
		PlayerService.setRunActive(true)
		EconomyService.resetRun()
		for _, player in PlayerService.joined() do
			DataService.addStat(player, "Runs", 1)
		end
		SGIService.say("RunStart")
	end
	setPhase("Riding")
	setObjective(if floor < LAST_FLOOR then `Going up to floor {floor + 1}...` else "Going up...")
	setBeacon("", nil)
	rideMoveAt = now() + RunConfig.RideSeconds / 2
	rideEnd = now() + RunConfig.RideSeconds
	LiftService.depart(floor, inside)
end

local function showResult(result: string, moment: string)
	setPhase(result)
	clearTimer()
	setBeacon("", nil)
	chargeEnd, liftEnd, rideMoveAt, rideEnd = nil, nil, nil, nil
	resultEnd = now() + RunConfig.ResultSeconds
	goingTo = nil
	MachineService.clear()
	PuzzleService.clear()
	FuseService.clear()
	BossService.clear()
	EnemyService.clear()
	WaterService.hold()
	SGIService.say(moment)
end

local function victory()
	PlayerService.setRunActive(false)
	setObjective(`{RunConfig.SectionName} cleared!`)
	for _, player in PlayerService.joined() do
		DataService.addStat(player, "Wins", 1)
	end
	showResult("Victory", "Victory")
end

local function defeat()
	setObjective(`The hotel won. You reached floor {floor}`)
	showResult("Defeat", "Defeat")
end

local function openLobby()
	setPhase("Lobby")
	setObjective("Pick a weapon, then step into the lift")
	setBeacon("LIFT", MapService.marker(0, "DepartZone").Position)
	LiftService.openDeparture(0)
end

local function reset()
	PlayerService.setRunActive(false)
	riders = {}
	resultEnd = nil
	chargeEnd, liftEnd, rideMoveAt, rideEnd = nil, nil, nil, nil
	goingTo = nil
	MachineService.clear()
	PuzzleService.clear()
	FuseService.clear()
	BossService.clear()
	EnemyService.clear()
	clearTimer()
	for number = 0, LAST_FLOOR do
		LiftService.resetDisplays(number)
		for _, name in { "DepartDoor", "ArrivalDoor", "StairGate" } do
			MapService.setOpen(number, name, false, true)
		end
	end
	floor = 0
	station = 0
	RunState.set("Floor", 0)
	RunState.set("FloorName", "Ground floor")
	RunState.set("FloorY", surfaceY())
	EnemyService.setFloor(0)
	WaterService.reset()
	PlayerService.clearLastGround()
	PlayerService.respawnAll()
	openLobby()
end

local function stepRide(time: number)
	if rideMoveAt and time >= rideMoveAt then
		rideMoveAt = nil
		BossService.clear()
		EnemyService.clear()
		PuzzleService.clear()
		if floor >= LAST_FLOOR then
			victory()
			return
		end
		LiftService.moveRiders(riders, floor, floor + 1)
		enterFloor(floor + 1)
		PlayerService.returnFallen()
	elseif rideEnd and time >= rideEnd then
		rideEnd = nil
		openFloor()
	end
end

-- Has somebody arrived in this tech room?
local function someoneIn(index: number): boolean
	local room = MapService.marker(floor, "Station" .. index).Position
	for _, player in PlayerService.alive() do
		local root = PlayerService.root(player)
		if root and (root.Position - room).Magnitude < ROOM_REACHED then
			return true
		end
	end
	return false
end

function RunDirector.surfaceY(): number
	return surfaceY()
end

-- Called about 10 times per second.
function RunDirector.step()
	local time = now()
	if #Players:GetPlayers() == 0 then
		return
	end
	if phase == "Victory" or phase == "Defeat" then
		if resultEnd and time >= resultEnd then
			reset()
		end
		return
	end
	if phase ~= "Lobby" and PlayerService.allDefeated() then
		defeat()
		return
	end

	if phase == "Lobby" or phase == "LiftReady" then
		local inside = LiftService.board(floor)
		if inside then
			startRide(inside)
		end
	elseif phase == "Riding" then
		stepRide(time)
	elseif phase == "Stations" then
		if chargeEnd and time >= chargeEnd then
			finishCharge()
		elseif goingTo and goingTo > 0 and someoneIn(goingTo) then
			goingTo = nil
			EnemyService.stopWaves()
		end
	elseif phase == "LiftCharging" then
		if liftEnd and time >= liftEnd then
			liftEnd = nil
			clearTimer()
			WaterService.creep(WaterConfig.OvertimePerSecond, surfaceY() + WaterConfig.OvertimeLimit)
		end
		if not liftEnd and not (config().BossMustDie and BossService.isAlive()) then
			liftReady()
		end
	end
end

local function onInserted(total: number)
	if phase == "Stations" and total >= RunConfig.FusesPerFloor then
		startLiftPower()
	elseif total < RunConfig.FusesPerFloor then
		setObjective(`Fuses in the lift: {total} / {RunConfig.FusesPerFloor}`)
	end
end

local function onBossDefeated(boss: BossConfig.Boss)
	EconomyService.addTeam(boss.Scrap)
	for _, player in PlayerService.joined() do
		DataService.addStat(player, "Bosses", 1)
		DataService.addRare(player, boss.RareReward)
	end
	SGIService.say("BossDown")
	Net.Toast:FireAllClients(`{boss.DisplayName} destroyed! +{boss.Scrap} scrap`)
	if phase == "LiftCharging" then
		setObjective("Boss down! Hold out until the lift is ready")
	end
end

function RunDirector.start(runFolder: Folder)
	PuzzleService.start(runFolder)
	MachineService.start(LAST_FLOOR)
	FuseService.start(LAST_FLOOR, runFolder, onInserted)
	BossService.start(onBossDefeated)
	EconomyService.start(LAST_FLOOR)
	PlayerService.setSpawnProvider(function(player)
		if floor > 0 then
			return MapService.marker(floor, "ArrivalZone").CFrame
		end
		-- Until the first run a player starts at the hotel entrance, later close to the lift.
		local data = DataService.get(player)
		local entrance = if data and data.Stats.Runs == 0 then MapService.findMarker(0, "Entrance") else nil
		return (entrance or MapService.marker(0, "Spawn")).CFrame
	end)
	PlayerService.onStateChanged(function(_player, state)
		if state == "Downed" and #PlayerService.alive() > 0 then
			SGIService.say("PlayerDown")
		end
	end)
	PlayerService.onRevived(function(_revived, helper)
		DataService.addStat(helper, "Revives", 1)
	end)
	RunState.set("FusesInserted", 0)
	RunState.set("BoardEnd", 0)
	reset()
end

-- ---------------------------------------------------------------- dev only (see DevCommands)

function RunDirector.devSkipTimer()
	if chargeEnd then
		chargeEnd = now()
	elseif liftEnd then
		liftEnd = now()
	end
end

function RunDirector.devStartMachine()
	MachineService.startNow()
end

function RunDirector.devGoToFloor(number: number)
	if number < 1 or number > LAST_FLOOR then
		return
	end
	reset()
	PlayerService.setRunActive(true)
	setPhase("Riding")
	WaterService.riseTo(MapService.surfaceY(number - 1) - 2, 0)
	enterFloor(number)
	PlayerService.respawnAll()
	rideMoveAt = nil
	rideEnd = now() + 2
end

function RunDirector.devReset()
	reset()
end

return RunDirector
