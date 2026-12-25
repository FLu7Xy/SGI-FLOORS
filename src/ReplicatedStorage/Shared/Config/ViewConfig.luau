--!strict
-- What a player's own device draws (FloorController). Looks only, no game rule depends on it.
-- The names are kit pieces that BuildHall places many times.

return table.freeze({
	CheckEvery = 0.4, -- seconds between two looks at the camera
	Cell = 120, -- small things are switched in squares of this size, in studs

	-- Studs from the camera at which these stop being drawn.
	Range = table.freeze({
		-- light and particles
		GlobeAir = 200,
		OrbAir = 240,
		Holo = 300,
		Butterflies = 380,
		Pulse = 300,
		HoloBig = 620,
		Leaves = 620,
		-- small things
		Desk = 280,
		DeskCyan = 280,
		DeskGlow = 280,
		Globe = 300,
		GlobeCyan = 300,
		GlobeShell = 300,
		Drop = 340,
		DropShell = 340,
		Flowers = 380,
		Tuft = 380,
		BigPlant = 380,
		Rocks = 380,
		LampPost = 380,
		PlantBox = 380,
		Lounge = 380,
		LoungeGlow = 380,
		Crystals = 380,
		CrystalsCyan = 380,
		CrystalsPink = 380,
		Curb = 430,
		Ledge = 480,
		Basket = 480,
		BasketCyan = 480,
		Orb = 480,
		OrbCyan = 480,
		-- hotel
		HotelRug = 380,
		HotelProp = 420,
		HotelScreen = 420,
		HotelPot = 480,
		TechProp = 420,
		TechStripe = 260,
		TechSteel = 420,
		LiftJoint = 380,
		LiftWood = 380,
		-- seen from far away
		OrbShell = 540,
		GiantFlower = 620,
		GiantFlowerGlow = 620,
		Garland = 620,
		DeckVine = 620,
	}) :: { [string]: number },
	Slack = 25, -- a little more before hiding again, so nothing flickers at the border
	ComputerRange = 1.5, -- computers see this many times farther than phones

	NextFloorFrom = 0.5, -- the rooms above appear once the camera is this far up to the next floor
	FloodedBelow = 60, -- the rooms below disappear under this much water
})
