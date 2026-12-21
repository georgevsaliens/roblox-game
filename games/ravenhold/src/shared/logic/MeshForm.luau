--!strict
-- Indexed, coloured triangle surfaces in the rig's rest pose, in studs.
-- Each row is a cross-section from the front around the wearer's right.
-- Adjacent rows share vertices (smooth normals). Start a new surface for
-- hard edges such as the lip of a steel plate or a leather sole.
local Form = {}
export type Point = { number }
export type Vertex = { p: Point, color: number, bone: string, other: string?, blend: number }
export type Surface = { vertices: { Vertex }, faces: { { number } } }
export type Mesh = { [string]: Surface }
export type Section = { number }
export type Warp = (number, number, number, number, number) -> (number, number, number, number)
export type Weight = (number, number, number) -> (string, string?, number)
export type Binding = string | Weight

function Form.tint(color: number, scale: number): number
	local function channel(n: number): number
		return math.clamp(math.round((math.floor(color / n) % 256) * scale), 0, 255)
	end
	return channel(65536) * 65536 + channel(256) * 256 + channel(1)
end

function Form.surface(mesh: Mesh, material: string): Surface
	if not mesh[material] then
		mesh[material] = { vertices = {}, faces = {} }
	end
	return mesh[material]
end

local function vertex(s: Surface, binding: Binding, x: number, y: number, z: number, color: number): number
	local bone: string
	local other: string? = nil
	local blend = 0
	if type(binding) == "string" then
		bone = binding
	else
		bone, other, blend = binding(x, y, z)
	end
	table.insert(s.vertices, { p = { x, y, z }, color = color, bone = bone, other = other, blend = blend })
	return #s.vertices
end

-- Samples across a closed ring or an open swathe of cloth. The generator
-- owns the silhouettes and can vary colour as well as position at each sample.
function Form.grid(
	s: Surface,
	bind: Binding,
	count: number,
	rows: number,
	closed: boolean,
	sample: (number, number) -> (number, number, number, number)
)
	local stride = if closed then count else count + 1
	local base = #s.vertices
	for i = 1, rows do
		for j = 0, stride - 1 do
			vertex(s, bind, sample(j / count, i))
		end
		if i > 1 then
			for j = 0, count - 1 do
				local a = base + (i - 2) * stride + j + 1
				local b = base + (i - 2) * stride + (j + 1) % stride + 1
				table.insert(s.faces, { a, a + stride, b })
				table.insert(s.faces, { b, a + stride, b + stride })
			end
		end
	end
end

-- Sections are {height, half width, half depth, forward/back offset,
-- light multiplier, lateral offset}. A warp can sculpt the ring further.
function Form.loft(s: Surface, bind: Binding, dye: number, sides: number, sections: { Section }, warp: Warp?)
	local base = #s.vertices
	Form.grid(s, bind, sides, #sections, true, function(u, i)
		local a = u * math.pi * 2
		local row = sections[i]
		local x = (row[6] or 0) + row[2] * math.sin(a)
		local z = (row[4] or 0) - row[3] * math.cos(a)
		local y, light = row[1], row[5] or 1
		if warp then
			local k
			x, y, z, k = warp(x, y, z, a, i)
			light *= k
		end
		return x, y, z, Form.tint(dye, light)
	end)
	for _, top in { false, true } do
		local offset = base + (if top then #sections - 1 else 0) * sides
		local x, y, z = 0, 0, 0
		for j = 1, sides do
			local p = s.vertices[offset + j].p
			x += p[1]
			y += p[2]
			z += p[3]
		end
		local center = vertex(s, bind, x / sides, y / sides, z / sides, s.vertices[offset + 1].color)
		for j = 1, sides do
			local a, b = offset + j, offset + j % sides + 1
			table.insert(s.faces, if top then { center, b, a } else { center, a, b })
		end
	end
end

function Form.oval(
	s: Surface,
	bind: Binding,
	dye: number,
	x: number,
	y: number,
	z: number,
	rx: number,
	ry: number,
	rz: number,
	sides: number?
)
	local n = sides or 10
	local rings: { Section } = {}
	local steps = math.ceil(n / 2)
	for i = 0, steps - 1 do
		local a = math.pi * ((i + 0.5) / steps - 0.5)
		table.insert(
			rings,
			{ y + ry * math.sin(a), rx * math.cos(a), rz * math.cos(a), z, 0.92 + 0.08 * math.sin(a), x }
		)
	end
	Form.loft(s, bind, dye, n, rings)
end

-- A tapered round length between arbitrary points. The tangent frame
-- keeps the winding consistent even for a nearly vertical seam.
function Form.cord(s: Surface, bind: Binding, dye: number, a: Point, b: Point, r: number, tip: number?, sides: number?)
	local dx, dy, dz = b[1] - a[1], b[2] - a[2], b[3] - a[3]
	local len = math.sqrt(dx * dx + dy * dy + dz * dz)
	dx, dy, dz = dx / len, dy / len, dz / len
	local ux, uy, uz = dy, -dx, 0
	if math.abs(dz) > 0.98 then
		ux, uy, uz = 0, dz, -dy
	end
	local scale = math.sqrt(ux * ux + uy * uy + uz * uz)
	ux, uy, uz = ux / scale, uy / scale, uz / scale
	local vx, vy, vz = dy * uz - dz * uy, dz * ux - dx * uz, dx * uy - dy * ux
	Form.grid(s, bind, sides or 7, 2, true, function(t, i)
		local p = if i == 1 then a else b
		local radius = if i == 1 then r else (tip or r)
		local u, v = math.sin(2 * math.pi * t) * radius, math.cos(2 * math.pi * t) * radius
		return p[1] + u * ux + v * vx, p[2] + u * uy + v * vy, p[3] + u * uz + v * vz, dye
	end)
end

return Form
