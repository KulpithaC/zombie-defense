--!strict

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("ZombieMergeShared")
local Config = require(Shared.GameConfig)
local Types = require(Shared.Types)

local PlayerData = { SchemaVersion = 1 }

function PlayerData.create(): Types.PlayerData
	return {
		SchemaVersion = PlayerData.SchemaVersion,
		Coins = Config.Progression.StartingCoins,
		HighestClearedWave = -1,
		Towers = {},
		Upgrades = {
			BaseHealthLevel = 0,
			WeaponLevel = Config.Progression.StartingWeaponLevel,
		},
	}
end

return table.freeze(PlayerData)
