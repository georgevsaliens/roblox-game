--!strict
local Format = require("../src/shared/logic/Format")

return {
	["clock rounds up and pads seconds"] = function()
		assert(Format.clock(65) == "1:05", Format.clock(65))
		assert(Format.clock(7.2) == "0:08", Format.clock(7.2))
		assert(Format.clock(0) == "0:00")
		assert(Format.clock(-3) == "0:00")
		assert(Format.clock(0 / 0) == "0:00")
	end,
	["thousands adds separators"] = function()
		assert(Format.thousands(0) == "0")
		assert(Format.thousands(999) == "999")
		assert(Format.thousands(1250) == "1,250", Format.thousands(1250))
		assert(Format.thousands(1234567) == "1,234,567")
		assert(Format.thousands(100000) == "100,000")
		assert(Format.thousands(-1250.7) == "-1,250")
		assert(Format.thousands(math.huge) == "0")
	end,
	["multiplier keeps the given decimals"] = function()
		assert(Format.multiplier(2, 1) == "x2.0")
		assert(Format.multiplier(1.24, 2) == "x1.24")
	end,
	["percent and per second"] = function()
		assert(Format.percent(0.32) == "32%")
		assert(Format.percent(0.1) == "10%")
		assert(Format.perSecond(0.45) == "2.2")
		assert(Format.perSecond(0) == "0")
	end,
	["splitBanner splits on the first bar and trims"] = function()
		local title, subtitle = Format.splitBanner("WAVE 3 | The Black Banner attacks")
		assert(title == "WAVE 3")
		assert(subtitle == "The Black Banner attacks")
		local only, none = Format.splitBanner("VICTORY")
		assert(only == "VICTORY" and none == nil)
		local t2, s2 = Format.splitBanner("BOSS|")
		assert(t2 == "BOSS" and s2 == nil)
	end,
}
