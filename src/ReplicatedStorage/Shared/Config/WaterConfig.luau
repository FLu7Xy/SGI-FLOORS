--!strict
-- The flood. Heights are studs relative to the current floor's surface, so -10 = ten studs below it.
-- Floors are 192 studs apart.
-- Story rule: charging a fuse pulls so much power that SGI notices and raises the water.
-- All numbers are PLACEHOLDER.

return table.freeze({
	-- Where the water stands after the 1st, 2nd and 3rd fuse is charged.
	AfterCharge = table.freeze({ -114, -57, -3 }),
	-- Where it stands when the lift is ready (knee high: hurry up).
	LiftReady = 1.5,
	-- Once SGI has noticed you on a floor the water never fully stops.
	CreepPerSecond = 0.03,
	CreepLimit = -0.5, -- the slow creep alone never floods the floor
	-- After the lift is ready the water keeps coming.
	OvertimePerSecond = 0.3,
	OvertimeLimit = 40,

	PoolLevel = -2.5, -- resting level in the ground floor pool (world height)
	WadeDepth = 3.5, -- up to this depth players walk, so a flat sheet is enough around the pool
	WritesPerSecond = 3, -- how often the server redraws the water
})
