--!strict
-- The three grey-box puzzles. A solved puzzle gives the fuse machine of that tech room power. One of each per floor, in a random order every run. PLACEHOLDER numbers.

return table.freeze({
	Kinds = table.freeze({ "Breakers", "Sequence", "Plates" }),
	Objectives = table.freeze({
		Breakers = "Turn all breakers GREEN. Each one also flips its neighbours",
		Sequence = "Watch the colours, then press them in the same order",
		Plates = "Light all 3 plates at the same time",
	}) :: { [string]: string },
	Breakers = table.freeze({ Count = 5, Scramble = 2 }),
	Sequence = table.freeze({ Pillars = 4, ShowSeconds = 0.55, GapSeconds = 0.2, StartDelay = 1.2 }),
	Plates = table.freeze({ Count = 3, StepSeconds = 1.2, StaySeconds = 9 }),
})
