--!strict
local Players = game:GetService("Players")
local Input = game:GetService("UserInputService")
local Shared = game.ReplicatedStorage.ZombieMergeShared
local Config = require(Shared.GameConfig)
local Rules = require(Shared.CombatRules)
local TowerController = {}

function TowerController.start(weapon)
	local player = Players.LocalPlayer
	local request = Shared:WaitForChild("TowerRequest")
	local plots = workspace:WaitForChild("ZombieDefenseMap"):WaitForChild("Plots")
	local gui = player.PlayerGui:WaitForChild("PlotGuide")
	local panel = Instance.new("Frame")
	panel.Name = "TowerControls"
	panel.AnchorPoint = Vector2.new(0.5, 1)
	panel.Position = UDim2.new(0.5, 0, 1, -12)
	panel.Size = UDim2.new(1, -24, 0, 89)
	panel.BackgroundColor3 = Config.Palette.Lane
	panel.Active = true
	panel.Parent = gui
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(480, 89)
	limit.Parent = panel
	local corner = Instance.new("UICorner")
	corner.Parent = panel

	local function shopButton(name: string, index: number): TextButton
		local button = Instance.new("TextButton")
		button.Name = name
		button.Position = UDim2.new(index / 4, 8 - index * 2, 0, 8)
		button.Size = UDim2.new(0.25, -10, 0, 44)
		button.Font = Enum.Font.GothamBold
		button.TextSize = 13
		button.TextWrapped = true
		button.Parent = panel
		return button
	end
	local cards = {}
	for index, kind in Config.TowerOrder do
		cards[kind] = shopButton(kind, index - 1)
	end
	local tier = shopButton("PurchaseLevel", 3)

	local coins = Instance.new("TextLabel")
	coins.Name = "Coins"
	coins.Position = UDim2.new(0.76, 0, 0, 54)
	coins.Size = UDim2.new(0.24, -8, 0, 30)
	coins.BackgroundTransparency = 1
	coins.TextColor3 = Config.Palette.Accent
	coins.Font = Enum.Font.GothamBold
	coins.TextSize = 15
	coins.Parent = panel

	local status = Instance.new("TextLabel")
	status.Name = "Status"
	status.Position = UDim2.fromOffset(8, 54)
	status.Size = UDim2.new(0.76, -12, 0, 30)
	status.TextXAlignment = Enum.TextXAlignment.Left
	status.BackgroundTransparency = 1
	status.TextColor3 = Config.Palette.Text
	status.Font = Enum.Font.Gotham
	status.TextSize = 13
	status.TextWrapped = true
	status.Parent = panel

	local selection = Instance.new("SelectionBox")
	selection.Color3 = Config.Palette.Accent
	selection.LineThickness = 0.12
	selection.Parent = workspace

	local plot, plotConnection
	local source: string? = nil
	local mergeOnly = false
	local sawIntro = false
	local buying: string? = nil
	local busy, sequence, purchaseLevel = false, 0, 1
	local advanced = Config.Progression.AdvancedBuyLevel
	local unlockWave = Config.Progression.AdvancedUnlockWave

	local function unlocked(): boolean
		return plot ~= nil and (plot:GetAttribute("HighestClearedWave") or -1) >= unlockWave
	end

	local function refreshShop()
		for kind, button in cards do
			local tower = Config.Towers[kind]
			button.Text = if buying == kind then "Cancel\n" .. tower.Name
				else tower.Name .. "\n" .. Rules.price(kind, purchaseLevel) .. " Coins"
			button.BackgroundColor3 = if buying == kind then Config.Palette.Slot else tower.Color
			button.TextColor3 = if buying == kind then Config.Palette.Text else Config.Palette.Lane
		end
		tier.Text = if source then (if mergeOnly then "Cancel merge" else "Merge") elseif unlocked() then "Buy Lv. " .. purchaseLevel else "Lv. " .. advanced .. "\nClear W" .. unlockWave
		tier.BackgroundColor3 = Config.Palette.Slot
		tier.TextColor3 = Config.Palette.Text
		coins.Text = (if plot then plot:GetAttribute("Coins") or 0 else 0) .. " Coins"
	end

	local function mode(kind: string?, message: string)
		buying = kind
		source = nil
		mergeOnly = false
		selection.Adornee = nil
		status.Text = message
		refreshShop()
	end

	local function bindPlot()
		if plotConnection then plotConnection:Disconnect(); plotConnection = nil end
		local id = player:GetAttribute("PlotId")
		plot = if typeof(id) == "string" then plots:FindFirstChild(id) else nil
		panel.Visible = plot ~= nil
		sequence, purchaseLevel = 0, 1
		mode(nil, if sawIntro then "Select a tower to move or merge" else "Place towers. Earn Coins. Buy a match and merge.")
		if plot then
			sawIntro = true
			plotConnection = plot.AttributeChanged:Connect(function(attribute)
				if attribute == "Coins" or attribute == "HighestClearedWave" then refreshShop() end
			end)
		end
	end
	player:GetAttributeChangedSignal("PlotId"):Connect(bindPlot)
	bindPlot()

	for kind, button in cards do
		button.Activated:Connect(function()
			if busy then return end
			if buying == kind then mode(nil, "Select a tower to move or merge"); return end
			mode(kind, Config.Towers[kind].Role .. " Choose a slot.")
		end)
	end
	tier.Activated:Connect(function()
		if busy then return end
		if source then
			mergeOnly = not mergeOnly
			status.Text = if mergeOnly then "Select a tower of the same type and level" else "Select a destination"
			refreshShop()
			return
		end
		if not unlocked() then status.Text = "Clear wave " .. unlockWave .. " to buy Lv. " .. advanced; return end
		purchaseLevel = if purchaseLevel == 1 then advanced else 1
		mode(nil, "Choose a Lv. " .. purchaseLevel .. " tower to buy")
	end)

	local function choose(point: Vector2)
		local camera = workspace.CurrentCamera
		local board = plot
		local slots = board and board:FindFirstChild("Slots")
		local towers = board and board:FindFirstChild("Towers")
		if weapon.isAiming() or busy or not camera or not slots or not towers then return end
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { slots }
		local ray = camera:ViewportPointToRay(point.X, point.Y)
		local hit = workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
		if not hit then return end
		local slot = hit.Instance:GetAttribute("SlotIndex")
		local target = ""
		local model
		for _, tower in towers:GetChildren() do
			if tower:GetAttribute("SlotIndex") == slot then
				target = tower:GetAttribute("TowerId")
				model = tower
				break
			end
		end

		if not buying and not source then
			if not model then status.Text = "Select an occupied slot or buy a tower"; return end
			source = target
			selection.Adornee = hit.Instance
			local kind, level = model:GetAttribute("Kind"), model:GetAttribute("Level")
			local stats = Rules.tower(kind, level)
			status.Text = string.format("%s Lv. %d | %.0f DMG | %d range",
				Config.Towers[kind].Name, level, stats.Damage, stats.Range)
			refreshShop()
			return
		end
		if not buying and source == target then mode(nil, "Selection cleared"); return end
		if mergeOnly and target == "" then status.Text = "Choose a matching tower to merge"; return end
		busy = true
		local sent, ok, message, acknowledged = pcall(function()
			return request:InvokeServer(sequence + 1, if buying then "Buy" else "Transfer",
				slot, buying or source, target, if buying then purchaseLevel else nil)
		end)
		busy = false
		if plot ~= board then return end
		if sent then
			sequence = acknowledged
			if buying and not ok then status.Text = message else mode(nil, message) end
		else
			mode(nil, "Request interrupted. Check the board before retrying.")
		end
	end

	Input.InputBegan:Connect(function(input, processed)
		if not processed and input.UserInputType == Enum.UserInputType.MouseButton1 then
			choose(Vector2.new(input.Position.X, input.Position.Y))
		end
	end)
	Input.TouchTapInWorld:Connect(function(position, processed)
		if not processed then choose(position) end
	end)
end

return table.freeze(TowerController)
