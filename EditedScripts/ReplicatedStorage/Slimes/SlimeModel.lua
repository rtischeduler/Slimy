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

local function assemble(triangles, colored)
	local low = Vector3.one * math.huge
	local high = -low
	for _, tri in triangles do
		low = low:Min(tri[1]):Min(tri[2]):Min(tri[3])
		high = high:Max(tri[1]):Max(tri[2]):Max(tri[3])
	end
	local center = (low + high) / 2

	local mesh = AssetService:CreateEditableMesh()
	for _ = 1, 40 do
		if mesh then
			break
		end
		task.wait(0.25)
		mesh = AssetService:CreateEditableMesh()
	end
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
	for attempt = 1, 3 do
		local ok, result, stored = pcall(function()
			return AssetService:CreateDataModelContentAsync(content)
		end)
		if ok and result == Enum.CreateContentResult.Success then
			content = stored
			mesh:Destroy()
			break
		end
		task.wait(attempt * 0.5)
	end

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

local busy = false

local function meshTemplate(triangles, colored)
	while busy do
		task.wait()
	end
	busy = true
	local ok, part, center = pcall(assemble, triangles, colored)
	busy = false
	assert(ok, part)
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

-- World 2 aliens: each kind picks its eyes here and its features from `accessories`
local alienEyes = {}

-- a point on the front of the body, pushed `out` studs forward
local function front(x, y, out)
	local radius = surface(y)
	return Vector3.new(x, y, -math.sqrt(math.max(radius * radius - x * x, 0.25)) - (out or 0))
end

-- a round eyeball with a pupil and glint
local function eyeball(list, rng, center, size, white, pupil)
	MapGenerator.blob(list, rng, center, size, white, 0)
	MapGenerator.blob(list, rng, center + Vector3.new(0, 0, -size * 0.75), size * 0.5, pupil, 0)
	MapGenerator.blob(list, rng, center + Vector3.new(size * 0.18, size * 0.2, -size * 1.18), size * 0.16, WHITE, 0)
end

local function smile(list, y, width)
	MapGenerator.prism(list, front(-width, y + 0.12, 0.08), front(0, y - 0.08, 0.1), 0.11, 0.11, 5, DARK, 0)
	MapGenerator.prism(list, front(0, y - 0.08, 0.1), front(width, y + 0.12, 0.08), 0.11, 0.11, 5, DARK, 0)
end

function alienEyes.Cyclops(list, rng, glow)
	eyeball(list, rng, front(0, 2, -0.15), 0.85, glow, DARK)
	smile(list, 0.85, 0.45)
end

function alienEyes.Triple(list, rng, glow)
	for _, eye in { { -1, 1.75, 0.42 }, { 0, 2.45, 0.5 }, { 1, 1.75, 0.42 } } do
		eyeball(list, rng, front(eye[1], eye[2]), eye[3], glow, DARK)
	end
	smile(list, 1, 0.4)
end

function alienEyes.Quad(list, rng, glow)
	for _, side in { -1, 1 } do
		eyeball(list, rng, front(side * 0.6, 2.25), 0.38, glow, DARK)
		eyeball(list, rng, front(side * 1.35, 1.65), 0.3, glow, DARK)
	end
	smile(list, 1.05, 0.35)
end

-- the classic slanted, glossy eyes
function alienEyes.Almond(list, rng, glow)
	for _, side in { -1, 1 } do
		local inner, middle, outer = front(side * 0.25, 1.55, 0.05), front(side * 0.85, 2.05, 0.2), front(side * 1.6, 2.6, 0.05)
		MapGenerator.prism(list, inner, middle, 0.08, 0.55, 8, DARK, 0)
		MapGenerator.prism(list, middle, outer, 0.55, 0.08, 8, DARK, 0)
		MapGenerator.blob(list, rng, middle + Vector3.new(side * 0.1, 0.18, -0.5), 0.14, glow, 0)
	end
	smile(list, 0.95, 0.22)
end

-- eyes on stems that stick up from the head
function alienEyes.Stalks(list, rng, glow, body)
	for _, side in { -1, 1 } do
		local top = Vector3.new(side * 1.5, 4.5 + side * 0.25, -0.9)
		MapGenerator.prism(list, Vector3.new(side * 0.9, 2.8, -0.6), top, 0.3, 0.2, 6, body, 0)
		eyeball(list, rng, top, 0.55, glow, DARK)
	end
	smile(list, 1.5, 0.8)
end

-- one glowing band across the face
function alienEyes.Visor(list, rng, glow)
	local points = { front(-1.6, 2.1, 0.1), front(-0.6, 2.05, 0.2), front(0.6, 2.05, 0.2), front(1.6, 2.1, 0.1) }
	for i = 1, #points - 1 do
		MapGenerator.prism(list, points[i], points[i + 1], 0.45, 0.45, 6, DARK, 0)
		local forward = Vector3.new(0, 0, -0.4)
		MapGenerator.prism(list, points[i] + forward, points[i + 1] + forward, 0.18, 0.18, 4, glow, 0)
	end
	smile(list, 1, 0.3)
end

local function alienFace(list, rng, kind, body)
	alienEyes[kind.eyes](list, rng, kind.glow, body)
end

-- a bent stem from the head with a glowing ball on the end
local function antenna(list, rng, x, height, color)
	local bend = Vector3.new(x * 1.2, 3.1 + height * 0.65, 0)
	local tip = Vector3.new(x * 1.9, 3.1 + height, -0.2)
	MapGenerator.prism(list, Vector3.new(x * 0.7, 3, 0), bend, 0.18, 0.13, 5, DARK, 0)
	MapGenerator.prism(list, bend, tip, 0.13, 0.1, 5, DARK, 0)
	MapGenerator.blob(list, rng, tip, 0.42, color, 0)
end

-- a spot on the skin; `angle` 0 is the right side, 90 the back
local function spot(list, rng, angle, y, size, color)
	local radius, turn = surface(y), math.rad(angle)
	MapGenerator.blob(list, rng, Vector3.new(math.cos(turn) * radius, y, math.sin(turn) * radius), size, color, 0.1)
end

function accessories.Antennae(list, rng, color)
	for _, side in { -1, 1 } do
		antenna(list, rng, side * 0.8, 2, color)
	end
	for _, data in { { -10, 1.2 }, { 30, 2.2 }, { 150, 2 }, { 190, 1 } } do
		spot(list, rng, data[1], data[2], 0.35, color)
	end
end

function accessories.Fins(list, rng, color)
	for _, side in { -1, 1 } do
		local base = Vector3.new(side * 2.3, 1.6, 0.2)
		MapGenerator.prism(list, base, base + Vector3.new(side * 1.6, 1.2, 0.5), 0.7, 0, 3, color, 0)
		MapGenerator.prism(list, base, base + Vector3.new(side * 1.5, -0.2, 0.7), 0.5, 0, 3, color, 0)
	end
	for k = 0, 3 do
		local base = Vector3.new(0, 3.4 - k * k * 0.18, k * 0.65)
		MapGenerator.prism(list, base, base + Vector3.new(0, 1.5 - k * 0.25, 0.5), 0.5, 0, 3, color, 0)
	end
end

function accessories.Fronds(list, rng, color)
	for _, angle in { 40, 90, 140, 200, 340 } do
		local turn = math.rad(angle)
		local out = Vector3.new(math.cos(turn), 0, math.sin(turn))
		local base = out * 1.3 + UP * 2.9
		local bend = base + out * 0.9 + UP * 1.1
		MapGenerator.prism(list, base, bend, 0.28, 0.2, 4, color, 0)
		MapGenerator.prism(list, bend, bend + out * 1.1 - UP * 0.2, 0.2, 0, 4, color, 0)
		MapGenerator.blob(list, rng, bend, 0.28, color:Lerp(WHITE, 0.4), 0)
	end
end

function accessories.Beacon(list, rng, color)
	antenna(list, rng, 0.01, 2.3, color)
	-- ear-like receiver dishes
	for _, side in { -1, 1 } do
		local base = Vector3.new(side * 2.2, 2.2, 0)
		MapGenerator.prism(list, base, base + Vector3.new(side * 0.5, 0.3, 0), 0.3, 0.3, 6, DARK, 0)
		MapGenerator.prism(list, base + Vector3.new(side * 0.5, 0.3, 0), base + Vector3.new(side * 0.9, 0.55, 0), 0.4, 1, 8, color, 0)
	end
end

function accessories.Craters(list, rng, color)
	for _, data in { { 0, 1.5, 0.5 }, { 45, 2.6, 0.35 }, { 135, 1.2, 0.55 }, { 180, 2.4, 0.4 }, { 90, 2.3, 0.5 } } do
		spot(list, rng, data[1], data[2], data[3], color)
	end
	antenna(list, rng, -0.8, 1.7, color)
end

function accessories.IceFrill(list, rng, color)
	for k = 0, 6 do
		local angle = math.rad(k * 30)
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local base = out * 1.4 + UP * 2.8
		MapGenerator.prism(list, base, base + out * 1.1 + UP * (if k % 2 == 0 then 1.7 else 1), 0.42, 0, 4, color, 0)
	end
end

function accessories.Ring(list, rng, color)
	local function at(k, radius)
		local angle = k / 16 * math.pi * 2
		return Vector3.new(math.cos(angle) * radius, 1.35 + math.sin(angle) * 0.8, math.sin(angle) * radius)
	end
	for k = 0, 15 do
		MapGenerator.prism(list, at(k, 3.8), at(k + 1, 3.8), 0.26, 0.26, 4, color, 0)
		if k % 4 == 1 then
			MapGenerator.blob(list, rng, at(k + 0.5, 3.8), 0.45, color:Lerp(WHITE, 0.4), 0.15)
		end
	end
	for _, side in { -1, 1 } do
		antenna(list, rng, side * 0.45, 1.5, color)
	end
end

function accessories.Pustules(list, rng, color)
	for _, data in { { -0.9, 3, 0.4, 0.65 }, { 0.8, 3.15, -0.3, 0.45 }, { 0.3, 3.5, 0.7, 0.5 } } do
		MapGenerator.blob(list, rng, Vector3.new(data[1], data[2], data[3]), data[4], color, 0.15)
	end
	for _, data in { { 0, 1, 0.45 }, { 40, 2.3, 0.3 }, { 140, 1.6, 0.5 }, { 200, 2.5, 0.35 } } do
		spot(list, rng, data[1], data[2], data[3], color)
	end
	for _, x in { -0.45, 0.45 } do
		MapGenerator.prism(list, Vector3.new(x, 1, -2.75), Vector3.new(x, 0.3, -2.95), 0.18, 0, 4, color, 0)
	end
end

-- antennae that curl over and end in little hearts of two balls
function accessories.Feelers(list, rng, color)
	for _, side in { -1, 1 } do
		local bend = Vector3.new(side * 1.1, 4.8, -0.2)
		local tip = Vector3.new(side * 2.2, 4.4, -0.4)
		MapGenerator.prism(list, Vector3.new(side * 0.6, 3, 0), bend, 0.16, 0.12, 5, DARK, 0)
		MapGenerator.prism(list, bend, tip, 0.12, 0.1, 5, DARK, 0)
		for _, half in { -0.2, 0.2 } do
			MapGenerator.blob(list, rng, tip + Vector3.new(half, 0, 0), 0.34, color, 0)
		end
	end
end

function accessories.Horns(list, rng, color)
	for _, side in { -1, 1 } do
		local base = Vector3.new(side * 1.4, 2.8, 0)
		local bend = base + Vector3.new(side * 1.1, 0.9, 0)
		MapGenerator.prism(list, base, bend, 0.55, 0.38, 6, DARK, 0)
		MapGenerator.prism(list, bend, bend + Vector3.new(-side * 0.1, 1.4, -0.3), 0.38, 0, 6, color, 0)
	end
	for k = 0, 2 do
		MapGenerator.prism(list, Vector3.new(0, 3.3 - k * 0.4, k * 0.8), Vector3.new(0, 4.3 - k * 0.45, k * 0.95), 0.35, 0, 4, color, 0)
	end
end

-- gems floating around the head
function accessories.Orbit(list, rng, color)
	for k = 0, 4 do
		local angle = math.rad(k * 72 + 18)
		local center = Vector3.new(math.cos(angle) * 2.5, 3.9 + (k % 2) * 0.5, math.sin(angle) * 2.5)
		local shade = if k % 2 == 0 then color else color:Lerp(WHITE, 0.45)
		MapGenerator.prism(list, center, center + UP * 0.6, 0.38, 0, 4, shade, 0)
		MapGenerator.prism(list, center, center - UP * 0.6, 0.38, 0, 4, shade, 0)
	end
end

-- a bulging brain with drooping tendrils
function accessories.Brain(list, rng, color)
	for _, data in { { -0.65, 3.3, -0.2 }, { 0.65, 3.3, -0.2 }, { -0.55, 3.45, 0.7 }, { 0.55, 3.45, 0.7 }, { 0, 3.75, 0.2 } } do
		MapGenerator.blob(list, rng, Vector3.new(data[1], data[2], data[3]), 0.85, color, 0.18)
	end
	for _, side in { -1, 1 } do
		local base = Vector3.new(side * 2.4, 1.8, -0.4)
		local bend = base + Vector3.new(side * 0.9, -0.2, -0.3)
		MapGenerator.prism(list, base, bend, 0.3, 0.22, 5, color, 0)
		MapGenerator.prism(list, bend, bend + Vector3.new(side * 0.3, -1.3, -0.2), 0.22, 0.05, 5, color, 0)
	end
end

-- a saucer dome with stars on the skin
function accessories.Saucer(list, rng, color)
	MapGenerator.prism(list, Vector3.new(0, 3.2, 0), Vector3.new(0, 3.55, 0), 1.2, 2.1, 10, color, 0)
	MapGenerator.prism(list, Vector3.new(0, 3.55, 0), Vector3.new(0, 3.75, 0), 2.1, 1.1, 10, color:Lerp(WHITE, 0.3), 0)
	MapGenerator.blob(list, rng, Vector3.new(0, 3.85, 0), 0.85, rgb(150, 240, 255), 0)
	antenna(list, rng, 0.01, 2.6, rgb(255, 230, 90))
	for _, data in { { -20, 1.4 }, { 20, 2.4 }, { 60, 1 }, { 120, 2 }, { 160, 0.9 }, { 205, 2.1 } } do
		spot(list, rng, data[1], data[2], 0.18, rgb(255, 255, 255))
	end
end

local SlimeModel = {
	addBody = addBody,
	addFace = addFace,
	alienFace = alienFace,
	accessories = accessories,
	meshTemplate = meshTemplate,
}

local pets = {}
local building = {}

function SlimeModel.pet(kind, face, ghost)
	local key = kind.name .. face .. (if ghost then "ghost" else "")
	while building[key] do
		task.wait()
	end
	local cached = pets[key]
	if not cached then
		building[key] = true
		local rng = Random.new(7)
		local triangles = {}
		addBody(triangles, rng, brighten(kind.color))
		if kind.eyes then
			alienFace(triangles, rng, kind, brighten(kind.color))
		else
			faces[face](triangles, rng)
		end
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
		local ok, part, center = pcall(meshTemplate, triangles, true)
		building[key] = nil
		assert(ok, part)
		cached = { part = part, center = center }
		pets[key] = cached
	end
	return cached.part:Clone(), cached.center
end

return SlimeModel
