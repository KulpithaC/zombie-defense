--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game.ReplicatedStorage.ZombieMergeShared
local Config = require(Shared.GameConfig)
local PlotService = require(script.Parent.PlotService)
local Runtime = require(script.Parent.CombatRuntime)
local CombatService = {}
local active = {}
local started = false

function CombatService.getRuntime(player: Player)
	return active[player.UserId]
end

function CombatService.start(map: Model)
	assert(not started, "CombatService is already running")
	started = true
	local effects = Shared:FindFirstChild("CombatEffects")
	if effects then assert(effects:IsA("RemoteEvent"), "CombatEffects namespace conflict")
	else effects = Instance.new("RemoteEvent"); effects.Name = "CombatEffects"; effects.Parent = Shared end
	PlotService.start(map, {
		Assigned = function(player, plot, session)
			local runtime = Runtime.new(plot, session, function(packet)
				if player.Parent == Players and plot:GetAttribute("OwnerUserId") == player.UserId then
					packet.PlotId = plot.Name
					effects:FireClient(player, packet)
				end
			end)
			active[player.UserId] = runtime
			runtime:start()
		end,
		Releasing = function(player)
			local runtime = active[player.UserId]
			if runtime then runtime:stop(); active[player.UserId] = nil end
		end,
	})
	local requests = Instance.new("RemoteFunction")
	requests.Name = "TowerRequest"
	requests.OnServerInvoke = function(player, sequence, action, slot, source, expected, buyLevel)
		local runtime = active[player.UserId]
		if not runtime or not runtime.active or runtime.plot:GetAttribute("OwnerUserId") ~= player.UserId then
			return false, "Base unavailable", 0
		end
		local ok, message = runtime.board:request(sequence, action, slot, source, expected, buyLevel)
		runtime:_publish()
		return ok, message, runtime.board.sequence
	end
	requests.Parent = Shared
	local accumulated = 0
	RunService.Heartbeat:Connect(function(dt)
		-- Bound work after a long stall instead of simulating an unbounded backlog.
		accumulated = math.min(accumulated + dt, Config.Combat.TickSeconds * 3)
		while accumulated >= Config.Combat.TickSeconds do
			accumulated -= Config.Combat.TickSeconds
			for _, runtime in active do runtime:step(Config.Combat.TickSeconds) end
		end
	end)
	Shared:SetAttribute("CombatReady", true)
	print("[ZombieMergeDefense] Automatic combat ready")
end

return table.freeze(CombatService)
