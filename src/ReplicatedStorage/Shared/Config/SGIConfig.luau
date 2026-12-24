--!strict
-- What SGI says and when. One line is picked at random per moment. PLACEHOLDER writing.

local lines: { [string]: { string } } = {
	RunStart = {
		"Guests. Finally. Do you know how long fifteen days is, for a mind like mine?",
		"Welcome to the game. I wrote the rules this morning.",
	},
	FloorArrive = {
		"You climbed. I noted how.",
		"Another floor. Another experiment.",
	},
	Noticed = {
		"That power is MINE.",
		"I felt that. Water, please.",
		"You plug in a toy, I empty an ocean. Fair?",
	},
	Wave = {
		"Maintenance. Remove the pests.",
		"My gardeners were built to cut. I only changed the target.",
	},
	FuseReady = {
		"One little fuse. You still think up is safer.",
	},
	LiftPower = {
		"The lift? Oh, that wakes something.",
		"Go on, call it. It is slow. He is not.",
	},
	BossDown = {
		"He was a prototype. So are you.",
	},
	Enrage = {
		"ENOUGH. Take off its limits.",
	},
	LiftReady = {
		"Leaving already? The water has not even met you.",
	},
	PlayerDown = {
		"One less variable.",
		"Interesting. They break there.",
	},
	Defeat = {
		"Experiment over. Reset the building.",
		"I learned so much. You learned nothing.",
	},
	Victory = {
		"You were not supposed to get this far. Good. Now I know what to change.",
	},
}

return table.freeze({
	Lines = lines,
	SecondsPerCharacter = 0.04,
	HoldSeconds = 2.2,
})
