--!strict
local CollisionGroups = {
	Characters = "ZombieDefenseCharacters",
	Enemies = "ZombieDefenseEnemies",
	Towers = "ZombieDefenseTowers",
}

function CollisionGroups.configure()
	for _, group in { CollisionGroups.Characters, CollisionGroups.Enemies, CollisionGroups.Towers } do
		if not workspace:IsCollisionGroupRegistered(group) then
			workspace:RegisterCollisionGroup(group)
		end
	end
	workspace:CollisionGroupSetCollidable(CollisionGroups.Characters, CollisionGroups.Characters, false)
	workspace:CollisionGroupSetCollidable(CollisionGroups.Characters, CollisionGroups.Enemies, false)
	workspace:CollisionGroupSetCollidable(CollisionGroups.Characters, CollisionGroups.Towers, false)
	workspace:CollisionGroupSetCollidable(CollisionGroups.Enemies, CollisionGroups.Towers, false)
end

return table.freeze(CollisionGroups)
