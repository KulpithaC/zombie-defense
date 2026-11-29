--!strict

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("ZombieMergeShared")
local Config = require(Shared.GameConfig)
local Layout = require(Shared.PlotLayout)
local Outpost = require(script.Parent.Outpost)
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
	gui.Size = if name == "CoreLabel" then UDim2.fromOffset(111, 28) else UDim2.fromOffset(180, 34)
	gui.StudsOffset = Vector3.new(0, if name == "CoreLabel" then 3.5 else 5, 0)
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
		for _, key in keys do
			local value = settings[key]
			if type(value) == "table" then
				for _, coordinate in value do table.insert(pieces, key .. "=" .. tostring(coordinate)) end
			else
				table.insert(pieces, key .. "=" .. tostring(value))
			end
		end
	end
	return table.concat(pieces, ":")
end

function Graybox.build(): Model
	assert(not game:GetService("RunService"):IsRunning(), "Use Graybox.ensure during runtime")
	return Graybox.ensure(true)
end

function Graybox.ensure(rebuild: boolean?): Model
	Outpost.light()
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
		local frame = Layout.frame(origin)
		local plot = Instance.new("Model")
		plot.Name = Layout.plotId(index)
		plot:SetAttribute("PlotId", plot.Name)
		plot:SetAttribute("Origin", origin)
		plot:SetAttribute("OwnerUserId", 0)
		plot.Parent = plotsFolder
		local ground = part(plot, "Ground", Vector3.new(Plots.Width, 2, Plots.Depth),
			origin + Vector3.new(0, Plots.GroundTop - 1, 0), Palette.Ground, true)
		ground.Material = Enum.Material.Ground
		ground.Color = Color3.fromRGB(87, 100, 66)
		plot.PrimaryPart = ground
		local waypoints = folder(plot, "Waypoints")
		for order = 1, Plots.WaypointCount do
			local waypoint = part(waypoints, string.format("%02d", order), Vector3.one,
				Layout.waypointPosition(origin, order), Palette.Danger, false)
			waypoint.Transparency = 1
			waypoint.CanQuery = false
			waypoint:SetAttribute("Order", order)
		end
		local core = part(plot, "Core", Vector3.new(10, 6, 10),
			frame:PointToWorldSpace(Vector3.new(Plots.CoreX, Plots.GroundTop + 3, Plots.CoreZ)), Color3.fromRGB(103, 123, 122), true)
		core.Material = Enum.Material.Metal
		part(plot, "CoreBeacon", Vector3.new(6, 0.35, 4),
			frame:PointToWorldSpace(Vector3.new(Plots.CoreX, Plots.GroundTop + 6.25, Plots.CoreZ)), Palette.Accent, false).Material = Enum.Material.Neon
		billboard(core, "CoreLabel", "POWER CORE", Palette.Text)
		local slots = folder(plot, "Slots")
		for slot = 1, Config.Placement.Rows * Config.Placement.Columns do
			local position = Layout.slotPosition(origin, slot)
			local tile = part(slots, string.format("Slot_%02d", slot),
				Vector3.new(Config.Placement.SlotSize, 0.2, Config.Placement.SlotSize), position, Palette.Slot, false)
			tile.CFrame = CFrame.new(position) * frame.Rotation
			tile.CanQuery = true
			tile.Material = Enum.Material.DiamondPlate
			tile.Color = if slot % 2 == 0 then Palette.Slot else Palette.Slot:Lerp(Palette.Ground, 0.23)
			tile:SetAttribute("SlotIndex", slot)
			tile:SetAttribute("PlotId", plot.Name)
		end
		local spawn = Instance.new("SpawnLocation")
		spawn.Name = "PlayerSpawn"
		spawn.Size = Vector3.new(12, 0.2, 10)
		spawn.CFrame = frame * CFrame.new(Plots.SpawnX, Plots.GroundTop + 0.1, Plots.SpawnZ)
		spawn.Color = Palette.Slot
		spawn.Material = Enum.Material.SmoothPlastic
		spawn.Anchored = true
		spawn.CanCollide = false
		spawn.CanTouch = false
		spawn.Neutral = true
		spawn.Duration = 0
		spawn.Parent = plot
		local armoryFrame = frame * CFrame.new(-19, Plots.GroundTop, Plots.SpawnZ + 2)
		local function fixture(name, size, offset, color, solid)
			local piece = part(plot, name, size, armoryFrame:PointToWorldSpace(offset), color, solid)
			piece.CFrame = CFrame.new(piece.Position) * armoryFrame.Rotation
			piece.Material = Enum.Material.Metal
			return piece
		end
		local counter = fixture("ArmoryCounter", Vector3.new(10, 3, 3), Vector3.new(0, 1.5, 0), Palette.Slot, true)
		fixture("ArmoryTop", Vector3.new(10.4, .35, 3.4), Vector3.new(0, 3.15, 0), Palette.Core, true)
		for _, x in { -4.6, 4.6 } do
			fixture("ArmoryPost", Vector3.new(.5, 3.6, .5), Vector3.new(x, 4.8, -.75), Palette.Core, false)
		end
		local canopy = fixture("ArmoryCanopy", Vector3.new(11, .48, 4.5), Vector3.new(0, 6.7, -.35), Palette.Slot, false)
		fixture("ArmoryTrim", Vector3.new(10.5, .18, .3), Vector3.new(0, 6.48, 1.85), Palette.Accent, false).Material = Enum.Material.Neon
		local sign = fixture("ArmorySign", Vector3.new(9.6, 1.45, .22), Vector3.new(0, 7.35, 1.25), Palette.Lane, false)
		Outpost.sign(sign, Enum.NormalId.Front, "ARMORY", Palette.Accent)
		Outpost.sign(sign, Enum.NormalId.Back, "ARMORY", Palette.Accent)
		Outpost.sign(canopy, Enum.NormalId.Top, "ARMORY", Palette.Accent)
		billboard(spawn, "OwnerLabel", string.format("BASE %02d · AVAILABLE", index), Palette.Text)
		Outpost.decoratePlot(plot, origin, index)
		for _, name in { "Towers", "Enemies", "Projectiles" } do
			folder(plot, name)
		end
	end
	Outpost.build(root)
	-- Construct completely before replacing only our own managed model.
	if previous then previous:Destroy() end
	root.Parent = workspace
	return root
end

return table.freeze(Graybox)
