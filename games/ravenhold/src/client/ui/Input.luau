--!strict
-- The player's main input device, for wording instructions ("Click" / "Tap" /
-- "Press R2"). Wraps UserInputService.PreferredInput; see logic/InputWords.

local UserInputService = game:GetService("UserInputService")

local Input = {}

-- The PreferredInput name: "KeyboardAndMouse", "Touch", "Gamepad" or another.
function Input.kind(): string
	return UserInputService.PreferredInput.Name
end

function Input.isTouch(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch
end

-- Calls `callback` whenever the player switches device.
function Input.onChanged(callback: () -> ()): RBXScriptConnection
	return UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(callback)
end

return Input
