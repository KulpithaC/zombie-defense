--!strict

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("ZombieMergeShared")
local Config = require(Shared.GameConfig)
require(Shared.WaveRules)
require(Shared.Types)

print("[ZombieMergeDefense] Client foundation ready: " .. Config.FoundationRevision)
