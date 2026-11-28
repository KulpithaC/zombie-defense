--!strict
-- Test-only: deterministic combat fixtures plus real player lifecycle verification.
local Players = game:GetService("Players")
local TestService = game:GetService("StudioTestService")
local Shared = game.ReplicatedStorage:WaitForChild("ZombieMergeShared")
local Server = game.ServerScriptService:WaitForChild("ZombieMergeServer")
local Config = require(Shared.GameConfig)
local Rules = require(Shared.CombatRules)
local Runtime = require(Server.CombatRuntime)
local Sessions = require(Server.BaseSession)
local Service = require(Server.CombatService)
local count = 0
local args = nil
pcall(function() args = TestService:GetTestArgs() end)
local multiplayer = type(args) == "table" and args.Phase == "Phase2Multiplayer"
local completed = false
local fixtures = {}

local function starter(runtime)
	for _, tower in runtime.board.live do return tower.Model end
	error("Missing starter")
end

local function check(condition, message: string)
	assert(condition, message)
	count += 1
end

local function awaitCondition(callback, message: string, timeout: number?)
	local deadline = os.clock() + (timeout or 20)
	while not callback() and os.clock() < deadline do task.wait(0.05) end
	check(callback(), message)
end

local function fixture(template: Model)
	local plot = template:Clone()
	for _, name in { "Towers", "Enemies", "Projectiles" } do plot[name]:ClearAllChildren() end
	plot:SetAttribute("OwnerUserId", -9876)
	plot.Parent = game.ServerStorage
	local session = Sessions.create(-9876)
	session.PlotId = plot.Name
	local events = {}
	local runtime = Runtime.new(plot, session, function(packet) table.insert(events, packet) end)
	table.insert(fixtures, runtime)
	return runtime, events
end

local function simulateUntil(runtime, predicate, seconds: number)
	for _ = 1, math.ceil(seconds / Config.Combat.TickSeconds) do
		if predicate() then return true end
		runtime:step(Config.Combat.TickSeconds)
	end
	return predicate()
end

local function run()
	awaitCondition(function() return Shared:GetAttribute("CombatReady") end, "combat did not initialize")
	local map = workspace:WaitForChild("ZombieDefenseMap")
	local template = map.Plots["plot-01"]
	check(not Rules.wave(0).Heavy, "wave zero is heavy")
	for _, wave in { 10, 20, 100, 110 } do
		check(Rules.wave(wave).Heavy, "decade wave is not heavy")
		check(Rules.enemy(wave, 1, Rules.wave(wave)).Health > Rules.wave(wave - 1).Health, "heavy wave health did not rise")
	end
	check(Rules.wave(120).Count <= Config.Waves.MaxCount, "wave count exceeds cap")
	check(not pcall(Rules.wave, -1), "invalid wave accepted")
	local winning, events = fixture(template)
	winning:start()
	check(not pcall(function() winning:start() end), "duplicate start allowed")
	check(simulateUntil(winning, function()
		return winning.session.CurrentWave == 2 and winning.session.State == "Spawning"
	end, 120), "tower did not clear consecutive waves automatically")
	local starts = {}
	local shots = 0
	for _, packet in events do
		if packet.Kind == "WaveStarted" then table.insert(starts, packet.Wave) end
		if packet.Kind == "Shot" then shots += 1 end
	end
	check(starts[1] == 0 and starts[2] == 1 and starts[3] == 2, "automatic waves skipped a number")
	check(shots > 0, "tower never fired")
	check(#winning.plot.Enemies:GetChildren() == 0, "old enemies carried into next wave")
	check(#winning.plot.Towers:GetChildren() == 1, "victory replaced the tower")

	local gate = fixture(template)
	gate:start()
	gate:step(0.1)
	local firstId = next(gate.enemies)
	check(gate:damageEnemy(firstId, 10000), "server enemy damage failed")
	check(not gate:damageEnemy(firstId, 10000), "dead enemy accepted duplicate damage")
	gate:step(0.1)
	check(gate.session.CurrentWave == 0 and gate.session.State == "Spawning", "wave advanced before all spawns")
	check(gate.plot:GetAttribute("EnemiesRemaining") == Rules.wave(0).Count - 1, "remaining count excludes pending spawns")
	check(not pcall(function() gate:damageBase(0 / 0) end), "NaN damage accepted")
	check(not pcall(function() gate:damageEnemy(firstId, -1) end), "negative damage accepted")

	for _, case in { { 0, 0 }, { 10, 0 }, { 26, 20 }, { 110, 100 }, { 114, 110 } } do
		local losing, lossEvents = fixture(template)
		local tower = starter(losing)
		local towerId = tower:GetAttribute("TowerId")
		tower:SetAttribute("Level", 3) -- Future progression must survive combat rollback.
		losing:start(case[1])
		losing:step(0.1)
		check(losing.alive > 0, "loss fixture never spawned an enemy")
		local oldId = next(losing.enemies)
		local oldGeneration = losing.generation
		losing:damageBase(losing.session.MaxHealth)
		check(losing.session.State == "Recovery" and losing.session.CurrentWave == case[2], "incorrect rollback")
		check(losing.session.Health == losing.session.MaxHealth, "defeat did not restore HP")
		check(losing.alive == 0 and #losing.plot.Enemies:GetChildren() == 0, "defeat retained enemies")
		check(#losing.plot.Projectiles:GetChildren() == 0, "defeat retained projectiles")
		check(tower.Parent == losing.plot.Towers and tower:GetAttribute("TowerId") == towerId
			and tower:GetAttribute("Level") == 3, "defeat destroyed tower progression")
		check(not losing:damageBase(1), "recovery took combat damage")
		check(not losing:damageEnemy(oldId, 10000), "stale enemy accepted damage after reset")
		check(simulateUntil(losing, function() return losing.generation > oldGeneration end, 5), "recovery did not restart")
		check(losing.session.CurrentWave == case[2] and losing.session.State == "Spawning", "restart skipped target wave")
		check(lossEvents[#lossEvents].Kind == "WaveStarted" and lossEvents[#lossEvents].Wave == case[2], "restart event wrong")
		losing:stop()
		local stoppedGeneration = losing.generation
		losing:step(5)
		check(losing.session.State == "Stopped" and losing.generation == stoppedGeneration and losing.alive == 0,
			"stopped combat resumed")
	end

	local walking = fixture(template)
	starter(walking).Parent = nil -- Dedicated fixture only: force enemies to reach the core.
	walking:start()
	check(simulateUntil(walking, function() return walking.reason == "Defeated" end, 60), "enemies never damaged/destroyed the core")
	check(walking.plot:GetAttribute("LastFailedWave") == 0, "natural loss reported wrong wave")
	check(walking.alive == 0, "natural loss retained enemies")
	starter(walking).Parent = walking.plot.Towers

	local capped = fixture(template)
	starter(capped).Parent = nil
	capped.session.MaxHealth, capped.session.Health = 1000000, 1000000
	capped:start(110)
	for _ = 1, 150 do
		capped:step(0.1)
		assert(capped.alive <= Config.Combat.MaxAlive, "alive cap exceeded")
	end
	check(capped.alive == Config.Combat.MaxAlive and capped.spawned < capped.stats.Count, "spawn cap never applied")
	capped:damageEnemy(next(capped.enemies), 1000000)
	local spawned = capped.spawned
	capped:step(0.1)
	check(capped.spawned == spawned + 1, "freed enemy capacity was not reused")
	starter(capped).Parent = capped.plot.Towers

	awaitCondition(function()
		return #Players:GetPlayers() >= (if multiplayer then 2 else 1)
			and Service.getRuntime(Players:GetPlayers()[1]) ~= nil
	end, "actual player combat did not start")
	local players = Players:GetPlayers()
	local first = players[1]
	local runtime = Service.getRuntime(first)
	check(runtime.plot:GetAttribute("OwnerUserId") == first.UserId, "combat owner mismatch")
	check(starter(runtime).Parent == runtime.plot.Towers, "actual starter tower missing")
	awaitCondition(function() return runtime.session.CurrentWave >= 2 end, "actual Play did not advance consecutive waves", 60)

	if multiplayer then
		local second = players[2]
		local other = Service.getRuntime(second)
		check(other ~= nil and other ~= runtime and other.plot ~= runtime.plot, "real player combats share state")
		for _, case in { { 10, 0 }, { 26, 20 }, { 110, 100 }, { 114, 110 } } do
			runtime:stop()
			runtime:start(case[1])
			runtime:step(0.1)
			local wave, health, generation = other.session.CurrentWave, other.session.Health, other.generation
			local tower = starter(runtime)
			local before = runtime.generation
			runtime:damageBase(runtime.session.MaxHealth)
			check(runtime.session.CurrentWave == case[2] and runtime.session.State == "Recovery", "real rollback failed")
			check(#runtime.plot.Enemies:GetChildren() == 0 and #runtime.plot.Projectiles:GetChildren() == 0, "real reset left combat objects")
			check(starter(runtime) == tower and tower.Parent == runtime.plot.Towers, "real rollback removed tower")
			check(other.session.CurrentWave == wave and other.session.Health == health and other.generation == generation,
				"one player's loss changed another base")
			awaitCondition(function() return runtime.generation > before end, "real recovery did not restart", 6)
			check(runtime.session.CurrentWave == case[2], "real recovery skipped its restart wave")
		end
		local oldPlot = runtime.plot
		first:Kick("Phase 2 verification: combat release and replacement")
		awaitCondition(function() return Service.getRuntime(first) == nil end, "departure retained active combat")
		check(runtime.session.State == "Stopped" and #oldPlot.Enemies:GetChildren() == 0, "departure retained enemy work")
		check(#oldPlot.Towers:GetChildren() == 0 and oldPlot:GetAttribute("WaveState") == nil, "released lease retained combat data")
		check(Service.getRuntime(second) == other and other.active, "departure stopped another player's combat")
		TestService:AddPlayers(1)
		local replacement = nil
		awaitCondition(function()
			for _, player in Players:GetPlayers() do
				if player ~= second and Service.getRuntime(player) then replacement = player; return true end
			end
			return false
		end, "replacement combat did not initialize")
		local fresh = Service.getRuntime(replacement)
		check(fresh.plot == oldPlot and fresh ~= runtime, "replacement inherited stale runtime")
		check(fresh.session.CurrentWave == 0 and fresh.session.Health == Config.Base.MaxHealth, "replacement did not start fresh")
		check(#fresh.plot.Towers:GetChildren() == 1, "replacement starter duplicated")
	end
	Shared:SetAttribute("Phase2TestsPassed", count)
	print("[ZombieMergeDefense] Phase 2 verification passed: " .. count .. " checks")
	return { passed = true, checks = count, realMultiplayer = multiplayer }
end

if multiplayer then
	task.delay(100, function()
		if not completed then TestService:EndTest({ passed = false, error = "Phase 2 test timeout" }) end
	end)
end
local ok, result = xpcall(run, debug.traceback)
for _, runtime in fixtures do
	runtime:stop()
	starter(runtime):Destroy()
	runtime.plot:Destroy()
end
completed = true
if multiplayer then TestService:EndTest(if ok then result else { passed = false, error = tostring(result) })
else assert(ok, tostring(result)) end
