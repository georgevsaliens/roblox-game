--!strict
-- Collision group names. CollisionService registers them (it is the first
-- service to Init) and sets which groups collide:
-- - Defenders (players and hired troops) pass through EnemyBarrier parts.
-- - Enemies collide with EnemyBarrier parts, but not with each other, so a
--   crowd at the gate does not jam.
-- - Debris (broken gate planks, dead bodies) collides with nothing but the world.

local CollisionGroups = {
	DEFENDERS = "Defenders",
	ENEMIES = "Enemies",
	ENEMY_BARRIER = "EnemyBarrier", -- e.g. the invisible part in the sally port
	DEBRIS = "Debris",
}

return CollisionGroups
