--!strict

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("ZombieMergeShared")
local Config = require(Shared.GameConfig)
require(Shared.WaveRules)
require(Shared.Types)
require(script.Parent.PlotController).start()
require(script.Parent.CombatHud).start()
require(script.Parent.CombatEffects).start()
local weapon = require(script.Parent.WeaponController)
weapon.start()
require(script.Parent.TowerController).start(weapon)

print("[ZombieMergeDefense] Client foundation ready: " .. Config.FoundationRevision)
