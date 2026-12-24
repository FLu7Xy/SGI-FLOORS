--!strict
-- SGI's voice: picks a line for a moment and sends it to everybody.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)
local SGIConfig = require(Shared.Config.SGIConfig)

local SGIService = {}

local lastPicked: { [string]: number } = {}
local random = Random.new()

function SGIService.say(moment: string)
	local lines = SGIConfig.Lines[moment]
	if not lines then
		return
	end
	local pick = random:NextInteger(1, #lines)
	if pick == lastPicked[moment] then
		pick = pick % #lines + 1
	end
	lastPicked[moment] = pick
	Net.Speak:FireAllClients(lines[pick])
end

return SGIService
