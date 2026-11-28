--!strict

local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("ZombieMergeShared")
local Config = require(Shared.GameConfig)
local BaseSession = require(script.Parent.BaseSession)
local PlotAllocator = require(script.Parent.PlotAllocator)
local Groups = require(script.Parent.CollisionGroups)
local PlotService = {}
local started = false
local allocator
local plots: { [string]: Model } = {}
local sessions = {}
local connections: { [number]: { RBXScriptConnection } } = {}
local characterConnections: { [number]: RBXScriptConnection } = {}
local waiting: { Player } = {}
local lifecycle = {}

local function label(plot: Model, text: string)
	plot.PlayerSpawn.OwnerLabel.Text.Text = text
end

local function prepareCharacter(player: Player, character: Model)
	local function assignGroup(instance: Instance)
		if instance:IsA("BasePart") then instance.CollisionGroup = Groups.Characters end
	end
	if characterConnections[player.UserId] then characterConnections[player.UserId]:Disconnect() end
	characterConnections[player.UserId] = character.DescendantAdded:Connect(assignGroup)
	for _, instance in character:GetDescendants() do assignGroup(instance) end
	local root = character:WaitForChild("HumanoidRootPart", 10)
	local session = sessions[player.UserId]
	if not root or player.Parent ~= Players or player.Character ~= character then return end
	if session then
		local plot = plots[session.PlotId]
		if not plot or plot:GetAttribute("OwnerUserId") ~= player.UserId then return end
		local spawn = plot.PlayerSpawn
		local position = spawn.Position + Vector3.new(0, 4, 0)
		local target = plot.Waypoints[string.format("%02d", Config.Plots.VisibleWaypoint)].Position
		character:PivotTo(CFrame.lookAt(position, Vector3.new(target.X, position.Y, target.Z)))
	else
		character:PivotTo(CFrame.new(0, Config.Plots.GroundTop + 5, 0))
	end
end

local function claim(player: Player): boolean
	local data = if lifecycle.Data then lifecycle.Data(player) else nil
	if lifecycle.Data and not data then return false end
	local id = allocator:claim(player.UserId)
	if not id then return false end
	local plot = plots[id]
	local session = BaseSession.create(player.UserId)
	session.PlotId = id
	sessions[player.UserId] = session
	plot:SetAttribute("OwnerUserId", player.UserId)
	plot:SetAttribute("OwnerName", player.DisplayName)
	plot:SetAttribute("Health", session.Health)
	plot:SetAttribute("MaxHealth", session.MaxHealth)
	label(plot, string.upper(id) .. " · " .. player.DisplayName)
	player.RespawnLocation = plot.PlayerSpawn
	player:SetAttribute("PlotStatus", "Ready")
	if lifecycle.Assigned then lifecycle.Assigned(player, plot, session, data) end
	-- Set PlotId last so the client sees an already initialized assignment.
	player:SetAttribute("PlotId", id)
	if player.Character then task.spawn(prepareCharacter, player, player.Character) end
	return true
end

local function addPlayer(player: Player)
	if connections[player.UserId] then return end
	connections[player.UserId] = {
		player.CharacterAdded:Connect(function(character) prepareCharacter(player, character) end),
	}
	local registration = connections[player.UserId]
	local function assign()
		if lifecycle.Load and not lifecycle.Load(player) then return end
		if player.Parent ~= Players or connections[player.UserId] ~= registration then return end
		if not claim(player) then
			table.insert(waiting, player)
			player:SetAttribute("PlotStatus", "Waiting")
			if player.Character then task.spawn(prepareCharacter, player, player.Character) end
		end
	end
	if lifecycle.Load then
		player:SetAttribute("PlotStatus", "Loading")
		task.spawn(assign)
	else
		assign()
	end
end

local function removePlayer(player: Player)
	for index = #waiting, 1, -1 do
		if waiting[index] == player then table.remove(waiting, index) end
	end
	for _, connection in connections[player.UserId] or {} do connection:Disconnect() end
	connections[player.UserId] = nil
	if characterConnections[player.UserId] then characterConnections[player.UserId]:Disconnect() end
	characterConnections[player.UserId] = nil
	if lifecycle.Releasing then lifecycle.Releasing(player) end
	sessions[player.UserId] = nil
	local id = allocator:release(player.UserId)
	if not id then return end
	local plot = plots[id]
	for _, name in { "Towers", "Enemies", "Projectiles" } do
		plot[name]:ClearAllChildren()
	end
	plot:SetAttribute("OwnerUserId", 0)
	plot:SetAttribute("OwnerName", nil)
	plot:SetAttribute("Health", Config.Base.MaxHealth)
	plot:SetAttribute("MaxHealth", Config.Base.MaxHealth)
	for _, attribute in { "Coins", "HighestClearedWave", "Wave", "WaveState", "EnemiesRemaining", "EnemiesAlive", "HeavyWave",
		"RecoveryReason", "CountdownSeconds", "WaveGeneration", "LastFailedWave" } do
		plot:SetAttribute(attribute, nil)
	end
	label(plot, string.upper(id) .. " · AVAILABLE")
	-- The allocator has already released the lease; the next queued claim is atomic.
	while #waiting > 0 do
		local candidate = table.remove(waiting, 1)
		if candidate.Parent == Players and claim(candidate) then break end
	end
end

function PlotService.getSession(player: Player)
	return sessions[player.UserId]
end

function PlotService.getPlot(player: Player): Model?
	local session = sessions[player.UserId]
	return if session then plots[session.PlotId] else nil
end

function PlotService.ownsSlot(player: Player, slot: Instance): boolean
	local plot = PlotService.getPlot(player)
	return plot ~= nil and slot:IsA("BasePart") and slot.Parent == plot.Slots
		and plot:GetAttribute("OwnerUserId") == player.UserId
end

function PlotService.start(map: Model, handlers)
	assert(not started, "PlotService is already running")
	lifecycle = handlers or {}
	local ids = {}
	for index = 1, Config.Plots.Count do
		local id = string.format("plot-%02d", index)
		local plot = map.Plots:FindFirstChild(id)
		assert(plot and plot:IsA("Model"), "Missing plot: " .. id)
		plots[id] = plot
		plot:SetAttribute("OwnerUserId", 0)
		plot:SetAttribute("OwnerName", nil)
		label(plot, string.upper(id) .. " · AVAILABLE")
		table.insert(ids, id)
	end
	allocator = PlotAllocator.new(ids)
	started = true
	Players.PlayerAdded:Connect(addPlayer)
	Players.PlayerRemoving:Connect(removePlayer)
	for _, player in Players:GetPlayers() do addPlayer(player) end
	Shared:SetAttribute("PlotsReady", true)
	print("[ZombieMergeDefense] Plots ready: " .. #ids)
end

return table.freeze(PlotService)
