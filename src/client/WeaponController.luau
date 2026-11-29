--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Input = game:GetService("UserInputService")
local Shared = game.ReplicatedStorage.ZombieMergeShared
local Config = require(Shared.GameConfig)
local SidearmVisual = require(Shared.SidearmVisual)
local WeaponController = {}
local emptyAmmoColor = Color3.fromRGB(255, 77, 84)
function WeaponController.isEquipped(): boolean
	local character = Players.LocalPlayer.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	return tool ~= nil and tool:GetAttribute("DefenseSidearm") == true
end

function WeaponController.start()
	local player = Players.LocalPlayer
	local request = Shared:WaitForChild("WeaponRequest")
	local plots = workspace:WaitForChild("ZombieDefenseMap"):WaitForChild("Plots")
	local gui = player.PlayerGui:WaitForChild("PlotGuide")
	local function text(className, name, parent, position, size)
		local item = Instance.new(className)
		item.Name = name
		item.Position = position
		item.Size = size
		item.BackgroundColor3 = Config.Palette.Lane
		item.BorderSizePixel = 0
		item.TextColor3 = Config.Palette.Text
		item.Font = Enum.Font.GothamBold
		item.TextSize = 14
		item.Parent = parent
		return item
	end

	local ammo = text("TextButton", "Ammo", gui, UDim2.new(1, -16, 1, -18), UDim2.fromOffset(93, 44))
	ammo.AnchorPoint = Vector2.new(1, 1)
	ammo.BackgroundTransparency = 1
	ammo.AutoButtonColor = false
	ammo.Text = ""
	local glyph = Instance.new("Frame", ammo)
	glyph.Name = "Cartridge"
	glyph.Size = UDim2.fromOffset(9, 21)
	glyph.Position = UDim2.fromOffset(8, 12)
	glyph.Rotation = 22
	glyph.BackgroundTransparency = 1
	local nose = Instance.new("Frame", glyph)
	nose.Size = UDim2.fromOffset(7, 8)
	nose.Position = UDim2.fromOffset(1, 0)
	nose.BorderSizePixel = 0
	Instance.new("UICorner", nose).CornerRadius = UDim.new(0, 3)
	local casing = Instance.new("Frame", glyph)
	casing.Size = UDim2.fromOffset(9, 12)
	casing.Position = UDim2.fromOffset(0, 9)
	casing.BorderSizePixel = 0
	Instance.new("UICorner", casing).CornerRadius = UDim.new(0, 1)
	local ammoCount = text("TextLabel", "Count", ammo, UDim2.fromOffset(24, 0), UDim2.fromOffset(69, 44))
	ammoCount.BackgroundTransparency = 1
	ammoCount.TextSize = 22
	ammoCount.TextXAlignment = Enum.TextXAlignment.Left
	ammoCount.TextStrokeTransparency = .4

	local backdrop = Instance.new("TextButton")
	backdrop.Name = "ArmoryBackdrop"
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.BackgroundColor3 = Color3.new(0, 0, 0)
	backdrop.BackgroundTransparency = .46
	backdrop.Text = ""
	backdrop.AutoButtonColor = false
	backdrop.ZIndex = 10
	backdrop.Visible = false
	backdrop.Parent = gui
	local shop = Instance.new("Frame", backdrop)
	shop.Name = "ArmoryShop"
	shop.AnchorPoint = Vector2.new(.5, .5)
	shop.Position = UDim2.fromScale(.5, .5)
	shop.Size = UDim2.new(1, -24, 1, -24)
	shop.BackgroundColor3 = Config.Palette.Lane
	shop.Active = true
	shop.ZIndex = 11
	Instance.new("UICorner", shop)
	Instance.new("UISizeConstraint", shop).MaxSize = Vector2.new(520, 536)
	local title = text("TextLabel", "Title", shop, UDim2.fromOffset(16, 0), UDim2.new(1, -88, 0, 52))
	title.ZIndex = 12
	title.Text = "Armory"
	title.TextSize = 23
	title.TextXAlignment = Enum.TextXAlignment.Left
	local close = text("TextButton", "Close", shop, UDim2.new(1, -72, 0, 4), UDim2.fromOffset(60, 44))
	close.ZIndex = 12
	close.Text = "Close"
	local list = Instance.new("ScrollingFrame", shop)
	list.Name = "Weapons"
	list.Position = UDim2.fromOffset(12, 52)
	list.Size = UDim2.new(1, -24, 1, -102)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 5
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.fromOffset(0, 0)
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.ZIndex = 12
	local cardsLayout = Instance.new("UIListLayout", list)
	cardsLayout.Padding = UDim.new(0, 7)
	cardsLayout.SortOrder = Enum.SortOrder.LayoutOrder
	local wallet = text("TextLabel", "Wallet", shop, UDim2.new(0,16,1,-47), UDim2.new(.47,-16,0,40))
	wallet.TextXAlignment = Enum.TextXAlignment.Left
	wallet.TextColor3 = Config.Palette.Accent
	wallet.ZIndex = 12
	local status = text("TextLabel", "Status", shop, UDim2.new(.47,0,1,-47), UDim2.new(.53,-12,0,40))
	status.Text = ""
	status.TextWrapped = true
	status.TextSize = 12
	status.ZIndex = 12
	local cards = {}
	local busy, dismissed = false, false
	local lastCoins
	local function send(action: string, target: any?)
		if busy or (action ~= "Upgrade" and not WeaponController.isEquipped()) then return end
		busy = true
		local sent, _, message = pcall(function() return request:InvokeServer(action, target, player.Character) end)
		busy = false
		if action == "Upgrade" then status.Text = if sent then message else "Weapon request interrupted" end
	end

	for level, stats in Config.Weapon.Levels do
		local card = Instance.new("Frame", list)
		card.Name = "Level" .. level
		card.LayoutOrder = level
		card.Size = UDim2.new(1, -8, 0, 76)
		card.BackgroundColor3 = Config.Palette.Slot
		card.ZIndex = 13
		Instance.new("UICorner", card)
		local viewport = Instance.new("ViewportFrame", card)
		viewport.BackgroundTransparency = 1
		viewport.Size = UDim2.fromOffset(77, 72)
		viewport.Position = UDim2.fromOffset(3, 2)
		viewport.ZIndex = 14
		viewport.Ambient = Color3.fromRGB(166, 174, 187)
		local model = Instance.new("Model", viewport)
		SidearmVisual.build(model, level)
		local center, size = model:GetBoundingBox()
		local camera = Instance.new("Camera", viewport)
		camera.FieldOfView = 33
		local distance = math.max(size.Y, size.Z) * 1.9
		camera.CFrame = CFrame.lookAt(center.Position + Vector3.new(distance,.65,-.85), center.Position)
		viewport.CurrentCamera = camera
		local name = text("TextLabel", "Name", card, UDim2.fromOffset(81, 9), UDim2.new(1,-171,0,22))
		name.Text = string.format("%s  /  Lv. %d", stats.Name, level)
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.TextTruncate = Enum.TextTruncate.AtEnd
		name.TextColor3 = stats.Finish
		name.BackgroundTransparency = 1
		name.ZIndex = 14
		local info = text("TextLabel", "Stats", card, UDim2.fromOffset(81, 32), UDim2.new(1,-175,0,33))
		info.Text = string.format("%d damage  /  %d ammo\n%.2f shots/s", stats.Damage, stats.Magazine, 1 / stats.FireInterval)
		info.TextSize = 11
		info.TextXAlignment = Enum.TextXAlignment.Left
		info.BackgroundTransparency = 1
		info.ZIndex = 14
		local buy = text("TextButton", "Buy", card, UDim2.new(1,-83,0,16), UDim2.fromOffset(76,44))
		buy.TextSize = 12
		buy.TextWrapped = true
		buy.ZIndex = 14
		Instance.new("UICorner", buy)
		cards[level] = buy
		buy.Activated:Connect(function()
			if backdrop.Visible and level == (player:GetAttribute("WeaponLevel") or 1) + 1 then
				send("Upgrade", level - 1)
			end
		end)
	end

	local function refresh()
		local hasPlot = player:GetAttribute("PlotId") ~= nil
		local equipped = player:GetAttribute("WeaponEquipped") == true
		local count = player:GetAttribute("WeaponAmmo") or 0
		local level = player:GetAttribute("WeaponLevel") or 1
		local stats = Config.Weapon.Levels[level]
		ammo.Visible = hasPlot and equipped and not backdrop.Visible
		ammo.Position = UDim2.new(1, -16, 1, if Input.TouchEnabled then -104 else -18)
		local ammoColor = if count == 0 then emptyAmmoColor else Config.Palette.Text
		ammoCount.Text = string.format("%d/%d", count, stats.Magazine)
		ammoCount.TextColor3 = ammoColor
		nose.BackgroundColor3 = ammoColor
		casing.BackgroundColor3 = ammoColor
		ammoCount.TextTransparency = if player:GetAttribute("WeaponReloading") then .3 else 0
		for index, buy in cards do
			local available = index == level + 1
			buy.Active = available
			buy.AutoButtonColor = available
			buy.BackgroundColor3 = if available then Config.Palette.Accent else Config.Palette.Lane
			buy.TextColor3 = if available then Config.Palette.Lane else Config.Palette.Text
			buy.Text = if index == level then "Current" elseif index < level then "Owned"
				elseif available then "Buy\n" .. Config.Weapon.Levels[index].Cost .. " Coins" else "Locked"
		end
	end
	for _, key in { "PlotId", "WeaponEquipped", "WeaponAmmo", "WeaponReloading", "WeaponLevel" } do
		player:GetAttributeChangedSignal(key):Connect(refresh)
	end
	refresh()

	local function showShop(visible: boolean)
		if backdrop.Visible == visible then return end
		backdrop.Visible = visible
		gui:SetAttribute("ArmoryOpen", visible)
		if visible then
			status.Text = ""
			list.CanvasPosition = Vector2.zero
		end
		refresh()
	end
	close.Activated:Connect(function()
		dismissed = true
		showShop(false)
	end)
	local poll = 0
	RunService.Heartbeat:Connect(function(dt)
		poll += dt
		if poll < .1 then return end
		poll = 0
		local plotId = player:GetAttribute("PlotId")
		local plot = if typeof(plotId) == "string" then plots:FindFirstChild(plotId) else nil
		local counter = plot and plot:FindFirstChild("ArmoryCounter")
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local inRange = root and root:IsA("BasePart") and counter and counter:IsA("BasePart")
			and (root.Position - counter.Position).Magnitude <= Config.Weapon.ShopRadius
		if not inRange then dismissed = false end
		showShop(inRange == true and not dismissed)
		local coins = plot and plot:GetAttribute("Coins") or 0
		if coins ~= lastCoins then
			lastCoins = coins
			wallet.Text = tostring(coins) .. " Coins"
		end
	end)

	local function fire(point: Vector2)
		local camera = workspace.CurrentCamera
		local character = player.Character
		if backdrop.Visible or not camera or not character then return end
		local filter = RaycastParams.new()
		filter.FilterType = Enum.RaycastFilterType.Exclude
		filter.FilterDescendantsInstances = { character }
		local ray = camera:ScreenPointToRay(point.X, point.Y)
		local cast = ray.Direction * 1000
		local hit = workspace:Raycast(ray.Origin, cast, filter)
		send("Fire", if hit then hit.Position else ray.Origin + cast)
	end

	ammo.Activated:Connect(function() send("Reload") end)
	Input.InputBegan:Connect(function(input, processed)
		if processed or not WeaponController.isEquipped() then return end
		if input.KeyCode == Enum.KeyCode.R then send("Reload")
		elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
			fire(Vector2.new(input.Position.X, input.Position.Y))
		end
	end)
	Input.TouchTapInWorld:Connect(function(point, processed)
		if not processed and WeaponController.isEquipped() then fire(point) end
	end)
end

return table.freeze(WeaponController)
