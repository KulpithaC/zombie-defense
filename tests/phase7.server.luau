--!strict
local Server = game.ServerScriptService:WaitForChild("ZombieMergeServer")
local Shared = game.ReplicatedStorage:WaitForChild("ZombieMergeShared")
local Config = require(Shared.GameConfig)
local Rules = require(Shared.CombatRules)
local Waves = require(Shared.WaveRules)
local Runtime = require(Server.CombatRuntime)
local Sessions = require(Server.BaseSession)
local PlayerData = require(Server.PlayerData)
local DT = Config.Combat.TickSeconds
local fixtures = {}

local function fixture(template)
	local plot = template:Clone()
	for _, name in { "Enemies", "Towers", "Projectiles" } do plot[name]:ClearAllChildren() end
	plot:SetAttribute("OwnerUserId", -7)
	plot.Parent = game.ServerStorage
	local session = Sessions.create(-7)
	session.PlotId = plot.Name
	local runtime = Runtime.new(plot, session)
	table.insert(fixtures, runtime)
	return runtime
end

local function buy(runtime, kind, slot, level)
	local ok, message = runtime.board:request(runtime.board.sequence + 1, "Buy", slot, kind, "", level)
	assert(ok, message)
end

local function simulate(runtime, maxTicks, done)
	for tick = 1, maxTicks do
		runtime:step(DT)
		if done() then return tick * DT end
		if tick % 100 == 0 then task.wait() end
	end
	error("Wave simulation timed out")
end

local function run()
	while not Shared:GetAttribute("CombatReady") do
		Shared:GetAttributeChangedSignal("CombatReady"):Wait()
	end
	local map = workspace:WaitForChild("ZombieDefenseMap")
	local plots = map.Plots
	local farm = fixture(plots["plot-01"])
	farm:start()
	local firstLap = simulate(farm, 2500, function() return farm.reason == "Defeated" end)
	local data = farm.board.data
	assert(farm.plot:GetAttribute("LastFailedWave") == 10 and farm.session.CurrentWave == 0)
	assert(data.HighestClearedWave == 9 and data.Coins >= 220, "First farm loop must fund the comeback board")
	local farmCoins = data.Coins
	buy(farm, "MachineGun", 1, 1)
	buy(farm, "Bomb", 9, 1)
	buy(farm, "Ice", 2, 1)
	buy(farm, "MachineGun", 6, 3)
	local boss10 = simulate(farm, 2500, function() return data.HighestClearedWave >= 10 end)
	local boss20 = simulate(farm, 2500, function() return data.HighestClearedWave >= 20 end)
	assert(data.ResumeWave == 20 and farm.plot:GetAttribute("LastFailedWave") == 10)
	print(string.format("[Phase7] Farm %.1fs +%d Coins, boss10 +%.1fs, boss20 +%.1fs, wallet %d, core %d",
		firstLap, farmCoins, boss10, boss20, data.Coins, farm.session.Health))

	local limit = Config.Waves.MaxNumber
	assert(PlayerData.prepare(data) and Waves.nextWave(limit) == limit)
	assert(Rules.wave(limit).Health == Rules.wave(Config.Waves.MaxScalingWave).Health)
	farm:stop()
	farm:start(limit)
	farm:step(DT)
	data.Coins = limit - 1
	farm:damageEnemy(next(farm.enemies), 1e6)
	assert(data.Coins == limit and PlayerData.prepare(data))
	farm:stop()

	local fleet = {}
	for _, template in plots:GetChildren() do
		local runtime = fixture(template)
		runtime.board.data.Coins = 1000
		for slot = 1, 12 do
			if not runtime.board.slots[slot] then
				buy(runtime, Config.TowerOrder[(slot - 1) % #Config.TowerOrder + 1], slot, 1)
			end
		end
		table.insert(fleet, runtime)
	end

	local samples = {}
	local peakAlive, defeats = 0, 0
	for _ = 1, 8 do
		for _, runtime in fleet do
			runtime.plot:SetAttribute("LastFailedWave", nil)
			runtime:start(Config.Waves.MaxScalingWave)
		end
		for tick = 1, 320 do
			local start = os.clock()
			local alive = 0
			for _, runtime in fleet do
				runtime:step(DT)
				alive += runtime.alive
				assert(runtime.alive <= Config.Combat.MaxAlive)
				assert(#runtime.plot.Enemies:GetChildren() == runtime.alive)
				assert(#runtime.plot.Towers:GetChildren() == 12 and #runtime.plot.Projectiles:GetChildren() == 0)
			end
			table.insert(samples, (os.clock() - start) * 1000)
			peakAlive = math.max(peakAlive, alive)
			if tick % 20 == 0 then task.wait() end
		end
		for _, runtime in fleet do
			if runtime.plot:GetAttribute("LastFailedWave") == Config.Waves.MaxScalingWave then defeats += 1 end
			runtime:stop()
			assert(runtime.alive == 0 and next(runtime.enemies) == nil and #runtime.plot.Enemies:GetChildren() == 0)
			assert(#runtime.plot.Projectiles:GetChildren() == 0 and #runtime.plot.Towers:GetChildren() == 12)
		end
	end
	table.sort(samples)
	assert(#fleet == Config.Plots.Count and peakAlive >= Config.Plots.Count * (Config.Combat.MaxAlive - 2),
		"Heavy fleet did not reach expected load: " .. peakAlive)
	print(string.format("[Phase7] %d fleet steps, peak %d enemies, %d heavy losses, p50 %.3f ms, p95 %.3f ms, max %.3f ms",
		#samples, peakAlive, defeats, samples[math.ceil(#samples * 0.5)], samples[math.ceil(#samples * 0.95)], samples[#samples]))
end

local ok, failure = pcall(run)
for _, runtime in fixtures do
	runtime:stop()
	runtime.plot:Destroy()
end
assert(ok, failure)
print("[Phase7] OK: farm, boss, numeric limits, fleet and cleanup")
