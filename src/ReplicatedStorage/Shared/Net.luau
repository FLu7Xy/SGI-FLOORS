--!strict
-- All remotes in one place. The server creates them, clients wait for them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local FOLDER_NAME = "Remotes"
local IS_SERVER = RunService:IsServer()

local folder: Instance
if IS_SERVER then
	local found = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
	if found then
		folder = found
	else
		folder = Instance.new("Folder")
		folder.Name = FOLDER_NAME
		folder.Parent = ReplicatedStorage
	end
else
	folder = ReplicatedStorage:WaitForChild(FOLDER_NAME)
end

local function get(className: string, name: string): any
	if not IS_SERVER then
		return folder:WaitForChild(name)
	end
	local found = folder:FindFirstChild(name)
	if found then
		return found
	end
	local remote = Instance.new(className :: any) :: Instance
	remote.Name = name
	remote.Parent = folder
	return remote
end

return {
	-- client -> server
	Attack = get("RemoteEvent", "Attack") :: RemoteEvent, -- (aimPoint: Vector3)
	Heavy = get("RemoteEvent", "Heavy") :: RemoteEvent, -- (step: "Start" | "Release" | "Cancel", aimPoint: Vector3?)
	Dash = get("RemoteEvent", "Dash") :: RemoteEvent, -- () only so that the others see the effect
	-- server -> client
	Fx = get("RemoteEvent", "Fx") :: RemoteEvent, -- (kind: string, data: table) must arrive: warnings, projectiles
	FastFx = get("UnreliableRemoteEvent", "FastFx") :: UnreliableRemoteEvent, -- (kind, data) may drop: tracers, hits
	Speak = get("RemoteEvent", "Speak") :: RemoteEvent, -- (text: string)
	Toast = get("RemoteEvent", "Toast") :: RemoteEvent, -- (text: string)
	Ride = get("RemoteEvent", "Ride") :: RemoteEvent, -- (seconds: number)
}
