--!strict
-- The words an instruction uses for the player's device. `kind` is the Name of
-- UserInputService.PreferredInput ("KeyboardAndMouse", "Touch", "Gamepad");
-- anything else gets the keyboard wording. Pure: no game, no Instances.

local InputWords = {}

-- How to attack, capitalised to start a sentence: "Click", "Tap", "Press R2".
function InputWords.attack(kind: string): string
	if kind == "Touch" then
		return "Tap"
	elseif kind == "Gamepad" then
		return "Press R2"
	end
	return "Click"
end

-- How to use a prompt, mid-sentence: "press E", "tap the button", "press X".
function InputWords.interact(kind: string): string
	if kind == "Touch" then
		return "tap the button"
	elseif kind == "Gamepad" then
		return "press X"
	end
	return "press E"
end

-- The hint on the SHOP button: "B", "Y" or "" on touch.
function InputWords.shopKey(kind: string): string
	if kind == "Touch" then
		return ""
	elseif kind == "Gamepad" then
		return "Y"
	end
	return "B"
end

return InputWords
