--!strict
-- The blaster's numbers, shared by the client (fire loop, aim ray) and the server
-- (shot cooldown and range checks).

local Blaster = {}

-- Seconds between shots while the fire button is held.
Blaster.FIRE_INTERVAL = 0.16
-- Furthest a shot reaches, in studs.
Blaster.RANGE = 500

return Blaster
