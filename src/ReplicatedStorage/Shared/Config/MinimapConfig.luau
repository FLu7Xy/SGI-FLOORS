--!strict
-- The minimap. Looks only, no game rule depends on it. The places come from the map markers (see MapService).

export type Place = {
	Marker: string,
	Icon: string, -- one or two letters
	Name: string, -- shown on the large map
	Color: Color3,
}

local STATION = Color3.fromRGB(255, 215, 70)

local places: { Place } = {
	{ Marker = "Station1", Icon = "1", Name = "TECH ROOM 1", Color = STATION },
	{ Marker = "Station2", Icon = "2", Name = "TECH ROOM 2", Color = STATION },
	{ Marker = "Station3", Icon = "3", Name = "TECH ROOM 3", Color = STATION },
	{ Marker = "DepartZone", Icon = "L", Name = "LIFT UP", Color = Color3.fromRGB(70, 210, 195) },
	{ Marker = "MedStation", Icon = "+", Name = "HEAL", Color = Color3.fromRGB(110, 235, 140) },
	{ Marker = "KioskBaton", Icon = "W", Name = "WEAPONS", Color = Color3.fromRGB(150, 220, 255) },
}

return table.freeze({
	Places = places,

	-- The small map: studs from the player to its edge, and its size in pixels.
	CornerStuds = 260,
	CornerPixels = table.freeze({ Computer = 190, Phone = 104, Tablet = 160 }),
	-- The large map shows the whole floor.
	LargeShare = 0.74, -- of the screen height
	LargeEdge = 1.22, -- more than the floor: the lifts and their names stand outside of it

	UpdatesPerSecond = 30,
	SameFloor = 96, -- studs up or down that still count as the same floor
	MaxRobots = 24, -- dots at the same time

	Colors = table.freeze({
		Outside = Color3.fromRGB(14, 18, 26),
		Floor = Color3.fromRGB(74, 78, 80),
		FloorEdge = Color3.fromRGB(214, 184, 110),
		Flooded = Color3.fromRGB(48, 96, 140), -- the water stands on the floor
		Pool = Color3.fromRGB(38, 128, 170),
		You = Color3.fromRGB(255, 255, 255),
		Teammate = Color3.fromRGB(90, 220, 130),
		Downed = Color3.fromRGB(255, 80, 80),
		Robot = Color3.fromRGB(255, 90, 70),
		Boss = Color3.fromRGB(255, 40, 40),
		BossAsleep = Color3.fromRGB(140, 70, 70),
		Fuse = Color3.fromRGB(255, 225, 80),
		Goal = Color3.fromRGB(255, 215, 70),
		Done = Color3.fromRGB(110, 120, 116),
	}),
})
