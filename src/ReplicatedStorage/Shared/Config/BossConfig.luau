--!strict
-- Floor bosses (1 per floor) and the section boss. Names and numbers are PLACEHOLDER.
-- A boss sleeps next to the lift from the start of the floor and wakes when the lift powers up.

export type Boss = {
	DisplayName: string,
	SectionBoss: boolean,
	Health: number,
	Speed: number,
	Size: Vector3,
	Color: Color3,
	Abilities: { string },
	AbilityEvery: number, -- seconds between attacks
	EnrageAt: number?, -- share of health; below it attacks come faster
	EnrageRate: number?,
	Scrap: number,
	RareReward: number, -- saved currency, section bosses only
}

local bosses: { [string]: Boss } = {
	Pruner = {
		DisplayName = "PRUNER",
		SectionBoss = false,
		Health = 520,
		Speed = 14,
		Size = Vector3.new(10, 13, 9),
		Color = Color3.fromRGB(70, 150, 80),
		Abilities = { "Slam", "Summon" },
		AbilityEvery = 4,
		Scrap = 25,
		RareReward = 0,
	},
	Sprinkler = {
		DisplayName = "SPRINKLER",
		SectionBoss = false,
		Health = 760,
		Speed = 15,
		Size = Vector3.new(11, 18, 11),
		Color = Color3.fromRGB(60, 140, 200),
		Abilities = { "Charge", "Spray", "Slam" },
		AbilityEvery = 3.6,
		Scrap = 35,
		RareReward = 0,
	},
	Overgrowth = {
		DisplayName = "OVERGROWTH",
		SectionBoss = true,
		Health = 1500,
		Speed = 16,
		Size = Vector3.new(18, 22, 16), -- must fit through the gates (30 x 30, with arms and crown)
		Color = Color3.fromRGB(120, 70, 160),
		Abilities = { "Slam", "Charge", "Spray", "Roots", "Summon" },
		AbilityEvery = 3.2,
		EnrageAt = 0.5,
		EnrageRate = 0.65,
		Scrap = 80,
		RareReward = 1,
	},
}

return table.freeze({
	Bosses = bosses,
	Abilities = table.freeze({
		Slam = table.freeze({ Warning = 1.4, Radius = 26, Damage = 22 }),
		Charge = table.freeze({ Warning = 1.1, Length = 100, Width = 20, Reach = 3, Speed = 80, Damage = 24 }),
		Spray = table.freeze({ Warning = 0.7, Shots = 9, Arc = 90, Speed = 48, Damage = 9 }),
		Roots = table.freeze({ Warning = 1.2, Radius = 11, Damage = 20 }),
		Summon = table.freeze({ Warning = 0.6, Kind = "Trimmer", Count = 2, MaxAlive = 4 }),
	}),
	ContactDamage = 10, -- close hit between abilities
	ContactRange = 5, -- measured from the body's edge
	ContactCooldown = 1.6,
})
