--!strict
local HttpService = game:GetService("HttpService")
local Config = require(game.ReplicatedStorage.ZombieMergeShared.GameConfig)
local Rules = require(game.ReplicatedStorage.ZombieMergeShared.CombatRules)
local Models = require(script.Parent.CombatModels)
local PlayerData = require(script.Parent.PlayerData)
local TowerBoard = {}
TowerBoard.__index = TowerBoard

function TowerBoard.new(plot, owner, data)
	local self = setmetatable({
		plot = plot, owner = owner, data = data or PlayerData.create(), live = {}, slots = {}, sequence = 0,
	}, TowerBoard)
	if next(self.data.Towers) == nil then
		self:_add("MachineGun", 1, Config.Combat.TowerSlot)
	else
		for id, tower in self.data.Towers do self:_mount(id, tower) end
	end
	return self
end

function TowerBoard:_add(kind, level, slot)
	local id = HttpService:GenerateGUID(false)
	local tower = { Kind = kind, Level = level, Slot = slot }
	self.data.Towers[id] = tower
	return self:_mount(id, tower)
end

function TowerBoard:_mount(id, tower)
	local model = Models.tower(self.plot, self.owner, id, tower)
	self.live[id] = { Model = model, Timer = 0, Kind = tower.Kind, Level = tower.Level, Stats = Rules.tower(tower.Kind, tower.Level) }
	self.slots[tower.Slot] = id
	return model
end

function TowerBoard:_remove(id)
	self.slots[self.data.Towers[id].Slot] = nil
	self.data.Towers[id] = nil
	self.live[id].Model:Destroy()
	self.live[id] = nil
end

function TowerBoard:request(sequence, action, slot, source, expected, buyLevel)
	if typeof(sequence) ~= "number" or sequence ~= self.sequence + 1 then
		return false, "Request already handled or out of order"
	end
	self.sequence = sequence
	if typeof(slot) ~= "number" or not (slot >= 1 and slot <= Config.Placement.Rows * Config.Placement.Columns and slot % 1 == 0) then
		return false, "Invalid slot"
	end
	local target = self.slots[slot]
	if action == "Buy" then
		local tower = if typeof(source) == "string" then Config.Towers[source] else nil
		if not tower then return false, "Unknown tower type" end
		local level = if buyLevel == nil then 1 else buyLevel
		if level ~= 1 and level ~= Config.Progression.AdvancedBuyLevel then return false, "Invalid purchase level" end
		if level > 1 and (self.data.HighestClearedWave or -1) < Config.Progression.AdvancedUnlockWave then
			return false, "Clear wave " .. Config.Progression.AdvancedUnlockWave .. " to unlock level " .. level
		end
		if target then
			return false, if #self.plot.Towers:GetChildren() >= Config.Placement.Rows * Config.Placement.Columns
				then "Board full — merge towers to free a slot" else "Choose an empty slot"
		end
		local price = Rules.price(source, level)
		if self.data.Coins < price then return false, "Not enough Coins" end
		self:_add(source, level, slot)
		self.data.Coins -= price
		return true, tower.Name .. " Lv. " .. level .. " placed"
	end
	if action ~= "Transfer" or typeof(source) ~= "string" then return false, "Invalid action" end
	local tower = self.data.Towers[source]
	if not tower then return false, "Choose a tower you own" end
	if target == source or (target or "") ~= expected then return false, "Slot changed — choose again" end
	if not target then
		self.slots[tower.Slot] = nil
		self.slots[slot] = source
		tower.Slot = slot
		Models.place(self.plot, self.live[source].Model, slot)
		return true, "Tower moved"
	end
	local other = self.data.Towers[target]
	if other.Kind ~= tower.Kind or other.Level ~= tower.Level then return false, "Match tower type and level" end
	if tower.Level >= Config.Progression.MaxTowerLevel then return false, "Tower is already max level" end
	self:_remove(source)
	self:_remove(target)
	local merged = self:_add(tower.Kind, tower.Level + 1, slot)
	return true, "Merged to level " .. (tower.Level + 1), merged:GetPivot().Position
end

return TowerBoard
