--!strict

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("ZombieMergeShared")
local Config = require(Shared.GameConfig)
local Layout = require(Shared.PlotLayout)
local PlotController = {}
local started = false

function PlotController.start()
	assert(not started, "PlotController is already running")
	started = true
	local player = Players.LocalPlayer
	local map = workspace:WaitForChild("ZombieDefenseMap")
	local gui = Instance.new("ScreenGui")
	gui.Name = "PlotGuide"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.ClipToDeviceSafeArea = true
	gui.DisplayOrder = 10
	gui.Parent = player:WaitForChild("PlayerGui")
	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.Position = UDim2.fromOffset(16, 10)
	panel.Size = UDim2.new(1, -32, 0, 64)
	panel.BackgroundColor3 = Config.Palette.Lane
	panel.BackgroundTransparency = 0.08
	panel.Parent = gui
	local size = Instance.new("UISizeConstraint")
	size.MaxSize = Vector2.new(320, 64)
	size.Parent = panel
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = panel
	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.Position = UDim2.fromOffset(12, 8)
	title.Size = UDim2.new(1, -108, 0, 24)
	title.TextTruncate = Enum.TextTruncate.AtEnd
	title.BackgroundTransparency = 1
	title.TextColor3 = Config.Palette.Text
	title.Font = Enum.Font.GothamBold
	title.TextSize = 17
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Parent = panel
	local hint = Instance.new("TextLabel")
	hint.Name = "Hint"
	hint.Position = UDim2.fromOffset(12, 35)
	hint.Size = UDim2.new(1, -108, 0, 20)
	hint.BackgroundTransparency = 1
	hint.TextColor3 = Config.Palette.Accent
	hint.Font = Enum.Font.Gotham
	hint.TextSize = 12
	hint.TextXAlignment = Enum.TextXAlignment.Left
	hint.Parent = panel
	local toggle = Instance.new("TextButton")
	toggle.Name = "CameraToggle"
	toggle.AnchorPoint = Vector2.new(1, 0.5)
	toggle.Position = UDim2.new(1, -12, 0, 32)
	toggle.Size = UDim2.fromOffset(80, 48)
	toggle.BackgroundColor3 = Config.Palette.Accent
	toggle.TextColor3 = Config.Palette.Lane
	toggle.Font = Enum.Font.GothamBold
	toggle.TextSize = 16
	toggle.Parent = panel
	local buttonCorner = Instance.new("UICorner")
	buttonCorner.CornerRadius = UDim.new(0, 8)
	buttonCorner.Parent = toggle
	local highlight = Instance.new("Highlight")
	highlight.Name = "OwnPlotOutline"
	highlight.FillTransparency = 1
	highlight.OutlineColor = Config.Palette.Accent
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.Parent = workspace
	local plot: Model? = nil
	local overview = true
	local frame: CFrame? = nil
	while not workspace.CurrentCamera do workspace:GetPropertyChangedSignal("CurrentCamera"):Wait() end
	local originalFov = workspace.CurrentCamera.FieldOfView
	local viewportConnection: RBXScriptConnection? = nil

	local function updateCamera()
		local camera = workspace.CurrentCamera
		if not camera then return end
		if plot and overview then
			frame = Layout.overview(plot:GetAttribute("Origin"), camera.ViewportSize)
			camera.FieldOfView = Config.Camera.FieldOfView
		else
			frame = nil
			camera.FieldOfView = originalFov
			camera.CameraType = Enum.CameraType.Custom
			if player.Character then
				local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
				if humanoid then camera.CameraSubject = humanoid end
			end
		end
		toggle.Text = if overview then "Walk" else "Base view"
	end

	local function refresh()
		local id = player:GetAttribute("PlotId")
		plot = if type(id) == "string" then map.Plots:FindFirstChild(id) else nil
		highlight.Adornee = plot
		toggle.Visible = plot ~= nil
		if plot then
			title.Text = "YOUR BASE · " .. string.sub(id, -2)
			hint.Text = string.format("%d slots · Orange = enemy lane", Config.Placement.Rows * Config.Placement.Columns)
		else
			title.Text = "WAITING FOR A BASE"
			hint.Text = "A base will open automatically"
		end
		updateCamera()
	end

	local function watchCamera()
		if viewportConnection then viewportConnection:Disconnect() end
		if workspace.CurrentCamera then
			viewportConnection = workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateCamera)
		end
		updateCamera()
	end
	player:GetAttributeChangedSignal("PlotId"):Connect(refresh)
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchCamera)
	player.CharacterAdded:Connect(function(character)
		character:WaitForChild("Humanoid", 10)
		overview = true
		updateCamera()
	end)
	toggle.Activated:Connect(function()
		overview = not overview
		updateCamera()
	end)
	RunService:BindToRenderStep("ZombieDefenseOverview", Enum.RenderPriority.Camera.Value + 1, function()
		local camera = workspace.CurrentCamera
		if camera and frame and plot and overview then
			camera.CameraType = Enum.CameraType.Scriptable
			camera.CFrame = frame
			camera.Focus = CFrame.new(plot:GetAttribute("Origin") + Vector3.new(0, Config.Plots.GroundTop + 2, 0))
		end
	end)
	refresh()
	watchCamera()
end

return table.freeze(PlotController)
