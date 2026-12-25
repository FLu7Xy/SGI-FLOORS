--!strict
-- The buttons of the special moves (dash, strong attack). On touch screens they are round thumb buttons next to
-- ATTACK and jump. With keyboard or gamepad they are small signs beside the health bar that show the key.
-- Both show the cooldown: the dark cover shrinks until the move is ready again.

local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Make = require(script.Parent.Make)

local MoveButtons = {}

-- Distances from the bottom right corner on touch screens: x, y, size. Small = phones.
export type Spot = { Small: Vector3, Large: Vector3 }
export type Slot = {
	Button: TextButton,
	setText: (string) -> (),
	cooldown: (number) -> (), -- seconds, starting now
}

local SIGN = 50 -- pixels
local GAP = 6
local BESIDE_HEALTH = 198 -- half of the health bar and a little space, see HudController

local screen: ScreenGui? = nil
local signs = 0

local function keyName(action: InputAction): string
	local input = UserInputService.PreferredInput
	for _, binding in action:GetChildren() do
		if
			binding:IsA("InputBinding")
			and binding.Name == (if input == Enum.PreferredInput.Gamepad then "Gamepad" else "Keyboard")
		then
			local name = UserInputService:GetStringForKeyCode(binding.KeyCode)
			return if name ~= "" then name else binding.KeyCode.Name:gsub("Button", "")
		end
	end
	return ""
end

function MoveButtons.new(action: InputAction, text: string, color: Color3, spot: Spot): Slot
	local parent = screen or Make.screen("Moves", 2)
	screen = parent
	local index = signs
	signs += 1

	local button: TextButton = Make.new("TextButton", {
		Name = action.Name,
		Text = "",
		BackgroundColor3 = color,
		BackgroundTransparency = 0.35,
		AutoButtonColor = true,
		ClipsDescendants = true,
	}, parent)
	local corner: UICorner = Make.new("UICorner", {}, button)
	local cover: Frame = Make.new("Frame", {
		Name = "Cover",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.fromScale(1, 0),
		BackgroundColor3 = Make.Panel,
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
	}, button)
	local coverCorner: UICorner = Make.new("UICorner", {}, cover)
	local key = Make.label({
		Name = "Key",
		Position = UDim2.fromScale(0.1, 0.08),
		Size = UDim2.fromScale(0.8, 0.5),
		ZIndex = 2,
	}, button)
	local label = Make.label({ Name = "Label", Text = text, ZIndex = 2 }, button)

	local function arrange()
		local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		if touch then
			local size = parent.AbsoluteSize
			local at = if math.min(size.X, size.Y) <= 500 then spot.Small else spot.Large
			button.AnchorPoint = Vector2.new(1, 1)
			button.Position = UDim2.new(1, -at.X, 1, -at.Y)
			button.Size = UDim2.fromOffset(at.Z, at.Z)
			label.Position = UDim2.fromScale(0.08, 0.3)
			label.Size = UDim2.fromScale(0.84, 0.4)
		else
			button.AnchorPoint = Vector2.new(0, 1)
			button.Position = UDim2.new(0.5, BESIDE_HEALTH + index * (SIGN + GAP), 1, -8)
			button.Size = UDim2.fromOffset(SIGN, SIGN)
			label.Position = UDim2.fromScale(0.06, 0.62)
			label.Size = UDim2.fromScale(0.88, 0.28)
			key.Text = keyName(action)
		end
		local round = if touch then UDim.new(1, 0) else UDim.new(0, 8)
		corner.CornerRadius = round
		coverCorner.CornerRadius = round
		key.Visible = not touch
		-- Only touch screens press it with a finger. A mouse click there should still attack.
		button.Active = touch
		button.Interactable = touch
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(arrange)
	parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(arrange)
	action.ChildAdded:Connect(arrange) -- the keys are bound after the button exists
	arrange()

	local startedAt, length = 0, 0
	local running: RBXScriptConnection? = nil
	return {
		Button = button,
		setText = function(new: string)
			label.Text = new
		end,
		cooldown = function(seconds: number)
			startedAt, length = os.clock(), seconds
			if running then
				return
			end
			running = RunService.Heartbeat:Connect(function()
				local left = if length > 0 then 1 - (os.clock() - startedAt) / length else 0
				cover.Size = UDim2.fromScale(1, math.clamp(left, 0, 1))
				if left <= 0 and running then
					running:Disconnect()
					running = nil
				end
			end)
		end,
	}
end

return MoveButtons
