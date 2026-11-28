--!strict
-- Included only by tests.project.json, never the game project.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("ZombieMergeShared")
local Server = game:GetService("ServerScriptService"):WaitForChild("ZombieMergeServer")
local Rules = require(Shared.WaveRules)
local PlayerData = require(Server.PlayerData)
local BaseSession = require(Server.BaseSession)
local Config = require(Shared.GameConfig)
local count = 0

local function check(condition: boolean, message: string)
	assert(condition, message)
	count += 1
end

local cases = {
	{ 0, 0 }, { 1, 0 }, { 9, 0 }, { 10, 0 }, { 11, 10 }, { 20, 10 },
	{ 21, 20 }, { 26, 20 }, { 30, 20 }, { 100, 90 }, { 101, 100 },
	{ 110, 100 }, { 111, 110 }, { 114, 110 }, { 120, 110 },
}
for _, case in cases do
	check(Rules.restartWave(case[1]) == case[2], "wrong restart for wave " .. case[1])
end
for wave = 1, 120 do
	local expected = 10 * math.floor((wave - 1) / 10)
	check(Rules.restartWave(wave) == expected, "block boundary mismatch")
	check(Rules.nextWave(wave) == wave + 1, "wave advancement skipped a wave")
	check(Rules.isBossWave(wave) == (wave % 10 == 0), "boss classification mismatch")
end
check(not Rules.isBossWave(0), "wave zero must not be a boss")
check(Rules.nextWave(0) == 1, "wave zero must advance to one")
local invalid = { -1, 0.5, math.huge, -math.huge, 0 / 0, 9007199254740992 }
for _, wave in invalid do
	check(not pcall(Rules.restartWave, wave), "accepted invalid restart wave")
	check(not pcall(Rules.isBossWave, wave), "accepted invalid boss wave")
	check(not pcall(Rules.nextWave, wave), "accepted invalid next wave")
end
check(not pcall(Rules.nextWave, 9007199254740990), "accepted overflowing progression")

local first, second = PlayerData.create(), PlayerData.create()
first.Coins = 50
first.HighestClearedWave = 9
first.Towers["test-tower"] = { Kind = "MachineGun", Level = 2, Slot = 1 }
first.Upgrades.WeaponLevel = 2
check(second.Coins == Config.Progression.StartingCoins, "coins leaked across players")
check(second.HighestClearedWave == -1, "clear milestone leaked across players")
check(next(second.Towers) == nil, "towers leaked across players")
check(second.Upgrades.WeaponLevel == Config.Progression.StartingWeaponLevel, "upgrades leaked across players")
local allowed: { [string]: boolean } = { SchemaVersion = true, Coins = true, HighestClearedWave = true, ResumeWave = true, Towers = true, Upgrades = true }
for key in first do
	check(allowed[key] == true, "runtime field in saved data: " .. key)
end
check(game:GetService("HttpService"):JSONEncode(first) ~= "", "profile must serialize")

local session = BaseSession.create(123)
local other = BaseSession.create(-1)
session.Health = 0
session.PlotId = "plot-1"
check(other.OwnerUserId == -1, "Studio test owner rejected")
check(other.Health == Config.Base.MaxHealth and other.PlotId == nil, "session state leaked")
check(session.CurrentWave == 0 and session.State == "Stopped", "session started combat prematurely")
check(first.Coins == 50 and first.Towers["test-tower"].Level == 2, "runtime changed persistent progress")
for _, userId in { 0, 1.5, math.huge, 0 / 0 } do
	check(not pcall(BaseSession.create, userId), "invalid owner accepted")
end
check(table.isfrozen(Config) and table.isfrozen(Config.Waves), "config must be immutable")

Shared:SetAttribute("Phase0TestsPassed", count)
print("[ZombieMergeDefense] Phase 0 verification passed: " .. count .. " checks")
