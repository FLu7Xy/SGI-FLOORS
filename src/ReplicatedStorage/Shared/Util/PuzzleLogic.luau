--!strict
-- Puzzle rules without any Roblox objects, so they can be tested outside Studio.

local PuzzleLogic = {}

-- Breakers: true = green. Flipping one also flips its direct neighbours.
function PuzzleLogic.flip(state: { boolean }, index: number)
	for i = index - 1, index + 1 do
		if state[i] ~= nil then
			state[i] = not state[i]
		end
	end
end

function PuzzleLogic.allOn(state: { boolean }): boolean
	for _, on in state do
		if not on then
			return false
		end
	end
	return true
end

-- Starts solved and flips `scramble` different breakers, so it can always be solved in that many moves.
function PuzzleLogic.newBreakers(count: number, scramble: number, random: Random): { boolean }
	local state = table.create(count, true)
	local order: { number } = {}
	for i = 1, count do
		order[i] = i
	end
	for i = count, 2, -1 do
		local j = random:NextInteger(1, i)
		order[i], order[j] = order[j], order[i]
	end
	for i = 1, math.min(scramble, count) do
		PuzzleLogic.flip(state, order[i])
	end
	if PuzzleLogic.allOn(state) then
		PuzzleLogic.flip(state, order[1])
	end
	return state
end

-- Colour order: never the same colour twice in a row, so every flash is easy to see.
function PuzzleLogic.newSequence(length: number, colours: number, random: Random): { number }
	local sequence: { number } = {}
	for i = 1, length do
		local pick = random:NextInteger(1, colours)
		if pick == sequence[i - 1] then
			pick = pick % colours + 1
		end
		sequence[i] = pick
	end
	return sequence
end

return PuzzleLogic
