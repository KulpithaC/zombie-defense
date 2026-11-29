--!strict
-- Original environment geometry. Combat positions are owned by PlotLayout.
local Lighting = game:GetService("Lighting")
local Config = require(game.ReplicatedStorage.ZombieMergeShared.GameConfig)
local Foliage = require(script.Parent.Foliage)
local Layout = require(game.ReplicatedStorage.ZombieMergeShared.PlotLayout)
local Outpost = {}

local concrete = Color3.fromRGB(83, 94, 100)
local steel = Color3.fromRGB(50, 63, 69)
local asphalt = Color3.fromRGB(59, 65, 69)
local ochre = Color3.fromRGB(198, 149, 76)
local lamp = Color3.fromRGB(255, 219, 151)
local teal = Config.Palette.Accent
local y = Config.Plots.GroundTop

local function block(parent: Instance, name: string, size: Vector3, position: Vector3, color: Color3, material: Enum.Material, solid: boolean?): Part
	local p = Instance.new("Part")
	p.Name, p.Size, p.Position = name, size, position
	p.Color, p.Material = color, material
	p.Anchored, p.CanTouch = true, false
	p.CanCollide = solid == true
	p.CanQuery = p.CanCollide
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function folder(parent: Instance, name: string): Folder
	local f = Instance.new("Folder")
	f.Name, f.Parent = name, parent
	return f
end

local function sign(part: BasePart, face: Enum.NormalId, caption: string, color: Color3)
	local gui = Instance.new("SurfaceGui")
	gui.Face, gui.CanvasSize = face, Vector2.new(768, 128)
	gui.LightInfluence = 0
	gui.Parent = part
	local title = Instance.new("TextLabel")
	title.Size = UDim2.fromScale(0.92, 0.72)
	title.Position = UDim2.fromScale(0.04, 0.14)
	title.BackgroundTransparency = 1
	title.Text, title.TextColor3, title.TextScaled = caption, color, true
	title.Font = Enum.Font.GothamBold
	title.Parent = gui
end
Outpost.sign = sign

local function floodlight(parent: Instance, x: number, z: number)
	block(parent, "LampPole", Vector3.new(.5, 10, .5), Vector3.new(x, y + 5, z), steel, Enum.Material.Metal)
	local fixture = block(parent, "Floodlight", Vector3.new(2.2, .4, 1.1),
		Vector3.new(x, y + 10, z), lamp, Enum.Material.Neon)
	local light = Instance.new("SurfaceLight")
	light.Face, light.Range, light.Angle = Enum.NormalId.Bottom, 20, 115
	light.Color, light.Brightness = lamp, 1.5
	light.Parent = fixture
end

local function truck(parent: Instance, position: Vector3)
	local vehicle = folder(parent, "ServiceTruck")
	local olive = Color3.fromRGB(120, 126, 91)
	block(vehicle, "Chassis", Vector3.new(13, .7, 4.6), position + Vector3.new(0, 1.5, 0), steel, Enum.Material.Metal, true)
	block(vehicle, "Cab", Vector3.new(4.2, 3.1, 4.5), position + Vector3.new(-4.1, 3.2, 0), olive, Enum.Material.Metal, true)
	block(vehicle, "Windscreen", Vector3.new(.13, 1.1, 3.9), position + Vector3.new(-6.22, 3.91, 0),
		Color3.fromRGB(69, 109, 121), Enum.Material.Glass)
	block(vehicle, "CargoBed", Vector3.new(7.8, 2.7, 4.7), position + Vector3.new(2.25, 3.09, 0),
		Color3.fromRGB(128, 132, 103), Enum.Material.Fabric, true)
	for _, side in {-1, 1} do
		for _, x in {-4.1, 3.9} do
			local tyre = block(vehicle, "Tyre", Vector3.new(.85, 2.3, 2.3), position + Vector3.new(x, 1.17, side * 2.3),
				asphalt, Enum.Material.Rubber)
			tyre.Shape = Enum.PartType.Cylinder
			tyre.Orientation = Vector3.new(0, 90, 0)
		end
		block(vehicle, "Headlight", Vector3.new(.15, .27, .55), position + Vector3.new(-6.26, 2.2, side * 1.5),
			lamp, Enum.Material.Neon)
	end
end

local function shelter(parent: Instance, name: string, at: Vector3, width: number, color: Color3)
	local building = folder(parent, name)
	block(building, "Foundation", Vector3.new(width + 2, .65, 14), at + Vector3.new(0, .32, 0), concrete, Enum.Material.Concrete, true)
	block(building, "Building", Vector3.new(width, 9, 12), at + Vector3.new(0, 5.1, 0), color, Enum.Material.Metal, true)
	block(building, "Roof", Vector3.new(width + 1, 1, 13), at + Vector3.new(0, 10, 0), steel, Enum.Material.DiamondPlate)
	local board = block(building, "Sign", Vector3.new(width - 2, 1.8, .35),
		at + Vector3.new(0, 8.1, 6.2), asphalt, Enum.Material.Metal)
	sign(board, Enum.NormalId.Back, name, lamp)
	block(building, "Shutter", Vector3.new(5, 5.8, .35), at + Vector3.new(0, 3.5, 6.21), steel, Enum.Material.DiamondPlate)
	for _, side in {-1, 1} do
		block(building, "Window", Vector3.new(2, 1.2, .25),
			at + Vector3.new(side * (width / 2 - 2), 5, 6.14), teal, Enum.Material.Neon)
	end
end

function Outpost.decoratePlot(plot: Model, origin: Vector3, index: number)
	local scene = folder(plot, "SectorDetails")
	local cfg = Config.Plots
	local entryZ = cfg.LaneStartZ - 4
	local entryX = cfg.LaneX
	-- The front court runs from quarantine to the player rally point, with defenses on both sides.
	local yards = folder(scene, "DefensiveYards")
	local floor = Color3.fromRGB(116, 123, 119)
	block(yards, "ConcreteCourt", Vector3.new(58, .11, 73),
		origin + Vector3.new(0, y + .012, -3.5), floor, Enum.Material.Concrete)
	block(yards, "RallyApron", Vector3.new(35, .13, 17),
		origin + Vector3.new(0, y + .01, 40), floor, Enum.Material.Concrete)
	block(yards, "ReactorFoundation", Vector3.new(15, .18, 15),
		origin + Vector3.new(cfg.CoreX, y + .035, cfg.CoreZ + 1), concrete, Enum.Material.Concrete)
	for _, side in {-1, 1} do
		local x = side * 31
		shelter(scene, if side < 0 then "PUMP CONTROL" else "STORES",
			origin + Vector3.new(side * 25, y, -40), 13, Color3.fromRGB(95, 104, 90))
		for _, z in {-25, 2, 24} do
			block(scene, "PerimeterJersey", Vector3.new(2.1, 2.1, 8.5),
				origin + Vector3.new(x, y + 1.05, z), concrete, Enum.Material.Concrete, true)
			floodlight(scene, origin.X + x, origin.Z + z + 5)
		end
		for _, z in {-29, -12, 8} do
			block(yards, "ExpansionJoint", Vector3.new(23, .024, .24),
				origin + Vector3.new(side * 17.4, y + .072, z), Color3.fromRGB(87, 95, 91), Enum.Material.Concrete)
		end
		local berth = block(scene, "DefenseSign", Vector3.new(15, .045, 3),
			origin + Vector3.new(side * 18, y + .087, 26), steel, Enum.Material.Metal)
		sign(berth, Enum.NormalId.Top, if side < 0 then "WEST DEFENSE" else "EAST DEFENSE", lamp)
	end
	block(scene, "HoldingBayFloor", Vector3.new(13, .08, 8.5),
		origin + Vector3.new(entryX - 8, y + .041, cfg.LaneStartZ - cfg.BreachDepth), asphalt, Enum.Material.Asphalt)
	local bay = Vector3.new(entryX - 8, y, cfg.LaneStartZ - cfg.BreachDepth)
	block(scene, "HoldingBayRoof", Vector3.new(15.8, .7, 9.8), origin + bay + Vector3.new(0, 10.6, 0),
		steel, Enum.Material.DiamondPlate, true)
	block(scene, "HoldingBayBack", Vector3.new(15.8, 10.6, .9), origin + bay + Vector3.new(0, 5.3, -4.6),
		concrete, Enum.Material.Concrete, true)
	block(scene, "HoldingBayScreen", Vector3.new(10, 10.6, 1.2), origin + bay + Vector3.new(-2.9, 5.3, 4.6),
		concrete, Enum.Material.Concrete, true)
	block(scene, "HoldingBaySide", Vector3.new(.8, 10.6, 9.8), origin + bay + Vector3.new(-7.9, 5.3, 0),
		concrete, Enum.Material.Concrete, true)
	local placard = block(scene, "HoldingBayPlacard", Vector3.new(7.4, 1.4, .15),
		origin + bay + Vector3.new(-2.8, 8.4, 5.22), asphalt, Enum.Material.Metal)
	sign(placard, Enum.NormalId.Back, "QUARANTINE", lamp)
	for _, side in {-1, 1} do
		block(scene, "BrokenContainmentWall", Vector3.new(8.4, 5.6, 1.5),
			origin + Vector3.new(entryX + side * 9.5, y + 2.8, entryZ), concrete, Enum.Material.Concrete, true)
		local skid = block(scene, "SkidMark", Vector3.new(.28, .025, 8),
			origin + Vector3.new(entryX + side * 1.1, y + .09, entryZ + 12), Color3.fromRGB(44, 46, 46), Enum.Material.Asphalt)
		skid.Orientation = Vector3.new(0, 8, 0)
		local door = block(scene, "TwistedGatePanel", Vector3.new(3.3, 5.4, .48),
			origin + Vector3.new(entryX + side * 4.7, y + 2.1, entryZ - .7), steel, Enum.Material.DiamondPlate)
		door.Orientation = Vector3.new(-12, side * 55, side * 22)
	end
	local plate = block(scene, "BreachHeader", Vector3.new(13, 2.2, 1.1),
		origin + Vector3.new(entryX, y + 7.1, entryZ), steel, Enum.Material.Metal)
	sign(plate, Enum.NormalId.Back, string.format("BREACH %02d", index), lamp)
	for _, side in {-1, 1} do
		local x = entryX + side * 6
		block(scene, "GateFrame", Vector3.new(1.2, 8, 2),
			origin + Vector3.new(x, y + 4, entryZ), steel, Enum.Material.Metal)
		block(scene, "GateSignal", Vector3.new(.75, .75, .3),
			origin + Vector3.new(x, y + 6.6, entryZ + 1.05), Config.Palette.Danger, Enum.Material.Neon)
		local coreX = cfg.CoreX + side * 5.3
		for _, z in {cfg.CoreZ - 4.3, cfg.CoreZ + 4.3} do
			block(scene, "CoreCorner", Vector3.new(1, 6.1, 1),
				origin + Vector3.new(coreX, y + 3, z), steel, Enum.Material.DiamondPlate)
		end
		block(scene, "Conduit", Vector3.new(.55, .18, 14),
			origin + Vector3.new(coreX, y + .1, cfg.CoreZ + 1), teal, Enum.Material.Neon)
	end
	local plant = folder(scene, "PowerEquipment")
	for _, x in {cfg.CoreX - 5.28, cfg.CoreX + 5.28} do
		for bank = -3, 3, 2 do
			block(plant, "RadiatorFin", Vector3.new(.9, 3.6, .55),
				origin + Vector3.new(x, y + 2.55, cfg.CoreZ + bank), steel, Enum.Material.Metal)
		end
	end
	for offset = -3, 3, 3 do
		local insulator = block(plant, "Insulator", Vector3.new(1.7, 1.25, 1.25),
			origin + Vector3.new(cfg.CoreX + offset, y + 6.85, cfg.CoreZ + 3.2), Color3.fromRGB(132, 93, 70), Enum.Material.Metal)
		insulator.Shape = Enum.PartType.Cylinder
		insulator.Orientation = Vector3.new(0, 0, 90)
	end
	for _, z in {10, 17} do
		local tank = block(plant, "WaterTank", Vector3.new(4.2, 4.8, 4.8),
			origin + Vector3.new(-32, y + 2.1, z), Color3.fromRGB(99, 128, 123), Enum.Material.Metal)
		tank.Shape = Enum.PartType.Cylinder
		tank.Orientation = Vector3.new(0, 0, 90)
		block(plant, "Pipe", Vector3.new(.55, .55, 8),
			origin + Vector3.new(-32, y + 4.43, z - 4), ochre, Enum.Material.Metal)
	end
	local sector = block(scene, "SectorSign", Vector3.new(16, .08, 4.2),
		origin + Vector3.new(-10, y + .12, 40), steel, Enum.Material.Metal)
	sign(sector, Enum.NormalId.Top, string.format("SECTOR %02d", index), teal)
	for offset = -4, 4, 2 do
		block(scene, "WarningStripe", Vector3.new(1, .09, 1.15),
			origin + Vector3.new(entryX + offset, y + .16, cfg.LaneStartZ + 2), ochre, Enum.Material.SmoothPlastic)
	end
	local orientation = Layout.frame(origin) * CFrame.new(-origin)
	for _, detail in scene:GetDescendants() do
		if detail:IsA("BasePart") then detail.CFrame = orientation * detail.CFrame end
	end
end

function Outpost.build(root: Model)
	local scene = folder(root, "Outpost")
	local terrain = Color3.fromRGB(87, 100, 66)
	block(scene, "ValleyFloor", Vector3.new(590, 8, 610), Vector3.new(0, y - 4.14, 0),
		terrain, Enum.Material.Ground, true)
	local roads = folder(scene, "Roads")
	block(roads, "ServiceRoad", Vector3.new(218, .12, 21), Vector3.new(0, y - .075, 0), asphalt, Enum.Material.Asphalt, true)
	block(roads, "MainRoad", Vector3.new(17, .14, 256), Vector3.new(0, y - .07, 0), asphalt, Enum.Material.Asphalt, true)
	for _, side in {-1, 1} do
		block(roads, "Sidewalk", Vector3.new(3, .22, 218), Vector3.new(side * 10, y - .03, 0), concrete, Enum.Material.Concrete, true)
		for _, z in {-66, 66} do
			block(roads, "SectorAccess", Vector3.new(16, .13, 12),
				Vector3.new(side * 13, y - .07, z), asphalt, Enum.Material.Asphalt, true)
			floodlight(scene, side * 10, z + 12)
		end
	end
	for z = -120, 120, 8 do
		if math.abs(z) > 12 then
			block(roads, "CenterLine", Vector3.new(.32, .035, 3), Vector3.new(0, y + .02, z), ochre, Enum.Material.SmoothPlastic)
		end
	end
	for x = -100, 100, 8 do
		if math.abs(x) > 12 then
			block(roads, "CenterLine", Vector3.new(3, .035, .32), Vector3.new(x, y + .01, 0), ochre, Enum.Material.SmoothPlastic)
		end
	end

	local yard = folder(scene, "ServiceYard")
	for _, side in {-1, 1} do
		local pad = Vector3.new(side * 34, y - .06, side * 15)
		block(yard, "LoadingApron", Vector3.new(34, .18, 7.5), pad, concrete, Enum.Material.Concrete, true)
		for stripe = -2, 2 do
			block(roads, "Crosswalk", Vector3.new(.75, .035, 4.8),
				Vector3.new(stripe * 2.3, y + .03, side * 10), Color3.fromRGB(193, 201, 195), Enum.Material.SmoothPlastic)
		end
		for number = 1, 3 do
			local cargoPosition = pad + Vector3.new(-12 + number * 6, 0, 0)
			local color = if number == 2 then ochre else Color3.fromRGB(92, 125, 123)
			block(yard, "SupplyChest", Vector3.new(4.4, 2.8, 3.7),
				cargoPosition + Vector3.new(0, 1.49, 0), color, Enum.Material.Metal, true)
			for _, edge in {-1, 1} do
				block(yard, "ChestStrap", Vector3.new(.32, 2.85, 3.76),
					cargoPosition + Vector3.new(edge * 1.5, 1.49, 0), steel, Enum.Material.DiamondPlate)
			end
		end
	end
	truck(yard, Vector3.new(73, y, 7))
	truck(yard, Vector3.new(-59, y, -8))
	shelter(yard, "COMMAND", Vector3.new(-22, y, -127), 26, Color3.fromRGB(88, 109, 100))
	shelter(yard, "SUPPLY", Vector3.new(29, y, -128), 22, Color3.fromRGB(104, 85, 70))
	shelter(yard, "MAINTENANCE", Vector3.new(41, y, 132), 24, Color3.fromRGB(70, 89, 103))
	floodlight(yard, -34, -116)
	floodlight(yard, 29, 124)
	local radio = Vector3.new(-50, y, -131)
	for _, side in {-1, 1} do
		local mast = block(yard, "RadioMast", Vector3.new(.65, 27, .65), radio + Vector3.new(side * 2, 13, 0), steel, Enum.Material.Metal)
		mast.Orientation = Vector3.new(0, 0, side * 8)
	end
	for height = 5, 25, 5 do
		block(yard, "Crossbrace", Vector3.new(6 - height * .17, .55, .55), radio + Vector3.new(0, height, 0), ochre, Enum.Material.Metal)
	end
	block(yard, "MastLight", Vector3.one, radio + Vector3.new(0, 27, 0), Config.Palette.Danger, Enum.Material.Neon)

	local perimeter = folder(scene, "Perimeter")
	for _, side in {-1, 1} do
		block(perimeter, "SideWall", Vector3.new(3, 8, 281), Vector3.new(side * 112, y + 4, 0), concrete, Enum.Material.Concrete, true)
		block(perimeter, "WallCap", Vector3.new(4, .5, 281), Vector3.new(side * 112, y + 8, 0), steel, Enum.Material.Metal)
		for _, edge in {-1, 1} do
			block(perimeter, "EndWall", Vector3.new(103, 8, 3),
				Vector3.new(side * 60, y + 4, edge * 140), concrete, Enum.Material.Concrete, true)
		end
		for z = -132, 132, 22 do
			block(perimeter, "Buttress", Vector3.new(5, 9, 3),
				Vector3.new(side * 112, y + 4.5, z), steel, Enum.Material.Concrete, true)
		end
		local control = Vector3.new(side * 104, y, side * 129)
		block(perimeter, "WatchPost", Vector3.new(9, 11, 9), control + Vector3.new(0, 5.5, 0), concrete, Enum.Material.Concrete, true)
		block(perimeter, "WatchRoof", Vector3.new(10, 1, 10), control + Vector3.new(0, 11.5, 0), steel, Enum.Material.Metal)
	end
	local gantry = block(perimeter, "Gantry", Vector3.new(19, 3.2, 2.4), Vector3.new(0, y + 10.1, 139), steel, Enum.Material.Metal)
	sign(gantry, Enum.NormalId.Front, "CONTAINMENT OUTPOST", lamp)
	local credits = block(perimeter, "AssetCredits", Vector3.new(11.5, 2.3, .35), Vector3.new(13.5, y + 3.4, 138.3),
		asphalt, Enum.Material.Metal)
	sign(credits, Enum.NormalId.Front, "TREES & ROCKS / BLIZV3", lamp)
	for _, side in {-1, 1} do
		block(perimeter, "GantryPost", Vector3.new(2, 10, 2.4), Vector3.new(side * 8.5, y + 5, 139), steel, Enum.Material.Metal, true)
	end

	local landscape = folder(scene, "Landscape")
	local distant = Color3.fromRGB(101, 113, 91)
	for _, side in {-1, 1} do
		local bluff = block(landscape, "FarBluff", Vector3.new(130, 32, 465), Vector3.new(side * 235, y - 4, 0),
			distant, Enum.Material.Rock)
		bluff.Shape = Enum.PartType.Ball
	end
	local rng = Random.new(118)
	for index = 1, 48 do
		local angle = index * math.pi * 2 / 48
		local x = math.cos(angle) * rng:NextNumber(133, 173)
		local z = math.sin(angle) * rng:NextNumber(158, 201)
		local h = rng:NextNumber(8, 28)
		local rock = block(landscape, "Ridge", Vector3.new(rng:NextNumber(14, 32), h, rng:NextNumber(14, 30)),
			Vector3.new(x, y + h * .15, z), terrain:Lerp(steel, rng:NextNumber(.05, .6)), Enum.Material.Slate)
		Foliage.shapeRock(rock, index % 3 == 0)
		rock.Orientation = Vector3.new(rng:NextNumber(-18, 18), rng:NextNumber(0, 360), rng:NextNumber(-15, 15))
	end
	local grove = folder(landscape, "Woodland")
	for _, side in {-1, 1} do
		for _, center in {-113, -63, 24, 90, 132} do
			for index = 1, 3 do
				local x = side * (118 + index * 8 + rng:NextNumber(0, 5))
				local z = center + rng:NextNumber(-7, 7)
				local canopy = Color3.fromRGB(68, 100, 67):Lerp(Color3.fromRGB(118, 132, 76), rng:NextNumber())
				Foliage.place(grove, Vector3.new(x, y - .14, z), rng:NextNumber(0, math.pi * 2),
					rng:NextNumber(12, 21), canopy)
			end
		end
	end
end

function Outpost.light()
	Lighting.ClockTime = 15.2
	Lighting.Brightness = 2.7
	Lighting.ExposureCompensation = .35
	Lighting.Ambient = Color3.fromRGB(144, 151, 161)
	Lighting.OutdoorAmbient = Color3.fromRGB(154, 163, 174)
	local haze = Lighting:FindFirstChild("OutpostAtmosphere")
	if not haze then
		haze = Instance.new("Atmosphere")
		haze.Name, haze.Parent = "OutpostAtmosphere", Lighting
	end
	if haze:IsA("Atmosphere") then
		haze.Color = Color3.fromRGB(179, 194, 209)
		haze.Decay = Color3.fromRGB(107, 118, 134)
		haze.Density, haze.Offset, haze.Haze, haze.Glare = .21, .1, .85, 0
	end
end

return table.freeze(Outpost)
