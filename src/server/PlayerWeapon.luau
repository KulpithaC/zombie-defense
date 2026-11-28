--!strict
local Config = require(game.ReplicatedStorage.ZombieMergeShared.GameConfig)
local WeaponConfig = Config.Weapon
local PlayerWeapon = {}
PlayerWeapon.__index = PlayerWeapon

function PlayerWeapon.new(player: Player, runtime)
	local self = setmetatable({
		player = player, runtime = runtime, ammo = WeaponConfig.Magazine,
		nextShot = 0, reloadAt = 0, character = nil, dead = false,
	}, PlayerWeapon)
	self:step()
	return self
end

function PlayerWeapon:_publish()
	local fields = {
		WeaponAmmo = self.ammo, WeaponReloading = self.reloadAt > 0,
		WeaponLevel = self.runtime.board.data.Upgrades.WeaponLevel,
		WeaponAvailable = self.character ~= nil and not self.dead,
	}
	for key, value in fields do
		if self.player:GetAttribute(key) ~= value then self.player:SetAttribute(key, value) end
	end
end

function PlayerWeapon:step()
	local character = self.player.Character
	if character ~= self.character then
		self.character, self.ammo = character, WeaponConfig.Magazine
		self.nextShot, self.reloadAt = 0, 0
	end
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	self.dead = not humanoid or humanoid.Health <= 0
	if self.dead then
		self.reloadAt = 0
	elseif self.reloadAt > 0 and os.clock() >= self.reloadAt then
		self.ammo, self.reloadAt = WeaponConfig.Magazine, 0
	end
	self:_publish()
end

function PlayerWeapon:stop()
	for _, key in { "WeaponAmmo", "WeaponReloading", "WeaponLevel", "WeaponAvailable" } do
		self.player:SetAttribute(key, nil)
	end
end

function PlayerWeapon:request(action, target, character)
	self:step()
	if self.dead or not self.character or character ~= self.character then return false, "Character unavailable" end
	local data = self.runtime.board.data
	local level = data.Upgrades.WeaponLevel
	if action == "Upgrade" then
		if target ~= level then return false, "Weapon level changed" end
		local nextLevel = WeaponConfig.Levels[level + 1]
		if not nextLevel then return false, "Weapon is at max level" end
		if data.Coins < nextLevel.Cost then return false, "Not enough Coins" end
		data.Coins -= nextLevel.Cost
		data.Upgrades.WeaponLevel += 1
		self:_publish()
		self.runtime:_publish()
		return true, "Weapon upgraded"
	end

	local now = os.clock()
	if self.reloadAt > 0 then return false, "Reloading" end
	if action == "Reload" then
		if self.ammo == WeaponConfig.Magazine then return false, "Magazine is full" end
		self.reloadAt = now + WeaponConfig.ReloadSeconds
		self:_publish()
		return true, "Reloading"
	end
	if action ~= "Fire" or typeof(target) ~= "Instance" or target.Parent ~= self.runtime.plot.Enemies then
		return false, "Select an enemy in your base"
	end
	if self.ammo <= 0 then return false, "Reload to fire" end
	if now < self.nextShot then return false, "Weapon cooling down" end
	local targetId = target:GetAttribute("EnemyId")
	local enemy = if typeof(targetId) == "number" then self.runtime.enemies[targetId] else nil
	local root = self.character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") or not enemy or enemy.Model ~= target then
		return false, "Enemy is unavailable"
	end
	local origin = root.Position + Vector3.new(0, 1.25, 0)
	local direction = enemy.Model.Torso.Position - origin
	if direction.Magnitude > WeaponConfig.Range or direction.Magnitude <= 0 then return false, "Enemy out of range" end
	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Exclude
	ray.FilterDescendantsInstances = { self.character }
	local hit = workspace:Raycast(origin, direction, ray)
	if not hit or not hit.Instance:IsDescendantOf(enemy.Model) then return false, "Line of sight blocked" end

	self.ammo -= 1
	self.nextShot = now + WeaponConfig.FireInterval
	self.runtime.emit({ Kind = "WeaponShot", From = origin, To = hit.Position })
	self.runtime:damageEnemy(targetId, WeaponConfig.Levels[level].Damage)
	self.runtime:_publish()
	self:_publish()
	return true, "Hit"
end

return PlayerWeapon
