--!strict
-- The only client entry point: starts the controllers in order.

local Controllers = script.Parent:WaitForChild("Controllers")

for _, name in
	{
		"HudController",
		"ScreenController",
		"SGIController",
		"FxController",
		"WaterController",
		"FloorController",
		"MachineController",
		"RobotController",
		"MoveController",
		"WeaponController",
		"MinimapController",
	}
do
	local controller = require(Controllers:WaitForChild(name) :: any) :: { start: () -> () }
	local ok, message = pcall(controller.start)
	if not ok then
		warn(`{name} did not start: {message}`) -- one broken screen must not stop the others
	end
end
