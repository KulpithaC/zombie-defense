--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game.ReplicatedStorage.ZombieMergeShared
local Config = require(Shared.GameConfig)
local PlotService = require(script.Parent.PlotService)
local Profiles = require(script.Parent.ProfileService)
local Weapon = require(script.Parent.PlayerWeapon)
local Runtime = require(script.Parent.CombatRuntime)
local CombatService = {}
local active = {}
local started = false

function CombatService.getRuntime(player: Player)
	local lease = active[player.UserId]
	return if lease and lease.Player == player then lease.Runtime else nil
end

function CombatService.start(map: Model)
	assert(not started, "CombatService is already running")
	started = true
	local effects = Shared:FindFirstChild("CombatEffects")
	if effects then assert(effects:IsA("RemoteEvent"), "CombatEffects namespace conflict")
	else effects = Instance.new("RemoteEvent"); effects.Name = "CombatEffects"; effects.Parent = Shared end
	PlotService.start(map, {
		Load = Profiles.load,
		Data = Profiles.get,
		Assigned = function(player, plot, session, data)
			local packets = {}
			local runtime = Runtime.new(plot, session, function(packet)
				if packet.Kind ~= "WaveStarted" and #packets < Config.Combat.MaxEffectPackets then
					table.insert(packets, packet)
				end
			end, data)
			active[player.UserId] = { Runtime = runtime, Player = player, Weapon = Weapon.new(player, runtime), Packets = packets }
			runtime:start(data.ResumeWave)
		end,
		Releasing = function(player)
			local runtime = CombatService.getRuntime(player)
			if runtime then
				active[player.UserId].Weapon:stop()
				runtime:stop()
				active[player.UserId] = nil
			end
			Profiles.release(player)
		end,
	})
	local requests = Instance.new("RemoteFunction")
	requests.Name = "TowerRequest"
	requests.OnServerInvoke = function(player, sequence, action, slot, source, expected, buyLevel)
		local runtime = CombatService.getRuntime(player)
		if not runtime or Profiles.get(player) ~= runtime.board.data or not runtime.active or runtime.plot:GetAttribute("OwnerUserId") ~= player.UserId then
			return false, "Base unavailable", 0
		end
		local ok, message, mergedPosition = runtime.board:request(sequence, action, slot, source, expected, buyLevel)
		if mergedPosition then runtime.emit({ Kind = "Merge", Position = mergedPosition }) end
		runtime:_publish()
		return ok, message, runtime.board.sequence
	end
	requests.Parent = Shared
	local weaponRequest = Instance.new("RemoteFunction")
	weaponRequest.Name = "WeaponRequest"
	weaponRequest.OnServerInvoke = function(player, action, targetId, character)
		local lease = active[player.UserId]
		if not lease or lease.Player ~= player or Profiles.get(player) ~= lease.Runtime.board.data
			or lease.Runtime.plot:GetAttribute("OwnerUserId") ~= player.UserId then
			return false, "Base unavailable"
		end
		return lease.Weapon:request(action, targetId, character)
	end
	weaponRequest.Parent = Shared
	local accumulated = 0
	RunService.Heartbeat:Connect(function(dt)
		local stepped = false
		-- Bound work after a long stall instead of simulating an unbounded backlog.
		accumulated = math.min(accumulated + dt, Config.Combat.TickSeconds * 3)
		while accumulated >= Config.Combat.TickSeconds do
			stepped = true
			accumulated -= Config.Combat.TickSeconds
			for _, lease in active do
				if Profiles.get(lease.Player) == lease.Runtime.board.data then
					lease.Weapon:step()
					lease.Runtime:step(Config.Combat.TickSeconds)
				end
			end
		end
		if not stepped then return end
		for _, lease in active do
			local packets, player, plot = lease.Packets, lease.Player, lease.Runtime.plot
			if #packets > 0 then
				if player.Parent == Players and plot:GetAttribute("OwnerUserId") == player.UserId then
					effects:FireClient(player, plot.Name, packets)
				end
				table.clear(packets)
			end
		end
	end)
	Shared:SetAttribute("CombatReady", true)
	print("[ZombieMergeDefense] Automatic combat ready")
end

return table.freeze(CombatService)
