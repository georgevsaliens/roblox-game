--!strict
-- Sound effect asset ids, in one place so they are easy to swap.
-- Free Creator Store audio, chosen by name only: listen in Studio and replace any
-- that sound wrong.

local Sounds: { [string]: string } = {
	FIRE = "rbxassetid://83586601168148", -- "Lazer Shot"
	HIT = "rbxassetid://79138466370636", -- "ding"
	COUNTDOWN = "rbxassetid://7743999789", -- "countdown-beep"
	ROUND_END = "rbxassetid://1840076509", -- APM Music "Through the Roof (sting)"
	LAUNCH = "rbxasset://sounds/action_jump.mp3", -- built into Roblox
}

return Sounds
