--!strict

-- Balance values are provisional until the relevant phase is reviewed.
return table.freeze({
	FoundationRevision = "phase-1-v1",
	Waves = table.freeze({
		InitialWave = 0,
		BlockSize = 10,
		RecoverySeconds = 3,
		IntermissionSeconds = 2,
	}),
	Base = table.freeze({
		MaxHealth = 100,
		LossCondition = "CoreHealthDepleted",
	}),
	Placement = table.freeze({
		Rows = 3,
		Columns = 4,
		SlotSize = 8,
		SlotSpacing = 10,
		CenterX = 14,
		CenterZ = 0,
	}),
	Plots = table.freeze({
		Count = 4,
		Columns = 2,
		Width = 72,
		Depth = 104,
		SpacingX = 96,
		SpacingZ = 132,
		GroundTop = 2,
		LaneX = -20,
		LaneWidth = 10,
		LaneStartZ = -38,
		LaneEndZ = 24,
		WaypointCount = 5,
		CoreZ = 32,
		SpawnX = 14,
		SpawnZ = 36,
	}),
	Camera = table.freeze({
		FieldOfView = 55,
		FitMargin = 1.1,
		Direction = Vector3.new(0, 1.4, 1.2).Unit,
	}),
	Palette = table.freeze({
		Ground = Color3.fromRGB(47, 57, 69),
		Lane = Color3.fromRGB(27, 33, 42),
		Slot = Color3.fromRGB(70, 88, 106),
		Accent = Color3.fromRGB(87, 223, 198),
		Danger = Color3.fromRGB(246, 149, 95),
		Core = Color3.fromRGB(220, 226, 231),
		Text = Color3.fromRGB(245, 248, 251),
	}),
	Progression = table.freeze({
		StartingCoins = 0,
		MaxTowerLevel = 5,
		StartingWeaponLevel = 1,
	}),
})
