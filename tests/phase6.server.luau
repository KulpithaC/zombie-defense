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
local backpack = Instance.new("Backpack", plot)
function owner:FindFirstChildOfClass(class)
	return if class == "Backpack" then backpack else nil
end
function owner:GetAttribute(key) return self.attributes[key] end
function owner:SetAttribute(key, value) self.attributes[key] = value end
local session = BaseSession.create(-606)
session.PlotId = plot.Name
local lastShot
local runtime = Runtime.new(plot, session, function(packet)
	if packet.Kind == "WeaponShot" then lastShot = packet end
end)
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
	local sidearm = backpack:FindFirstChildOfClass("Tool")
	assert(sidearm and not weapon:request("Fire", enemy.Model, character))
	assert(not weapon:request("Reload", nil, character))
	sidearm.Parent = character
	assert(not weapon:request("Fire", 1, character))
	local aim = enemy.Model.Torso.Position
	local function positionMuzzle(tool, position)
		local tip = tool:FindFirstChild("MuzzleTip", true)
		assert(tip and tip:IsA("Attachment"))
		tip.Parent.CFrame = CFrame.new(position - tip.Position)
		return tip
	end
	local muzzle = positionMuzzle(sidearm, root.Position + Vector3.new(0, 1.25, 0))
	assert(not weapon:request("Fire", enemy.Model, character))
	assert(not weapon:request("Fire", aim, plot))
	assert(not weapon:request("Fire", Vector3.new(math.huge, 0, 0), character))
	assert(weapon.ammo == Config.Weapon.Levels[1].Magazine and enemy.Health == fullHealth)

	blocker.Position = (muzzle.WorldPosition + aim) / 2
	blocker.CanQuery = true
	assert(weapon:request("Fire", aim, character))
	assert(lastShot and lastShot.From == muzzle.WorldPosition and lastShot.Hit and enemy.Health == fullHealth)
	assert((lastShot.To - blocker.Position).Magnitude < 2)
	blocker.CanQuery = false
	weapon.nextShot = 0
	assert(weapon:request("Fire", muzzle.WorldPosition + Vector3.new(0, 50, 0), character))
	assert(lastShot and not lastShot.Hit and enemy.Health == fullHealth)
	assert(math.abs((lastShot.To - lastShot.From).Magnitude - Config.Weapon.Range) < .01)
	weapon.nextShot = 0
	local fake = enemy.Model:Clone()
	fake:PivotTo(enemy.Model:GetPivot() + (muzzle.WorldPosition - aim) * .5)
	fake.Parent = plot
	assert(weapon:request("Fire", aim, character))
	assert(lastShot and lastShot.Hit and enemy.Health == fullHealth)
	fake:Destroy()
	weapon.nextShot = 0

	assert(weapon:request("Fire", aim, character))
	assert(enemy.Health == fullHealth - Config.Weapon.Levels[1].Damage and weapon.ammo == Config.Weapon.Levels[1].Magazine - 4)
	sidearm.Parent = backpack
	assert(not weapon:request("Reload", nil, character))
	sidearm.Parent = character
	assert(not weapon:request("Fire", aim, character))
	assert(weapon:request("Reload", nil, character))
	assert(not weapon:request("Fire", aim, character))
	weapon.reloadAt = os.clock()
	weapon:step()
	assert(weapon.ammo == Config.Weapon.Levels[1].Magazine and weapon.reloadAt == 0)

	local data = runtime.board.data
	data.Coins = Config.Weapon.Levels[2].Cost
	assert(not weapon:request("Upgrade", 1, character))
	sidearm.Parent = backpack
	local firingPosition = root.Position
	root.Position = plot.ArmoryCounter.Position + Vector3.new(0, 3, 0)
	for level = 2, #Config.Weapon.Levels do
		data.Coins = Config.Weapon.Levels[level].Cost
		assert(weapon:request("Upgrade", level - 1, character))
		assert(data.Coins == 0 and data.Upgrades.WeaponLevel == level)
	end
	assert(not weapon:request("Upgrade", #Config.Weapon.Levels, character))
	assert(not weapon:request("Upgrade", 1, character))
	root.Position = firingPosition
	sidearm = backpack:FindFirstChildOfClass("Tool")
	assert(sidearm and sidearm.ToolTip == Config.Weapon.Levels[5].Name)
	sidearm.Parent = character
	positionMuzzle(sidearm, root.Position + Vector3.new(0, 1.25, 0))
	assert(weapon:request("Reload", nil, character))
	weapon.reloadAt = os.clock()
	weapon:step()
	assert(weapon.ammo == Config.Weapon.Levels[5].Magazine)
	enemy.Health = fullHealth
	weapon.nextShot = 0
	local beforeShot = os.clock()
	assert(weapon:request("Fire", aim, character))
	assert(enemy.Health == fullHealth - Config.Weapon.Levels[5].Damage)
	assert(weapon.nextShot >= beforeShot + Config.Weapon.Levels[5].FireInterval)
	assert(weapon.nextShot <= os.clock() + Config.Weapon.Levels[5].FireInterval)
	weapon.ammo = 0
	weapon.nextShot = 0
	assert(not weapon:request("Fire", aim, character))
	humanoid.Health = 0
	assert(not weapon:request("Fire", aim, character))
	assert(runtime.board.data.Towers[oldTowerId] and runtime.active)
	print("[ZombieMergeDefense] Phase 6 verification passed: shot authority, cooldown, reload, upgrade, and tower continuity")
end, debug.traceback)
plot:Destroy()
assert(ok, failure)
