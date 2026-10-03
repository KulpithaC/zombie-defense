--!strict

-- Balance values are provisional until the relevant phase is reviewed.
return table.freeze({
	FoundationRevision = "phase-0-v1",
	Waves = table.freeze({
		InitialWave = 0,
		BlockSize = 10,
		RecoverySeconds = 3,
		IntermissionSeconds = 2,
	}),
	Base = table.freeze({
		MaxHealth = 100,
	}),
	Placement = table.freeze({
		Rows = 3,
		Columns = 4,
	}),
	Progression = table.freeze({
		StartingCoins = 0,
		MaxTowerLevel = 5,
		StartingWeaponLevel = 1,
	}),
})
