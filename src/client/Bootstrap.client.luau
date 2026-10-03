--!strict

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("ZombieMergeShared")
local Config = require(Shared.GameConfig)
require(Shared.WaveRules)
require(Shared.Types)
require(script.Parent.PlotController).start()

print("[ZombieMergeDefense] Client foundation ready: " .. Config.FoundationRevision)
