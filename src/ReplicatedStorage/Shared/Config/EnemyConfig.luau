--!strict
-- Section 1 maintenance robots. All numbers and names are PLACEHOLDER.

export type Enemy = {
	DisplayName: string,
	Cost: number, -- wave points
	Health: number,
	Speed: number,
	Damage: number,
	Range: number,
	KeepDistance: number?, -- ranged robots back off when closer than this
	WindUp: number, -- warning time before the hit
	Cooldown: number,
	ProjectileSpeed: number?,
	Scrap: number,
	Size: Vector3, -- body block
	Color: Color3,
}

local enemies: { [string]: Enemy } = {
	Trimmer = {
		DisplayName = "Trimmer",
		Cost = 1,
		Health = 40,
		Speed = 15,
		Damage = 6,
		Range = 5,
		WindUp = 0.35,
		Cooldown = 1.2,
		Scrap = 2,
		Size = Vector3.new(2.4, 2.6, 2.4),
		Color = Color3.fromRGB(96, 190, 96),
	},
	Sprayer = {
		DisplayName = "Sprayer",
		Cost = 2,
		Health = 32,
		Speed = 11,
		Damage = 6,
		Range = 45,
		KeepDistance = 16,
		WindUp = 0.6,
		Cooldown = 2.2,
		ProjectileSpeed = 42,
		Scrap = 4,
		Size = Vector3.new(2.2, 4, 2.2),
		Color = Color3.fromRGB(80, 170, 220),
	},
	Mower = {
		DisplayName = "Mower",
		Cost = 3,
		Health = 120,
		Speed = 10,
		Damage = 14,
		Range = 7,
		WindUp = 0.8,
		Cooldown = 2.4,
		Scrap = 7,
		Size = Vector3.new(4.2, 3.4, 4.6),
		Color = Color3.fromRGB(230, 150, 60),
	},
}

return table.freeze({
	Enemies = enemies,
	MaxAlive = 12, -- on the map at the same time
	SpawnGroupSeconds = 4, -- a wave arrives in groups this far apart
	WaveEverySeconds = 10, -- while a fuse machine fills, a new wave starts this often (points: RunConfig.WaveBudgets)
	-- Few robots on the way from one tech room to the next one
	Trickle = table.freeze({ EverySeconds = 9, Points = 2, MaxAlive = 3, MorePerPlayer = 1 }),
	-- Which robots can appear on which floor, with their weight.
	FloorMix = {
		{ Trimmer = 1 },
		{ Trimmer = 3, Sprayer = 1 },
		{ Trimmer = 3, Sprayer = 2, Mower = 1 },
	} :: { { [string]: number } },
})
