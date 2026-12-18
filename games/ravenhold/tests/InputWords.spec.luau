--!strict
local InputWords = require("../src/shared/logic/InputWords")

return {
	["input words follow the device"] = function()
		assert(InputWords.attack("KeyboardAndMouse") == "Click")
		assert(InputWords.attack("Touch") == "Tap")
		assert(InputWords.attack("Gamepad") == "Press R2")
		assert(InputWords.attack("MicroGamepad") == "Click")
		assert(InputWords.interact("Touch") == "tap the button")
		assert(InputWords.interact("Gamepad") == "press X")
		assert(InputWords.shopKey("KeyboardAndMouse") == "B")
		assert(InputWords.shopKey("Touch") == "")
	end,
}
