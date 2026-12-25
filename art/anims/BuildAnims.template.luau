--!nocheck
-- Makes the player's animation clips as KeyframeSequences in ReplicatedStorage.SGIAnims. Run it in Studio, edit mode:
--   require(game.ServerStorage.Tools.BuildAnims:Clone()).all()
-- Written by art/anims/mk_specs.py from art/anims/clips.py. Change the poses there, not here.

-- name, priority, loop, then one line per key: frame (30 per second), ease into the next key, marker or -,
-- and for every joint its angles in degrees. Root is a shift of the whole body in studs.
local CLIPS = {
	--CLIPS--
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
