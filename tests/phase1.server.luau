--!strict
-- Test-only geometry, ownership, locomotion, and real multiplayer lifecycle checks.
local Players = game:GetService("Players")
local TestService = game:GetService("StudioTestService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("ZombieMergeShared")
local Server = game:GetService("ServerScriptService"):WaitForChild("ZombieMergeServer")
local Config = require(Shared.GameConfig)
local Layout = require(Shared.PlotLayout)
local Allocator = require(Server.PlotAllocator)
local PlotService = require(Server.PlotService)
local Groups = require(Server.CollisionGroups)
local count = 0
local args = nil
pcall(function() args = TestService:GetTestArgs() end)
local multiplayer = type(args) == "table" and args.Phase == "Phase1Multiplayer"
local completed = false

local function check(condition: boolean, message: string)
	assert(condition, message)
	count += 1
end

local function awaitCondition(callback, message: string, timeout: number?)
	local deadline = os.clock() + (timeout or 15)
	while not callback() and os.clock() < deadline do task.wait(0.05) end
	check(callback(), message)
end

local function checkCamera(origin: Vector3)
	for _, viewport in { Vector2.new(1280, 720), Vector2.new(812, 375), Vector2.new(375, 812) } do
		local camera = Layout.overview(origin, viewport)
		local tangent = math.tan(math.rad(Config.Camera.FieldOfView) / 2)
		for _, x in { -Config.Plots.Width / 2, Config.Plots.Width / 2 } do
			for _, z in { -Config.Plots.Depth / 2, Config.Plots.Depth / 2 } do
				local point = camera:PointToObjectSpace(origin + Vector3.new(x, Config.Plots.GroundTop, z))
				check(point.Z < 0, "plot is behind the camera")
				check(math.abs(point.X / (-point.Z * tangent * viewport.X / viewport.Y)) < 0.98,
					"plot clips horizontally")
				check(math.abs(point.Y / (-point.Z * tangent)) < 0.98, "plot clips vertically")
			end
		end
	end
end

local function walkRoute(player: Player, plot: Model)
	local original = player.Character
	check(original ~= nil, "route probe needs a spawned avatar")
	local oldArchivable = original.Archivable
	original.Archivable = true
	local probe = original:Clone()
	original.Archivable = oldArchivable
	probe.Name = "Phase1RouteProbe"
	for _, item in probe:GetDescendants() do
		if item:IsA("LuaSourceContainer") then item:Destroy()
		elseif item:IsA("BasePart") then item.CollisionGroup = Groups.Enemies end
	end
	local humanoid = probe:FindFirstChildOfClass("Humanoid")
	local root = probe:FindFirstChild("HumanoidRootPart")
	check(humanoid ~= nil and root ~= nil, "probe rig is incomplete")
	humanoid.WalkSpeed = 24
	local elevation = humanoid.HipHeight + root.Size.Y / 2 + 0.2
	probe:PivotTo(CFrame.new(plot.Waypoints["01"].Position + Vector3.new(0, elevation, 0)))
	probe.Parent = workspace
	root:SetNetworkOwner(nil)
	local ok, problem = pcall(function()
		for index = 2, Config.Plots.WaypointCount do
			local target = plot.Waypoints[string.format("%02d", index)].Position + Vector3.new(0, elevation, 0)
			humanoid:MoveTo(target)
			awaitCondition(function()
				local delta = root.Position - target
				return Vector2.new(delta.X, delta.Z).Magnitude < 2
			end, "route probe was blocked at waypoint " .. index, 5)
		end
	end)
	probe:Destroy()
	check(ok, tostring(problem))
end

local function run()
	awaitCondition(function() return Shared:GetAttribute("PlotsReady") == true end, "plots did not initialize")
	local map = workspace:WaitForChild("ZombieDefenseMap")
	check(#map.Plots:GetChildren() == Config.Plots.Count, "incorrect plot count")
	for index = 1, Config.Plots.Count do
		local plot = map.Plots[Layout.plotId(index)]
		local origin = Layout.origin(index)
		check(plot:GetAttribute("Origin") == origin, "incorrect plot origin")
		check(#plot.Slots:GetChildren() == Config.Placement.Rows * Config.Placement.Columns, "incorrect slot count")
		check(#plot.Waypoints:GetChildren() == Config.Plots.WaypointCount, "incorrect waypoint count")
		for slotIndex = 1, Config.Placement.Rows * Config.Placement.Columns do
			local slot = plot.Slots[string.format("Slot_%02d", slotIndex)]
			local position = slot.Position - origin
			check(not slot.CanCollide and not slot.CanTouch, "slot marker blocks movement")
			check(slot:GetAttribute("SlotIndex") == slotIndex and slot:GetAttribute("PlotId") == plot.Name,
				"slot metadata does not identify its own plot")
			check(math.abs(position.X) + slot.Size.X / 2 < Config.Plots.Width / 2
				and math.abs(position.Z) + slot.Size.Z / 2 < Config.Plots.Depth / 2, "slot leaves plot boundaries")
			for order = 1, Config.Plots.WaypointCount - 1 do
				local from = Layout.waypointPosition(origin, order)
				local to = Layout.waypointPosition(origin, order + 1)
				local offset = Vector3.new(slot.Position.X - from.X, 0, slot.Position.Z - from.Z)
				local segment = to - from
				local nearest = segment * math.clamp(offset:Dot(segment) / segment:Dot(segment), 0, 1)
				check((offset - nearest).Magnitude > (slot.Size.X + Config.Plots.LaneWidth) / 2,
					"slot " .. slotIndex .. " overlaps route segment " .. order)
			end
		end
		local filter = RaycastParams.new()
		filter.FilterType = Enum.RaycastFilterType.Include
		filter.FilterDescendantsInstances = { map }
		filter.RespectCanCollide = true
		filter.CollisionGroup = Groups.Enemies
		for order = 1, Config.Plots.WaypointCount - 1 do
			local from = plot.Waypoints[string.format("%02d", order)].Position + Vector3.new(0, 2.1, 0)
			local to = plot.Waypoints[string.format("%02d", order + 1)].Position + Vector3.new(0, 2.1, 0)
			check(workspace:Blockcast(CFrame.new(from), Vector3.new(3, 4, 3), to - from, filter) == nil,
				"enemy corridor has an obstruction")
		end
		local facing = Layout.frame(origin)
		local localSpawn = facing:PointToObjectSpace(plot.PlayerSpawn.Position)
		local localCore = facing:PointToObjectSpace(plot.Core.Position)
		local localExit = facing:PointToObjectSpace(plot.Waypoints["03"].Position)
		local localCamera = facing:PointToObjectSpace(Layout.overview(origin, Vector2.new(1280, 720)).Position)
		check(math.abs(localSpawn.X - localExit.X) < 0.01 and math.abs(localSpawn.X - localCore.X) < 0.01,
			"spawn, core and visible breach do not share an axis")
		check(math.abs(localCamera.X - localSpawn.X) < 0.01 and localCamera.Z > localSpawn.Z
			and localSpawn.Z > localCore.Z and localCore.Z > localExit.Z, "camera is not behind the defense")
		checkCamera(origin)
	end
	check(not workspace:CollisionGroupsAreCollidable(Groups.Characters, Groups.Enemies), "players can block enemies")
	check(not workspace:CollisionGroupsAreCollidable(Groups.Characters, Groups.Characters), "players can block each other")
	check(Config.Base.LossCondition == "CoreHealthDepleted", "loss condition differs from agreed design")

	local allocator = Allocator.new({ "a", "b" })
	check(allocator:claim(-1) == "a", "first claim failed")
	check(allocator:claim(-1) == "a", "repeat claim consumed another plot")
	check(allocator:claim(-2) == "b", "second owner did not get a separate plot")
	check(allocator:claim(-3) == nil, "allocator exceeded capacity")
	check(allocator:release(-99) == nil, "unassigned owner released a plot")
	check(allocator:release(-1) == "a", "owner release failed")
	check(allocator:claim(-3) == "a", "released plot was not reused")
	check(allocator:claim(-2) == "b", "release affected the other owner")
	check(not pcall(Allocator.new, { "a", "a" }), "duplicate plot IDs accepted")
	check(not pcall(function() allocator:claim(0) end), "invalid owner accepted")

	awaitCondition(function()
		local list = Players:GetPlayers()
		return #list >= (if multiplayer then 2 else 1) and list[1]:GetAttribute("PlotStatus") == "Ready"
	end, "players did not spawn")
	local players = Players:GetPlayers()
	local first = players[1]
	awaitCondition(function() return first.Character and first.Character:FindFirstChild("HumanoidRootPart") end,
		"first character did not load")
	local firstPlot = PlotService.getPlot(first)
	check(firstPlot ~= nil, "first player has no server assignment")
	check(PlotService.ownsSlot(first, firstPlot.Slots.Slot_01), "own slot rejected")
	for _, plot in map.Plots:GetChildren() do
		if plot ~= firstPlot then
			check(not PlotService.ownsSlot(first, plot.Slots.Slot_01), "foreign slot accepted")
		end
	end
	for _, item in first.Character:GetDescendants() do
		if item:IsA("BasePart") then check(item.CollisionGroup == Groups.Characters, "character group missing") end
	end
	awaitCondition(function()
		return (first.Character.HumanoidRootPart.Position - firstPlot.PlayerSpawn.Position).Magnitude < 12
	end, "character spawned outside its base")
	walkRoute(first, firstPlot)

	if multiplayer then
		local second = players[2]
		awaitCondition(function() return PlotService.getPlot(second) ~= nil end, "second player has no assignment")
		local secondPlot = PlotService.getPlot(second)
		check(firstPlot ~= secondPlot, "real players share a plot")
		check(firstPlot:GetAttribute("OwnerUserId") == first.UserId
			and secondPlot:GetAttribute("OwnerUserId") == second.UserId, "plot owner differs from player")
		check(PlotService.getSession(first) ~= PlotService.getSession(second), "sessions are shared")
		PlotService.getSession(first).Health = 37
		check(PlotService.getSession(second).Health == Config.Base.MaxHealth, "session HP leaked")
		local marker = Instance.new("Folder")
		marker.Name = "Phase1CleanupProbe"
		marker.Parent = firstPlot.Towers
		local releasedId = firstPlot.Name
		first:Kick("Phase 1 test: checking plot release")
		awaitCondition(function() return first.Parent ~= Players and firstPlot:GetAttribute("OwnerUserId") == 0 end,
			"departure did not release the plot")
		check(PlotService.getSession(first) == nil, "departed session retained")
		check(#firstPlot.Towers:GetChildren() == 0, "departed plot retained runtime objects")
		check(secondPlot:GetAttribute("OwnerUserId") == second.UserId, "departure affected the other player")
		TestService:AddPlayers(1)
		local replacement = nil
		awaitCondition(function()
			for _, player in Players:GetPlayers() do
				if player ~= second and player:GetAttribute("PlotStatus") == "Ready" then replacement = player; return true end
			end
			return false
		end, "replacement player did not join", 20)
		check(PlotService.getPlot(replacement).Name == releasedId, "real replacement did not reuse released plot")
		check(PlotService.getSession(replacement).Health == Config.Base.MaxHealth, "replacement inherited old HP")
	end
	Shared:SetAttribute("Phase1TestsPassed", count)
	print("[ZombieMergeDefense] Phase 1 verification passed: " .. count .. " checks")
	return { passed = true, checks = count, realMultiplayer = multiplayer }
end

if multiplayer then
	task.delay(55, function()
		if not completed then TestService:EndTest({ passed = false, error = "Phase 1 test timeout" }) end
	end)
end
local ok, result = xpcall(run, debug.traceback)
completed = true
if multiplayer then
	TestService:EndTest(if ok then result else { passed = false, error = tostring(result) })
else
	assert(ok, tostring(result))
end
