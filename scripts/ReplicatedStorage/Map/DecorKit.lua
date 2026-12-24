local DecorKit = {}

local ROOT3 = math.sqrt(3)
local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)

function DecorKit.spec(list, className, size, cframe, color, material, transparency)
	table.insert(list, {
		className = className,
		size = size,
		cframe = cframe,
		color = color,
		material = material or Enum.Material.SmoothPlastic,
		transparency = transparency or 0,
	})
end

function DecorKit.block(list, size, cframe, color, material, transparency)
	DecorKit.spec(list, "Part", size, cframe, color, material, transparency)
end

function DecorKit.triangle(list, a, b, c, color, thickness, material, transparency)
	local ab, ac, bc = b - a, c - a, c - b
	if ab:Cross(ac).Magnitude < 0.001 then
		return
	end
	local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abd > acd and abd > bcd then
		c, a = a, c
	elseif acd > bcd and acd > abd then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	local right = ac:Cross(ab).Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local height = math.abs(ab:Dot(up))
	thickness = thickness or 0.1
	DecorKit.spec(list, "WedgePart", Vector3.new(thickness, height, math.abs(ab:Dot(back))), CFrame.fromMatrix((a + b) / 2, right, up, back), color, material, transparency)
	DecorKit.spec(list, "WedgePart", Vector3.new(thickness, height, math.abs(ac:Dot(back))), CFrame.fromMatrix((a + c) / 2, -right, up, -back), color, material, transparency)
end

function DecorKit.quad(list, a, b, c, d, color, thickness, material)
	DecorKit.triangle(list, a, b, c, color, thickness, material)
	DecorKit.triangle(list, a, c, d, color:Lerp(BLACK, 0.05), thickness, material)
end

function DecorKit.hexagon(list, radius, color, material)
	for _, turn in { 0, math.pi / 3, -math.pi / 3 } do
		DecorKit.block(list, Vector3.new(radius, radius * ROOT3, 0.08), CFrame.Angles(0, 0, turn), color, material)
	end
end

function DecorKit.cone(list, center, radius, height, sides, color, thickness, material)
	local top = center + Vector3.new(0, height, 0)
	for k = 0, sides - 1 do
		local a = k / sides * math.pi * 2
		local b = (k + 1) / sides * math.pi * 2
		local shade = if k % 2 == 0 then color:Lerp(WHITE, 0.1) else color:Lerp(BLACK, 0.08)
		DecorKit.triangle(list, center + Vector3.new(math.cos(a), 0, math.sin(a)) * radius, center + Vector3.new(math.cos(b), 0, math.sin(b)) * radius, top, shade, thickness, material)
	end
end

local PHI = (1 + math.sqrt(5)) / 2
local POINTS = {}
for _, point in { { -1, PHI, 0 }, { 1, PHI, 0 }, { -1, -PHI, 0 }, { 1, -PHI, 0 }, { 0, -1, PHI }, { 0, 1, PHI }, { 0, -1, -PHI }, { 0, 1, -PHI }, { PHI, 0, -1 }, { PHI, 0, 1 }, { -PHI, 0, -1 }, { -PHI, 0, 1 } } do
	table.insert(POINTS, Vector3.new(point[1], point[2], point[3]).Unit)
end
local FACES = {
	{ 1, 12, 6 }, { 1, 6, 2 }, { 1, 2, 8 }, { 1, 8, 11 }, { 1, 11, 12 },
	{ 2, 6, 10 }, { 6, 12, 5 }, { 12, 11, 3 }, { 11, 8, 7 }, { 8, 2, 9 },
	{ 4, 10, 5 }, { 4, 5, 3 }, { 4, 3, 7 }, { 4, 7, 9 }, { 4, 9, 10 },
	{ 5, 10, 6 }, { 3, 5, 12 }, { 7, 3, 11 }, { 9, 7, 8 }, { 10, 9, 2 },
}

function DecorKit.gem(list, center, radius, color, material, squash)
	local function at(index)
		local p = POINTS[index] * radius
		return center + Vector3.new(p.X, p.Y * (squash or 1), p.Z)
	end
	for index, face in FACES do
		local shade = if index % 3 == 0 then color:Lerp(WHITE, 0.14) elseif index % 3 == 1 then color:Lerp(BLACK, 0.1) else color
		DecorKit.triangle(list, at(face[1]), at(face[2]), at(face[3]), shade, 0.06, material)
	end
end

function DecorKit.cage(list, radius, width, color)
	local done = {}
	for _, face in FACES do
		for k = 1, 3 do
			local a, b = face[k], face[k % 3 + 1]
			local key = math.min(a, b) * 20 + math.max(a, b)
			if not done[key] then
				done[key] = true
				local from, to = POINTS[a] * radius, POINTS[b] * radius
				DecorKit.block(list, Vector3.new(width, width, (to - from).Magnitude * 1.15), CFrame.lookAt((from + to) / 2, to), if key % 2 == 0 then color else color:Lerp(BLACK, 0.18))
			end
		end
	end
end

function DecorKit.prop(list, parent)
	local prop = { specs = list, parts = table.create(#list), frames = table.create(#list), scale = nil }
	for index, spec in list do
		local part = Instance.new(spec.className)
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		part.Color = spec.color
		part.Material = spec.material
		part.Transparency = spec.transparency
		part.Size = Vector3.zero
		part.CFrame = CFrame.new(0, -500, 0)
		part.Parent = parent
		prop.parts[index] = part
	end
	return prop
end

function DecorKit.place(prop, root, scale)
	scale = scale or 1
	local resize = prop.scale ~= scale
	prop.scale = scale
	for index, spec in prop.specs do
		local cframe = spec.cframe
		prop.frames[index] = root * (cframe.Rotation + cframe.Position * scale)
		if resize then
			prop.parts[index].Size = spec.size * scale
		end
	end
	workspace:BulkMoveTo(prop.parts, prop.frames, Enum.BulkMoveMode.FireCFrameChanged)
end

function DecorKit.tint(prop, color)
	for _, part in prop.parts do
		part.Color = color
	end
end

function DecorKit.fade(prop, transparency)
	for index, part in prop.parts do
		local base = prop.specs[index].transparency
		part.Transparency = base + (1 - base) * transparency
	end
end

function DecorKit.destroy(prop)
	for _, part in prop.parts do
		part:Destroy()
	end
end

return DecorKit
