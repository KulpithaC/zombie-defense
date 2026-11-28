--!strict

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("ZombieMergeShared")
local Config = require(Shared.GameConfig)
local Types = require(Shared.Types)

local PlayerData = { SchemaVersion = 2 }

function PlayerData.create(): Types.PlayerData
	return {
		SchemaVersion = PlayerData.SchemaVersion,
		Coins = Config.Progression.StartingCoins,
		HighestClearedWave = -1,
		ResumeWave = 0,
		Towers = {},
		Upgrades = {
			BaseHealthLevel = 0,
			WeaponLevel = Config.Progression.StartingWeaponLevel,
		},
	}
end

local function integer(value: any, minimum: number, maximum: number): boolean
	return typeof(value) == "number" and value >= minimum and value <= maximum and value % 1 == 0
end

function PlayerData.prepare(data: any): boolean
	if type(data) ~= "table" or (data.SchemaVersion ~= 1 and data.SchemaVersion ~= PlayerData.SchemaVersion) then
		return false
	end
	local legacy = data.SchemaVersion == 1
	local highest = if legacy and data.HighestClearedWave == nil then -1 else data.HighestClearedWave
	local resume = if legacy then 0 else data.ResumeWave
	local max = Config.Waves.MaxNumber
	if not integer(data.Coins, 0, max) or not integer(highest, -1, max)
		or not integer(resume, 0, math.max(0, if typeof(highest) == "number" then highest else 0))
		or resume % Config.Waves.BlockSize ~= 0
		or type(data.Upgrades) ~= "table" or not integer(data.Upgrades.WeaponLevel, 1, #Config.Weapon.Levels)
		or not integer(data.Upgrades.BaseHealthLevel, 0, max) or type(data.Towers) ~= "table" then
		return false
	end
	local seen = {}
	for id, tower in data.Towers do
		if typeof(id) ~= "string" or #id == 0 or #id > 64 or type(tower) ~= "table"
			or typeof(tower.Kind) ~= "string" or not Config.Towers[tower.Kind]
			or not integer(tower.Level, 1, Config.Progression.MaxTowerLevel)
			or not integer(tower.Slot, 1, Config.Placement.Rows * Config.Placement.Columns) or seen[tower.Slot] then
			return false
		end
		seen[tower.Slot] = true
	end
	data.SchemaVersion = PlayerData.SchemaVersion
	data.HighestClearedWave = highest
	data.ResumeWave = resume
	return true
end

return table.freeze(PlayerData)
