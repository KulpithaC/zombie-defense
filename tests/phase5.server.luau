--!strict
local Players = game:GetService("Players")
local TestService = game:GetService("StudioTestService")
local Shared = game.ReplicatedStorage.ZombieMergeShared
local Server = script.Parent.ZombieMergeServer
local Profiles = require(Server.ProfileService)
local Store = require(Server.ProfileStore)
local PlayerData = require(Server.PlayerData)
local Runtime = require(Server.CombatRuntime)
local Sessions = require(Server.BaseSession)
local Combat = require(Server.CombatService)
local args
pcall(function() args = TestService:GetTestArgs() end)
local multiplayer = type(args) == "table" and args.Phase == "Phase5Multiplayer"

local function await(callback)
	local deadline = os.clock() + 25
	repeat
		local result = callback()
		if result then return result end
		task.wait(0.1)
	until os.clock() > deadline
	error("Phase 5 condition timed out")
end

local function run()
	local mock = Store.New("Phase5Verification", PlayerData.create()).Mock
	local first = assert(mock:StartSessionAsync("first"))
	local second = assert(mock:StartSessionAsync("second"))
	assert(not pcall(function() mock:StartSessionAsync("first") end))
	local map = workspace:WaitForChild("ZombieDefenseMap")
	local plot = map.Plots["plot-01"]:Clone()
	for _, folder in { "Towers", "Enemies", "Projectiles" } do plot[folder]:ClearAllChildren() end
	plot:SetAttribute("OwnerUserId", -505)
	local function mount(data)
		local session = Sessions.create(-505)
		session.PlotId = plot.Name
		return Runtime.new(plot, session, nil, data)
	end
	local runtime = mount(first.Data)
	local board = runtime.board
	local starter = board.slots[5]
	first.Data.Coins = 110
	first.Data.Upgrades.WeaponLevel = 3
	assert(board:request(1, "Buy", 1, "MachineGun", "", 1))
	assert(board:request(2, "Transfer", 5, board.slots[1], starter))
	local id = board.slots[5]
	assert(board:request(3, "Transfer", 3, id, ""))
	first.Data.HighestClearedWave = 9
	runtime:start(10)
	for _ = 1, runtime.stats.Count do
		runtime:_spawn()
		runtime:damageEnemy(runtime.nextId, 10000)
	end
	runtime:step(0.1)
	assert(first.Data.ResumeWave == 10 and first.Data.HighestClearedWave == 10)
	local wallet = first.Data.Coins
	local saved = false
	first.OnAfterSave:Connect(function() saved = true end)
	first:EndSession()
	await(function() return saved end)
	local reopened = assert(mock:StartSessionAsync("first"))
	assert(reopened.Data.Coins == wallet and reopened.Data.Upgrades.WeaponLevel == 3)
	assert(reopened.Data.HighestClearedWave == 10 and reopened.Data.ResumeWave == 10)
	plot.Towers:ClearAllChildren()
	plot.Enemies:ClearAllChildren()
	local restored = mount(reopened.Data)
	assert(restored.board.slots[3] == id and #plot.Towers:GetChildren() == 1)
	assert(restored.board.data.Towers[id].Level == 2)
	restored:start(reopened.Data.ResumeWave)
	assert(restored.session.CurrentWave == 10 and restored.session.Health == restored.session.MaxHealth)
	restored:damageBase(restored.session.MaxHealth)
	assert(reopened.Data.ResumeWave == 0 and reopened.Data.HighestClearedWave == 10)
	assert(second.Data.Coins == 0 and next(second.Data.Towers) == nil)
	reopened:EndSession()
	second:EndSession()

	local missing = mock:StartSessionAsync("first", { Cancel = function() return true end })
	assert(missing == nil)
	local previous = assert(mock:GetAsync("first"))
	assert(previous.Data.Coins == wallet and previous.Data.Towers[id].Slot == 3)
	local legacy = PlayerData.create()
	legacy.SchemaVersion = 1
	legacy.HighestClearedWave = 17
	assert(PlayerData.prepare(legacy) and legacy.ResumeWave == 0 and legacy.HighestClearedWave == 17)
	local damaged = PlayerData.create()
	damaged.SchemaVersion = 1
	damaged.Coins = -1
	assert(not PlayerData.prepare(damaged) and damaged.Coins == -1 and damaged.SchemaVersion == 1)
	plot:Destroy()

	if multiplayer then
		local pair = await(function()
			local joined = Players:GetPlayers()
			if #joined >= 2 and Combat.getRuntime(joined[1]) and Combat.getRuntime(joined[2]) then return joined end
		end)
		local a, b = pair[1], pair[2]
		local one, two = Combat.getRuntime(a), Combat.getRuntime(b)
		local aData, bData = Profiles.get(a), Profiles.get(b)
		assert(aData == one.board.data and bData == two.board.data and aData ~= bData and one.plot ~= two.plot)
		one:stop()
		two:stop()
		aData.Coins = 901
		bData.Coins = 125
		assert(one.board:request(1, "Buy", 1, "Ice", "", 1))
		local purchased = one.board.slots[1]
		Profiles.release(a)
		assert(Profiles.get(a) == nil)
		assert(Profiles.load(a), "rapid profile reentry failed")
		local reentered = Profiles.get(a)
		assert(reentered ~= aData and reentered.Coins == 861 and reentered.Towers[purchased].Kind == "Ice")
		a:Kick("Phase 5 persistence test")
		await(function() return Combat.getRuntime(a) == nil and Profiles.get(a) == nil end)
		local observer = Store.New("ZombieDefensePlaytest", PlayerData.create()).Mock
		local stored = await(function()
			local view = observer:GetAsync("player-" .. a.UserId)
			if view and view.Session == nil then return view.Data end
		end)
		assert(stored.Coins == 861 and stored.Towers[purchased].Kind == "Ice")
		assert(bData.Coins == 125 and bData.Towers[purchased] == nil and Profiles.get(b) == bData)
	end
	print("[ZombieMergeDefense] Phase 5 verification passed", if multiplayer then "multiplayer" else "mock round trip")
end

local ok, failure = xpcall(run, debug.traceback)
if multiplayer then
	TestService:EndTest({ passed = ok, error = if ok then nil else failure })
else
	assert(ok, failure)
end
