--!strict
-- Turns wave points into a list of robots, split into groups that arrive one after another.

local WavePlanner = {}

export type Costs = { [string]: { Cost: number } }

local function pick(mix: { [string]: number }, costs: any, budget: number, random: Random): string?
	local names: { string } = {}
	local total = 0
	for name, weight in mix do
		if costs[name].Cost <= budget then
			table.insert(names, name)
			total += weight
		end
	end
	if total <= 0 then
		return nil
	end
	table.sort(names) -- dictionary order is not stable; keep results repeatable for one seed
	local roll = random:NextNumber() * total
	for _, name in names do
		roll -= mix[name]
		if roll <= 0 then
			return name
		end
	end
	return names[#names]
end

function WavePlanner.plan(budget: number, mix: { [string]: number }, costs: any, random: Random): { string }
	local list: { string } = {}
	local left = math.floor(budget)
	while left > 0 do
		local name = pick(mix, costs, left, random)
		if not name then
			break
		end
		table.insert(list, name)
		left -= costs[name].Cost
	end
	return list
end

function WavePlanner.scaledBudget(base: number, players: number, perExtra: number): number
	return math.floor(base * (1 + math.max(0, players - 1) * perExtra) + 0.5)
end

-- Spread the list over `groups` groups, first group first.
function WavePlanner.split(list: { string }, groups: number): { { string } }
	local result: { { string } } = {}
	groups = math.max(1, math.min(groups, #list))
	for i = 1, groups do
		result[i] = {}
	end
	for i, name in list do
		table.insert(result[(i - 1) % groups + 1], name)
	end
	return result
end

return WavePlanner
