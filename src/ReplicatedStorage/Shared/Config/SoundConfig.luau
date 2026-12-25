--!strict
-- Every sound in one place. An empty id means silent. Only sounds built into Roblox are used for now.

return table.freeze({
	Swing = "rbxasset://sounds/swordslash.wav",
	Shot = "rbxasset://sounds/electronicpingshort.wav",
	Hit = "rbxasset://sounds/swordlunge.wav",
	-- To be made later:
	Dash = "",
	HeavyHit = "",
	ChargeUp = "",
	ChargedShot = "",
	Charge = "",
	WaterRise = "",
	LiftRide = "",
	BossWake = "",
	SGIVoice = "",
}) :: { [string]: string }
