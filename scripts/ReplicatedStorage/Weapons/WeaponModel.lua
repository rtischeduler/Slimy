local rgb = Color3.fromRGB
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local GRIP = rgb(108, 70, 48)
local WRAP = rgb(62, 46, 62)

local WeaponModel = {}

local function wedge(model, size, cframe, color, material)
	local part = Instance.new("WedgePart")
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Massless = true
	part.Parent = model
end

-- Any triangle can be built from two wedges.
local function triangle(model, a, b, c, thickness, color, material)
	local ab, ac, bc = b - a, c - a, c - b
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
	wedge(model, Vector3.new(thickness, height, math.abs(ab:Dot(back))), CFrame.fromMatrix((a + b) / 2, right, up, back), color, material)
	wedge(model, Vector3.new(thickness, height, math.abs(ac:Dot(back))), CFrame.fromMatrix((a + c) / 2, -right, up, -back), color, material)
end

-- Outlines are convex, flat {x, y} points. The handle runs along +Y.
local function shape(model, points, color, thickness, material)
	local function at(p)
		return Vector3.new(p[1], p[2], 0)
	end
	for i = 2, #points - 1 do
		local shade = if i % 2 == 0 then color:Lerp(WHITE, 0.12) else color:Lerp(BLACK, 0.1)
		triangle(model, at(points[1]), at(points[i]), at(points[i + 1]), thickness, shade, material or Enum.Material.SmoothPlastic)
	end
end

local function rect(model, x1, y1, x2, y2, color, thickness, material)
	shape(model, { { x1, y1 }, { x2, y1 }, { x2, y2 }, { x1, y2 } }, color, thickness, material)
end

local function blade(model, width, base, top, color, edge)
	shape(model, { { -width, base }, { 0, base }, { 0, top }, { -width, top - width * 2 } }, color:Lerp(WHITE, 0.18), 0.16)
	shape(model, { { 0, base }, { width, base }, { width, top - width * 2 }, { 0, top } }, color:Lerp(BLACK, 0.14), 0.16)
	if edge then
		rect(model, -0.05, base + 0.2, 0.05, top - width * 2.5, edge, 0.2, Enum.Material.Neon)
	end
end

local builders = {}

function builders.Sword(m, color, edge)
	rect(m, -0.14, -0.6, 0.14, 0.45, GRIP, 0.28)
	shape(m, { { 0, -0.95 }, { 0.25, -0.7 }, { 0, -0.45 }, { -0.25, -0.7 } }, color, 0.36)
	shape(m, { { -0.85, 0.65 }, { -0.6, 0.35 }, { 0.6, 0.35 }, { 0.85, 0.65 } }, color:Lerp(BLACK, 0.3), 0.34)
	blade(m, 0.32, 0.65, 3.7, color, edge)
end

function builders.Dagger(m, color, edge)
	rect(m, -0.12, -0.55, 0.12, 0.35, WRAP, 0.25)
	rect(m, -0.45, 0.35, 0.45, 0.55, color:Lerp(BLACK, 0.3), 0.32)
	blade(m, 0.27, 0.55, 2, color, edge)
end

function builders.Katana(m, color, edge)
	rect(m, -0.12, -1, 0.12, 0.45, WRAP, 0.26)
	rect(m, -0.3, 0.45, 0.3, 0.6, rgb(255, 198, 48), 0.45)
	shape(m, { { -0.18, 0.6 }, { 0.18, 0.6 }, { 0.26, 2.2 }, { -0.1, 2.2 } }, color, 0.13)
	shape(m, { { -0.1, 2.2 }, { 0.26, 2.2 }, { 0.55, 3.4 }, { 0.22, 3.4 } }, color:Lerp(WHITE, 0.1), 0.13)
	shape(m, { { 0.22, 3.4 }, { 0.55, 3.4 }, { 0.9, 4.15 } }, color, 0.13)
	if edge then
		rect(m, -0.06, 0.7, 0.04, 2.1, edge, 0.17, Enum.Material.Neon)
	end
end

function builders.Spear(m, color, edge)
	rect(m, -0.11, -2.3, 0.11, 2.6, GRIP, 0.22)
	rect(m, -0.2, 2.45, 0.2, 2.75, rgb(220, 66, 76), 0.34)
	shape(m, { { 0, 2.7 }, { -0.45, 3.3 }, { 0, 4.4 } }, color:Lerp(WHITE, 0.18), 0.18)
	shape(m, { { 0, 2.7 }, { 0, 4.4 }, { 0.45, 3.3 } }, color:Lerp(BLACK, 0.14), 0.18)
	if edge then
		rect(m, -0.05, 2.9, 0.05, 3.9, edge, 0.22, Enum.Material.Neon)
	end
end

function builders.Halberd(m, color, edge)
	rect(m, -0.12, -2.3, 0.12, 2.9, GRIP, 0.24)
	shape(m, { { 0.1, 1.9 }, { 1.05, 1.5 }, { 1.25, 2.4 }, { 1.05, 3.2 }, { 0.1, 2.8 } }, color, 0.16)
	shape(m, { { -0.1, 2.1 }, { -0.9, 2.55 }, { -0.1, 2.6 } }, color, 0.16)
	shape(m, { { -0.24, 2.9 }, { 0.24, 2.9 }, { 0, 4.1 } }, color, 0.18)
	if edge then
		rect(m, 0.55, 2.2, 0.75, 2.5, edge, 0.2, Enum.Material.Neon)
	end
end

function builders.Axe(m, color, edge)
	rect(m, -0.13, -1.1, 0.13, 2.9, GRIP, 0.26)
	for _, side in { -1, 1 } do
		shape(m, { { side * 0.1, 1.8 }, { side * 1.1, 1.2 }, { side * 1.35, 2.2 }, { side * 1.1, 3.2 }, { side * 0.1, 2.6 } }, color, 0.2)
		if edge then
			rect(m, side * 0.55, 2.05, side * 0.8, 2.35, edge, 0.24, Enum.Material.Neon)
		end
	end
	rect(m, -0.22, 1.7, 0.22, 2.7, color:Lerp(BLACK, 0.35), 0.4)
end

function builders.Mace(m, color, edge)
	rect(m, -0.13, -0.9, 0.13, 1.7, GRIP, 0.26)
	local points = {}
	for i = 0, 15 do
		local radius = if i % 2 == 0 then 1 else 0.6
		local angle = i / 16 * math.pi * 2
		points[i + 1] = { math.cos(angle) * radius, 2.3 + math.sin(angle) * radius }
	end
	for i = 1, 16 do
		shape(m, { { 0, 2.3 }, points[i], points[i % 16 + 1] }, color, 0.45)
	end
	rect(m, -0.25, 2.05, 0.25, 2.55, edge or color:Lerp(BLACK, 0.3), 0.65, if edge then Enum.Material.Neon else nil)
end

function builders.Hammer(m, color, edge)
	rect(m, -0.14, -1.2, 0.14, 2.2, GRIP, 0.28)
	shape(m, { { -1.1, 2 }, { 1.1, 2 }, { 1.3, 2.25 }, { 1.3, 3.05 }, { 1.1, 3.3 }, { -1.1, 3.3 }, { -1.3, 3.05 }, { -1.3, 2.25 } }, color, 0.95)
	rect(m, -0.3, 1.95, 0.3, 3.35, edge or color:Lerp(BLACK, 0.35), 1.05, if edge then Enum.Material.Neon else nil)
end

function builders.Scythe(m, color, edge)
	rect(m, -0.12, -2, 0.12, 3.2, GRIP, 0.24)
	rect(m, 0.1, 0, 0.55, 0.22, GRIP, 0.22)
	shape(m, { { 0.1, 3.3 }, { -0.9, 3.45 }, { -0.8, 2.75 }, { 0.1, 2.75 } }, color, 0.15)
	shape(m, { { -0.9, 3.45 }, { -1.8, 2.9 }, { -1.45, 2.55 }, { -0.8, 2.75 } }, color:Lerp(BLACK, 0.1), 0.15)
	shape(m, { { -1.8, 2.9 }, { -2.2, 1.7 }, { -1.45, 2.55 } }, color, 0.15)
	if edge then
		rect(m, -0.8, 2.95, 0, 3.08, edge, 0.19, Enum.Material.Neon)
	end
end

-- The two ends of each trail, as {x, y} on the weapon.
local TRAILS = {
	Sword = { { 0, 0.9 }, { 0, 3.7 } },
	Dagger = { { 0, 0.6 }, { 0, 2 } },
	Katana = { { 0, 0.8 }, { 0.9, 4.1 } },
	Spear = { { -0.55, 3.4 }, { 0.55, 3.4 } }, -- across the head, so a thrust shows
	Halberd = { { 0, 1.6 }, { 0, 4.1 } },
	Axe = { { 0, 1.2 }, { 0, 3.2 } },
	Mace = { { 0, 1.3 }, { 0, 3.3 } },
	Hammer = { { 0, 1.9 }, { 0, 3.4 } },
	Scythe = { { 0, 3.3 }, { -2.2, 1.7 } },
}

-- Returns a model whose PrimaryPart is the grip, at the origin.
function WeaponModel.build(weapon)
	local model = Instance.new("Model")
	model.Name = "Weapon"
	builders[weapon.kind.id](model, weapon.material.color, weapon.material.glow)
	local grip = Instance.new("Part")
	grip.Size = Vector3.new(0.2, 0.2, 0.2)
	grip.Transparency = 1
	grip.CanCollide = false
	grip.CanTouch = false
	grip.CanQuery = false
	grip.Massless = true
	grip.Parent = model
	model.PrimaryPart = grip
	local ends = {}
	for index, point in TRAILS[weapon.kind.id] do
		local attachment = Instance.new("Attachment")
		attachment.Position = Vector3.new(point[1], point[2], 0)
		attachment.Parent = grip
		ends[index] = attachment
	end
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = ends[1], ends[2]
	trail.Color = ColorSequence.new(weapon.material.glow or weapon.material.color:Lerp(WHITE, 0.6))
	trail.Transparency = NumberSequence.new(0.2, 1)
	trail.Lifetime = 0.18
	trail.MinLength = 0.02
	trail.LightEmission = if weapon.material.glow then 1 else 0.4
	trail.Enabled = false
	trail.Parent = grip
	for _, part in model:GetChildren() do
		if part ~= grip then
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = grip
			weld.Part1 = part
			weld.Parent = part
		end
	end
	return model
end

return WeaponModel
