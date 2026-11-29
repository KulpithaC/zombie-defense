--!strict
local Config = require(script.Parent.GameConfig)
local TowerVisual = {}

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

function TowerVisual.create(kind: string, level: number, group: string): Model
	local model = Instance.new("Model")
	local color = Config.Towers[kind].Color
	local milestone = if level >= 5 then 3 elseif level >= 3 then 2 else 1
	local dark = Color3.fromRGB(37, 46, 54)
	local steel = Color3.fromRGB(85, 102, 111)
	local function form(name: string, size: Vector3, xyz: Vector3, tint: Color3, shape: Enum.PartType?, rotation: CFrame?, material: Enum.Material?)
		local item = part(model, name, size, xyz, tint, group)
		item.Shape = shape or Enum.PartType.Block
		item.CFrame = CFrame.new(xyz) * (rotation or CFrame.identity)
		item.Material = material or Enum.Material.Metal
		return item
	end
	local cylinder = Enum.PartType.Cylinder
	local vertical = CFrame.Angles(0, 0, math.pi / 2)
	local forward = CFrame.Angles(0, math.pi / 2, 0)
	local base = form("Base", Vector3.new(5.6,.32,5.6), Vector3.new(0,.5,0), dark, nil, nil, Enum.Material.DiamondPlate)
	model.PrimaryPart = base
	form("Bearing", Vector3.new(.55,4.65,4.65), Vector3.new(0,.91,0), steel, cylinder, vertical)
	form("Turntable", Vector3.new(.40,3.9,3.9), Vector3.new(0,1.30,0), dark, cylinder, vertical)
	for _, x in {-2.32, 2.32} do
		for _, z in {-2.32, 2.32} do
			form("Anchor", Vector3.new(.22,.46,.46), Vector3.new(x,.75,z), steel, cylinder, vertical)
		end
	end
	if kind == "MachineGun" then
		for _, x in {-1.08,1.08} do
			form("Yoke", Vector3.new(.52,2.0,1.4), Vector3.new(x,2.25,.20), dark, nil, CFrame.Angles(-.28,0,0))
			form("Drive", Vector3.new(.28,1.27,1.27), Vector3.new(x*1.19,3.05,.12), color, cylinder)
		end
		form("Gun", Vector3.new(1.65,.86,2.0), Vector3.new(0,3.02,.1), steel)
		form("Feed", Vector3.new(1.15,1.12,1.48), Vector3.new(0,3.09,1.13), color)
		for _, x in {-.35,.35} do
			form("Barrel", Vector3.new(2.5,.38,.38), Vector3.new(x,3.08,-1.97), dark, cylinder, forward)
			form("Brake", Vector3.new(.43,.53,.53), Vector3.new(x,3.08,-3.06), steel, cylinder, forward)
		end
		form("Muzzle", Vector3.new(.18,.19,.19), Vector3.new(0,3.08,-3.37), color, nil, nil, Enum.Material.Neon)
	elseif kind == "Bomb" then
		form("Cradle", Vector3.new(2.4,2.0,2.0), Vector3.new(0,2.18,.30), dark, nil, CFrame.Angles(.35,0,0))
		local tilt = CFrame.Angles(-.27,0,0)
		local axis = tilt * forward
		local origin = CFrame.new(0,3.10,.18) * tilt
		for _, spec in {
			{"Gun", Vector3.new(2.6,2.45,2.45), 0, color},
			{"Barrel", Vector3.new(2.8,1.50,1.50), -1.65, dark},
			{"Collar", Vector3.new(.40,1.78,1.78), -2.60, steel},
			{"Muzzle", Vector3.new(.20,.91,.91), -3.08, color},
		} do
			form(spec[1], spec[2], origin:PointToWorldSpace(Vector3.new(0,0,spec[3])), spec[4], cylinder, axis)
		end
	else
		form("Chamber", Vector3.new(1.75,2.0,1.77), Vector3.new(0,2.22,.45), dark, cylinder, vertical)
		local crystal = form("Crystal", Vector3.new(1.38,1.38,1.38), Vector3.new(0,3.19,.54), color,
			nil, CFrame.Angles(.55,.70,.55), Enum.Material.Neon)
		crystal.Transparency = .10
		for _, x in {-1.15,1.15} do
			form("EmitterArm", Vector3.new(.43,.74,2.9), Vector3.new(x,2.98,-.87), steel, nil, CFrame.Angles(0,x*.18,0))
			form("Coolant", Vector3.new(.54,.28,1.7), Vector3.new(x,3.36,-.74), color, nil, CFrame.Angles(0,x*.18,0), Enum.Material.Neon)
		end
		form("Muzzle", Vector3.new(.4,.38,.38), Vector3.new(0,3.04,-2.24), color, Enum.PartType.Ball, nil, Enum.Material.Neon)
	end
	for rail = 1, milestone - 1 do
		for _, x in {-1.94,1.94} do
			form("UpgradeRail", Vector3.new(.25,.22,1.06), Vector3.new(x,1.56,.76-(rail-1)*1.46), color, nil, nil, Enum.Material.Neon)
		end
	end
	return model
end

return table.freeze(TowerVisual)
