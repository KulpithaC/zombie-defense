--!strict
local Players = game:GetService("Players")
local Input = game:GetService("UserInputService")
local Shared = game.ReplicatedStorage.ZombieMergeShared
local Config = require(Shared.GameConfig)
local WeaponController = {}
local aiming = false

function WeaponController.isAiming(): boolean
	return aiming
end

function WeaponController.start()
	local player = Players.LocalPlayer
	local request = Shared:WaitForChild("WeaponRequest")
	local plots = workspace:WaitForChild("ZombieDefenseMap"):WaitForChild("Plots")
	local gui = player.PlayerGui:WaitForChild("PlotGuide")
	local panel = Instance.new("Frame")
	panel.Name = "WeaponControls"
	panel.AnchorPoint = Vector2.new(1, 0)
	panel.Position = UDim2.new(1, -16, 0, 82)
	panel.Size = UDim2.fromOffset(248, 82)
	panel.BackgroundColor3 = Config.Palette.Lane
	panel.Active = true
	panel.Parent = gui
	Instance.new("UICorner", panel)

	local function button(name: string, index: number): TextButton
		local item = Instance.new("TextButton")
		item.Name = name
		item.Position = UDim2.fromOffset(8 + 80 * index, 8)
		item.Size = UDim2.fromOffset(72, 44)
		item.TextColor3 = Config.Palette.Text
		item.BackgroundColor3 = Config.Palette.Slot
		item.TextSize = 13
		item.TextWrapped = true
		item.Font = Enum.Font.GothamBold
		item.Parent = panel
		Instance.new("UICorner", item)
		return item
	end

	local aim = button("Aim", 0)
	local reload = button("Reload", 1)
	local upgrade = button("Upgrade", 2)
	local status = Instance.new("TextLabel")
	status.Name = "Status"
	status.Position = UDim2.fromOffset(8, 54)
	status.Size = UDim2.new(1, -16, 0, 24)
	status.BackgroundTransparency = 1
	status.TextColor3 = Config.Palette.Text
	status.TextSize = 12
	status.TextWrapped = true
	status.Font = Enum.Font.Gotham
	status.Parent = panel
	status.Text = "Aim, then click or tap a zombie"

	local busy = false
	local function refresh()
		panel.Visible = player:GetAttribute("PlotId") ~= nil
		if not player:GetAttribute("WeaponAvailable") then aiming = false end
		aim.Text = if aiming then "Board" else "Aim"
		aim.BackgroundColor3 = if aiming then Config.Palette.Accent else Config.Palette.Slot
		aim.TextColor3 = if aiming then Config.Palette.Lane else Config.Palette.Text
		local ammo = player:GetAttribute("WeaponAmmo") or 0
		local reloading = player:GetAttribute("WeaponReloading")
		reload.Text = if reloading then "Reloading" else "Reload\n" .. ammo .. "/" .. Config.Weapon.Magazine
		if not reloading and status.Text == "Reloading" then status.Text = "Reload complete" end
		local level = player:GetAttribute("WeaponLevel") or 1
		local nextLevel = Config.Weapon.Levels[level + 1]
		upgrade.Text = if nextLevel then "Lv. " .. level .. " > " .. (level + 1) .. "\n" .. nextLevel.Cost .. " Coins" else "Lv. " .. level .. "\nMax"
	end
	for _, key in { "PlotId", "WeaponAvailable", "WeaponAmmo", "WeaponReloading", "WeaponLevel" } do
		player:GetAttributeChangedSignal(key):Connect(refresh)
	end
	refresh()

	local function toggle()
		if not player:GetAttribute("WeaponAvailable") then return end
		aiming = not aiming
		status.Text = if aiming then "Click or tap a zombie to fire" else "Board controls active"
		refresh()
	end

	local function send(action: string, target: any?)
		if busy or not panel.Visible or not player:GetAttribute("WeaponAvailable") then return end
		busy = true
		local sent, _, message = pcall(function() return request:InvokeServer(action, target, player.Character) end)
		busy = false
		status.Text = if sent then message else "Weapon request interrupted"
	end

	local function fire(point: Vector2)
		local camera = workspace.CurrentCamera
		local plotId = player:GetAttribute("PlotId")
		local plot = if typeof(plotId) == "string" then plots:FindFirstChild(plotId) else nil
		local enemies = plot and plot:FindFirstChild("Enemies")
		if not camera or not enemies then return end
		local filter = RaycastParams.new()
		filter.FilterType = Enum.RaycastFilterType.Include
		filter.FilterDescendantsInstances = { enemies }
		local ray = camera:ViewportPointToRay(point.X, point.Y)
		local hit = workspace:Raycast(ray.Origin, ray.Direction * 1000, filter)
		if hit and hit.Instance.Parent then
			send("Fire", hit.Instance.Parent)
		else
			status.Text = "Choose a zombie in your base"
		end
	end

	aim.Activated:Connect(toggle)
	reload.Activated:Connect(function() send("Reload") end)
	upgrade.Activated:Connect(function() send("Upgrade", player:GetAttribute("WeaponLevel")) end)
	Input.InputBegan:Connect(function(input, processed)
		if processed or not panel.Visible then return end
		if input.KeyCode == Enum.KeyCode.F then toggle()
		elseif input.KeyCode == Enum.KeyCode.R then send("Reload")
		elseif aiming and input.UserInputType == Enum.UserInputType.MouseButton1 then
			fire(Vector2.new(input.Position.X, input.Position.Y))
		end
	end)
	Input.TouchTapInWorld:Connect(function(point, processed)
		if aiming and not processed then fire(point) end
	end)
end

return table.freeze(WeaponController)
