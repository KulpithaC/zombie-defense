--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("ZombieMergeShared")
local Config = require(Shared.GameConfig)
local WaveRules = require(Shared.WaveRules)
require(Shared.Types)
require(script.Parent.PlayerData)
require(script.Parent.BaseSession)

require(script.Parent.CollisionGroups).configure()
local map = require(script.Parent.Graybox).ensure()
require(script.Parent.CombatService).start(map)

assert(WaveRules.restartWave(Config.Waves.InitialWave) == 0, "invalid initial wave")
-- This marker is only a startup/sync check; it grants no gameplay authority.
Shared:SetAttribute("FoundationRevision", Config.FoundationRevision)
print("[ZombieMergeDefense] Server foundation ready: " .. Config.FoundationRevision)
