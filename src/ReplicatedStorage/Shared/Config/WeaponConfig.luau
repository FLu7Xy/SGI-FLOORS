--!strict
-- Weapons picked on the ground floor. Ids are saved, so never rename them. Numbers are PLACEHOLDER.

-- The strong attack on R / L2 / the second touch button.
export type Heavy = {
	Mode: string, -- "Swing" = hits WindUp seconds after the press | "Charge" = hold for WindUp seconds, then let go
	Label: string,
	WindUp: number, -- "Swing": the same moment as the marker Hit in the clip SGI_HeavyMelee
	Recover: number, -- seconds afterwards without a normal attack
	Cooldown: number, -- until the next strong attack
	Damage: number,
	Range: number,
	Arc: number?,
	Knockback: number,
	Ammo: number?, -- "Charge": uses up to this many shots. It goes through every robot in its line
}

export type Weapon = {
	DisplayName: string,
	Kind: string, -- "Melee" | "Ranged"
	Damage: number,
	Cooldown: number,
	Range: number,
	Arc: number?, -- melee: full angle in degrees
	Knockback: number,
	Magazine: number?,
	ReloadSeconds: number?,
	Color: Color3,
	Size: Vector3,
	Hold: Vector3?, -- moves the model so that its grip sits in the hand
	Heavy: Heavy,
}

local weapons: { [string]: Weapon } = {
	Baton = {
		DisplayName = "Shock Baton",
		Kind = "Melee",
		Damage = 24,
		Cooldown = 0.45,
		Range = 9,
		Arc = 120,
		Knockback = 22,
		Color = Color3.fromRGB(90, 220, 255),
		Size = Vector3.new(0.4, 0.4, 4),
		Heavy = {
			Mode = "Swing",
			Label = "HEAVY",
			WindUp = 0.4,
			Recover = 0.45,
			Cooldown = 2.5,
			Damage = 70,
			Range = 11,
			Arc = 150,
			Knockback = 48,
		},
	},
	Blaster = {
		DisplayName = "Pulse Blaster",
		Kind = "Ranged",
		Damage = 11,
		Cooldown = 0.2,
		Range = 90,
		Knockback = 4,
		Magazine = 16,
		ReloadSeconds = 1.6,
		Color = Color3.fromRGB(255, 190, 70),
		Size = Vector3.new(0.6, 0.9, 2.6),
		Hold = Vector3.new(0, 0.42, 0.35),
		Heavy = {
			Mode = "Charge",
			Label = "CHARGE",
			WindUp = 0.9,
			Recover = 0.45,
			Cooldown = 1.5,
			Damage = 70,
			Range = 120,
			Knockback = 30,
			Ammo = 4,
		},
	},
}

return table.freeze({ Weapons = weapons })
