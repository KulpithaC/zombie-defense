--!strict

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("ZombieMergeShared")
local Config = require(Shared.GameConfig)
local Layout = require(Shared.PlotLayout)
local Plots, Palette = Config.Plots, Config.Palette
local Graybox = { RootName = "ZombieDefenseMap" }
local MANAGED_BY = "ZombieDefenseGraybox"

local function part(parent: Instance, name: string, size: Vector3, position: Vector3, color: Color3, solid: boolean): Part
	local result = Instance.new("Part")
	result.Name = name
	result.Size = size
	result.Position = position
	result.Color = color
	result.Material = Enum.Material.SmoothPlastic
	result.Anchored = true
	result.CanCollide = solid
	result.CanQuery = solid
	result.CanTouch = false
	result.TopSurface = Enum.SurfaceType.Smooth
	result.BottomSurface = Enum.SurfaceType.Smooth
	result.Parent = parent
	return result
end

local function folder(parent: Instance, name: string): Folder
	local result = Instance.new("Folder")
	result.Name = name
	result.Parent = parent
	return result
end

local function billboard(parent: BasePart, name: string, text: string, color: Color3)
	local gui = Instance.new("BillboardGui")
	gui.Name = name
	gui.Size = UDim2.fromOffset(180, 38)
	gui.StudsOffset = Vector3.new(0, 7, 0)
	gui.MaxDistance = 230
	gui.AlwaysOnTop = true
	gui.Parent = parent
	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Palette.Lane
	label.BackgroundTransparency = 0.15
	label.TextColor3 = color
	label.Font = Enum.Font.GothamBold
	label.TextSize = 16
	label.Text = text
	label.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = label
end

local function signature(): string
	local pieces = { Config.FoundationRevision }
	for _, settings in { Plots, Config.Placement, Palette } do
		local keys = {}
		for key in settings do table.insert(keys, key) end
		table.sort(keys)
		for _, key in keys do table.insert(pieces, key .. "=" .. tostring(settings[key])) end
	end
	return table.concat(pieces, ":")
end

function Graybox.build(): Model
	assert(not game:GetService("RunService"):IsRunning(), "Use Graybox.ensure during runtime")
	return Graybox.ensure(true)
end

function Graybox.ensure(rebuild: boolean?): Model
	local previous = workspace:FindFirstChild(Graybox.RootName)
	if previous then
		assert(previous:IsA("Model") and previous:GetAttribute("ManagedBy") == MANAGED_BY,
			"Map namespace is occupied by an unrelated instance")
		if not rebuild and previous:GetAttribute("LayoutSignature") == signature() then
			return previous
		end
	end
	assert(Plots.Count > 0 and Plots.Count % 1 == 0 and Plots.Columns > 0 and Plots.Columns % 1 == 0,
		"invalid plot count or column count")
	assert(Plots.SpacingX > Plots.Width and Plots.SpacingZ > Plots.Depth, "plots must not overlap")
	assert(Plots.WaypointCount >= 2, "route needs at least two waypoints")
	local root = Instance.new("Model")
	root.Name = Graybox.RootName
	root:SetAttribute("ManagedBy", MANAGED_BY)
	root:SetAttribute("LayoutSignature", signature())
	local plotsFolder = folder(root, "Plots")
	for index = 1, Plots.Count do
		local origin = Layout.origin(index)
		local plot = Instance.new("Model")
		plot.Name = Layout.plotId(index)
		plot:SetAttribute("PlotId", plot.Name)
		plot:SetAttribute("Origin", origin)
		plot:SetAttribute("OwnerUserId", 0)
		plot.Parent = plotsFolder
		local ground = part(plot, "Ground", Vector3.new(Plots.Width, 2, Plots.Depth),
			origin + Vector3.new(0, Plots.GroundTop - 1, 0), Palette.Ground, true)
		ground.Material = Enum.Material.Concrete
		plot.PrimaryPart = ground
		part(plot, "NorthBoundary", Vector3.new(Plots.Width, 0.12, 0.5),
			origin + Vector3.new(0, Plots.GroundTop + 0.06, -Plots.Depth / 2), Palette.Slot, false)
		part(plot, "SouthBoundary", Vector3.new(Plots.Width, 0.12, 0.5),
			origin + Vector3.new(0, Plots.GroundTop + 0.06, Plots.Depth / 2), Palette.Slot, false)
		for _, x in { -Plots.Width / 2, Plots.Width / 2 } do
			part(plot, x < 0 and "WestBoundary" or "EastBoundary", Vector3.new(0.5, 0.12, Plots.Depth),
				origin + Vector3.new(x, Plots.GroundTop + 0.06, 0), Palette.Slot, false)
		end
		local laneLength = Plots.LaneEndZ - Plots.LaneStartZ + 8
		part(plot, "EnemyLane", Vector3.new(Plots.LaneWidth, 0.1, laneLength),
			origin + Vector3.new(Plots.LaneX, Plots.GroundTop + 0.05, (Plots.LaneStartZ + Plots.LaneEndZ) / 2),
			Palette.Lane, false)
		for _, side in { -1, 1 } do
			local railX = Plots.LaneX + side * (Plots.LaneWidth / 2 + 0.5)
			part(plot, "LaneEdge", Vector3.new(0.4, 0.16, laneLength),
				origin + Vector3.new(railX, Plots.GroundTop + 0.08, (Plots.LaneStartZ + Plots.LaneEndZ) / 2),
				Palette.Slot, false).Material = Enum.Material.Metal
			part(plot, "GatePost", Vector3.new(1.4, 6, 1.4),
				origin + Vector3.new(railX, Plots.GroundTop + 3, Plots.LaneStartZ - 3),
				Palette.Slot, false).Material = Enum.Material.Metal
			part(plot, "GateLamp", Vector3.new(1.45, 0.45, 1.45),
				origin + Vector3.new(railX, Plots.GroundTop + 5.7, Plots.LaneStartZ - 3),
				Palette.Danger, false).Material = Enum.Material.Neon
		end
		local waypoints = folder(plot, "Waypoints")
		for order = 1, Plots.WaypointCount do
			local waypoint = part(waypoints, string.format("%02d", order), Vector3.one,
				Layout.waypointPosition(origin, order), Palette.Danger, false)
			waypoint.Transparency = 1
			waypoint.CanQuery = false
			waypoint:SetAttribute("Order", order)
		end
		for _, z in { -24, -8, 8 } do
			for _, side in { -1, 1 } do
				local arrow = part(plot, "RouteArrow", Vector3.new(0.45, 0.12, 3),
					origin + Vector3.new(Plots.LaneX + side, Plots.GroundTop + 0.16, z), Palette.Danger, false)
				arrow.CFrame *= CFrame.Angles(0, math.rad(-45 * side), 0)
				arrow.CanQuery = false
			end
		end
		local entrance = part(plot, "EnemyEntry", Vector3.new(Plots.LaneWidth + 4, 0.2, 4),
			origin + Vector3.new(Plots.LaneX, Plots.GroundTop + 0.1, Plots.LaneStartZ - 3), Palette.Danger, false)
		billboard(entrance, "EntryLabel", "ZOMBIE ENTRY", Palette.Danger)
		local core = part(plot, "Core", Vector3.new(10, 6, 10),
			origin + Vector3.new(Plots.LaneX, Plots.GroundTop + 3, Plots.CoreZ), Palette.Core, true)
		core.Material = Enum.Material.Metal
		part(plot, "CoreBeacon", Vector3.new(6, 0.5, 6),
			origin + Vector3.new(Plots.LaneX, Plots.GroundTop + 6.25, Plots.CoreZ), Palette.Accent, false).Material = Enum.Material.Neon
		billboard(core, "CoreLabel", "BASE CORE", Palette.Text)
		local slots = folder(plot, "Slots")
		for slot = 1, Config.Placement.Rows * Config.Placement.Columns do
			local position = Layout.slotPosition(origin, slot)
			local tile = part(slots, string.format("Slot_%02d", slot),
				Vector3.new(Config.Placement.SlotSize, 0.2, Config.Placement.SlotSize), position, Palette.Slot, false)
			tile.CanQuery = true
			tile.Material = Enum.Material.DiamondPlate
			tile:SetAttribute("SlotIndex", slot)
			tile:SetAttribute("PlotId", plot.Name)
			local surface = Instance.new("SurfaceGui")
			surface.Name = "SlotNumber"
			surface.Face = Enum.NormalId.Top
			surface.CanvasSize = Vector2.new(128, 128)
			surface.Parent = tile
			local label = Instance.new("TextLabel")
			label.Size = UDim2.fromScale(1, 1)
			label.BackgroundTransparency = 1
			label.Text = string.format("%02d", slot)
			label.Font = Enum.Font.GothamBold
			label.TextSize = 52
			label.Rotation = 90
			label.TextColor3 = Palette.Text
			label.Parent = surface
		end
		local spawn = Instance.new("SpawnLocation")
		spawn.Name = "PlayerSpawn"
		spawn.Size = Vector3.new(12, 0.2, 10)
		spawn.Position = origin + Vector3.new(Plots.SpawnX, Plots.GroundTop + 0.1, Plots.SpawnZ)
		spawn.Color = Palette.Accent
		spawn.Material = Enum.Material.SmoothPlastic
		spawn.Anchored = true
		spawn.CanCollide = false
		spawn.CanTouch = false
		spawn.Neutral = true
		spawn.Duration = 0
		spawn.Parent = plot
		billboard(spawn, "OwnerLabel", string.format("BASE %02d · AVAILABLE", index), Palette.Text)
		for _, name in { "Towers", "Enemies", "Projectiles" } do
			folder(plot, name)
		end
	end
	-- Construct completely before replacing only our own managed model.
	if previous then previous:Destroy() end
	root.Parent = workspace
	return root
end

return table.freeze(Graybox)
