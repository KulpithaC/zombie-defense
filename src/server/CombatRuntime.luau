--!strict
-- One synchronous state machine per leased plot. No client damage or delayed callbacks.
local Shared = game.ReplicatedStorage.ZombieMergeShared
local Config = require(Shared.GameConfig)
local Rules = require(Shared.CombatRules)
local WaveRules = require(Shared.WaveRules)
local Models = require(script.Parent.CombatModels)
local TowerBoard = require(script.Parent.TowerBoard)
local CombatRuntime = {}
CombatRuntime.__index = CombatRuntime

local function horizontalDistance(a: Vector3, b: Vector3): number
	local delta = a - b
	return Vector2.new(delta.X, delta.Z).Magnitude
end

local function approachPosition(waypoints, enemy): Vector3
	local target = waypoints[enemy.NextWaypoint]
	return if enemy.NextWaypoint > Config.Plots.VisibleWaypoint then target + enemy.RouteOffset else target
end

local function positive(value: number)
	assert(type(value) == "number" and value > 0 and value < math.huge, "value must be finite and positive")
end

function CombatRuntime.new(plot: Model, session, emit, data)
	assert(session.PlotId == plot.Name and plot:GetAttribute("OwnerUserId") == session.OwnerUserId, "plot lease mismatch")
	assert(#plot.Towers:GetChildren() == 0 and #plot.Enemies:GetChildren() == 0, "combat must start on a clean lease")
	local waypoints = {}
	for index = 1, Config.Plots.WaypointCount do
		table.insert(waypoints, plot.Waypoints[string.format("%02d", index)].Position)
	end
	local self = setmetatable({ plot = plot, session = session, emit = emit or function() end,
		waypoints = waypoints, enemies = {}, alive = 0, spawned = 0, generation = 0, nextId = 0,
		spawnTimer = 0, reward = 0, rewardPosition = Vector3.zero, remainingTime = 0, reason = "", active = false }, CombatRuntime)
	self.board = TowerBoard.new(plot, session.OwnerUserId, data)
	self:_publish()
	return self
end

function CombatRuntime:_publish()
	local stats = self.stats
	local fields = {
		Coins = self.board.data.Coins,
		HighestClearedWave = self.board.data.HighestClearedWave or -1,
		Wave = self.session.CurrentWave, WaveState = self.session.State,
		Health = self.session.Health, MaxHealth = self.session.MaxHealth,
		EnemiesRemaining = if self.active and self.session.State ~= "Recovery" then (if stats then stats.Count - self.spawned else 0) + self.alive else 0,
		EnemiesAlive = self.alive, HeavyWave = if stats then stats.Heavy else false,
		RecoveryReason = self.reason, CountdownSeconds = math.ceil(math.max(0, self.remainingTime)),
		WaveGeneration = self.generation,
	}
	for key, value in fields do
		if self.plot:GetAttribute(key) ~= value then self.plot:SetAttribute(key, value) end
	end
end

function CombatRuntime:_clearEnemies()
	for _, enemy in self.enemies do enemy.Model:Destroy() end
	table.clear(self.enemies)
	self.alive = 0
	self.plot.Enemies:ClearAllChildren()
	self.plot.Projectiles:ClearAllChildren()
end

function CombatRuntime:_begin(wave: number)
	self.stats = Rules.wave(wave)
	self.session.CurrentWave = wave
	self.session.State = "Spawning"
	self.generation += 1
	self.spawned, self.spawnTimer = 0, 0
	for _, tower in self.board.live do tower.Timer = 0 end
	self.reason, self.remainingTime = "", 0
	self:_publish()
	if self.stats.Heavy then self.emit({ Kind = "BreachAlarm" }) end
	self.emit({ Kind = "WaveStarted", Wave = wave })
end

function CombatRuntime:start(wave: number?)
	assert(not self.active, "combat is already running")
	self.active = true
	self:_begin(wave or self.session.CurrentWave)
end

function CombatRuntime:_recover(nextWave: number, reason: string)
	self:_clearEnemies()
	self.session.CurrentWave = nextWave
	self.session.State = "Recovery"
	self.reason = reason
	self.remainingTime = if reason == "Defeated" then Config.Waves.RecoverySeconds else Config.Waves.IntermissionSeconds
	self:_publish()
	self.emit({ Kind = "Reset", Reason = reason, Wave = nextWave })
end

function CombatRuntime:damageBase(amount: number): boolean
	positive(amount)
	if not self.active or self.session.State == "Recovery" then return false end
	self.session.Health = math.max(0, self.session.Health - amount)
	self.emit({ Kind = "BaseHit", Position = self.plot.Core.Position })
	if self.session.Health == 0 then
		local failed = self.session.CurrentWave
		self.plot:SetAttribute("LastFailedWave", failed)
		self.session.Health = self.session.MaxHealth
		self.board.data.ResumeWave = WaveRules.restartWave(failed)
		self:_recover(self.board.data.ResumeWave, "Defeated")
	else self:_publish() end
	return true
end

function CombatRuntime:damageEnemy(id: number, amount: number): boolean
	positive(amount)
	local enemy = self.enemies[id]
	if not self.active or not enemy then return false end
	enemy.Health = math.max(0, enemy.Health - amount)
	if enemy.Health == 0 then
		self.enemies[id] = nil
		self.alive -= 1
		local previous = self.board.data.Coins
		self.board.data.Coins = math.min(previous + enemy.Stats.Coins, Config.Waves.MaxNumber)
		self.reward += self.board.data.Coins - previous
		self.rewardPosition = enemy.Position
		enemy.Model:Destroy()
	else enemy.Model:SetAttribute("Health", enemy.Health) end
	return true
end

function CombatRuntime:_spawn()
	self.nextId += 1
	local id = self.nextId
	local stats = Rules.enemy(self.session.CurrentWave, self.spawned + 1, self.stats)
	local model = Models.enemy(self.plot, id, self.generation, stats)
	local exit = Config.Plots.VisibleWaypoint
	local offsets = Config.Plots.FormationOffsets
	local offset = if stats.Kind == "Boss" then 0 else offsets[self.spawned % #offsets + 1]
	local sideways = (self.waypoints[exit + 1] - self.waypoints[exit]).Unit:Cross(Vector3.yAxis)
	local routeOffset = sideways * offset
	local position = self.waypoints[1]
	model:PivotTo(CFrame.lookAt(position, self.waypoints[2]))
	self.enemies[id] = { Id = id, Model = model, Health = stats.Health, Position = position, Stats = stats,
		SlowRemaining = 0, SlowCooldown = 0,
		NextWaypoint = 2, RouteOffset = routeOffset, Progress = 0, AttackTimer = 0 }
	self.alive += 1
	self.spawned += 1
end

function CombatRuntime:_move(enemy, dt: number)
	local slow = Config.Slow
	local slowedTime = math.min(dt, enemy.SlowRemaining)
	local multiplier = if enemy.Stats.Kind == "Boss" then slow.BossMultiplier else slow.Multiplier
	enemy.SlowRemaining = math.max(0, enemy.SlowRemaining - dt)
	enemy.SlowCooldown = math.max(0, enemy.SlowCooldown - dt)
	if slowedTime > 0 and enemy.SlowRemaining == 0 then enemy.Model:SetAttribute("Slowed", false) end
	local previousPosition = enemy.Position
	local budget = enemy.Stats.Speed * (dt - slowedTime * (1 - multiplier))
	while budget > 0 and enemy.NextWaypoint <= #self.waypoints do
		local target = approachPosition(self.waypoints, enemy)
		local delta = target - enemy.Position
		local distance = delta.Magnitude
		local movement = math.min(distance, budget)
		if distance > 0 then enemy.Position += delta.Unit * movement end
		enemy.Progress += movement
		budget -= movement
		if movement >= distance then enemy.NextWaypoint += 1 end
	end
	if enemy.Position ~= previousPosition then
		local target = if enemy.NextWaypoint <= #self.waypoints then approachPosition(self.waypoints, enemy) else self.plot.Core.Position
		target = Vector3.new(target.X, enemy.Position.Y, target.Z)
		local facing = if (target - enemy.Position).Magnitude > 0 then CFrame.lookAt(enemy.Position, target) else CFrame.new(enemy.Position) * enemy.Model:GetPivot().Rotation
		enemy.Model:PivotTo(facing)
	end
	if enemy.NextWaypoint > #self.waypoints then
		enemy.AttackTimer += dt
		if enemy.AttackTimer >= Config.Combat.CoreAttackInterval then
			enemy.AttackTimer -= Config.Combat.CoreAttackInterval
			self:damageBase(enemy.Stats.CoreDamage)
		end
	end
end

function CombatRuntime:_fire(tower, dt: number)
	tower.Timer = math.max(0, tower.Timer - dt)
	local model = tower.Model
	if tower.Timer > 0 or model.Parent ~= self.plot.Towers then return end
	local level = tower.Level
	local position = model:GetPivot().Position
	local target = nil
	for _, enemy in self.enemies do
		if horizontalDistance(enemy.Position, position) <= tower.Stats.Range
			and (not target or enemy.Progress > target.Progress or (enemy.Progress == target.Progress and enemy.Id < target.Id)) then
			target = enemy
		end
	end
	if not target then
		tower.Timer = Config.Combat.TargetRetrySeconds
		return
	end
	local aim = Vector3.new(target.Position.X, position.Y, target.Position.Z)
	if (aim - position).Magnitude > 0 then model:PivotTo(CFrame.lookAt(position, aim)) end
	local kind = tower.Kind
	tower.Timer = tower.Stats.Interval
	local splash = Config.Towers[kind].SplashRadius
	self.emit({ Kind = "Shot", From = model.Muzzle.Position, Level = level, TowerKind = kind,
		To = target.Position + Vector3.new(0, 2.5, 0) })
	if splash then
		local affected = {}
		for id, enemy in self.enemies do
			if horizontalDistance(enemy.Position, target.Position) <= splash then table.insert(affected, id) end
		end
		for _, id in affected do self:damageEnemy(id, tower.Stats.Damage) end
	else
		self:damageEnemy(target.Id, tower.Stats.Damage)
		if kind == "Ice" and self.enemies[target.Id] and target.SlowCooldown == 0 then
			local boss = target.Stats.Kind == "Boss"
			target.SlowRemaining = if boss then Config.Slow.BossDuration else Config.Slow.Duration
			target.SlowCooldown = if boss then Config.Slow.BossCooldown else 0
			target.Model:SetAttribute("Slowed", true)
		end
	end
end

function CombatRuntime:step(dt: number)
	positive(dt)
	if not self.active then return end
	if self.reward > 0 then
		self.emit({ Kind = "Reward", Position = self.rewardPosition, Coins = self.reward })
		self.reward = 0
	end
	if self.session.State == "Recovery" then
		self.remainingTime -= dt
		if self.remainingTime <= 0 then self:_begin(self.session.CurrentWave) else self:_publish() end
		return
	end
	if self.session.Health <= 0 then self:damageBase(1); return end
	self.spawnTimer -= dt
	while self.spawned < self.stats.Count and self.alive < Config.Combat.MaxAlive and self.spawnTimer <= 0 do
		self:_spawn()
		self.spawnTimer += Config.Waves.SpawnInterval
	end
	if self.spawned == self.stats.Count then self.session.State = "Fighting" end
	for _, enemy in self.enemies do
		self:_move(enemy, dt)
		if self.session.State == "Recovery" then return end
	end
	for _, tower in self.board.live do self:_fire(tower, dt) end
	if self.spawned == self.stats.Count and self.alive == 0 then
		if self.stats.Heavy then self.board.data.ResumeWave = self.session.CurrentWave end
		self.board.data.HighestClearedWave = math.max(self.board.data.HighestClearedWave or -1, self.session.CurrentWave)
		self:_recover(WaveRules.nextWave(self.session.CurrentWave), "Cleared")
	else self:_publish() end
end

function CombatRuntime:stop()
	self.active = false
	self.reward = 0
	self:_clearEnemies()
	self.session.State = "Stopped"
	self.reason, self.remainingTime = "", 0
	self:_publish()
	self.emit({ Kind = "Reset", Reason = "Stopped" })
end

return CombatRuntime
