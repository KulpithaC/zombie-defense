--!strict
local Shared = game.ReplicatedStorage.ZombieMergeShared
local Config = require(Shared.GameConfig)
local Rules = require(Shared.CombatRules)
local Server = script.Parent.ZombieMergeServer
local Runtime = require(Server.CombatRuntime)
local BaseSession = require(Server.BaseSession)
local map = workspace:WaitForChild("ZombieDefenseMap")
local fixtures = {}

local function fixture(wave: number)
	local plot = map.Plots:GetChildren()[1]:Clone()
	table.insert(fixtures, plot)
	plot.Towers:ClearAllChildren()
	plot.Enemies:ClearAllChildren()
	plot:SetAttribute("OwnerUserId", -104)
	local session = BaseSession.create(-104)
	session.PlotId = plot.Name
	local runtime = Runtime.new(plot, session)
	runtime:start(wave)
	return runtime
end

local function buy(runtime, kind, slot, level)
	local board = runtime.board
	return board:request(board.sequence + 1, "Buy", slot, kind, "", level)
end

local function addEnemy(runtime, slotOffset)
	runtime:_spawn()
	local enemy = runtime.enemies[runtime.nextId]
	enemy.Position = runtime.plot.Slots.Slot_05.Position + Vector3.new(-6, 0, slotOffset)
	return enemy
end

local ok, failure = xpcall(function()
	local wave = Rules.wave(10)
	assert(Rules.enemy(0, 1, Rules.wave(0)).Kind == "Normal")
	assert(Rules.enemy(2, 3, Rules.wave(2)).Speed > Rules.enemy(2, 1, Rules.wave(2)).Speed)
	assert(Rules.enemy(4, 4, Rules.wave(4)).Health > Rules.enemy(4, 1, Rules.wave(4)).Health)
	assert(Rules.enemy(10, 1, wave).Kind == "Boss" and Rules.enemy(10, 2, wave).Kind ~= "Boss")

	local runtime = fixture(10)
	local board = runtime.board
	board.data.Coins = 500
	assert(not buy(runtime, "Bomb", 1, 3) and board.data.Coins == 500)
	assert(not buy(runtime, "Ice", 1, 5) and board.data.Coins == 500)
	assert(buy(runtime, "Bomb", 1, 1))
	assert(buy(runtime, "Ice", 6, 1))
	local boss = addEnemy(runtime, 0)
	local near = addEnemy(runtime, 4)
	local far = addEnemy(runtime, 14)
	local bossHealth, nearHealth, farHealth = boss.Health, near.Health, far.Health
	local gun = board.live[board.slots[5]]
	runtime:_fire(gun, 0.1)
	assert(boss.Health < bossHealth and near.Health == nearHealth and far.Health == farHealth)
	assert(gun.Stats.Interval < board.live[board.slots[1]].Stats.Interval)
	runtime:_fire(board.live[board.slots[1]], 0.1)
	assert(near.Health < nearHealth and far.Health == farHealth)
	local ice = board.live[board.slots[6]]
	runtime:_fire(ice, 0.1)
	assert(boss.SlowRemaining == Config.Slow.BossDuration and boss.Model:GetAttribute("Slowed"))
	local progress = boss.Progress
	runtime:_move(boss, 0.1)
	assert(boss.Progress - progress < boss.Stats.Speed * 0.1)
	runtime:_move(boss, Config.Slow.BossDuration)
	ice.Timer = 0
	runtime:_fire(ice, 0.1)
	assert(boss.SlowRemaining == 0 and not boss.Model:GetAttribute("Slowed"))
	progress = boss.Progress
	runtime:_move(boss, 0.1)
	assert(math.abs(boss.Progress - progress - boss.Stats.Speed * 0.1) < 0.0001)

	local progression = fixture(Config.Progression.AdvancedUnlockWave)
	local data = progression.board.data
	for _ = 1, progression.stats.Count do
		local enemy = addEnemy(progression, 0)
		progression:damageEnemy(enemy.Id, 1e6)
	end
	progression:step(0.1)
	assert(data.HighestClearedWave == Config.Progression.AdvancedUnlockWave)
	progression:step(Config.Waves.IntermissionSeconds)
	local nextBoss = addEnemy(progression, 0)
	local before = data.Coins
	progression:damageEnemy(nextBoss.Id, 1e6)
	assert(data.Coins == before + nextBoss.Stats.Coins and nextBoss.Stats.Coins > Config.Progression.KillCoins)
	progression:damageBase(progression.session.MaxHealth)
	assert(progression.session.CurrentWave == 0 and data.HighestClearedWave == Config.Progression.AdvancedUnlockWave)
	local cost = Rules.price("Ice", 3)
	local balance = data.Coins
	assert(buy(progression, "Ice", 1, 3) and data.Coins == balance - cost)
	local upgraded = progression.board.live[progression.board.slots[1]]
	local base = Rules.tower("Ice", 1)
	assert(upgraded.Level == 3 and upgraded.Stats.Damage > base.Damage and upgraded.Stats.Range > base.Range)
	assert(upgraded.Stats.Interval < base.Interval and upgraded.Model:GetAttribute("ModelMilestone") == 2)
	print("[ZombieMergeDefense] Phase 4 verification passed: enemy variants, tower roles, boss slow recovery, bounty, and level 3 unlock")
end, debug.traceback)
for _, plot in fixtures do plot:Destroy() end
assert(ok, failure)
