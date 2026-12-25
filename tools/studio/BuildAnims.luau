--!nocheck
-- Makes the player's animation clips as KeyframeSequences in ReplicatedStorage.SGIAnims. Run it in Studio, edit mode:
--   require(game.ServerStorage.Tools.BuildAnims:Clone()).all()
-- Written by art/anims/mk_specs.py from art/anims/clips.py. Change the poses there, not here.

-- name, priority, loop, then one line per key: frame (30 per second), ease into the next key, marker or -,
-- and for every joint its angles in degrees. Root is a shift of the whole body in studs.
local CLIPS = {
	{
		"SGI_BatonHold",
		"Action",
		true,
		"0 smooth -, RUA 22.7 -25 -18.5, RFA 46 0 0, RH 48.4 21 -34.7",
		"24 smooth -, RUA 25.8 -25.6 -18.7, RFA 44.1 0 0, RH 52.1 22.6 -37.3",
		"48 smooth -, RUA 22.7 -25 -18.5, RFA 46 0 0, RH 48.4 21 -34.7",
	},
	{
		"SGI_ChargedShot",
		"Action2",
		false,
		"0 in -, UT -6 -24 0, HE 4 22 0, RUA -13.8 52.6 -13.8, RFA 119 0 0, RH -12.3 18.2 23, LUA 6.1 -14.3 71.3, LFA 88.8 0 0, LH 2.2 -0.1 3.1",
		"2 out -, UT -10 6 0, HE 6 -4 0, RUA 18.4 52.7 -7.6, RFA 109.2 0 0, RH -12.4 31.9 48.8, LUA 17.7 -51.3 16.6, LFA 88.6 0 0, LH 2.6 -0.2 4.3",
		"5 out -, UT 24 -14 0, HE -10 10 0, RUA 84.5 32.7 -3.2, RFA 34.6 0 0, RH 7.9 5.4 20.2, LUA 44.5 -25 17.1, LFA 72.8 0 0, LH 2 -0.1 2.8",
		"9 smooth -, UT 20 -12 0, HE -8 8 0, RUA 73.5 35.6 2.6, RFA 57.2 0 0, RH -7.1 9.8 25.8, LUA 37.2 -26.1 16.5, LFA 79.8 0 0, LH 2.3 -0.2 3.2",
		"19 smooth -, UT 0 0 0, HE 0 0 0, RUA 20.3 44.7 -15.3, RFA 83.8 0 0, RH -10.5 21 40.5, LUA 15.2 -27.6 41.4, LFA 75.2 0 0, LH 2.1 -0.1 3.4",
	},
	{
		"SGI_Dash",
		"Action3",
		false,
		"0 out -, UT -6 0 0, HE 10 0 0, Root 0 -0.03 0, LT -10 0 0, RTH 40 0 0, RSH -55 0 0, RF 10 0 0, LTH -12 0 0, LSH -20 0 0, LF -10 0 0, RUA -24 0 40, RFA 70 0 0, RH 30 0 0, LUA -10 0 -12, LFA 40 0 0, LH 0 0 0",
		"2 smooth -, UT -22 8 0, HE 38 -6 0, Root 0 -0.29 0, LT -28 0 0, RTH 72 0 0, RSH -92 0 0, RF -6 0 0, LTH -64 0 0, LSH -14 0 0, LF -34 0 0, RUA -72 0 24, RFA 10 0 0, RH -8 0 0, LUA -62 0 -26, LFA 16 0 0, LH 0 0 0",
		"5 in -, UT -24 10 0, HE 40 -8 0, Root 0 -0.23 0, LT -30 0 0, RTH 80 0 0, RSH -80 0 0, RF -4 0 0, LTH -72 0 0, LSH -22 0 0, LF -40 0 0, RUA -80 0 26, RFA 6 0 0, RH -14 0 0, LUA -70 0 -30, LFA 10 0 0, LH 0 0 0",
		"8 smooth -, UT -10 5 0, HE 20 -4 0, Root 0 -0.2 0, LT -12 0 0, RTH 68 0 0, RSH -56 0 0, RF -12 0 0, LTH -48 0 0, LSH -34 0 0, LF -20 0 0, RUA -34 0 58, RFA 34 0 0, RH 0 0 0, LUA -22 0 -32, LFA 30 0 0, LH 0 0 0",
		"10 smooth -, UT 4 0 0, HE 0 0 0, Root 0 -0.21 0, LT 6 0 0, RTH 52 0 0, RSH -30 0 0, RF -16 0 0, LTH -22 0 0, LSH -42 0 0, LF 0 0 0, RUA 14 0 20, RFA 66 0 0, RH 30 0 0, LUA 26 0 -26, LFA 44 0 0, LH 0 0 0",
	},
	{
		"SGI_GunCharge",
		"Action2",
		true,
		"0 smooth -, UT -6 -24 0, HE 4 22 0, RUA -13.8 52.6 -13.8, RFA 119 0 0, RH -12.3 18.2 23, LUA 6.1 -14.3 71.3, LFA 88.8 0 0, LH 2.2 -0.1 3.1",
		"2 smooth -, UT -7 -25.5 0.8, HE 4.5 23 0, RUA -14.5 53.9 -12.4, RFA 124.2 0 0, RH -12.5 18.7 23.5, LUA 0.5 -18 73.6, LFA 94.6 0 0, LH 2.5 -0.2 3.7",
		"4 smooth -, UT -5.5 -23 -0.8, HE 3.5 21.5 0, RUA -18.5 53.8 -16.8, RFA 119.7 0 0, RH -11.9 19.5 23.8, LUA 6 -11.5 72.6, LFA 88.5 0 0, LH 2.2 -0.1 3",
		"6 smooth -, UT -6.8 -24.8 0.4, HE 4.2 22.4 0, RUA -20.5 53.6 -15.9, RFA 125.2 0 0, RH -11.1 19.5 23.1, LUA 0.5 -14.4 75.6, LFA 94 0 0, LH 2.4 -0.2 3.6",
		"8 smooth -, UT -6 -24 0, HE 4 22 0, RUA -13.8 52.6 -13.8, RFA 119 0 0, RH -12.3 18.2 23, LUA 6.1 -14.3 71.3, LFA 88.8 0 0, LH 2.2 -0.1 3.1",
	},
	{
		"SGI_GunFire",
		"Action2",
		false,
		"0 out -, UT 0 0 0, HE 0 0 0, RUA 20.3 44.7 -15.3, RFA 83.8 0 0, RH -10.5 21 40.5, LUA 15.2 -27.6 41.4, LFA 75.2 0 0, LH 2.1 -0.1 3.4",
		"1 out -, UT 7 -3 0, HE -3 2 0, RUA 15.2 55.9 -8, RFA 104.9 0 0, RH -9.3 29.2 45.8, LUA -2.2 -35 43.7, LFA 98.1 0 0, LH 3 -0.2 4.7",
		"6 smooth -, UT 0 0 0, HE 0 0 0, RUA 20.3 44.7 -15.3, RFA 83.8 0 0, RH -10.5 21 40.5, LUA 15.2 -27.6 41.4, LFA 75.2 0 0, LH 2.1 -0.1 3.4",
	},
	{
		"SGI_GunHold",
		"Action",
		true,
		"0 smooth -, RUA 20.3 44.7 -15.3, RFA 83.8 0 0, RH -10.5 21 40.5, LUA 15.2 -27.6 41.4, LFA 75.2 0 0, LH 2.1 -0.1 3.4",
		"24 smooth -, RUA 20.8 46.4 -13.9, RFA 87.3 0 0, RH -13.2 22.6 41.3, LUA 14.3 -31.1 38.3, LFA 79 0 0, LH 2.2 -0.1 3.6",
		"48 smooth -, RUA 20.3 44.7 -15.3, RFA 83.8 0 0, RH -10.5 21 40.5, LUA 15.2 -27.6 41.4, LFA 75.2 0 0, LH 2.1 -0.1 3.4",
	},
	{
		"SGI_HeavyMelee",
		"Action2",
		false,
		"0 smooth -, UT 0 0 0, HE 0 0 0, RUA 22.7 -25 -18.5, RFA 46 0 0, RH 48.4 21 -34.7, LUA 14 0 -8, LFA 22 0 0, LH 0 0 0",
		"6 out -, UT 16 -8 0, HE -8 6 0, RUA 132.8 48.6 9.8, RFA 38.6 0 0, RH 32 4.5 -9.7, LUA 126.4 -30.7 -30.4, LFA 58.1 0 0, LH 1.1 0 2.6",
		"9 in -, UT 22 -10 0, HE -12 8 0, RUA 140.4 49.9 4.4, RFA 21.2 0 0, RH 52.6 15.8 -23.6, LUA 134.5 -30.3 -32.1, LFA 48.5 0 0, LH 0.7 0 2.2",
		"12 out Hit, UT -34 4 0, HE 18 -2 0, RUA 20.6 26 -56.2, RFA 82.7 0 0, RH -1.8 16.6 17.5, LUA 64.5 -41.7 -60.8, LFA 80.1 0 0, LH 2 -0.1 4.3",
		"15 smooth -, UT -42 6 0, HE 24 -4 0, RUA 21.6 15.6 -47.9, RFA 67.9 0 0, RH 17.2 17.1 10.4, LUA 67.2 -49.2 -60.4, LFA 61.6 0 0, LH 1.3 -0.1 3.9",
		"19 smooth -, UT -38 5 0, HE 22 -3 0, RUA 22.6 15.1 -49, RFA 64.3 0 0, RH 19.5 17 10, LUA 66 -49.3 -61, LFA 62.1 0 0, LH 1.3 -0.1 3.9",
		"28 smooth -, UT 0 0 0, HE 0 0 0, RUA 22.7 -25 -18.5, RFA 46 0 0, RH 48.4 21 -34.7, LUA 14 0 -8, LFA 22 0 0, LH 0 0 0",
	},
	{
		"SGI_Swing",
		"Action2",
		false,
		"0 smooth -, UT 0 0 0, HE 0 0 0, RUA 22.7 -25 -18.5, RFA 46 0 0, RH 48.4 21 -34.7, LUA 14 0 -8, LFA 22 0 0, LH 0 0 0",
		"2 in -, UT 6 -34 0, HE -2 28 0, RUA 80 -4.9 -52.9, RFA 76.5 0 0, RH 30.2 7.7 -9.6, LUA 52 0 14, LFA 40 0 0, LH 0 0 0",
		"4 out Hit, UT -12 14 0, HE 4 -10 0, RUA 20.3 11.1 -44.8, RFA 118.2 0 0, RH -22.5 12.1 12, LUA -10 0 -28, LFA 40 0 0, LH 0 0 0",
		"7 smooth -, UT -14 48 0, HE 6 -36 0, RUA -5.3 20.2 -29.7, RFA 91.7 0 0, RH -15.3 8.1 -3.7, LUA -34 0 -34, LFA 34 0 0, LH 0 0 0",
		"13 smooth -, UT 0 0 0, HE 0 0 0, RUA 22.7 -25 -18.5, RFA 46 0 0, RH 48.4 21 -34.7, LUA 14 0 -8, LFA 22 0 0, LH 0 0 0",
	},
	{
		"SGI_SwingBack",
		"Action2",
		false,
		"0 smooth -, UT 0 0 0, HE 0 0 0, RUA 22.7 -25 -18.5, RFA 46 0 0, RH 48.4 21 -34.7, LUA 14 0 -8, LFA 22 0 0, LH 0 0 0",
		"2 in -, UT -4 42 0, HE 2 -34 0, RUA 3.1 37.6 -14.2, RFA 84 0 0, RH 21 20.8 -24.6, LUA -26 0 -30, LFA 40 0 0, LH 0 0 0",
		"4 out Hit, UT -10 -8 0, HE 4 6 0, RUA 31.6 30.3 -17.8, RFA 89 0 0, RH -23.7 24.9 2.6, LUA 20 0 -14, LFA 40 0 0, LH 0 0 0",
		"7 smooth -, UT 4 -44 0, HE 0 34 0, RUA 98.4 14.5 -117.3, RFA 11 0 0, RH 25.2 25.5 -19.7, LUA 58 0 10, LFA 46 0 0, LH 0 0 0",
		"13 smooth -, UT 0 0 0, HE 0 0 0, RUA 22.7 -25 -18.5, RFA 46 0 0, RH 48.4 21 -34.7, LUA 14 0 -8, LFA 22 0 0, LH 0 0 0",
	},
}

local PARENTS = {
	{ "LowerTorso", "HumanoidRootPart" },
	{ "UpperTorso", "LowerTorso" },
	{ "Head", "UpperTorso" },
	{ "LeftUpperArm", "UpperTorso" },
	{ "LeftLowerArm", "LeftUpperArm" },
	{ "LeftHand", "LeftLowerArm" },
	{ "RightUpperArm", "UpperTorso" },
	{ "RightLowerArm", "RightUpperArm" },
	{ "RightHand", "RightLowerArm" },
	{ "LeftUpperLeg", "LowerTorso" },
	{ "LeftLowerLeg", "LeftUpperLeg" },
	{ "LeftFoot", "LeftLowerLeg" },
	{ "RightUpperLeg", "LowerTorso" },
	{ "RightLowerLeg", "RightUpperLeg" },
	{ "RightFoot", "RightLowerLeg" },
}
local SHORT = {
	LT = "LowerTorso",
	UT = "UpperTorso",
	HE = "Head",
	LUA = "LeftUpperArm",
	LFA = "LeftLowerArm",
	LH = "LeftHand",
	RUA = "RightUpperArm",
	RFA = "RightLowerArm",
	RH = "RightHand",
	LTH = "LeftUpperLeg",
	LSH = "LeftLowerLeg",
	LF = "LeftFoot",
	RTH = "RightUpperLeg",
	RSH = "RightLowerLeg",
	RF = "RightFoot",
	Root = "Root",
}
-- In and Out of PoseEasingDirection are the other way round than everywhere else in Roblox.
local EASE = { ["in"] = "Out", out = "In", smooth = "InOut" }

local BuildAnims = {}

local function frameOf(line)
	return tonumber(line:match("^%d+"))
end

local function keyframe(line)
	local frame, ease, marker = line:match("^(%d+) (%l+) ([%a%-]+)")
	local angles = {}
	for joint, x, y, z in line:gmatch(", (%a+) (%S+) (%S+) ([^,%s]+)") do
		angles[SHORT[joint]] = { tonumber(x), tonumber(y), tonumber(z) }
	end
	local key = Instance.new("Keyframe")
	key.Name = "F" .. frame
	key.Time = frame / 30
	local poses = {}
	local function pose(joint)
		if poses[joint] then
			return poses[joint]
		end
		local new = Instance.new("Pose")
		new.Name = joint
		new.EasingStyle = Enum.PoseEasingStyle.Cubic
		new.EasingDirection = Enum.PoseEasingDirection[EASE[ease]]
		local turn = angles[joint]
		-- Joints without angles only hold the tree together: weight 0, so walking goes on in the legs.
		new.Weight = if turn then 1 else 0
		if turn then
			new.CFrame = CFrame.Angles(0, 0, math.rad(turn[3]))
				* CFrame.Angles(0, math.rad(turn[2]), 0)
				* CFrame.Angles(math.rad(turn[1]), 0, 0)
		end
		if joint == "LowerTorso" and angles.Root then
			new.CFrame = CFrame.new(unpack(angles.Root)) * new.CFrame
		end
		poses[joint] = new
		for _, pair in PARENTS do
			if pair[1] == joint then
				new.Parent = pose(pair[2])
			end
		end
		return new
	end
	pose("HumanoidRootPart").Parent = key
	for joint in angles do
		if joint ~= "Root" then
			pose(joint)
		end
	end
	if marker ~= "-" then
		local mark = Instance.new("KeyframeMarker")
		mark.Name = marker
		key:AddMarker(mark)
	end
	return key
end

function BuildAnims.all()
	local storage = game:GetService("ReplicatedStorage")
	local folder = storage:FindFirstChild("SGIAnims") or Instance.new("Folder")
	folder.Name = "SGIAnims"
	local report = {}
	for _, clip in CLIPS do
		local sequence = Instance.new("KeyframeSequence")
		sequence.Name = clip[1]
		sequence.Priority = Enum.AnimationPriority[clip[2]]
		sequence.Loop = clip[3]
		for index = 4, #clip do
			keyframe(clip[index]).Parent = sequence
		end
		local old = folder:FindFirstChild(clip[1])
		if old then
			old:Destroy()
		end
		sequence.Parent = folder
		table.insert(report, `{clip[1]}: {#clip - 3} keys, {frameOf(clip[#clip]) / 30} s`)
	end
	folder.Parent = storage
	return table.concat(report, "\n")
end

return BuildAnims
