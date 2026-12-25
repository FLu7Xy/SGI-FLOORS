--!strict
-- Small helper for building interface objects in code.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MinimapConfig = require(Shared.Config.MinimapConfig)

local Make = {}

Make.Panel = Color3.fromRGB(18, 22, 32)
Make.Text = Color3.fromRGB(240, 244, 250)
Make.Muted = Color3.fromRGB(160, 170, 185)
Make.Good = Color3.fromRGB(80, 220, 120)
Make.Bad = Color3.fromRGB(240, 80, 80)
Make.Water = Color3.fromRGB(80, 170, 255)
Make.Fuse = Color3.fromRGB(255, 215, 70)
Make.SGI = Color3.fromRGB(255, 80, 70)

function Make.new(className: string, properties: { [string]: any }, parent: Instance?): any
	local object = Instance.new(className :: any) :: any
	for name, value in properties do
		object[name] = value
	end
	if parent then
		object.Parent = parent
	end
	return object
end

function Make.screen(name: string, order: number, fullBleed: boolean?): ScreenGui
	local playerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
	return Make.new("ScreenGui", {
		Name = name,
		ResetOnSpawn = false,
		DisplayOrder = order,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		ScreenInsets = if fullBleed then Enum.ScreenInsets.None else Enum.ScreenInsets.CoreUISafeInsets,
	}, playerGui)
end

-- Size of the small map in pixels. The team list makes room for it on touch screens.
function Make.mapPixels(screen: ScreenGui): number
	local list = MinimapConfig.CornerPixels
	if UserInputService.PreferredInput ~= Enum.PreferredInput.Touch then
		return list.Computer
	end
	local size = screen.AbsoluteSize
	return if math.min(size.X, size.Y) <= 500 then list.Phone else list.Tablet
end

function Make.corner(parent: Instance, radius: number)
	Make.new("UICorner", { CornerRadius = UDim.new(0, radius) }, parent)
end

function Make.label(properties: { [string]: any }, parent: Instance): TextLabel
	local label = Make.new("TextLabel", {
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextColor3 = Make.Text,
		TextScaled = true,
		TextStrokeTransparency = 0.6,
	})
	for name, value in properties do
		label[name] = value
	end
	label.Parent = parent
	return label
end

-- A bar with a fill frame. Returns the frame and the fill.
function Make.bar(properties: { [string]: any }, color: Color3, parent: Instance): (Frame, Frame)
	local frame = Make.new("Frame", {
		BackgroundColor3 = Make.Panel,
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
	})
	for name, value in properties do
		frame[name] = value
	end
	Make.corner(frame, 6)
	local fill = Make.new("Frame", {
		Name = "Fill",
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
	}, frame)
	Make.corner(fill, 6)
	frame.Parent = parent
	return frame, fill
end

return Make
