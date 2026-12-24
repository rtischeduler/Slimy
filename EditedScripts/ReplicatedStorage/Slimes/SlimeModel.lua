local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapGenerator = require(ReplicatedStorage:WaitForChild("Map"):WaitForChild("MapGenerator"))

local rgb = Color3.fromRGB
local UP = Vector3.new(0, 1, 0)
local DARK = rgb(28, 30, 44)
local WHITE = rgb(255, 255, 255)
local BLACK = rgb(0, 0, 0)

local function addBody(list, rng, color)
	local sides = 10
	local rings = { { 2.3, 0 }, { 2.75, 0.7 }, { 2.45, 1.9 }, { 1.65, 2.9 }, { 0.75, 3.4 } }
	local shades = { color:Lerp(BLACK, 0.2), color:Lerp(BLACK, 0.06), color, color:Lerp(WHITE, 0.14), color:Lerp(WHITE, 0.3) }
	local points = {}
	for r, ring in rings do
		points[r] = {}
		for k = 0, sides - 1 do
			local angle = (k + 0.5) / sides * math.pi * 2 - math.pi / 2 - math.pi / sides * 2
			local radius = ring[1] * (1 + rng:NextNumber(-0.025, 0.025))
			points[r][k] = Vector3.new(math.cos(angle) * radius, ring[2], math.sin(angle) * radius)
		end
	end

	local center = Vector3.new(0, 1.5, 0)
	local function face(a, b, c, shade)
		if (b - a):Cross(c - a):Dot((a + b + c) / 3 - center) < 0 then
			b, c = c, b
		end
		table.insert(list, { a, b, c, shade })
	end

	local top = Vector3.new(0, 3.55, 0)
	for k = 0, sides - 1 do
		local n = (k + 1) % sides
		for r = 1, #rings - 1 do
			face(points[r][k], points[r][n], points[r + 1][n], shades[r])
			face(points[r][k], points[r + 1][n], points[r + 1][k], shades[r])
		end
		face(points[#rings][k], points[#rings][n], top, shades[#rings])
		face(points[1][n], points[1][k], Vector3.zero, shades[1])
	end
end

local function addFace(list, rng)
	for _, side in { -1, 1 } do
		MapGenerator.blob(list, rng, Vector3.new(side * 0.85, 1.9, -2.2), 0.45, DARK, 0)
		MapGenerator.blob(list, rng, Vector3.new(side * 0.85 + 0.12, 2.08, -2.63), 0.14, WHITE, 0)
	end
	MapGenerator.blob(list, rng, Vector3.new(0, 1.2, -2.42), 0.24, DARK, 0)
end

local accessories = {}

function accessories.Sprout(list, rng, color)
	local top = Vector3.new(0, 4.4, 0)
	MapGenerator.prism(list, Vector3.new(0, 3.4, 0), top, 0.2, 0.14, 5, color, 0)
	for _, side in { -1, 1 } do
		local middle = top + Vector3.new(side * 0.7, 0.4, 0)
		MapGenerator.prism(list, top, middle, 0.1, 0.5, 4, color, 0)
		MapGenerator.prism(list, middle, middle + Vector3.new(side * 0.7, 0.2, 0), 0.5, 0, 4, color, 0)
	end
end

function accessories.Starfish(list, rng, color)
	local center = Vector3.new(0.7, 3.4, -0.2)
	for k = 0, 4 do
		local angle = k / 5 * math.pi * 2
		local out = Vector3.new(math.cos(angle) * 1.3, -0.15, math.sin(angle) * 1.3)
		MapGenerator.prism(list, center, center + out, 0.45, 0, 4, color, 0)
	end
	MapGenerator.blob(list, rng, center + UP * 0.1, 0.45, color:Lerp(WHITE, 0.25), 0.1)
end

function accessories.Mushroom(list, rng, color)
	MapGenerator.prism(list, Vector3.new(0, 3.2, 0), Vector3.new(0, 4, 0), 0.6, 0.45, 6, rgb(244, 232, 208), 0)
	MapGenerator.prism(list, Vector3.new(0, 3.8, 0), Vector3.new(0, 5.2, 0), 1.9, 0.3, 7, color, 0.3)
end

function accessories.Crystal(list, rng, color)
	for _, data in { { 0, 0, 2.1, 0.5 }, { -0.8, 0.2, 1.4, 0.36 }, { 0.7, 0.5, 1.2, 0.32 } } do
		local base = Vector3.new(data[1], 3, data[2])
		local tilt = Vector3.new(data[1] * 0.45, 1, data[2] * 0.3).Unit
		local middle = base + tilt * data[3] * 0.7
		MapGenerator.prism(list, base, middle, data[4] * 0.8, data[4], 5, color, 0)
		MapGenerator.prism(list, middle, base + tilt * data[3], data[4], 0, 5, color, 0)
	end
end

function accessories.Leaf(list, rng, color)
	local stem = Vector3.new(0, 4.1, 0)
	local middle = Vector3.new(1, 4.5, 0)
	MapGenerator.prism(list, Vector3.new(0, 3.4, 0), stem, 0.18, 0.12, 4, rgb(140, 90, 52), 0)
	MapGenerator.prism(list, stem, middle, 0.1, 0.8, 4, color, 0.8)
	MapGenerator.prism(list, middle, Vector3.new(2.2, 4.3, 0), 0.8, 0, 4, color, 0.8)
end

function accessories.Snowcap(list, rng, color)
	MapGenerator.prism(list, Vector3.new(0, 2.85, 0), Vector3.new(0, 3.9, 0), 1.9, 0.55, 8, color, 0.2)
	MapGenerator.blob(list, rng, Vector3.new(0, 4.15, 0), 0.6, color, 0.15)
end

function accessories.Cactus(list, rng, color)
	for k = 0, 6 do
		local angle = k / 7 * math.pi * 2 + 0.3
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local base = out * 1.8 + UP * 2.5
		MapGenerator.prism(list, base, base + out * 0.9 + UP * 0.6, 0.25, 0, 4, color, 0)
	end
	MapGenerator.prism(list, Vector3.new(0, 3.4, 0), Vector3.new(0, 4, 0), 0.35, 0.9, 6, rgb(255, 108, 140), 0)
	MapGenerator.blob(list, rng, Vector3.new(0, 4.1, 0), 0.35, rgb(255, 214, 60), 0.1)
end

function accessories.Bubbles(list, rng, color)
	MapGenerator.blob(list, rng, Vector3.new(-0.6, 3.5, 0.3), 0.75, color, 0.1)
	MapGenerator.blob(list, rng, Vector3.new(0.9, 3.1, -0.2), 0.5, color, 0.1)
	MapGenerator.blob(list, rng, Vector3.new(0.2, 4.4, 0), 0.32, color:Lerp(WHITE, 0.3), 0.1)
	MapGenerator.blob(list, rng, Vector3.new(-2.2, 1.6, 0.8), 0.5, color, 0.1)
end

function accessories.Blossom(list, rng, color)
	local center = Vector3.new(0.5, 3.6, -0.3)
	for k = 0, 4 do
		local angle = k / 5 * math.pi * 2
		local out = Vector3.new(math.cos(angle), 0.15, math.sin(angle))
		MapGenerator.prism(list, center, center + out * 0.8, 0.2, 0.6, 5, color, 0)
		MapGenerator.prism(list, center + out * 0.8, center + out * 1.35, 0.6, 0, 5, color, 0)
	end
	MapGenerator.blob(list, rng, center + UP * 0.25, 0.38, rgb(255, 214, 60), 0.1)
end

function accessories.Flame(list, rng, color)
	for _, data in { { 0, 2.3, 0.75 }, { -0.8, 1.4, 0.5 }, { 0.8, 1.6, 0.5 } } do
		local base = Vector3.new(data[1], 3.2, 0.2)
		local middle = base + Vector3.new(data[1] * 0.3, data[2] * 0.5, 0)
		MapGenerator.prism(list, base, middle, data[3] * 0.6, data[3], 6, color, 0)
		MapGenerator.prism(list, middle, base + Vector3.new(data[1] * 0.4, data[2], 0.3), data[3], 0, 6, color:Lerp(rgb(255, 232, 90), 0.5), 0)
	end
end

function accessories.Sprinkles(list, rng, color)
	local palette = { color, rgb(110, 190, 255), rgb(255, 206, 70), rgb(130, 222, 120) }
	for k = 0, 8 do
		local angle = k / 9 * math.pi * 2
		local radius = if k % 2 == 0 then 1.2 else 0.65
		local base = Vector3.new(math.cos(angle) * radius, 3.55 - radius * 0.35, math.sin(angle) * radius)
		local lean = Vector3.new(rng:NextNumber(-0.5, 0.5), 0.2, rng:NextNumber(-0.5, 0.5))
		MapGenerator.prism(list, base, base + lean, 0.16, 0.16, 4, palette[k % #palette + 1], 0)
	end
end

local function meshTemplate(triangles, colored)
	local low = Vector3.one * math.huge
	local high = -low
	for _, tri in triangles do
		low = low:Min(tri[1]):Min(tri[2]):Min(tri[3])
		high = high:Max(tri[1]):Max(tri[2]):Max(tri[3])
	end
	local center = (low + high) / 2

	local mesh = AssetService:CreateEditableMesh()
	assert(mesh, "EditableMesh memory budget exceeded")

	local colorIds = {}
	for _, tri in triangles do
		local a, b, c = tri[1] - center, tri[2] - center, tri[3] - center
		local cross = (b - a):Cross(c - a)
		if cross.Magnitude < 0.0001 then
			continue
		end
		local face = mesh:AddTriangle(mesh:AddVertex(a), mesh:AddVertex(b), mesh:AddVertex(c))
		local normalId = mesh:AddNormal(cross.Unit)
		mesh:SetFaceNormals(face, { normalId, normalId, normalId })
		if colored then
			local colorId = colorIds[tri[4]]
			if not colorId then
				colorId = mesh:AddColor(tri[4], 1)
				colorIds[tri[4]] = colorId
			end
			mesh:SetFaceColors(face, { colorId, colorId, colorId })
		end
	end

	local content = Content.fromObject(mesh)
	pcall(function()
		local result, stored = AssetService:CreateDataModelContentAsync(content)
		if result == Enum.CreateContentResult.Success then
			content = stored
			mesh:Destroy()
		end
	end)

	local part = AssetService:CreateMeshPartAsync(content, {
		CollisionFidelity = Enum.CollisionFidelity.Box,
	})
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
	part.Color = WHITE
	return part, center
end

local function surface(y)
	local rings = { { 2.3, 0 }, { 2.75, 0.7 }, { 2.45, 1.9 }, { 1.65, 2.9 } }
	for i = 1, #rings - 1 do
		local a, b = rings[i], rings[i + 1]
		if y <= b[2] then
			return a[1] + (b[1] - a[1]) * (y - a[2]) / (b[2] - a[2])
		end
	end
	return rings[#rings][1]
end

local function line(list, points)
	for i = 1, #points - 1 do
		local a, b = points[i], points[i + 1]
		MapGenerator.prism(list, Vector3.new(a[1], a[2], -surface(a[2]) - 0.1), Vector3.new(b[1], b[2], -surface(b[2]) - 0.1), 0.13, 0.13, 5, DARK, 0)
	end
end

local faces = {}

faces["> <"] = function(list)
	for _, side in { -1, 1 } do
		local x = side * 0.85
		line(list, { { x + side * 0.3, 2.25 }, { x - side * 0.3, 1.95 }, { x + side * 0.3, 1.65 } })
	end
	line(list, { { -0.25, 1.2 }, { 0.25, 1.2 } })
end

faces["^ ^"] = function(list)
	for _, x in { -0.85, 0.85 } do
		line(list, { { x - 0.35, 1.75 }, { x, 2.15 }, { x + 0.35, 1.75 } })
	end
	line(list, { { -0.25, 1.3 }, { 0, 1.1 }, { 0.25, 1.3 } })
end

faces[":3"] = function(list, rng)
	for _, x in { -0.85, 0.85 } do
		MapGenerator.blob(list, rng, Vector3.new(x, 1.95, -surface(1.95) + 0.05), 0.35, DARK, 0)
	end
	line(list, { { 0.45, 1.4 }, { 0.22, 1.1 }, { 0, 1.35 }, { -0.22, 1.1 }, { -0.45, 1.4 } })
end

local function brighten(color)
	local hue, saturation, value = color:ToHSV()
	return Color3.fromHSV(hue, saturation * 0.85, math.min(value * 1.25 + 0.1, 1))
end

local SlimeModel = {
	addBody = addBody,
	addFace = addFace,
	accessories = accessories,
	meshTemplate = meshTemplate,
}

local pets = {}

function SlimeModel.pet(kind, face, ghost)
	local key = kind.name .. face .. (if ghost then "ghost" else "")
	local cached = pets[key]
	if not cached then
		local rng = Random.new(7)
		local triangles = {}
		addBody(triangles, rng, brighten(kind.color))
		faces[face](triangles, rng)
		accessories[kind.accessory](triangles, rng, brighten(kind.accent))
		if ghost then
			for _, triangle in triangles do
				local color = triangle[4]
				if color ~= DARK then
					local light = 0.45 + 0.4 * (color.R * 0.3 + color.G * 0.59 + color.B * 0.11)
					triangle[4] = Color3.new(light, light, light)
				end
			end
		end
		local part, center = meshTemplate(triangles, true)
		cached = { part = part, center = center }
		pets[key] = cached
	end
	return cached.part:Clone(), cached.center
end

return SlimeModel
