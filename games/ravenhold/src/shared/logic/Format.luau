--!strict
-- How numbers and texts are written on screen: clocks ("1:05"), money
-- ("1,250"), multipliers ("x2.0"), percents and banner text split on "|".
-- Pure: no game, no Instances.

local Format = {}

-- Seconds left as "m:ss", rounded up so "0:00" shows only at the very end.
function Format.clock(seconds: number): string
	if seconds ~= seconds or seconds < 0 then
		seconds = 0
	end
	local whole = math.ceil(seconds)
	return string.format("%d:%02d", whole // 60, whole % 60)
end

-- A whole number with thousands separators: 1250 -> "1,250".
function Format.thousands(n: number): string
	if n ~= n or n == math.huge or n == -math.huge then
		return "0"
	end
	local negative = n < 0
	local digits = tostring(math.floor(math.abs(n)))
	local out = digits:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if out:sub(1, 1) == "," then
		out = out:sub(2)
	end
	return if negative then "-" .. out else out
end

-- A multiplier with a fixed number of decimals: (2, 1) -> "x2.0".
function Format.multiplier(x: number, decimals: number): string
	return "x" .. string.format(`%.{decimals}f`, x)
end

-- A fraction (0 to 1) as a whole percent: 0.32 -> "32%".
function Format.percent(fraction: number): string
	return `{math.floor(fraction * 100 + 0.5)}%`
end

-- Attacks per second from a cooldown, one decimal: 0.45 -> "2.2".
function Format.perSecond(cooldown: number): string
	if cooldown <= 0 then
		return "0"
	end
	return string.format("%.1f", 1 / cooldown)
end

-- Splits "WAVE 3|The Black Banner attacks" into title and subtitle.
-- Without a "|" the subtitle is nil.
function Format.splitBanner(text: string): (string, string?)
	local bar = string.find(text, "|", 1, true)
	if not bar then
		return text, nil
	end
	local title = string.gsub(string.sub(text, 1, bar - 1), "^%s+", "")
	title = string.gsub(title, "%s+$", "")
	local subtitle = string.gsub(string.sub(text, bar + 1), "^%s+", "")
	subtitle = string.gsub(subtitle, "%s+$", "")
	return title, if subtitle == "" then nil else subtitle
end

return Format
