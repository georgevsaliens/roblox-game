--!strict
-- How much a blow hurts, and whether a swing reaches a target.
--
-- Armour is a fraction (0 to 1) of damage blocked. Armour pierce removes that
-- fraction of the armour first, so a war hammer (pierce 0.9) against a black
-- knight (armour 0.45) leaves only 0.045 armour.

local Balance = require("../config/Balance")

local Combat = {}

-- Damage after the attacker's level bonus, the target's armour and a crit.
-- `roll` is a number in [0, 1) (math.random() in the game, fixed in tests);
-- `extraCrit` is added to everyone's critical chance.
function Combat.damage(
	base: number,
	level: number,
	armor: number,
	pierce: number,
	roll: number,
	extraCrit: number?
): (number, boolean)
	local levelBonus = 1 + Balance.LEVEL_DAMAGE_BONUS * math.max(0, level - 1)
	local effectiveArmor = math.clamp(armor, 0, 0.95) * (1 - math.clamp(pierce, 0, 1))
	local crit = roll < Balance.CRIT_CHANCE + (extraCrit or 0)
	local amount = base * levelBonus * (1 - effectiveArmor)
	if crit then
		amount *= Balance.CRIT_MULTIPLIER
	end
	return math.max(1, math.floor(amount + 0.5)), crit
end

-- Damage an invader deals to something with `reduction` armour (no level, no
-- crit). Negative armour, from a reckless boon, makes the blow hurt more.
function Combat.mitigate(base: number, reduction: number): number
	return math.max(1, math.floor(base * (1 - math.clamp(reduction, -1, 0.95)) + 0.5))
end

-- Whether a target at (tx, tz) is within `reach` studs of (x, z) and within
-- `arc` degrees (total width) of the facing direction (lx, lz), on the ground plane.
-- `radius` widens the reach for big targets (half the target's width).
function Combat.inArc(
	x: number,
	z: number,
	lx: number,
	lz: number,
	tx: number,
	tz: number,
	reach: number,
	arc: number,
	radius: number
): boolean
	local dx, dz = tx - x, tz - z
	local distance = math.sqrt(dx * dx + dz * dz)
	if distance > reach + radius then
		return false
	end
	if distance < 1e-6 then
		return true
	end
	local lookLength = math.sqrt(lx * lx + lz * lz)
	if lookLength < 1e-6 then
		return true
	end
	local cosAngle = (dx * lx + dz * lz) / (distance * lookLength)
	-- Something touching you counts even if it is slightly behind your shoulder.
	if distance <= radius + 2 then
		return cosAngle > -0.3
	end
	return cosAngle >= math.cos(math.rad(arc / 2))
end

-- The chance (0 to 1) that a ranged shot lands. `accuracy` is the chance at
-- point-blank range; it falls in a straight line to half of that at `range`
-- studs, and stays there beyond. Roll math.random() below it to hit.
function Combat.hitChance(accuracy: number, distance: number, range: number): number
	local far = if range > 0 then math.clamp(distance / range, 0, 1) else 1
	return math.clamp(accuracy, 0, 1) * (1 - 0.5 * far)
end

-- Keeps something to one use every `cooldown` seconds. A use may come `slack`
-- seconds early (requests bunch up on the network), but the next is still
-- counted from when it was due, so nobody gets more uses than the pace allows.
-- Returns whether this one is allowed, and the new time to keep.
function Combat.paced(readyAt: number, now: number, cooldown: number, slack: number): (boolean, number)
	if now < readyAt - slack then
		return false, readyAt
	end
	return true, math.max(now, readyAt) + cooldown
end

-- Knockback speed after the target's armour (heavier armour, less shove).
function Combat.knockback(base: number, armor: number): number
	return base * (1 - 0.6 * math.clamp(armor, 0, 1))
end

return Combat
