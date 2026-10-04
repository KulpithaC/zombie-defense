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
		Health = math.ceil(Config.Combat.EnemyHealth * (1 + wave * Config.Combat.HealthPerWave)
			* (if heavy then Config.Combat.HeavyHealthMultiplier else 1)),
		Speed = Config.Combat.EnemySpeed + math.min(Config.Combat.MaxSpeedBonus, wave * Config.Combat.SpeedPerWave),
		CoreDamage = Config.Combat.CoreDamage * (if heavy then Config.Combat.HeavyDamageMultiplier else 1),
	}
end

return table.freeze(CombatRules)
