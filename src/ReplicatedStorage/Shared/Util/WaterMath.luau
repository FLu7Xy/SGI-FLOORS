--!strict
-- The water height is a straight line between two heights over time. The server sends the line once and
-- everybody works out the same height from the shared clock, so nothing is sent every frame.

export type Segment = { From: number, To: number, Start: number, Duration: number }

local WaterMath = {}

function WaterMath.levelAt(segment: Segment, now: number): number
	if segment.Duration <= 0 then
		return segment.To
	end
	local alpha = math.clamp((now - segment.Start) / segment.Duration, 0, 1)
	return segment.From + (segment.To - segment.From) * alpha
end

-- How full a 4-stud water voxel is (0 to 1) when the water stands at `level`.
function WaterMath.voxelFill(voxelBottom: number, level: number, voxelSize: number): number
	return math.clamp((level - voxelBottom) / voxelSize, 0, 1)
end

return WaterMath
