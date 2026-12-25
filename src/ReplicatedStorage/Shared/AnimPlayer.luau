--!strict
-- Plays the clips of ReplicatedStorage.SGIAnims by name. Use it on the client for the player's own body: Roblox shows
-- the animation to everybody else by itself. Every clip is loaded once per body and then used again.

local ContentProvider = game:GetService("ContentProvider")
local KeyframeSequenceProvider = game:GetService("KeyframeSequenceProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local AnimConfig = require(script.Parent.Config.AnimConfig)

local AnimPlayer = {}

local animations: { [string]: Animation } = {}
local tracks: { [Animator]: { [string]: AnimationTrack } } = {}
local missing: { [string]: boolean } = {}

local function sequence(name: string): KeyframeSequence?
	local folder = ReplicatedStorage:WaitForChild(AnimConfig.Folder, 10)
	local found = folder and folder:FindFirstChild(name)
	return if found and found:IsA("KeyframeSequence") then found else nil
end

local function idOf(name: string): string?
	local uploaded = AnimConfig.Uploaded[name]
	if uploaded and uploaded ~= "" then
		return uploaded
	end
	local source = sequence(name)
	if RunService:IsStudio() and source then
		local ok, id = pcall(function()
			return KeyframeSequenceProvider:RegisterKeyframeSequence(source)
		end)
		if ok then
			return id
		end
	end
	return AnimConfig.Fallback[name]
end

local function animationFor(name: string): Animation?
	local known = animations[name]
	if known then
		return known
	end
	if missing[name] then
		return nil
	end
	local id = idOf(name)
	if not id then
		missing[name] = true
		warn(`AnimPlayer: {name} is not uploaded yet, so it cannot play here`)
		return nil
	end
	local animation = Instance.new("Animation")
	animation.Name = name
	animation.AnimationId = id
	animations[name] = animation
	return animation
end

local function trackFor(animator: Animator, name: string): AnimationTrack?
	local loaded = tracks[animator]
	if not loaded then
		loaded = {}
		tracks[animator] = loaded
		animator.Destroying:Once(function()
			tracks[animator] = nil
		end)
	end
	local known = loaded[name]
	if known then
		return known
	end
	local animation = animationFor(name)
	if not animation then
		return nil
	end
	local track = animator:LoadAnimation(animation)
	local source = sequence(name)
	if source then
		track.Priority = source.Priority
		track.Looped = source.Loop
	end
	loaded[name] = track
	return track
end

-- Loads the clips early, so that the first swing does not start late.
function AnimPlayer.preload(animator: Animator)
	local list: { Instance } = {}
	for name in AnimConfig.Uploaded do
		if trackFor(animator, name) then
			table.insert(list, animations[name])
		end
	end
	ContentProvider:PreloadAsync(list)
end

-- Starts the clip from the beginning. fade = seconds until it fully covers what played before.
function AnimPlayer.play(animator: Animator, name: string, fade: number, speed: number?): AnimationTrack?
	local track = trackFor(animator, name)
	if track then
		if track.IsPlaying and not track.Looped then
			track:Stop(0)
		end
		track:Play(fade, 1, speed or 1)
	end
	return track
end

function AnimPlayer.stop(animator: Animator, name: string, fade: number)
	local loaded = tracks[animator]
	local track = loaded and loaded[name]
	if track and track.IsPlaying then
		track:Stop(fade)
	end
end

return AnimPlayer
