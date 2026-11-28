--!strict
local Shared = game.ReplicatedStorage.ZombieMergeShared
local Config = require(Shared.GameConfig)
local Server = script.Parent.ZombieMergeServer
local Runtime = require(Server.CombatRuntime)
local BaseSession = require(Server.BaseSession)
local Weapon = require(Server.PlayerWeapon)
local map = workspace:WaitForChild("ZombieDefenseMap")
local plot = map.Plots["plot-01"]:Clone()
for _, folder in { "Towers", "Enemies", "Projectiles" } do plot[folder]:ClearAllChildren() end
plot:SetAttribute("OwnerUserId", -606)
plot:PivotTo(plot:GetPivot() + Vector3.new(0, 300, 0))
plot.Parent = workspace
local character = Instance.new("Model", plot)
local root = Instance.new("Part", character)
root.Name = "HumanoidRootPart"
root.Anchored = true
local humanoid = Instance.new("Humanoid", character)
local owner = { Character = character, attributes = {} }
function owner:GetAttribute(key) return self.attributes[key] end
function owner:SetAttribute(key, value) self.attributes[key] = value end
local session = BaseSession.create(-606)
session.PlotId = plot.Name
local runtime = Runtime.new(plot, session)
local weapon = Weapon.new(owner, runtime)
local blocker = Instance.new("Part", plot)
blocker.Anchored = true
blocker.Size = Vector3.new(3, 8, 3)
blocker.CanQuery = false
blocker.CanCollide = false

local ok, failure = xpcall(function()
	runtime:start()
	runtime:_spawn()
	local enemy = runtime.enemies[runtime.nextId]
	root.Position = enemy.Model.Torso.Position + Vector3.new(10, 0, 0)
	local fullHealth = enemy.Health
	local oldTowerId = next(runtime.board.data.Towers)
	assert(not weapon:request("Fire", 1, character))
	local fake = enemy.Model:Clone()
	fake.Parent = plot
	assert(not weapon:request("Fire", fake, character))
	fake.Parent = plot.Enemies
	assert(not weapon:request("Fire", fake, character))
	fake:Destroy()
	assert(not weapon:request("Fire", enemy.Model, plot))
	assert(weapon.ammo == Config.Weapon.Magazine and enemy.Health == fullHealth)

	blocker.Position = (root.Position + enemy.Model.Torso.Position) / 2
	blocker.CanQuery = true
	assert(not weapon:request("Fire", enemy.Model, character))
	blocker.CanQuery = false
	root.Position += Vector3.new(Config.Weapon.Range + 10, 0, 0)
	assert(not weapon:request("Fire", enemy.Model, character))
	root.Position = enemy.Model.Torso.Position + Vector3.new(10, 0, 0)

	assert(weapon:request("Fire", enemy.Model, character))
	assert(enemy.Health == fullHealth - Config.Weapon.Levels[1].Damage and weapon.ammo == Config.Weapon.Magazine - 1)
	assert(not weapon:request("Fire", enemy.Model, character))
	assert(weapon:request("Reload", nil, character))
	assert(not weapon:request("Fire", enemy.Model, character))
	weapon.reloadAt = os.clock()
	weapon:step()
	assert(weapon.ammo == Config.Weapon.Magazine and weapon.reloadAt == 0)

	local data = runtime.board.data
	assert(not weapon:request("Upgrade", 1, character))
	data.Coins = Config.Weapon.Levels[2].Cost
	assert(weapon:request("Upgrade", 1, character))
	assert(not weapon:request("Upgrade", 1, character))
	assert(data.Coins == 0 and data.Upgrades.WeaponLevel == 2)
	weapon.nextShot = 0
	assert(weapon:request("Fire", enemy.Model, character))
	assert(enemy.Health == fullHealth - Config.Weapon.Levels[1].Damage - Config.Weapon.Levels[2].Damage)
	weapon.ammo = 0
	weapon.nextShot = 0
	assert(not weapon:request("Fire", enemy.Model, character))
	humanoid.Health = 0
	assert(not weapon:request("Fire", enemy.Model, character))
	assert(runtime.board.data.Towers[oldTowerId] and runtime.active)
	print("[ZombieMergeDefense] Phase 6 verification passed: shot authority, cooldown, reload, upgrade, and tower continuity")
end, debug.traceback)
plot:Destroy()
assert(ok, failure)
