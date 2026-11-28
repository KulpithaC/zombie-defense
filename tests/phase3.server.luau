--!strict
local Shared = game.ReplicatedStorage.ZombieMergeShared
local Config = require(Shared.GameConfig)
local Server = script.Parent.ZombieMergeServer
local Runtime = require(Server.CombatRuntime)
local BaseSession = require(Server.BaseSession)
local map = workspace:WaitForChild("ZombieDefenseMap")
local fixtures = {}

local function fixture()
	local plot = map.Plots:GetChildren()[1]:Clone()
	table.insert(fixtures, plot)
	plot.Towers:ClearAllChildren()
	plot.Enemies:ClearAllChildren()
	plot:SetAttribute("OwnerUserId", -100)
	plot:SetAttribute("LastFailedWave", nil)
	local session = BaseSession.create(-100)
	session.PlotId = plot.Name
	return Runtime.new(plot, session)
end

local function firstLoss(runtime)
	runtime:start()
	for _ = 1, 24000 do
		runtime:step(Config.Combat.TickSeconds)
		local failed = runtime.plot:GetAttribute("LastFailedWave")
		if failed then return failed end
		if runtime.session.CurrentWave >= 21 then return 21 end
	end
	error("Wave comparison timed out")
end

local ok, failure = xpcall(function()
	local state = fixture()
	local board = state.board
	local function request(action, slot, source, target)
		return board:request(board.sequence + 1, action, slot, source, target)
	end
	assert(not request("Buy", 1, "MachineGun", "") and board.data.Coins == 0)
	state:start()
	state:step(Config.Combat.TickSeconds)
	local id = next(state.enemies)
	assert(state:damageEnemy(id, 1000) and not state:damageEnemy(id, 1000))
	assert(board.data.Coins == Config.Progression.KillCoins)
	local baseline = fixture()
	assert(not request("Transfer", 1, baseline.board.slots[5], ""))
	assert(not request("Buy", 0 / 0, "MachineGun", ""))

	board.data.Coins = 10000
	assert(request("Buy", 1, "MachineGun", ""))
	local bought = board.slots[1]
	local balance = board.data.Coins
	assert(not board:request(board.sequence, "Buy", 2, "MachineGun", ""))
	assert(board.slots[2] == nil and board.data.Coins == balance)
	assert(request("Transfer", 2, bought, "") and board.slots[2] == bought)
	local starter = board.slots[5]
	assert(not request("Transfer", 5, bought, ""))
	assert(request("Transfer", 5, bought, starter))
	assert(not board.data.Towers[bought] and not board.data.Towers[starter])
	assert(board.data.Towers[board.slots[5]].Level == 2)
	assert(request("Buy", 1, "MachineGun", ""))
	assert(not request("Transfer", 5, board.slots[1], board.slots[5]))
	board.data.Towers[board.slots[1]].Kind = "Ice"
	board.data.Towers[board.slots[1]].Level = 2
	assert(not request("Transfer", 5, board.slots[1], board.slots[5]))
	for slot = 2, 12 do
		if slot ~= 5 then assert(request("Buy", slot, "MachineGun", "")) end
	end
	local purchased, reason = request("Buy", 5, "MachineGun", "")
	assert(not purchased and string.find(reason, "Board full"))

	local upgraded = fixture()
	local upgradedBoard = upgraded.board
	for level = 1, 4 do
		upgradedBoard:_add("MachineGun", level, 1)
		assert(upgradedBoard:request(level, "Transfer", 5, upgradedBoard.slots[1], upgradedBoard.slots[5]))
		assert(upgradedBoard.data.Towers[upgradedBoard.slots[5]].Level == level + 1)
	end
	upgradedBoard:_add("MachineGun", 5, 1)
	assert(not upgradedBoard:request(5, "Transfer", 5, upgradedBoard.slots[1], upgradedBoard.slots[5]))
	upgradedBoard:_remove(upgradedBoard.slots[1])

	local starterWave, upgradedWave = firstLoss(baseline), firstLoss(upgraded)
	assert(upgradedWave > starterWave)
	print(string.format("[ZombieMergeDefense] Phase 3 verification passed: starter reached %d, Lv. 5 reached %d", starterWave, upgradedWave))
end, debug.traceback)
for _, plot in fixtures do plot:Destroy() end
assert(ok, failure)
