--!strict
local Config = require(game.ReplicatedStorage.ZombieMergeShared.GameConfig)
local SidearmVisual = require(game.ReplicatedStorage.ZombieMergeShared.SidearmVisual)
local WeaponConfig = Config.Weapon
local PlayerWeapon = {}
PlayerWeapon.__index = PlayerWeapon

local function createSidearm(backpack: Backpack, level: number): Tool
	local tool = Instance.new("Tool")
	tool.Name = "Sidearm"
	tool.ToolTip = Config.Weapon.Levels[level].Name
	tool.CanBeDropped = false
	tool.ManualActivationOnly = true
	tool:SetAttribute("DefenseSidearm", true)
	SidearmVisual.build(tool, level)
	tool.Parent = backpack
	return tool
end

function PlayerWeapon.new(player: Player, runtime)
	local self = setmetatable({
		player = player, runtime = runtime, ammo = WeaponConfig.Levels[runtime.board.data.Upgrades.WeaponLevel].Magazine,
		nextShot = 0, reloadAt = 0, character = nil, dead = false, tool = nil,
	}, PlayerWeapon)
	self:step()
	return self
end

function PlayerWeapon:_publish()
	local fields = {
		WeaponAmmo = self.ammo, WeaponReloading = self.reloadAt > 0,
		WeaponLevel = self.runtime.board.data.Upgrades.WeaponLevel,
		WeaponEquipped = self.tool ~= nil and self.tool.Parent == self.character and not self.dead,
	}
	for key, value in fields do
		if self.player:GetAttribute(key) ~= value then self.player:SetAttribute(key, value) end
	end
end

function PlayerWeapon:step()
	local character = self.player.Character
	local level = self.runtime.board.data.Upgrades.WeaponLevel
	local magazine = WeaponConfig.Levels[level].Magazine
	if character ~= self.character then
		if self.tool then self.tool:Destroy(); self.tool = nil end
		self.character, self.ammo = character, magazine
		self.nextShot, self.reloadAt = 0, 0
	end
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	self.dead = not humanoid or humanoid.Health <= 0
	if self.dead then
		self.reloadAt = 0
	else
		if not self.tool or not self.tool.Parent then
			local backpack = self.player:FindFirstChildOfClass("Backpack")
			if backpack then self.tool = createSidearm(backpack, level) end
		end
		if self.reloadAt > 0 and os.clock() >= self.reloadAt then
			self.ammo, self.reloadAt = magazine, 0
		end
	end
	self:_publish()
end

function PlayerWeapon:stop()
	if self.tool then self.tool:Destroy(); self.tool = nil end
	for _, key in { "WeaponAmmo", "WeaponReloading", "WeaponLevel", "WeaponEquipped" } do
		self.player:SetAttribute(key, nil)
	end
end

function PlayerWeapon:request(action, target, character)
	self:step()
	if self.dead or not self.character or character ~= self.character then return false, "Character unavailable" end
	local data = self.runtime.board.data
	local level = data.Upgrades.WeaponLevel
	if action == "Upgrade" then
		local root = self.character:FindFirstChild("HumanoidRootPart")
		local shop = self.runtime.plot:FindFirstChild("ArmoryCounter")
		if not root or not root:IsA("BasePart") or not shop or not shop:IsA("BasePart")
			or (root.Position - shop.Position).Magnitude > WeaponConfig.ShopRadius then
			return false, "Move closer to the armory"
		end
		if target ~= level then return false, "Weapon level changed" end
		local nextLevel = WeaponConfig.Levels[level + 1]
		if not nextLevel then return false, "Weapon is at max level" end
		if data.Coins < nextLevel.Cost then return false, "Not enough Coins" end
		data.Coins -= nextLevel.Cost
		data.Upgrades.WeaponLevel += 1
		if self.tool then self.tool:Destroy(); self.tool = nil end
		self:step()
		self.runtime:_publish()
		return true, "Weapon upgraded"
	end

	if not self.tool or self.tool.Parent ~= self.character then return false, "Equip the sidearm first" end
	local stats = WeaponConfig.Levels[level]
	local now = os.clock()
	if self.reloadAt > 0 then return false, "Reloading" end
	if action == "Reload" then
		if self.ammo == stats.Magazine then return false, "Magazine is full" end
		self.reloadAt = now + WeaponConfig.ReloadSeconds
		self:_publish()
		return true, "Reloading"
	end
	if action ~= "Fire" or typeof(target) ~= "Vector3" then return false, "Invalid aim" end
	if self.ammo <= 0 then return false, "Reload to fire" end
	if now < self.nextShot then return false, "Weapon cooling down" end
	local muzzle = self.tool:FindFirstChild("MuzzleTip", true)
	if not muzzle or not muzzle:IsA("Attachment") then return false, "Sidearm unavailable" end
	local origin = muzzle.WorldPosition
	local offset = target - origin
	local distance = offset.Magnitude
	if not (distance > 0.001 and distance < math.huge) then return false, "Invalid aim" end
	local direction = offset / distance * WeaponConfig.Range
	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Exclude
	ray.FilterDescendantsInstances = { self.character }
	local hit = workspace:Raycast(origin, direction, ray)
	local model = hit and hit.Instance.Parent
	local targetId = model and model.Parent == self.runtime.plot.Enemies and model:GetAttribute("EnemyId")
	local enemy = if typeof(targetId) == "number" then self.runtime.enemies[targetId] else nil

	self.ammo -= 1
	self.nextShot = now + stats.FireInterval
	self.runtime.emit({ Kind = "WeaponShot", From = origin, To = if hit then hit.Position else origin + direction, Hit = hit ~= nil })
	if enemy and enemy.Model == model then
		self.runtime:damageEnemy(targetId, stats.Damage)
	end
	self.runtime:_publish()
	self:_publish()
	return true, if enemy and enemy.Model == model then "Hit" else "Fired"
end

return PlayerWeapon
