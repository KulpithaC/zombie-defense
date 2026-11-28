--!strict

local Config = require(script.Parent.GameConfig)
local Plots = Config.Plots
local Placement = Config.Placement
local PlotLayout = {}

function PlotLayout.plotId(index: number): string
	assert(index % 1 == 0 and index >= 1 and index <= Plots.Count, "invalid plot index")
	return string.format("plot-%02d", index)
end

function PlotLayout.origin(index: number): Vector3
	PlotLayout.plotId(index)
	local column = (index - 1) % Plots.Columns
	local row = math.floor((index - 1) / Plots.Columns)
	local rows = math.ceil(Plots.Count / Plots.Columns)
	return Vector3.new(
		(column - (Plots.Columns - 1) / 2) * Plots.SpacingX,
		0,
		(row - (rows - 1) / 2) * Plots.SpacingZ
	)
end

-- The two rows face the outer perimeter. Both defend toward local -Z.
function PlotLayout.frame(origin: Vector3): CFrame
	return CFrame.new(origin) * CFrame.Angles(0, if origin.Z > 0 then math.pi else 0, 0)
end

function PlotLayout.slotPosition(origin: Vector3, slot: number): Vector3
	assert(slot % 1 == 0 and slot >= 1 and slot <= Placement.Rows * Placement.Columns, "invalid slot")
	local pad = assert(Placement.PadPositions[slot], "invalid slot")
	return PlotLayout.frame(origin):PointToWorldSpace(Vector3.new(pad.X, Plots.GroundTop + 0.14, pad.Y))
end

function PlotLayout.waypointPosition(origin: Vector3, index: number): Vector3
	assert(index % 1 == 0 and index >= 1 and index <= Plots.WaypointCount, "invalid waypoint")
	local x = if index == 1 then Plots.LaneX - Plots.BreachTurn else Plots.LaneX
	local z = if index <= 2 then Plots.LaneStartZ - Plots.BreachDepth
		else Plots.LaneStartZ + (Plots.LaneEndZ - Plots.LaneStartZ) * ((index - 3) / (Plots.WaypointCount - 3))
	return PlotLayout.frame(origin):PointToWorldSpace(Vector3.new(x, Plots.GroundTop, z))
end

function PlotLayout.overview(origin: Vector3, viewport: Vector2): CFrame
	local target = origin + Vector3.new(0, Plots.GroundTop + 2, 0)
	local direction = PlotLayout.frame(origin):VectorToWorldSpace(Config.Camera.Direction)
	local basis = CFrame.lookAt(target + direction, target)
	local vertical = math.tan(math.rad(Config.Camera.FieldOfView) / 2)
	local horizontal = vertical * math.max(viewport.X, 1) / math.max(viewport.Y, 1)
	local distance = 1
	for _, x in { -Plots.Width / 2, Plots.Width / 2 } do
		for _, z in { -Plots.Depth / 2, Plots.Depth / 2 } do
			for _, y in { Plots.GroundTop, Plots.GroundTop + 12 } do
				local offset = origin + Vector3.new(x, y, z) - target
				local depth = offset:Dot(direction)
				distance = math.max(distance,
					math.abs(offset:Dot(basis.RightVector)) / horizontal + depth,
					math.abs(offset:Dot(basis.UpVector)) / vertical + depth)
			end
		end
	end
	return CFrame.lookAt(target + direction * distance * Config.Camera.FitMargin, target)
end

return table.freeze(PlotLayout)
