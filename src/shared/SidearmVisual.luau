--!strict
local Config = require(script.Parent.GameConfig)
local Visual = {}

function Visual.build(parent: Instance, level: number): Part
	local stats = Config.Weapon.Levels[level]
	local steel = Color3.fromRGB(49, 57, 65)
	local grip = Color3.fromRGB(29, 34, 41)
	local function piece(name, size, position, color, angle)
		local part = Instance.new("Part")
		part.Name, part.Size, part.Color = name, size, color
		part.Material = Enum.Material.Metal
		part.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, angle or 0)
		part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
		part.Massless = true
		part.Parent = parent
		return part
	end
	local handle = piece("Handle", Vector3.new(.32,.68,.39), Vector3.zero, grip, 0)
	local function add(name, size, position, color, angle)
		local part = piece(name, size, position, color, angle)
		local weld = Instance.new("WeldConstraint", part)
		weld.Part0, weld.Part1 = handle, part
		return part
	end
	local length = if level >= 4 then 1.8 else 1.1 + .12 * level
	add("Frame", Vector3.new(.37,.28,length), Vector3.new(0,.35,-.27), steel)
	add("Slide", Vector3.new(.34,.23,length*.95), Vector3.new(0,.60,-.27), stats.Finish)
	add("FrontSight", Vector3.new(.08,.12,.1), Vector3.new(0,.77,-.27-length*.42), grip)
	add("RearSight", Vector3.new(.25,.10,.12), Vector3.new(0,.77,.11), grip)
	add("GuardFront", Vector3.new(.14,.26,.09), Vector3.new(0,.11,-.56), steel)
	add("GuardBottom", Vector3.new(.14,.08,.37), Vector3.new(0,-.02,-.39), steel)
	local muzzle = add("Muzzle", Vector3.new(if level == 4 then .52 else .28,.22,.22), Vector3.new(0,.58,-.38-length*.5), grip)
	local tipPart = muzzle
	if level == 2 then
		add("ExtendedMagazine", Vector3.new(.29,.22,.39), Vector3.new(0,-.42,.05), stats.Finish)
	elseif level == 3 then
		add("ReflexSight", Vector3.new(.26,.19,.32), Vector3.new(0,.85,-.08), steel)
		add("SightGlass", Vector3.new(.17,.1,.02), Vector3.new(0,.87,-.25), stats.Finish).Material = Enum.Material.Neon
	elseif level == 4 then
		tipPart = add("Compensator", Vector3.new(.54,.30,.35), muzzle.Position + Vector3.new(0,0,-.10), stats.Finish)
	elseif level == 5 then
		add("Underbarrel", Vector3.new(.44,.32,.77), Vector3.new(0,.17,-.70), steel)
		add("ChargeRail", Vector3.new(.50,.08,.78), Vector3.new(0,.3,-.70), stats.Finish).Material = Enum.Material.Neon
		add("Optic", Vector3.new(.24,.21,.48), Vector3.new(0,.83,-.21), steel)
	end
	local tip = Instance.new("Attachment")
	tip.Name = "MuzzleTip"
	tip.Position = Vector3.new(0, 0, -tipPart.Size.Z / 2)
	tip.Parent = tipPart
	return handle
end

return table.freeze(Visual)
