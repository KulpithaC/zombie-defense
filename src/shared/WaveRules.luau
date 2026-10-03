--!strict

local Config = require(script.Parent.GameConfig)
local BLOCK_SIZE = Config.Waves.BlockSize
-- Reserve room for advancing to the next exactly representable integer.
local MAX_WAVE = 9007199254740990

local WaveRules = {}

local function validate(wave: number)
	assert(
		type(wave) == "number" and wave >= 0 and wave <= MAX_WAVE and wave % 1 == 0,
		"wave must be a non-negative safe integer"
	)
end

function WaveRules.restartWave(failedWave: number): number
	validate(failedWave)
	if failedWave == 0 then
		return 0
	end
	return BLOCK_SIZE * math.floor((failedWave - 1) / BLOCK_SIZE)
end

function WaveRules.nextWave(completedWave: number): number
	validate(completedWave)
	assert(completedWave < MAX_WAVE, "wave limit reached")
	return completedWave + 1
end

function WaveRules.isBossWave(wave: number): boolean
	validate(wave)
	return wave > 0 and wave % BLOCK_SIZE == 0
end

return table.freeze(WaveRules)
