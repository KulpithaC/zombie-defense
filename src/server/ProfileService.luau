--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ProfileStore = require(script.Parent.ProfileStore)
local PlayerData = require(script.Parent.PlayerData)

local studio = RunService:IsStudio()
local storage = ProfileStore.New(if studio then "ZombieDefensePlaytest" else "ZombieDefensePlayers", PlayerData.create())
local store = if studio then storage.Mock else storage
local profiles = {}
local loading = {}
local releasing = {}
local ProfileService = {}

function ProfileService.load(player: Player): boolean
	if loading[player] or profiles[player] then return false end
	local token = {}
	loading[player] = token
	local deadline = os.clock() + 30
	local function cancelled(): boolean
		return loading[player] ~= token or player.Parent ~= Players or ProfileStore.IsClosing or os.clock() >= deadline
	end
	if not studio then
		while ProfileStore.DataStoreState == "NotReady" and not cancelled() do task.wait() end
		if ProfileStore.DataStoreState ~= "Access" then
			if loading[player] == token then
				loading[player] = nil
				if player.Parent == Players then player:Kick("Player data is unavailable. Please rejoin shortly.") end
			end
			return false
		end
	end
	while releasing[player.UserId] and not cancelled() do task.wait(0.1) end
	if cancelled() then
		local registered = loading[player] == token
		if registered then loading[player] = nil end
		if registered and player.Parent == Players and not ProfileStore.IsClosing then
			player:Kick("Your previous save is still closing. Please rejoin shortly.")
		end
		return false
	end
	local key = "player-" .. player.UserId
	local ok, profile = pcall(function()
		return store:StartSessionAsync(key, { Cancel = cancelled })
	end)
	local abandoned = cancelled()
	local registered = loading[player] == token
	if registered then loading[player] = nil end
	if not ok or not profile or abandoned or not profile:IsActive() then
		if ok and profile and profile:IsActive() then profile:EndSession() end
		if registered and player.Parent == Players and not ProfileStore.IsClosing then
			player:Kick("Your saved progress could not be loaded. Please rejoin.")
		end
		return false
	end
	if not PlayerData.prepare(profile.Data) then
		profile:EndSession()
		player:Kick("Your saved progress could not be read. Please contact support.")
		return false
	end
	profile:AddUserId(player.UserId)
	profiles[player] = profile
	-- The library drops its in-memory lock before the final write finishes.
	-- A rapid rejoin to this server must wait until the stored lock is gone.
	profile.OnLastSave:Connect(function(reason)
		if reason ~= "Shutdown" then releasing[player.UserId] = profile end
	end)
	local checkingRelease = false
	profile.OnAfterSave:Connect(function()
		if checkingRelease or releasing[player.UserId] ~= profile then return end
		checkingRelease = true
		while releasing[player.UserId] == profile and not ProfileStore.IsClosing do
			local read, stored = pcall(function() return store:GetAsync(key) end)
			if read and stored and releasing[player.UserId] == profile then
				local session = stored.Session
				if not session or session.PlaceId ~= game.PlaceId or session.JobId ~= game.JobId then
					releasing[player.UserId] = nil
					break
				end
			end
			task.wait(5)
		end
	end)
	profile.OnSessionEnd:Connect(function()
		if profiles[player] ~= profile then return end
		profiles[player] = nil
		if player.Parent == Players and not ProfileStore.IsClosing then
			player:Kick("Your save session ended. Please rejoin to continue.")
		end
	end)
	return true
end

function ProfileService.get(player: Player)
	local profile = profiles[player]
	return if not ProfileStore.IsClosing and profile and profile:IsActive() then profile.Data else nil
end

function ProfileService.release(player: Player)
	loading[player] = nil
	local profile = profiles[player]
	profiles[player] = nil
	if profile and profile:IsActive() then
		releasing[player.UserId] = profile
		profile:EndSession()
	end
end

return table.freeze(ProfileService)
