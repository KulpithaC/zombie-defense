--!strict
-- Visual-only, owner-directed events. There is no server listener for client damage.
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")
local Shared = game.ReplicatedStorage.ZombieMergeShared
local Config = require(Shared.GameConfig)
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
		if packet.Kind ~= "Shot" or typeof(packet.From) ~= "Vector3" or typeof(packet.To) ~= "Vector3" then return end
		local distance = (packet.To - packet.From).Magnitude
		if distance <= 0 or distance > Config.Combat.TowerRange + 10 then return end
		if #folder:GetChildren() >= Config.Combat.MaxLocalTracers then return end
		local tracer = Instance.new("Part")
		tracer.Name = "Tracer"
		tracer.Anchored = true
		tracer.CanCollide, tracer.CanTouch, tracer.CanQuery = false, false, false
		tracer.Size = Vector3.new(0.15, 0.15, distance)
		tracer.CFrame = CFrame.lookAt((packet.From + packet.To) / 2, packet.To)
		tracer.Material = Enum.Material.Neon
		tracer.Color = Config.Palette.Danger
		tracer.Parent = folder
		Debris:AddItem(tracer, Config.Combat.TracerLifetime)
		shot:Play()
	end)
end

return table.freeze(CombatEffects)
