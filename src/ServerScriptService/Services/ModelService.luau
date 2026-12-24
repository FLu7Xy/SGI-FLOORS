--!strict
-- Puts the models from ServerStorage.Models (made by tools/studio/BuildModels) over plain parts.
-- The plain part stays: it is the hit box, the prompt holder and the thing scripts move. Without templates, as in the
-- headless test, it simply stays visible.

local ServerStorage = game:GetService("ServerStorage")

local ModelService = {}

-- Covers `part` with the model called `name`. `offset` = where the model's origin sits, seen from the part.
-- Pieces with the attribute Pivot hang on a Motor6D named after them, so clients can move them.
function ModelService.dress(name: string, part: BasePart, offset: CFrame): boolean
	local models = ServerStorage:FindFirstChild("Models")
	local template = models and models:FindFirstChild(name)
	if not template then
		return false
	end
	local origin = part.CFrame * offset
	for _, source in template:GetChildren() do
		if source:IsA("BasePart") then
			local piece = source:Clone()
			piece.CFrame = origin * source.CFrame
			piece.Anchored = part.Anchored
			piece.Massless = true
			local pivot = source:GetAttribute("Pivot")
			if typeof(pivot) == "Vector3" then
				local motor = Instance.new("Motor6D")
				motor.Name = piece.Name
				motor.Part0 = part
				motor.Part1 = piece
				motor.C0 = offset * CFrame.new(pivot)
				motor.C1 = piece.CFrame:ToObjectSpace(origin * CFrame.new(pivot))
				motor.Parent = piece
			elseif not part.Anchored then
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = part
				weld.Part1 = piece
				weld.Parent = piece
			end
			piece.Parent = part
		end
	end
	part.Transparency = 1
	return true
end

return ModelService
