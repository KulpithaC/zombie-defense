--!strict
-- Visual-only, owner-directed events. There is no server listener for client damage.
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")
local Shared = game.ReplicatedStorage.ZombieMergeShared
local Config = require(Shared.GameConfig)
local Rules = require(Shared.CombatRules)
local CombatEffects = {}
local started = false

function CombatEffects.start()
	assert(not started, "CombatEffects is already running")
	started = true
	local player = Players.LocalPlayer
	local folder = Instance.new("Folder")
	folder.Name = "LocalCombatEffects"
	folder.Parent = workspace
	local shot = Instance.new("Sound")
	shot.Name = "MachineGunShot"
	shot.SoundId = "rbxasset://sounds/impact_water.mp3"
	shot.Volume = 0.12
	shot.PlaybackSpeed = 2.8
	shot.Parent = SoundService
	local hit = Instance.new("Sound")
	hit.Name = "CoreImpact"
	hit.SoundId = "rbxasset://sounds/impact_explosion_03.mp3"
	hit.Volume = 0.2
	hit.Parent = SoundService
	Shared:WaitForChild("CombatEffects").OnClientEvent:Connect(function(packet)
		if type(packet) ~= "table" or packet.PlotId ~= player:GetAttribute("PlotId") then return end
		if packet.Kind == "Reset" then folder:ClearAllChildren(); shot:Stop(); hit:Stop(); return end
		if packet.Kind == "BaseHit" then hit:Play(); return end
		local handheld = packet.Kind == "WeaponShot"
		if (not handheld and packet.Kind ~= "Shot") or typeof(packet.From) ~= "Vector3" or typeof(packet.To) ~= "Vector3" then return end
		local level = math.clamp(tonumber(packet.Level) or 1, 1, Config.Progression.MaxTowerLevel)
		local distance = (packet.To - packet.From).Magnitude
		local kind = packet.TowerKind
		local tower = if typeof(kind) == "string" then Config.Towers[kind] else nil
		local maxDistance = if handheld then Config.Weapon.Range elseif tower then Rules.tower(kind, level).Range + 10 else 0
		if distance <= 0 or distance > maxDistance then return end
		if #folder:GetChildren() >= Config.Combat.MaxLocalTracers then return end
		local tracer = Instance.new("Part")
		tracer.Name = "Tracer"
		tracer.Anchored = true
		tracer.CanCollide, tracer.CanTouch, tracer.CanQuery = false, false, false
		tracer.Size = Vector3.new(0.08 + level * 0.07, 0.08 + level * 0.07, distance)
		tracer.CFrame = CFrame.lookAt((packet.From + packet.To) / 2, packet.To)
		tracer.Material = Enum.Material.Neon
		tracer.Color = if tower then tower.Color:Lerp(Config.Palette.Text, (level - 1) * 0.1) else Config.Palette.Text
		tracer.Parent = folder
		Debris:AddItem(tracer, Config.Combat.TracerLifetime)
		if tower and tower.SplashRadius and #folder:GetChildren() < Config.Combat.MaxLocalTracers then
			local blast = Instance.new("Part")
			blast.Name = "Blast"
			blast.Shape = Enum.PartType.Ball
			blast.Size = Vector3.one * tower.SplashRadius * 2
			blast.Position = packet.To
			blast.Anchored = true
			blast.CanCollide, blast.CanTouch, blast.CanQuery = false, false, false
			blast.Color = tower.Color
			blast.Material = Enum.Material.Neon
			blast.Transparency = 0.8
			blast.Parent = folder
			Debris:AddItem(blast, 0.16)
		end
		shot.PlaybackSpeed = if handheld then 2.15 elseif kind == "Bomb" then 1.2 elseif kind == "Ice" then 1.9 else 2.8
		shot:Play()
	end)
end

return table.freeze(CombatEffects)
