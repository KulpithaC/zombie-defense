--!strict
-- Original procedural combat models. All moving enemies are anchored and simulated by the server.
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

function CombatModels.place(plot: Model, model: Model, index: number)
	local slot = plot.Slots[string.format("Slot_%02d", index)]
	model:PivotTo(CFrame.new(slot.Position + Vector3.new(0, 0.5, 0)))
	model:SetAttribute("SlotIndex", index)
end

function CombatModels.tower(plot: Model, owner: number, id: string, tower): Model
	local model = Instance.new("Model")
	local kind, level = tower.Kind, tower.Level
	local color = Config.Towers[kind].Color
	local milestone = if level >= 5 then 3 elseif level >= 3 then 2 else 1
	model.Name = kind
	model:SetAttribute("TowerId", id)
	model:SetAttribute("Kind", kind)
	model:SetAttribute("Level", level)
	model:SetAttribute("OwnerUserId", owner)
	model:SetAttribute("ModelMilestone", milestone)
	local base = part(model, "Base", Vector3.new(5, 1, 5), Vector3.new(0, 0.5, 0), Config.Palette.Slot, Groups.Towers)
	model.PrimaryPart = base
	base.Material = Enum.Material.DiamondPlate
	part(model, "Pedestal", Vector3.new(2, 2, 2), Vector3.new(0, 2, 0), Config.Palette.Core, Groups.Towers)
	local gunSize = if kind == "Bomb" then Vector3.new(3.6, 2.8, 3) else Vector3.new(2.5, 1.5, 2.5)
	part(model, "Gun", gunSize, Vector3.new(0, 3.5, 0), color, Groups.Towers).Material = Enum.Material.Metal
	local bore = if kind == "Bomb" then 1.65 elseif kind == "Ice" then 1.1 else 0.7
	part(model, "Barrel", Vector3.new(bore, bore, 3), Vector3.new(0, 3.5, -2), Config.Palette.Lane, Groups.Towers)
	part(model, "Muzzle", Vector3.new(bore, bore, 0.5), Vector3.new(0, 3.5, -3.6), color, Groups.Towers).Material = Enum.Material.Neon
	if kind == "Ice" then
		local crystal = part(model, "Crystal", Vector3.new(1.35, 1.35, 1.35), Vector3.new(0, 4.6, 0), color, Groups.Towers)
		crystal.Orientation = Vector3.new(0, 45, 45)
		crystal.Material = Enum.Material.Neon
	end
	for rail = 1, milestone - 1 do
		part(model, "Armor", Vector3.new(3.5 + rail * 0.45, 0.35, 3.2),
			Vector3.new(0, 1.15 + rail * 0.45, 0), color, Groups.Towers)
	end
	CombatModels.place(plot, model, tower.Slot)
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
	model:SetAttribute("EnemyKind", stats.Kind)
	model:SetAttribute("Heavy", stats.Kind == "Boss" or stats.Kind == "Tank")
	model:SetAttribute("Slowed", false)
	local variant = Config.EnemyKinds[stats.Kind]
	local skin = variant.Color
	local cloth = Config.Palette.Ground:Lerp(skin, 0.3)
	local torso = part(model, "Torso", Vector3.new(2.6, 2.4, 1.4), Vector3.new(0, 2.4, 0), cloth, Groups.Enemies)
	model.PrimaryPart = torso
	torso.CanQuery = true
	torso.Material = Enum.Material.Fabric
	part(model, "Head", Vector3.new(1.7, 1.7, 1.7), Vector3.new(0, 4.4, 0), skin, Groups.Enemies).CanQuery = true
	for _, side in { -1, 1 } do
		part(model, "Arm", Vector3.new(0.8, 0.8, 2.4), Vector3.new(side * 1.7, 3, -0.5), skin, Groups.Enemies)
		part(model, "Leg", Vector3.new(0.9, 1.3, 1), Vector3.new(side * 0.7, 0.65, 0), Config.Palette.Lane, Groups.Enemies)
		part(model, "Eye", Vector3.new(0.25, 0.25, 0.1), Vector3.new(side * 0.4, 4.6, -0.9), Config.Palette.Danger, Groups.Enemies).Material = Enum.Material.Neon
	end
	if stats.Kind == "Tank" or stats.Kind == "Boss" then
		part(model, "Armor", Vector3.new(3.3, 1.7, 0.6), Vector3.new(0, 2.75, -0.85), skin, Groups.Enemies).Material = Enum.Material.DiamondPlate
	end
	if stats.Kind == "Boss" then
		part(model, "Crown", Vector3.new(2.1, 0.45, 2.1), Vector3.new(0, 5.4, 0), Config.Palette.Danger, Groups.Enemies).Material = Enum.Material.Neon
		for _, side in { -1, 1 } do
			part(model, "Pauldron", Vector3.new(1.4, 1.25, 1.8), Vector3.new(side * 1.65, 3.55, 0), skin, Groups.Enemies).Material = Enum.Material.Metal
		end
	end
	-- Pivot at the feet, independent of the primary part's center.
	model.PrimaryPart = nil
	model.WorldPivot = CFrame.new()
	model:ScaleTo(variant.Size)
	local slowGlow = Instance.new("Highlight")
	slowGlow.Name = "IceSlow"
	slowGlow.DepthMode = Enum.HighlightDepthMode.Occluded
	slowGlow.FillColor = Config.Towers.Ice.Color
	slowGlow.OutlineColor = Config.Towers.Ice.Color
	slowGlow.FillTransparency = 0.65
	slowGlow.Enabled = false
	slowGlow.Parent = model
	model:GetAttributeChangedSignal("Slowed"):Connect(function()
		slowGlow.Enabled = model:GetAttribute("Slowed") == true
	end)
	model.Parent = plot.Enemies
	return model
end

return table.freeze(CombatModels)
