--!strict
-- The run: floors, how long charging and the lift take, and what the lift needs.
-- All numbers are PLACEHOLDER. Section 1 aims at roughly 5-6 minutes per floor.

export type Floor = {
	Name: string,
	ChargeSeconds: number, -- one fuse in the fuse machine
	LiftSeconds: number, -- lift power-up after the 3rd fuse. The boss is awake during this
	WaveBudgets: { number }, -- enemy points of every wave at fuse 1, 2, 3 (see EnemyConfig: Cost, WaveEverySeconds)
	Boss: string,
	BossMustDie: boolean, -- true: the lift stays locked until the boss is beaten
	SequenceLength: number, -- colour-order puzzle
}

local floors: { Floor } = {
	{
		Name = "Evergreen - Lobby Gardens",
		ChargeSeconds = 35,
		LiftSeconds = 70,
		WaveBudgets = { 3, 3, 4 },
		Boss = "Pruner",
		BossMustDie = false,
		SequenceLength = 4,
	},
	{
		Name = "Evergreen - Glasshouse",
		ChargeSeconds = 40,
		LiftSeconds = 85,
		WaveBudgets = { 4, 5, 6 },
		Boss = "Sprinkler",
		BossMustDie = false,
		SequenceLength = 5,
	},
	{
		Name = "Evergreen - Canopy",
		ChargeSeconds = 45,
		LiftSeconds = 100,
		WaveBudgets = { 6, 7, 8 },
		Boss = "Overgrowth",
		BossMustDie = true,
		SequenceLength = 6,
	},
}

return table.freeze({
	SectionName = "Section 1 - Evergreen",
	FusesPerFloor = 3,
	Floors = floors,

	Boarding = table.freeze({
		FullSeconds = 3, -- everyone who can walk is inside
		PartialSeconds = 15, -- at least one player is inside
	}),
	RideSeconds = 5,
	ResultSeconds = 14, -- win / lose screen before everyone returns to the ground floor
})
