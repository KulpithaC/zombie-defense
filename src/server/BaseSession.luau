--!strict

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("ZombieMergeShared")
local Config = require(Shared.GameConfig)
local Types = require(Shared.Types)

local BaseSession = {}

-- Studio's local multiplayer players may have negative user IDs.
function BaseSession.create(ownerUserId: number): Types.BaseSession
	assert(
		type(ownerUserId) == "number" and ownerUserId ~= 0 and math.abs(ownerUserId) <= 9007199254740991
			and ownerUserId % 1 == 0,
		"ownerUserId must be a non-zero safe integer"
	)
	return {
		OwnerUserId = ownerUserId,
		PlotId = nil,
		CurrentWave = Config.Waves.InitialWave,
		State = "Stopped",
		Health = Config.Base.MaxHealth,
		MaxHealth = Config.Base.MaxHealth,
	}
end

return table.freeze(BaseSession)
