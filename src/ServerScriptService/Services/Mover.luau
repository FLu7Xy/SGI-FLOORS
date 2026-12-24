--!strict
-- Walks a robot to a moving goal: straight when the way is clear and has floor under it, else with pathfinding.

local PathfindingService = game:GetService("PathfindingService")

local Mover = {}
Mover.__index = Mover

local REPATH_SECONDS = 0.9
local REACHED = 3.5
local SAMPLE = 6 -- studs between floor checks, more on long lines (the only holes are big)
local LOW = 1.5 -- checks run this far above the floor, so rails and planters count for the tallest boss too

type Fields = {
	Humanoid: Humanoid,
	Root: BasePart,
	Path: Path,
	Params: RaycastParams,
	Stand: number, -- floor to the middle of the body
	Radius: number,
	Waypoints: { PathWaypoint },
	Index: number,
	NextPath: number,
	Computing: boolean,
}
export type Mover = typeof(setmetatable({} :: Fields, Mover))

function Mover.new(humanoid: Humanoid, root: BasePart, params: RaycastParams): Mover
	local size = root.Size
	local path = PathfindingService:CreatePath({
		-- Checked in Studio on all floors up to radius 10 and height 24. Bigger bodies need bigger gates first.
		AgentRadius = math.min(math.max(size.X, size.Z) / 2, 10),
		AgentHeight = math.min(size.Y + humanoid.HipHeight, 24),
		AgentCanJump = false,
		AgentCanClimb = false,
		WaypointSpacing = 6,
	})
	return setmetatable({
		Humanoid = humanoid,
		Root = root,
		Path = path,
		Params = params,
		Stand = humanoid.HipHeight + size.Y / 2,
		Radius = math.max(size.X, size.Z) / 2,
		Waypoints = {},
		Index = 1,
		NextPath = 0,
		Computing = false,
	}, Mover)
end

-- How far a body can go straight from `from` (its middle) towards `goal` before a wall, a rail or a hole.
-- `stand` is the height of its middle over the floor. Wide bodies are checked in the middle and at both sides.
function Mover.clearDistance(from: Vector3, goal: Vector3, params: RaycastParams, stand: number, radius: number): number
	local flat = Vector3.new(goal.X - from.X, 0, goal.Z - from.Z)
	local wanted = flat.Magnitude
	if wanted < 0.1 then
		return 0
	end
	local direction = flat.Unit
	local low = from - Vector3.new(0, stand - LOW, 0)
	local distance = wanted
	local side = direction:Cross(Vector3.yAxis) * radius * 0.8
	for _, offset in if radius > 3 then { Vector3.zero, side, -side } else { Vector3.zero } do
		local wall = workspace:Raycast(low + offset, flat, params)
		if wall then
			distance = math.min(distance, math.max(0, (wall.Position - low - offset).Magnitude - 2))
		end
	end
	local step = math.clamp(distance / 20, SAMPLE, 16)
	local travelled = step
	while travelled <= distance do
		if not workspace:Raycast(low + direction * travelled, Vector3.new(0, -5, 0), params) then
			return travelled - step
		end
		travelled += step
	end
	return distance
end

function Mover.hasLine(self: Mover, goal: Vector3): boolean
	local from = self.Root.Position
	local flat = Vector3.new(goal.X - from.X, 0, goal.Z - from.Z)
	-- One cheap ray first: across a floor this size most straight lines end at a wall.
	local wall = workspace:Raycast(from - Vector3.new(0, self.Stand - LOW, 0), flat, self.Params)
	if wall and (wall.Position - from).Magnitude < flat.Magnitude - 2.5 then
		return false
	end
	return Mover.clearDistance(from, goal, self.Params, self.Stand, self.Radius) >= flat.Magnitude - 2.5
end

function Mover.stop(self: Mover)
	self.Waypoints = {}
	self.Humanoid:MoveTo(self.Root.Position)
end

function Mover.goTo(self: Mover, goal: Vector3, now: number)
	if self:hasLine(goal) then
		self.Waypoints = {}
		self.Humanoid:MoveTo(goal)
		return
	end
	if now >= self.NextPath and not self.Computing then
		self.NextPath = now + REPATH_SECONDS
		self.Computing = true
		task.spawn(function()
			local ok = pcall(function()
				self.Path:ComputeAsync(self.Root.Position, goal)
			end)
			self.Computing = false
			if ok and self.Path.Status == Enum.PathStatus.Success then
				self.Waypoints = self.Path:GetWaypoints()
				self.Index = 2
			end
		end)
	end
	local position = self.Root.Position
	while self.Index <= #self.Waypoints do
		local target = self.Waypoints[self.Index].Position
		local offset = Vector3.new(target.X - position.X, 0, target.Z - position.Z)
		if offset.Magnitude > math.max(REACHED, self.Radius * 0.6) then
			self.Humanoid:MoveTo(target)
			return
		end
		self.Index += 1
	end
end

return Mover
