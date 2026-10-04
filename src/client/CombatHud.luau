--!strict
local Players = game:GetService("Players")
local Config = require(game.ReplicatedStorage.ZombieMergeShared.GameConfig)
local CombatHud = {}
local started = false

function CombatHud.start()
	assert(not started, "CombatHud is already running")
	started = true
	local player = Players.LocalPlayer
	local map = workspace:WaitForChild("ZombieDefenseMap")
	local gui = player.PlayerGui:WaitForChild("PlotGuide")
	local panel = gui.Panel
	local stats = panel.Hint
	stats.TextColor3 = Config.Palette.Text
	stats.Font = Enum.Font.GothamBold
	stats.TextSize = 14
	local track = Instance.new("Frame")
	track.Name = "HealthTrack"
	track.Position = UDim2.fromOffset(12, 59)
	track.Size = UDim2.new(1, -24, 0, 3)
	track.BackgroundColor3 = Config.Palette.Slot
	track.BorderSizePixel = 0
	track.Parent = panel
	local fill = Instance.new("Frame")
	fill.Name = "HealthFill"
	fill.BackgroundColor3 = Config.Palette.Accent
	fill.BorderSizePixel = 0
	fill.Parent = track
	local plot = nil
	local connection = nil

	local function refresh()
		if not plot then
			stats.Text = "Waiting for an available base"
			track.Visible = false
			return
		end
		local wave = plot:GetAttribute("Wave") or 0
		local health = plot:GetAttribute("Health") or 0
		local maximum = plot:GetAttribute("MaxHealth") or Config.Base.MaxHealth
		local remaining = plot:GetAttribute("EnemiesRemaining") or 0
		local state = plot:GetAttribute("WaveState") or "Stopped"
		local countdown = plot:GetAttribute("CountdownSeconds") or 0
		panel.Title.Text = "WAVE " .. wave .. (if plot:GetAttribute("HeavyWave") and state ~= "Recovery" then " · HEAVY" else "")
		if state == "Recovery" then
			local label = if plot:GetAttribute("RecoveryReason") == "Defeated" then "RESTART " else "NEXT WAVE "
			panel.Title.Text = label .. wave .. " · " .. countdown .. "s"
		end
		stats.Text = string.format("HP %d/%d · LEFT %d", health, maximum, remaining)
		track.Visible = true
		fill.Size = UDim2.fromScale(math.clamp(health / math.max(maximum, 1), 0, 1), 1)
		fill.BackgroundColor3 = if health / math.max(maximum, 1) < 0.3 then Config.Palette.Danger else Config.Palette.Accent
	end

	local function bindPlot()
		if connection then connection:Disconnect(); connection = nil end
		local id = player:GetAttribute("PlotId")
		plot = if type(id) == "string" then map.Plots:FindFirstChild(id) else nil
		if plot then connection = plot.AttributeChanged:Connect(refresh) end
		refresh()
	end
	player:GetAttributeChangedSignal("PlotId"):Connect(bindPlot)
	bindPlot()
end

return table.freeze(CombatHud)
