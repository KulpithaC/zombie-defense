--!strict
-- Owner-only feedback. Tracers, markers and audio voices have independent limits.
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Shared = game.ReplicatedStorage.ZombieMergeShared
local Config = require(Shared.GameConfig)
local Rules = require(Shared.CombatRules)
local CombatEffects = {}
local started = false

local function effectPart(parent: Folder, name: string, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Color = color
	part.Parent = parent
	return part
end

local function channel(parent: Folder, name: string, asset: string, volume: number, interval: number)
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = "rbxasset://sounds/" .. asset
	sound.Volume = volume
	sound.Parent = parent
	local nextPlay = 0
	return function(speed: number)
		local now = os.clock()
		if now < nextPlay then return end
		nextPlay = now + interval
		sound.PlaybackSpeed = speed
		sound.TimePosition = 0
		sound:Play()
	end
end

local function marker(parent: Folder, name: string, position: Vector3, color: Color3, caption: string)
	if #parent:GetChildren() >= Config.Combat.MaxLocalMarkers then return end
	local part = effectPart(parent, name, color)
	part.Size = Vector3.one
	part.Position = position + Vector3.new(0, 4, 0)
	part.Transparency = 1
	local gui = Instance.new("BillboardGui")
	gui.AlwaysOnTop = true
	gui.Size = UDim2.fromOffset(122, 26)
	gui.Parent = part
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextSize = 17
	label.Text = caption
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.15
	label.Parent = gui
	TweenService:Create(part, TweenInfo.new(0.6, Enum.EasingStyle.Quad), { Position = part.Position + Vector3.new(0, 4, 0) }):Play()
	Debris:AddItem(part, 0.65)
end

function CombatEffects.start()
	assert(not started, "CombatEffects is already running")
	started = true
	local player = Players.LocalPlayer
	local folder = Instance.new("Folder")
	folder.Name = "LocalCombatEffects"
	folder.Parent = workspace
	local shots = Instance.new("Folder")
	shots.Name = "Shots"
	shots.Parent = folder
	local markers = Instance.new("Folder")
	markers.Name = "Markers"
	markers.Parent = folder
	local audio = Instance.new("Folder")
	audio.Name = "LocalCombatAudio"
	audio.Parent = SoundService
	local shot = channel(audio, "Shot", "impact_water.mp3", 0.09, 0.12)
	local bomb = channel(audio, "Bomb", "impact_explosion_03.mp3", 0.10, 0.24)
	local hit = channel(audio, "CoreHit", "impact_explosion_03.mp3", 0.20, 0.38)
	local reward = channel(audio, "Progress", "volume_slider.ogg", 0.15, 0.27)

	local function clear()
		shots:ClearAllChildren()
		markers:ClearAllChildren()
		for _, sound in audio:GetChildren() do
			if sound:IsA("Sound") then sound:Stop() end
		end
	end

	local lastCoreHit = 0
	player:GetAttributeChangedSignal("PlotId"):Connect(clear)
	local function render(packet)
		if packet.Kind == "BreachAlarm" then
			local map = workspace:FindFirstChild("ZombieDefenseMap")
			local plots = map and map:FindFirstChild("Plots")
			local plot = plots and plots:FindFirstChild(player:GetAttribute("PlotId"))
			local details = plot and plot:FindFirstChild("SectorDetails")
			if details then
				for _, signal in details:GetChildren() do
					if signal.Name == "GateSignal" and signal:IsA("BasePart") then
						TweenService:Create(signal, TweenInfo.new(0.24, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 5, true),
							{ Color = Color3.fromRGB(255, 42, 26) }):Play()
					end
				end
				local gate = details:FindFirstChild("BreachHeader")
				if gate and gate:IsA("BasePart") then
					marker(markers, "BreachAlarm", gate.Position, Config.Palette.Danger, "BOSS INCOMING")
				end
				hit(0.64)
			end
			return
		end
		if packet.Kind == "Reset" then
			shots:ClearAllChildren()
			if packet.Reason == "Stopped" then clear() end
			return
		end
		if typeof(packet.Position) == "Vector3" then
			if packet.Kind == "BaseHit" and os.clock() >= lastCoreHit then
				lastCoreHit = os.clock() + 0.7
				marker(markers, "CoreHit", packet.Position + Vector3.new(-8, 5, 0), Config.Palette.Danger, "CORE HIT")
				hit(0.85)
			elseif packet.Kind == "Merge" then
				marker(markers, "Merge", packet.Position, Config.Palette.Accent, "UPGRADED")
				reward(1.35)
			elseif packet.Kind == "Reward" then
				marker(markers, "Reward", packet.Position, Color3.fromRGB(255, 224, 114), "+" .. tostring(packet.Coins) .. " Coins")
				reward(0.95)
			end
			return
		end

		local handheld = packet.Kind == "WeaponShot"
		if (not handheld and packet.Kind ~= "Shot") or typeof(packet.From) ~= "Vector3" or typeof(packet.To) ~= "Vector3" then return end
		local level = math.clamp(tonumber(packet.Level) or 1, 1, Config.Progression.MaxTowerLevel)
		local distance = (packet.To - packet.From).Magnitude
		local kind = packet.TowerKind
		local tower = if typeof(kind) == "string" then Config.Towers[kind] else nil
		local maxDistance = if handheld then Config.Weapon.Range elseif tower then Rules.tower(kind, level).Range + 10 else 0
		if distance <= 0 or distance > maxDistance + 0.01 or #shots:GetChildren() >= Config.Combat.MaxLocalTracers then return end
		local color = if tower then tower.Color:Lerp(Config.Palette.Text, (level - 1) * 0.1) else Config.Palette.Text
		local width = 0.1 + level * 0.07
		local tracer = effectPart(shots, "Tracer", color)
		tracer.Size = Vector3.new(width, width, distance)
		tracer.CFrame = CFrame.lookAt((packet.From + packet.To) / 2, packet.To)
		Debris:AddItem(tracer, Config.Combat.TracerLifetime)
		if (not handheld or packet.Hit) and #shots:GetChildren() < Config.Combat.MaxLocalTracers then
			local radius = if tower and tower.SplashRadius then tower.SplashRadius else 0.75
			local impact = effectPart(shots, "Impact", color)
			impact.Shape = Enum.PartType.Ball
			impact.Size = Vector3.one * radius * 2
			impact.Position = packet.To
			impact.Transparency = if radius > 1 then 0.85 else 0.2
			Debris:AddItem(impact, 0.12)
		end
		if kind == "Bomb" then bomb(1.5)
		else shot(if handheld then 2.15 elseif kind == "Ice" then 1.9 else 2.8) end
	end
	Shared:WaitForChild("CombatEffects").OnClientEvent:Connect(function(plotId, packets)
		if plotId ~= player:GetAttribute("PlotId") then return end
		for _, packet in packets do render(packet) end
	end)
end

return table.freeze(CombatEffects)
