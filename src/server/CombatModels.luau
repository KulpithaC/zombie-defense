--!strict
-- Owned graybox models. All moving enemies are anchored and simulated by the server.
local Config = require(game.ReplicatedStorage.ZombieMergeShared.GameConfig)
local Groups = require(script.Parent.CollisionGroups)
local CombatModels = {}

local function part(model: Model, name: string, size: Vector3, offset: Vector3, color: Color3, group: string): Part
	local item = Instance.new("Part")
	item.Name = name
	item.Size = size
	item.Position = offset
	item.Color = color
	item.Material = Enum.Material.SmoothPlastic
	item.Anchored = true
	item.CanCollide = false
	item.CanTouch = false
	item.CanQuery = false
	item.CollisionGroup = group
	item.TopSurface = Enum.SurfaceType.Smooth
	item.BottomSurface = Enum.SurfaceType.Smooth
	item.Parent = model
	return item
end

function CombatModels.tower(plot: Model, owner: number): Model
	local model = Instance.new("Model")
	model.Name = "StarterMachineGun"
	model:SetAttribute("TowerId", "starter-" .. owner)
	model:SetAttribute("Kind", "MachineGun")
	model:SetAttribute("Level", 1)
	model:SetAttribute("SlotIndex", Config.Combat.TowerSlot)
	model:SetAttribute("OwnerUserId", owner)
	local base = part(model, "Base", Vector3.new(5, 1, 5), Vector3.new(0, 0.5, 0), Config.Palette.Slot, Groups.Towers)
	model.PrimaryPart = base
	part(model, "Pedestal", Vector3.new(2, 2, 2), Vector3.new(0, 2, 0), Config.Palette.Core, Groups.Towers)
	part(model, "Gun", Vector3.new(2.5, 1.5, 2.5), Vector3.new(0, 3.5, 0), Config.Palette.Accent, Groups.Towers)
	part(model, "Barrel", Vector3.new(0.7, 0.7, 3), Vector3.new(0, 3.5, -2), Config.Palette.Lane, Groups.Towers)
	part(model, "Muzzle", Vector3.new(0.5, 0.5, 0.5), Vector3.new(0, 3.5, -3.6), Config.Palette.Danger, Groups.Towers)
	local slot = plot.Slots[string.format("Slot_%02d", Config.Combat.TowerSlot)]
	model:PivotTo(CFrame.new(slot.Position + Vector3.new(0, 0.5, 0)))
	model.Parent = plot.Towers
	return model
end

function CombatModels.enemy(plot: Model, id: number, generation: number, stats): Model
	local model = Instance.new("Model")
	model.Name = string.format("Zombie_%d_%d", generation, id)
	model:SetAttribute("EnemyId", id)
	model:SetAttribute("Generation", generation)
	model:SetAttribute("PlotId", plot.Name)
	model:SetAttribute("Health", stats.Health)
	model:SetAttribute("MaxHealth", stats.Health)
	model:SetAttribute("Heavy", stats.Heavy)
	local skin = if stats.Heavy then Config.Palette.Danger else Color3.fromRGB(137, 173, 109)
	local torso = part(model, "Torso", Vector3.new(2.6, 2.4, 1.4), Vector3.new(0, 2.4, 0), Config.Palette.Ground, Groups.Enemies)
	model.PrimaryPart = torso
	part(model, "Head", Vector3.new(1.7, 1.7, 1.7), Vector3.new(0, 4.4, 0), skin, Groups.Enemies)
	for _, side in { -1, 1 } do
		part(model, "Arm", Vector3.new(0.8, 0.8, 2.4), Vector3.new(side * 1.7, 3, -0.5), skin, Groups.Enemies)
		part(model, "Leg", Vector3.new(0.9, 1.3, 1), Vector3.new(side * 0.7, 0.65, 0), Config.Palette.Lane, Groups.Enemies)
		part(model, "Eye", Vector3.new(0.25, 0.25, 0.1), Vector3.new(side * 0.4, 4.6, -0.9), Config.Palette.Danger, Groups.Enemies)
	end
	if stats.Heavy then model:ScaleTo(1.3) end
	-- Pivot at the feet, independent of the primary part's center.
	model.PrimaryPart = nil
	model.WorldPivot = CFrame.new()
	model.Parent = plot.Enemies
	return model
end

return table.freeze(CombatModels)
