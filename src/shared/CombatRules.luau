--!strict
local Config = require(script.Parent.GameConfig)
local WaveRules = require(script.Parent.WaveRules)
local CombatRules = {}

function CombatRules.wave(wave: number)
	local heavy = WaveRules.isBossWave(wave) -- Also validates the wave number.
	return {
		Heavy = heavy,
		Count = math.min(Config.Waves.MaxCount, Config.Waves.StartingCount + math.floor(wave / 2)
			+ (if heavy then Config.Waves.HeavyExtraCount else 0)),
		Health = math.ceil(Config.Combat.EnemyHealth * (1 + math.min(wave, Config.Waves.MaxScalingWave) * Config.Combat.HealthPerWave)),
		Speed = Config.Combat.EnemySpeed + math.min(Config.Combat.MaxSpeedBonus, wave * Config.Combat.SpeedPerWave),
		CoreDamage = Config.Combat.CoreDamage,
	}
end

function CombatRules.enemy(wave: number, index: number, base)
	local kind = if base.Heavy and index == 1 then "Boss"
		elseif wave >= 4 and index % 4 == 0 then "Tank"
		elseif wave >= 2 and index % 3 == 0 then "Runner"
		else "Normal"
	local modifiers = Config.EnemyKinds[kind]
	return {
		Kind = kind,
		Health = math.ceil(base.Health * modifiers.Health),
		Speed = base.Speed * modifiers.Speed,
		CoreDamage = base.CoreDamage * modifiers.Damage,
		Coins = Config.Progression.KillCoins * modifiers.Bounty,
	}
end

function CombatRules.tower(kind, level: number)
	local tower = Config.Towers[kind]
	local growth = Config.TowerGrowth
	return {
		Damage = tower.Damage * growth.Damage ^ (level - 1),
		Range = tower.Range + growth.Range * (level - 1),
		Interval = tower.Interval * growth.Interval ^ (level - 1),
	}
end

function CombatRules.price(kind, level: number): number
	local price = Config.Towers[kind].Price
	return if level == 1 then price else math.ceil(price * Config.Progression.AdvancedPriceMultiplier)
end

return table.freeze(CombatRules)
