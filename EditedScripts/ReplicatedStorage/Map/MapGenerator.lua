local Config = require(script.Parent.MapConfig)
local Biomes = require(script.Parent.Biomes)

local MapGenerator = {}

local UP = Vector3.new(0, 1, 0)
local BLEND = 90
local STEPS = 32

local PHI = (1 + math.sqrt(5)) / 2
local ICO_VERTICES = {
	{ -1, PHI, 0 }, { 1, PHI, 0 }, { -1, -PHI, 0 }, { 1, -PHI, 0 },
	{ 0, -1, PHI }, { 0, 1, PHI }, { 0, -1, -PHI }, { 0, 1, -PHI },
	{ PHI, 0, -1 }, { PHI, 0, 1 }, { -PHI, 0, -1 }, { -PHI, 0, 1 },
}
local ICO_FACES = {
	{ 1, 12, 6 }, { 1, 6, 2 }, { 1, 2, 8 }, { 1, 8, 11 }, { 1, 11, 12 },
	{ 2, 6, 10 }, { 6, 12, 5 }, { 12, 11, 3 }, { 11, 8, 7 }, { 8, 2, 9 },
	{ 4, 10, 5 }, { 4, 5, 3 }, { 4, 3, 7 }, { 4, 7, 9 }, { 4, 9, 10 },
	{ 5, 10, 6 }, { 3, 5, 12 }, { 7, 3, 11 }, { 9, 7, 8 }, { 10, 9, 2 },
}

local function smooth(t)
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

local function lerp(a, b, t)
	return a + (b - a) * t
end

local blended = {}

local function gradient(first, second, t)
	local step = math.floor(math.clamp(t, 0, 1) * STEPS + 0.5)
	if first == second or step == 0 then
		return first
	end
	if step == STEPS then
		return second
	end
	local key = first:ToHex() .. second:ToHex() .. step
	local color = blended[key]
	if not color then
		color = first:Lerp(second, step / STEPS)
		blended[key] = color
	end
	return color
end

local function mix(seed, value)
	return (seed * 7919 + value * 104729 + 12345) % 2147483647
end

local function segmentName(seed, segment)
	return Biomes.segmentName(segment)
end

function MapGenerator.biomeName(seed, z)
	return segmentName(seed, math.floor(z / (Config.ChunkLength * Config.ChunksPerBiome)))
end

local function offsets(seed)
	local rng = Random.new(mix(seed, 1))
	return rng:NextNumber(-500, 500), rng:NextNumber(-500, 500)
end

function MapGenerator.trailAt(seed, z)
	local ox, oz = offsets(seed)
	local x = math.noise(z / 170 + ox, 0.37, oz) * 90 + math.noise(z / 61 + oz, 0.81, ox) * 24
	local height = 6 + math.noise(z / 140 + ox, 5.3, oz) * 6
	local width = 8 + math.noise(z / 47 + oz, 2.9, ox) * 4
	return Vector3.new(math.clamp(x, -55, 55), math.clamp(height, 3, 10), z), math.clamp(width, 6, 11)
end

function MapGenerator.spawnCFrame(seed, z)
	z = math.max(z or 30, 30)
	local start = MapGenerator.trailAt(seed, z)
	local ahead = MapGenerator.trailAt(seed, z + 30)
	local position = start + UP * 0.5
	return CFrame.lookAt(position, Vector3.new(ahead.X, position.Y, ahead.Z))
end

local function weights(seed, z)
	local length = Config.ChunkLength * Config.ChunksPerBiome
	local segment = math.floor(z / length)
	local into = z - segment * length
	local here = Biomes[segmentName(seed, segment)]
	if segment > 0 and segment < #Biomes.Order and into < BLEND then
		return Biomes[segmentName(seed, segment - 1)], here, smooth(0.5 + into / BLEND * 0.5)
	end
	if segment + 1 < #Biomes.Order and length - into < BLEND then
		return here, Biomes[segmentName(seed, segment + 1)], smooth((BLEND - (length - into)) / BLEND * 0.5)
	end
	return here, here, 0
end

MapGenerator.weights = weights

function MapGenerator.surface(seed, z)
	local first, second, t = weights(seed, z)
	return gradient(first.water, second.water, t), gradient(first.seabed or first.ground[2], second.seabed or second.ground[2], t)
end

local function sampler(seed)
	local ox, oz = offsets(seed)

	local function land(x, z)
		local center, width = MapGenerator.trailAt(seed, z)
		local d = math.abs(x - center.X)
		if d <= width + 0.1 then
			return center.Y
		end
		local a, b, t = weights(seed, z)
		local key = if x < center.X then "left" else "right"
		local side = lerp(a[key], b[key], t)
		local hills = lerp(a.hills, b.hills, t)
		local rim = lerp(a.rim, b.rim, t)
		local noise = math.noise(x / 34 + ox, z / 34 + oz, 0.23) * 1.6 + math.noise(x / 13 + oz, z / 13 + ox, 4.2) * 0.6
		local rise = side + noise * hills
		if side > 0 then
			rise = math.max(rise, side * 0.25) + rim * smooth((math.abs(x) - 66) / 28)
		end
		local height = center.Y + rise * smooth((d - width - 2) / 30)
		return math.max(height, Config.SeaFloor)
	end

	return function(x, z)
		local coast = smooth((math.abs(x) - Config.ShoreStart) / (Config.HalfWidth - Config.ShoreStart))
		local back = smooth((Config.StartShore - z) / Config.StartShore)
		return lerp(land(x, z), Config.SeaFloor, math.max(coast, back))
	end
end

local function addFacing(list, a, b, c, color, outward)
	if (b - a):Cross(c - a):Dot(outward) < 0 then
		b, c = c, b
	end
	table.insert(list, { a, b, c, color })
end

local function addSolid(list, points, faces, color)
	local center = Vector3.zero
	for _, p in points do
		center += p
	end
	center /= #points
	for _, f in faces do
		local a, b, c = points[f[1]], points[f[2]], points[f[3]]
		addFacing(list, a, b, c, color, (a + b + c) / 3 - center)
	end
end

local function prism(list, base, top, r0, r1, sides, color, spin)
	local axis = (top - base).Unit
	local right = axis:Cross(Vector3.new(0, 0, 1))
	right = if right.Magnitude < 0.01 then Vector3.new(1, 0, 0) else right.Unit
	local forward = axis:Cross(right)
	local points = {}
	for k = 0, sides - 1 do
		local angle = spin + k / sides * math.pi * 2
		local dir = right * math.cos(angle) + forward * math.sin(angle)
		table.insert(points, base + dir * r0)
		table.insert(points, top + dir * r1)
	end
	table.insert(points, base)
	table.insert(points, top)
	local center = (base + top) / 2
	local function face(i, j, k)
		local a, b, c = points[i], points[j], points[k]
		if (b - a):Cross(c - a).Magnitude > 0.001 then
			addFacing(list, a, b, c, color, (a + b + c) / 3 - center)
		end
	end
	for k = 0, sides - 1 do
		local n = (k + 1) % sides
		local b0, t0, b1, t1 = k * 2 + 1, k * 2 + 2, n * 2 + 1, n * 2 + 2
		face(b0, b1, t1)
		face(b0, t1, t0)
		face(sides * 2 + 1, b1, b0)
		face(sides * 2 + 2, t0, t1)
	end
end

local function blob(list, rng, center, size, color, jitter)
	local points = {}
	for _, v in ICO_VERTICES do
		local dir = Vector3.new(v[1], v[2], v[3]).Unit
		table.insert(points, center + dir * size * (1 + rng:NextNumber(-jitter, jitter)))
	end
	addSolid(list, points, ICO_FACES, color)
end

MapGenerator.blob = blob
MapGenerator.prism = prism

local function pick(rng, colors, first)
	return colors[rng:NextInteger(first or 1, #colors)]
end

local builders = {}

function builders.Tree(list, rng, base, colors)
	local s = rng:NextNumber(0.8, 1.35)
	prism(list, base, base + UP * 6 * s, s, 0.7 * s, 5, colors[1], rng:NextNumber(0, 3))
	blob(list, rng, base + UP * 8.5 * s, 4.4 * s, pick(rng, colors, 2), 0.18)
	return 1.6 * s, 7 * s
end

function builders.Pine(list, rng, base, colors)
	local s = rng:NextNumber(0.8, 1.35)
	local spin = rng:NextNumber(0, 3)
	local color = pick(rng, colors, 2)
	prism(list, base, base + UP * 4 * s, 0.9 * s, 0.7 * s, 5, colors[1], spin)
	prism(list, base + UP * 3 * s, base + UP * 10 * s, 4.6 * s, 0, 6, color, spin)
	prism(list, base + UP * 6.5 * s, base + UP * 13 * s, 3.6 * s, 0, 6, color, spin + 0.5)
	prism(list, base + UP * 10 * s, base + UP * 15.5 * s, 2.5 * s, 0, 6, color, spin)
	return 1.6 * s, 7 * s
end

function builders.Palm(list, rng, base, colors)
	local yaw = rng:NextNumber(0, math.pi * 2)
	local lean = Vector3.new(math.cos(yaw), 0, math.sin(yaw))
	local previous = base
	for k = 1, 4 do
		local nextPoint = base + UP * k * 3.1 + lean * (k * k * 0.22)
		prism(list, previous, nextPoint, 1.05 - k * 0.1, 0.85 - k * 0.1, 5, colors[1], k * 0.4)
		previous = nextPoint
	end
	for k = 1, 6 do
		local angle = yaw + k / 6 * math.pi * 2
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local across = out:Cross(UP)
		addSolid(list, {
			previous + UP * 0.4,
			previous + out * 3.6 + across * 1.5 + UP * 1,
			previous + out * 3.6 - across * 1.5 + UP * 1,
			previous + out * 7.2 - UP * 2,
			previous + out * 3.4 + UP * 0.2,
		}, { { 1, 2, 3 }, { 2, 4, 3 }, { 1, 5, 2 }, { 1, 3, 5 }, { 2, 5, 4 }, { 3, 4, 5 } }, colors[2])
	end
	return 1.6, 12
end

function builders.Rock(list, rng, base, colors)
	local s = rng:NextNumber(1.2, 3.8)
	blob(list, rng, base + UP * s * 0.45, s, pick(rng, colors), 0.35)
	if s > 2 then
		return s * 1.25, s * 1.4
	end
	return nil
end

function builders.Flower(list, rng, base, colors)
	local top = base + UP * rng:NextNumber(1.3, 1.9)
	prism(list, base, top, 0.14, 0.12, 3, Color3.fromRGB(60, 150, 60), 0)
	prism(list, top, top + UP * 0.5, 0.7, 0.25, 5, pick(rng, colors), rng:NextNumber(0, 3))
	return nil
end

function builders.Mushroom(list, rng, base, colors)
	local s = rng:NextNumber(0.6, 1.6)
	prism(list, base, base + UP * 2.4 * s, 0.6 * s, 0.45 * s, 6, colors[1], 0)
	prism(list, base + UP * 2 * s, base + UP * 3.8 * s, 2 * s, 0.3 * s, 7, pick(rng, colors, 2), rng:NextNumber(0, 3))
	return nil
end

function builders.Cactus(list, rng, base, colors)
	local s = rng:NextNumber(0.8, 1.4)
	local color = pick(rng, colors)
	prism(list, base, base + UP * 10 * s, 1.2 * s, 0.9 * s, 6, color, 0)
	local yaw = rng:NextNumber(0, math.pi * 2)
	local out = Vector3.new(math.cos(yaw), 0, math.sin(yaw))
	for k, side in { 1, -1 } do
		local from = base + UP * (3 + k * 1.4) * s
		local elbow = from + out * side * 2.8 * s
		prism(list, from, elbow, 0.7 * s, 0.7 * s, 5, color, 0)
		prism(list, elbow - UP * 0.5 * s, elbow + UP * 3 * s, 0.75 * s, 0.55 * s, 5, color, 0)
	end
	return 2.4 * s, 10 * s
end

function builders.Crystal(list, rng, base, colors)
	local color = pick(rng, colors)
	local s = rng:NextNumber(0.8, 1.6)
	for _ = 1, 3 do
		local tilt = Vector3.new(rng:NextNumber(-0.5, 0.5), 1, rng:NextNumber(-0.5, 0.5)).Unit
		local length = rng:NextNumber(3.5, 7) * s
		local middle = base + tilt * length * 0.7
		prism(list, base, middle, 0.8 * s, s, 5, color, 0)
		prism(list, middle, base + tilt * length, s, 0, 5, color, 0)
	end
	return 2 * s, 5 * s
end

function builders.DeadTree(list, rng, base, colors)
	local s = rng:NextNumber(0.8, 1.3)
	local top = base + Vector3.new(rng:NextNumber(-1, 1), 10 * s, rng:NextNumber(-1, 1))
	prism(list, base, top, 1.1 * s, 0.4 * s, 5, colors[1], 0)
	for k = 1, 3 do
		local from = base:Lerp(top, 0.35 + k * 0.17)
		local yaw = rng:NextNumber(0, math.pi * 2)
		local out = Vector3.new(math.cos(yaw), 0.8, math.sin(yaw))
		prism(list, from, from + out * 3 * s, 0.45 * s, 0.1, 4, colors[1], 0)
	end
	return 1.6 * s, 9 * s
end

function builders.GiantMushroom(list, rng, base, colors)
	local s = rng:NextNumber(0.8, 1.5)
	local top = base + Vector3.new(rng:NextNumber(-0.8, 0.8), 9 * s, rng:NextNumber(-0.8, 0.8))
	local cap = pick(rng, colors, 2)
	local spin = rng:NextNumber(0, 3)
	prism(list, base, top, 1.4 * s, 0.9 * s, 6, colors[1], spin)
	prism(list, top - UP * 0.6 * s, top + UP * 1.8 * s, 6 * s, 4.2 * s, 8, cap, spin)
	prism(list, top + UP * 1.8 * s, top + UP * 3.8 * s, 4.2 * s, 0.6 * s, 8, cap, spin)
	for k = 1, 4 do
		local angle = spin + k * math.pi / 2
		blob(list, rng, top + Vector3.new(math.cos(angle) * 3.6 * s, 2.3 * s, math.sin(angle) * 3.6 * s), 0.7 * s, colors[1], 0.1)
	end
	return 2.4 * s, 9 * s
end

function builders.Cone(list, rng, base, colors)
	local s = rng:NextNumber(0.8, 1.5)
	local spin = rng:NextNumber(0, 3)
	local top = base + UP * 8 * s
	prism(list, base, top, 6.5 * s, 2 * s, 8, colors[1], spin)
	prism(list, top - UP * 0.2 * s, top + UP * 0.5 * s, 1.9 * s, 1.5 * s, 8, colors[2], spin)
	blob(list, rng, top + UP * 1.4 * s, 0.9 * s, colors[3], 0.3)
	return 7 * s, 8 * s
end

function builders.Stalagmite(list, rng, base, colors)
	local s = rng:NextNumber(0.8, 1.6)
	local height = rng:NextNumber(7, 13) * s
	local middle = base + UP * height * 0.6
	local color = pick(rng, { colors[1], colors[2] })
	prism(list, base, middle, 2.2 * s, 1 * s, 6, color, 0)
	prism(list, middle, base + UP * height, 1 * s, 0, 6, color, 0)
	if rng:NextNumber() < 0.35 then
		blob(list, rng, base + UP * height, 0.6 * s, colors[3], 0.2)
	end
	return 3 * s, height * 0.7
end

function builders.Lollipop(list, rng, base, colors)
	local s = rng:NextNumber(0.8, 1.4)
	local yaw = rng:NextNumber(-0.6, 0.6)
	local face = Vector3.new(math.sin(yaw), 0, math.cos(yaw))
	local center = base + UP * 10 * s
	local color = pick(rng, colors, 2)
	prism(list, base, center, 0.45 * s, 0.4 * s, 6, colors[1], 0)
	prism(list, center - face * 0.7 * s, center + face * 0.7 * s, 3.4 * s, 3.4 * s, 10, color, 0)
	prism(list, center - face * 0.9 * s, center + face * 0.9 * s, 2.2 * s, 2.2 * s, 10, colors[1], 0)
	prism(list, center - face * 1.1 * s, center + face * 1.1 * s, 1.1 * s, 1.1 * s, 10, color, 0)
	return 1.4 * s, 10 * s
end

function builders.CandyCane(list, rng, base, colors)
	local s = rng:NextNumber(0.8, 1.3)
	local yaw = rng:NextNumber(0, math.pi * 2)
	local out = Vector3.new(math.cos(yaw), 0, math.sin(yaw))
	local points = {}
	for k = 0, 6 do
		table.insert(points, base + UP * k * 1.3 * s)
	end
	local turn = points[#points] + out * 1.8 * s
	for k = 1, 5 do
		local angle = math.pi - k / 5 * math.pi
		table.insert(points, turn + out * math.cos(angle) * 1.8 * s + UP * math.sin(angle) * 1.8 * s)
	end
	for k = 1, #points - 1 do
		prism(list, points[k], points[k + 1], 0.65 * s, 0.65 * s, 6, colors[k % 2 + 1], 0)
	end
	return 1.4 * s, 8 * s
end

function builders.Gumdrop(list, rng, base, colors)
	local s = rng:NextNumber(0.8, 2)
	local color = pick(rng, colors)
	prism(list, base, base + UP * 1.6 * s, 1.6 * s, 1.35 * s, 8, color, 0)
	prism(list, base + UP * 1.6 * s, base + UP * 2.6 * s, 1.35 * s, 0.4 * s, 8, color, 0)
	return nil
end

local function arch(list, colliders, rng, seed, z, biome)
	local center, width = MapGenerator.trailAt(seed, z)
	local span = width + 6
	local points = {}
	for k = 0, 10 do
		local angle = k / 10 * math.pi
		table.insert(points, center + Vector3.new(-math.cos(angle) * span, math.sin(angle) * 17 - 2, 0))
	end
	for k = 1, #points - 1 do
		local radius = 2.6 + rng:NextNumber(-0.4, 0.6)
		prism(list, points[k], points[k + 1], radius, radius, 6, biome.rock[rng:NextInteger(1, 2)], rng:NextNumber(0, 3))
		blob(list, rng, points[k + 1], radius * 1.05, biome.rock[rng:NextInteger(1, 2)], 0.25)
		if k >= 3 and k <= 7 then
			local tip = points[k + 1] - UP * rng:NextNumber(3.5, 5.5)
			local color = biome.decor[1].colors[rng:NextInteger(1, 3)]
			prism(list, points[k + 1] - UP * 1.5, tip, 0.8, 0, 5, color, 0)
		end
	end
	for _, side in { -1, 1 } do
		table.insert(colliders, {
			cframe = CFrame.new(center + Vector3.new(side * span, 4, 0)),
			size = Vector3.new(4, 10, 4),
		})
	end
end

local function jitter(row, column, salt)
	return math.noise(row * 0.7373 + salt, column * 0.5917 + 0.31, salt * 0.173)
end

function MapGenerator.generate(seed, index)
	local rng = Random.new(mix(seed, index + 1000))
	local length = Config.ChunkLength
	local half = Config.HalfWidth
	local rows = Config.Rows
	local sides = Config.SideColumns
	local sample = sampler(seed)
	local startZ = index * length
	local function heightAt(x, z)
		return sample(x, math.clamp(z, startZ, startZ + length - 0.01))
	end
	local step = length / rows

	local grid = {}
	for j = 0, rows do
		local row = index * rows + j
		local z = startZ + j * step
		local center, width = MapGenerator.trailAt(seed, z)
		local leftEdge, rightEdge = center.X - width, center.X + width
		local line = {}
		local function put(column, x, shift)
			local vz = z
			if shift and j > 0 and j < rows then
				vz += jitter(row, column, 3.1) * step * 0.45
			end
			table.insert(line, Vector3.new(x, heightAt(x, vz), vz))
		end
		for k = 0, sides - 1 do
			local t = (k / sides) ^ 0.85
			local x = lerp(-half, leftEdge, t)
			if k > 0 then
				x += jitter(row, k, 7.7) * (leftEdge + half) / sides * 0.5
			end
			put(k, x, true)
		end
		put(sides, leftEdge, false)
		put(sides + 1, center.X, false)
		put(sides + 2, rightEdge, false)
		for k = sides - 1, 0, -1 do
			local t = (k / sides) ^ 0.85
			local x = lerp(half, rightEdge, t)
			if k > 0 then
				x += jitter(row, k + 40, 9.3) * (half - rightEdge) / sides * 0.5
			end
			put(100 + k, x, true)
		end
		grid[j] = line
	end

	local terrain = {}

	local function addGround(a, b, c, onPath)
		local normal = (b - a):Cross(c - a)
		if normal.Y < 0 then
			b, c = c, b
			normal = -normal
		end
		normal = normal.Unit
		local center = (a + b + c) / 3
		local first, second, t = weights(seed, center.Z)
		local shade = rng:NextInteger(1, 2)
		local function pickColor(biome)
			if center.Y < 2.2 then
				return biome.shore[shade]
			elseif onPath then
				return biome.path[shade]
			elseif center.Y > 40 then
				return biome.peak
			elseif center.Y > 27 or normal.Y < 0.68 then
				return biome.rock[shade]
			end
			return biome.ground[shade]
		end
		local color = gradient(pickColor(first), pickColor(second), t)
		table.insert(terrain, { a, b, c, color })
	end

	for j = 0, rows - 1 do
		for i = 1, #grid[j] - 1 do
			local a, b, c, d = grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]
			local onPath = i == sides + 1 or i == sides + 2
			if rng:NextNumber() < 0.5 then
				addGround(a, b, c, onPath)
				addGround(a, c, d, onPath)
			else
				addGround(a, b, d, onPath)
				addGround(b, c, d, onPath)
			end
		end
	end

	-- where a world stops, the land rolls down into its own sea (drawn by the client only)
	local apron = nil
	local per = Config.ChunksPerBiome
	local segment = index // per
	local first = index % per == 0 and segment >= #Biomes.Order
	local last = index % per == per - 1 and segment + 1 >= #Biomes.Order
	if first or last then
		local direction = if last then 1 else -1
		local edge = if last then startZ + length else startZ
		local own = Biomes[segmentName(seed, segment)]
		local noise = Random.new(mix(seed, index + 5000))
		local STEPS_OUT, REACH = 8, 112
		local rows_ = { grid[if last then rows else 0] }
		for r = 1, STEPS_OUT do
			local line = {}
			local fall = smooth(r / STEPS_OUT)
			for i, point in rows_[1] do
				local z = edge + direction * (r * REACH / STEPS_OUT + noise:NextNumber(-4, 4))
				local y = lerp(point.Y, Config.SeaFloor - 2, fall) + noise:NextNumber(-1, 1) * (1 - fall)
				line[i] = Vector3.new(point.X, y, z)
			end
			rows_[r + 1] = line
		end
		local triangles = {}
		local function face(a, b, c)
			local normal = (b - a):Cross(c - a)
			if normal.Y < 0 then
				b, c = c, b
				normal = -normal
			end
			local height = (a.Y + b.Y + c.Y) / 3
			local shade = noise:NextInteger(1, 2)
			local color = if height < 2.2
				then own.shore[shade]
				elseif height > 27 or normal.Unit.Y < 0.68 then own.rock[shade]
				else own.ground[shade]
			table.insert(triangles, { a, b, c, color })
		end
		for r = 1, STEPS_OUT do
			local near, far = rows_[r], rows_[r + 1]
			for i = 1, #near - 1 do
				face(near[i], near[i + 1], far[i + 1])
				face(near[i], far[i + 1], far[i])
			end
		end
		apron = {
			triangles = triangles,
			edge = edge,
			direction = direction,
			water = own.water,
			bed = own.seabed or own.ground[2],
		}
	end

	local decor = {}
	local marks = {} -- where each prop ends in decor
	local colliders = {}
	local taken = {}
	local biome = Biomes[MapGenerator.biomeName(seed, startZ + length / 2)]
	local present = { biome }
	for _, z in { startZ, startZ + length } do
		local first, second = weights(seed, z)
		for _, other in { first, second } do
			if not table.find(present, other) then
				table.insert(present, other)
			end
		end
	end

	local function share(source, z)
		local first, second, t = weights(seed, z)
		local amount = 0
		if first == source then
			amount += 1 - t
		end
		if second == source then
			amount += t
		end
		return amount
	end

	for _, source in present do
		for _, entry in source.decor do
			local spacing = if entry.kind == "Flower" or entry.kind == "Mushroom" then 2.5 else 6.5
			for _ = 1, entry.count do
				for _ = 1, 12 do
					local x = rng:NextNumber(-Config.ShoreStart, Config.ShoreStart)
					local z = startZ + rng:NextNumber(4, length - 4)
					local center, width = MapGenerator.trailAt(seed, z)
					if math.abs(x - center.X) < width + 6 or (index == 0 and z < 45 and math.abs(x - center.X) < 25) then
						continue
					end
					local y = heightAt(x, z)
					if y < 0.6 or y > 42 then
						continue
					end
					local free = true
					for _, p in taken do
						if (p.X - x) ^ 2 + (p.Z - z) ^ 2 < spacing * spacing then
							free = false
							break
						end
					end
					if not free then
						continue
					end
					if rng:NextNumber() < share(source, z) then
						table.insert(taken, Vector3.new(x, y, z))
						local base = Vector3.new(x, y - 0.7, z)
						local width2, height = builders[entry.kind](decor, rng, base, entry.colors)
						table.insert(marks, #decor)
						if width2 then
							table.insert(colliders, {
								cframe = CFrame.new(base + UP * height / 2),
								size = Vector3.new(width2, height, width2),
							})
						end
					end
					break
				end
			end
		end
	end

	for _, offset in { 0.25, 0.75 } do
		local z = startZ + length * offset
		local caves = Biomes.CrystalCaves
		if rng:NextNumber() < share(caves, z) then
			arch(decor, colliders, rng, seed, z, caves)
			table.insert(marks, #decor)
		end
	end

	for j = 1, rows - 1, 2 do
		local z = startZ + j * step
		local center, width = MapGenerator.trailAt(seed, z)
		for _, edge in { -1, 1 } do
			if rng:NextNumber() < 0.65 then
				local x = center.X + edge * (width + 0.8)
				blob(decor, rng, Vector3.new(x, heightAt(x, z) + 0.15, z), rng:NextNumber(0.45, 0.9), Color3.fromRGB(240, 226, 196), 0.25)
				table.insert(marks, #decor)
			end
		end
	end

	return {
		terrain = terrain,
		apron = apron,
		decor = decor,
		marks = marks,
		colliders = colliders,
		water = biome.water,
		ground = biome.ground[2],
		biome = MapGenerator.biomeName(seed, startZ + length / 2),
	}
end

return MapGenerator
