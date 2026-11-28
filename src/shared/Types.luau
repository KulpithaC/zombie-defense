--!strict

export type TowerKind = "MachineGun" | "Bomb" | "Ice"
export type TowerData = {
	Kind: TowerKind,
	Level: number,
	Slot: number,
}

-- Tower keys are persistent IDs; a slot is a local grid index, never a plot ID.
export type PlayerData = {
	SchemaVersion: number,
	Coins: number,
	HighestClearedWave: number,
	ResumeWave: number,
	Towers: { [string]: TowerData },
	Upgrades: {
		BaseHealthLevel: number,
		WeaponLevel: number,
	},
}

export type WaveState = "Spawning" | "Fighting" | "Recovery" | "Stopped"
export type BaseSession = {
	OwnerUserId: number,
	PlotId: string?,
	CurrentWave: number,
	State: WaveState,
	Health: number,
	MaxHealth: number,
}

return table.freeze({})
