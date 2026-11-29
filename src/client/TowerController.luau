--!strict
local Players = game:GetService("Players")
local Input = game:GetService("UserInputService")
local Shared = game.ReplicatedStorage.ZombieMergeShared
local Config = require(Shared.GameConfig)
local Rules = require(Shared.CombatRules)
local TowerVisual = require(Shared.TowerVisual)
local TowerController = {}

function TowerController.start(weapon)
	local player = Players.LocalPlayer
	local request = Shared:WaitForChild("TowerRequest")
	local plots = workspace:WaitForChild("ZombieDefenseMap"):WaitForChild("Plots")
	local gui = player.PlayerGui:WaitForChild("PlotGuide")
	local panel = Instance.new("Frame")
	panel.Name = "TowerControls"
	panel.Size = UDim2.new(1, -24, 0, 89)
	panel.BackgroundColor3 = Config.Palette.Lane
	panel.Active = true
	panel.Parent = gui
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(480, 89)
	limit.Parent = panel
	local corner = Instance.new("UICorner")
	corner.Parent = panel
	local function positionShop()
		local roomBesideHotbar = gui.AbsoluteSize.X >= 1040
		panel.AnchorPoint = Vector2.new(if roomBesideHotbar then 0 else 0.5, 1)
		panel.Position = if roomBesideHotbar then UDim2.new(0, 12, 1, -12) else UDim2.new(0.5, 0, 1, -68)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(positionShop)
	positionShop()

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
	local buying: string? = nil
	local busy, sequence, purchaseLevel = false, 0, 1
	local waitingForCoins = false
	local advanced = Config.Progression.AdvancedBuyLevel
	local unlockWave = Config.Progression.AdvancedUnlockWave
	local starterPrice = Rules.price("MachineGun", 1)
	local ghost: Model? = nil
	local previewPad: BasePart? = nil

	local function showPreview(pad: BasePart?)
		previewPad = pad
		if not buying or not pad then
			if ghost then ghost.Parent = nil end
			return
		end
		if not ghost then
			ghost = TowerVisual.create(buying, purchaseLevel, "Default")
			ghost.Name = "TowerPreview"
			for _, part in ghost:GetChildren() do
				if part:IsA("BasePart") then part.Transparency = 0.58 end
			end
		end
		ghost:PivotTo(CFrame.new(pad.Position + Vector3.new(0, 0.5, 0)))
		ghost.Parent = workspace
	end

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

	local function starterHint()
		local balance = plot and plot:GetAttribute("Coins") or 0
		status.Text = if balance < starterPrice
			then "Your towers earn Coins when zombies fall."
			else "Choose Machine gun to buy a Lv. 1 turret."
	end

	local function mode(kind: string?, message: string)
		if ghost then ghost:Destroy(); ghost = nil end
		previewPad = nil
		buying = kind
		source = nil
		mergeOnly = false
		selection.Adornee = nil
		waitingForCoins = false
		status.Text = message
		refreshShop()
	end

	local function updateVisibility()
		panel.Visible = plot ~= nil and player:GetAttribute("WeaponEquipped") ~= true and not gui:GetAttribute("ArmoryOpen")
		if not panel.Visible then showPreview(nil) end
	end

	local function bindPlot()
		if plotConnection then plotConnection:Disconnect(); plotConnection = nil end
		local id = player:GetAttribute("PlotId")
		plot = if typeof(id) == "string" then plots:FindFirstChild(id) else nil
		updateVisibility()
		sequence, purchaseLevel = 0, 1
		mode(nil, "Select a tower to move or merge")
		if plot then
			waitingForCoins = (plot:GetAttribute("HighestClearedWave") or -1) < 1
			if waitingForCoins then starterHint() end
			plotConnection = plot.AttributeChanged:Connect(function(attribute)
				if attribute == "Coins" or attribute == "HighestClearedWave" then refreshShop() end
				if attribute == "Coins" and waitingForCoins then starterHint() end
			end)
		end
	end
	player:GetAttributeChangedSignal("PlotId"):Connect(bindPlot)
	player:GetAttributeChangedSignal("WeaponEquipped"):Connect(updateVisibility)
	gui:GetAttributeChangedSignal("ArmoryOpen"):Connect(updateVisibility)
	bindPlot()

	for kind, button in cards do
		button.Activated:Connect(function()
			if busy then return end
			if buying == kind then mode(nil, "Select a tower to move or merge"); return end
			mode(kind, if Input.PreferredInput == Enum.PreferredInput.Touch
				then "Tap an empty pad to preview. Tap it again to buy."
				else Config.Towers[kind].Role .. " Select an empty pad.")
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

	local function padAt(point: Vector2): BasePart?
		local camera = workspace.CurrentCamera
		local slots = plot and plot:FindFirstChild("Slots")
		if weapon.isEquipped() or gui:GetAttribute("ArmoryOpen") or not camera or not slots then return nil end
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { slots }
		local ray = camera:ScreenPointToRay(point.X, point.Y)
		local hit = workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
		return if hit and hit.Instance:IsA("BasePart") then hit.Instance else nil
	end

	local function choose(point: Vector2, touch: boolean)
		local board = plot
		local towers = board and board:FindFirstChild("Towers")
		if busy or not towers then return end
		local pad = padAt(point)
		if not pad then showPreview(nil); return end
		local slot = pad:GetAttribute("SlotIndex")
		local target = ""
		local model
		for _, tower in towers:GetChildren() do
			if tower:GetAttribute("SlotIndex") == slot then
				target = tower:GetAttribute("TowerId")
				model = tower
				break
			end
		end
		if buying and touch then
			if model then
				showPreview(nil)
				status.Text = "Choose an empty pad"
				return
			end
			if previewPad ~= pad then
				showPreview(pad)
				status.Text = "Tap this pad again to buy"
				return
			end
		end

		if not buying and not source then
			if not model then status.Text = "Select an occupied slot or buy a tower"; return end
			source = target
			selection.Adornee = pad
			local kind, level = model:GetAttribute("Kind"), model:GetAttribute("Level")
			local stats = Rules.tower(kind, level)
			status.Text = string.format("%s Lv. %d | %.0f DMG | %d range\nEmpty pad to move, matching tower to merge",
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
			if buying and not ok then
				status.Text = message
			elseif ok and buying == "MachineGun" and purchaseLevel == 1
				and (board:GetAttribute("HighestClearedWave") or -1) < unlockWave then
				mode(nil, "Machine gun placed. Select two matching towers to merge.")
			else
				mode(nil, message)
			end
		else
			mode(nil, "Request interrupted. Check the board before retrying.")
		end
	end

	Input.InputChanged:Connect(function(input, processed)
		if not buying or input.UserInputType ~= Enum.UserInputType.MouseMovement then return end
		local towers = plot and plot:FindFirstChild("Towers")
		local pad = if processed then nil else padAt(Vector2.new(input.Position.X, input.Position.Y))
		if pad and towers then
			local slot = pad:GetAttribute("SlotIndex")
			for _, tower in towers:GetChildren() do
				if tower:GetAttribute("SlotIndex") == slot then pad = nil; break end
			end
		end
		showPreview(pad)
	end)
	Input.InputBegan:Connect(function(input, processed)
		if not processed and input.UserInputType == Enum.UserInputType.MouseButton1 then
			choose(Vector2.new(input.Position.X, input.Position.Y), false)
		end
	end)
	Input.TouchTapInWorld:Connect(function(position, processed)
		if not processed then choose(position, true) end
	end)
end

return table.freeze(TowerController)
