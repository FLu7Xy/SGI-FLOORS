--!strict
-- Weapons picked on the ground floor. Ids are saved, so never rename them. Numbers are PLACEHOLDER.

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
	},
}

return table.freeze({ Weapons = weapons })
