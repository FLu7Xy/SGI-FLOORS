--!strict
-- Slow robot shots. The server moves them as plain numbers; clients draw them from one message.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage:WaitForChild("Shared").Net)
local PlayerService = require(script.Parent.PlayerService)

local ProjectileService = {}

type Shot = { Position: Vector3, Velocity: Vector3, Damage: number, DiesAt: number }

local HIT_RADIUS = 2.4
local LIFE = 3

local shots: { Shot } = {}
local params: RaycastParams

function ProjectileService.start(worldParams: RaycastParams)
	params = worldParams
end

function ProjectileService.fire(origin: Vector3, direction: Vector3, speed: number, damage: number)
	if direction.Magnitude < 0.01 then
		return
	end
	local velocity = direction.Unit * speed
	table.insert(shots, {
		Position = origin,
		Velocity = velocity,
		Damage = damage,
		DiesAt = os.clock() + LIFE,
	})
	Net.Fx:FireAllClients("Shot", { Position = origin, Velocity = velocity, Life = LIFE })
end

function ProjectileService.step(deltaTime: number)
	if #shots == 0 then
		return
	end
	local targets = PlayerService.alive()
	local now = os.clock()
	for index = #shots, 1, -1 do
		local shot = shots[index]
		local move = shot.Velocity * deltaTime
		local gone = now >= shot.DiesAt or workspace:Raycast(shot.Position, move, params) ~= nil
		if not gone then
			for _, player in targets do
				local root = PlayerService.root(player)
				if root then
					-- Closest point of this frame's path to the player.
					local along = math.clamp((root.Position - shot.Position):Dot(move) / move:Dot(move), 0, 1)
					if (shot.Position + move * along - root.Position).Magnitude < HIT_RADIUS then
						PlayerService.damage(player, shot.Damage)
						gone = true
						break
					end
				end
			end
		end
		if gone then
			table.remove(shots, index)
		else
			shot.Position += move
		end
	end
end

function ProjectileService.clear()
	table.clear(shots)
end

return ProjectileService
