--!strict
-- One embroidery pattern for a hanging banner or a knight's tabard.
-- Each stitch is x, y, width and height in units of the design width,
-- then its angle in degrees and overlap order. The beak faces heraldic right.
local Heraldry = {}

function Heraldry.raven(stitch: (number, number, number, number, number, number) -> ())
	stitch(0, 0, 0.14, 0.43, 0, 0)
	stitch(-0.025, 0.22, 0.15, 0.13, 0, 1)
	stitch(-0.126, 0.222, 0.13, 0.052, 8, 2)
	for _, s in { -1, 1 } do
		stitch(s * 0.152, 0.077, 0.31, 0.135, s * 29, 3)
		for j = 0, 2 do
			stitch(s * (0.285 - j * 0.025), 0.197 - j * 0.084, 0.245 - j * 0.012, 0.057, s * (42 - 11 * j), j)
		end
		stitch(s * 0.047, -0.22, 0.079, 0.24, s * 15, 4)
	end
end

return Heraldry
