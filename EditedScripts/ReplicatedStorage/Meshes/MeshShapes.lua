local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Map = ReplicatedStorage:WaitForChild("Map")
local Config = require(Map:WaitForChild("MapConfig"))
local MapGenerator = require(Map:WaitForChild("MapGenerator"))
local Slimes = ReplicatedStorage:WaitForChild("Slimes")
local Variants = require(Slimes:WaitForChild("SlimeVariants"))
local SlimeModel = require(Slimes:WaitForChild("SlimeModel"))

local rgb = Color3.fromRGB
local UP = Vector3.yAxis
local WHITE_TINT = Color3.new(1, 1, 1)

local MeshShapes = {}

MeshShapes.CloudImage = Vector2.new(32, 8)

local function bodyColor(kind, shade, style)
	local color = Variants.shade(kind.color, shade)
	if style == 1 then
		return color:Lerp(Color3.new(1, 1, 1), 0.5)
	elseif style == 2 then
		return color:Lerp(Color3.fromRGB(255, 190, 200), 0.65)
	end
	return color
end

local function addCrown(list)
	local gold = rgb(255, 204, 48)
	MapGenerator.prism(list, Vector3.new(0, 3.05, 0), Vector3.new(0, 3.75, 0), 1.45, 1.55, 8, gold, 0)
	for k = 0, 7 do
		local angle = k / 8 * math.pi * 2
		local base = Vector3.new(math.cos(angle) * 1.35, 3.65, math.sin(angle) * 1.35)
		MapGenerator.prism(list, base, base + UP * 1.2, 0.42, 0, 4, gold, 0)
	end
end

MeshShapes.bodyColor = bodyColor

function MeshShapes.slimeName(biome, index, shade, style)
	return `slime:{biome}{index}:{shade}:{style or 0}`
end

function MeshShapes.slime(kind, index, shade, style)
	local rng = Random.new(index * 131)
	local triangles = {}
	SlimeModel.addBody(triangles, rng, bodyColor(kind, shade, style))
	if kind.eyes then
		SlimeModel.alienFace(triangles, rng, kind, bodyColor(kind, shade, style))
	else
		SlimeModel.addFace(triangles, rng)
	end
	if style == 3 then
		addCrown(triangles)
	else
		SlimeModel.accessories[kind.accessory](triangles, rng, kind.accent)
	end
	return triangles
end

function MeshShapes.jarName(from, to, radius, color)
	return `jar:{from}:{to}:{radius}:{color:ToHex()}`
end

function MeshShapes.jar(from, to, radius, sides, color)
	local triangles = {}
	MapGenerator.prism(triangles, UP * from, UP * to, radius, radius, sides, color, 0)
	return triangles
end

function MeshShapes.shard()
	local points = { Vector3.xAxis, -Vector3.xAxis, Vector3.yAxis, -Vector3.yAxis, Vector3.zAxis, -Vector3.zAxis }
	local shard = {}
	for _, x in { 1, 2 } do
		for _, y in { 3, 4 } do
			for _, z in { 5, 6 } do
				local a, b, c = points[x], points[y], points[z]
				if (b - a):Cross(c - a):Dot(a + b + c) < 0 then
					b, c = c, b
				end
				table.insert(shard, { a, b, c, WHITE_TINT })
			end
		end
	end
	return shard
end

function MeshShapes.cloud(variant)
	local rng = Random.new(variant * 977)
	local triangles = {}

	local function puff(x, y, z, size)
		MapGenerator.blob(triangles, rng, Vector3.new(x, y, z), size, Color3.new(1, 1, 1), 0.2)
	end

	puff(0, 1.5, -4, rng:NextNumber(8, 9.5))
	puff(rng:NextNumber(-7, -5), 0, rng:NextNumber(-8, 0), rng:NextNumber(5, 6.5))
	puff(rng:NextNumber(5, 7), 0, rng:NextNumber(-6, 2), rng:NextNumber(5, 6.5))
	puff(rng:NextNumber(-2, 2), 0.5, rng:NextNumber(6, 8), rng:NextNumber(6, 7.5))
	puff(rng:NextNumber(-3, 3), -0.5, rng:NextNumber(14, 16), rng:NextNumber(4, 5))
	puff(rng:NextNumber(-3, 3), -1.2, rng:NextNumber(21, 23), rng:NextNumber(2.2, 3))

	for _, tri in triangles do
		for i = 1, 3 do
			local p = tri[i]
			tri[i] = Vector3.new(p.X, math.max(p.Y, -3), p.Z)
		end
	end

	return triangles
end

function MeshShapes.coin()
	local triangles = {}
	local function face(a, b, c, color)
		table.insert(triangles, { a, b, c, color })
	end
	local function point(k, radius, z)
		local angle = k / 10 * math.pi * 2
		return Vector3.new(math.cos(angle) * radius, math.sin(angle) * radius, z)
	end
	local gold, edge, shine = rgb(255, 206, 62), rgb(232, 160, 32), rgb(255, 236, 140)
	for k = 0, 9 do
		local n = k + 1
		face(point(k, 1.1, -0.18), point(n, 1.1, -0.18), point(n, 1.1, 0.18), edge)
		face(point(k, 1.1, -0.18), point(n, 1.1, 0.18), point(k, 1.1, 0.18), edge)
		for _, side in { -1, 1 } do
			local function quad(a, b, c, d, color)
				if side == 1 then
					face(a, b, c, color)
					face(a, c, d, color)
				else
					face(a, c, b, color)
					face(a, d, c, color)
				end
			end
			local z = 0.18 * side
			quad(point(k, 0.82, z), point(k, 1.1, z), point(n, 1.1, z), point(n, 0.82, z), edge)
			local middle = Vector3.new(0, 0, 0.3 * side)
			if side == 1 then
				face(middle, point(k, 0.82, z), point(n, 0.82, z), if k % 2 == 0 then gold else shine)
			else
				face(middle, point(n, 0.82, z), point(k, 0.82, z), if k % 2 == 0 then gold else shine)
			end
		end
	end
	return triangles
end

local WHITE, SHADE, RED = rgb(236, 240, 252), rgb(206, 212, 234), rgb(236, 82, 90)
local DARK, TRIM, GLASS = rgb(84, 86, 110), rgb(255, 196, 76), rgb(110, 214, 255)
local SIDES = 8

function MeshShapes.rocket()
	local list = {}
	local function tri(a, b, c, color, inside, index)
		if (b - a):Cross(c - a):Dot((a + b + c) / 3 - inside) < 0 then
			b, c = c, b
		end
		local tone = ((index or #list) % 3) * 0.035
		table.insert(list, { a, b, c, color:Lerp(Color3.new(0, 0, 0), tone) })
	end
	local function quad(a, b, c, d, color, inside, index)
		tri(a, b, c, color, inside, index)
		tri(a, c, d, color, inside, index)
	end
	local function point(k, y, r)
		local angle = (k + 0.5) / SIDES * math.pi * 2
		return Vector3.new(math.sin(angle) * r, y, -math.cos(angle) * r)
	end

	local profile = {
		{ 1, 2, DARK }, { 2.3, 1.45, DARK }, { 2.5, 2.3, TRIM }, { 3.1, 2.75, WHITE },
		{ 5, 3.3, WHITE }, { 8.4, 3.4, WHITE }, { 10.8, 3, TRIM }, { 11.4, 2.85, RED },
		{ 13.2, 2.25, RED }, { 14.7, 1.35, RED }, { 15.5, 0.55, RED },
	}
	for n = 1, #profile - 1 do
		local low, high = profile[n], profile[n + 1]
		local inside = Vector3.new(0, (low[1] + high[1]) / 2, 0)
		for k = 0, SIDES - 1 do
			quad(point(k, low[1], low[2]), point(k + 1, low[1], low[2]), point(k + 1, high[1], high[2]), point(k, high[1], high[2]), low[3], inside, k)
		end
	end
	local bottom, top = profile[1], profile[#profile]
	for k = 0, SIDES - 1 do
		tri(point(k, bottom[1], bottom[2]), point(k + 1, bottom[1], bottom[2]), Vector3.new(0, 1.6, 0), DARK, Vector3.new(0, 2, 0))
		tri(point(k, top[1], top[2]), point(k + 1, top[1], top[2]), Vector3.new(0, 15.85, 0), RED, Vector3.new(0, 15, 0), k)
	end

	local function slab(outline, offset, color)
		local middle = Vector3.zero
		for _, v in outline do
			middle += v / #outline
		end
		local inside = middle + offset / 2
		for n, a in outline do
			local b = outline[n % #outline + 1]
			tri(a, b, middle, color, inside)
			tri(a + offset, b + offset, middle + offset, color, inside)
			quad(a, b, b + offset, a + offset, color, inside, n)
		end
	end

	for k = 0, 2 do
		local turn = CFrame.Angles(0, math.rad(k * 120), 0)
		local outline = {}
		for n, v in { { 2.5, 6.8 }, { 4.5, 5 }, { 5.3, 2.2 }, { 5.1, 0 }, { 4, 0 }, { 2.3, 2.9 } } do
			outline[n] = turn * Vector3.new(-0.45, v[2], v[1])
		end
		slab(outline, turn * Vector3.new(0.9, 0, 0), RED)
	end

	for _, ring in { { 1.55, -2.7, -0.75, TRIM }, { 1.05, -3.45, -0.2, GLASS } } do
		local outline = {}
		for k = 0, SIDES - 1 do
			local angle = (k + 0.5) / SIDES * math.pi * 2
			outline[k + 1] = Vector3.new(math.sin(angle) * ring[1], 7.6 + math.cos(angle) * ring[1], ring[2])
		end
		slab(outline, Vector3.new(0, 0, ring[3]), ring[4])
	end
	return list
end

local MAX_TRIANGLES = 18000

local function split(pieces, name, ground, list)
	for first = 1, #list, MAX_TRIANGLES do
		table.insert(pieces, {
			name = `{name}:{first}`,
			ground = ground,
			triangles = table.move(list, first, math.min(first + MAX_TRIANGLES - 1, #list), 1, {}),
		})
	end
end

function MeshShapes.chunk(seed, index, data)
	local pieces = {}
	local prefix = `chunk:{seed}:{index}`
	split(pieces, prefix .. ":ground", true, data.terrain)
	if data.apron then
		split(pieces, prefix .. ":apron", true, data.apron.triangles)
	end
	local groups = { {}, {}, {}, {} }
	local half = Config.ChunkLength / 2
	local first = 1
	for _, last in data.marks do
		if last >= first then
			local point = data.decor[first][1]
			local side = if point.X < MapGenerator.trailAt(seed, point.Z).X then 0 else 1
			local along = math.clamp(math.floor((point.Z - index * Config.ChunkLength) / half), 0, 1)
			local group = groups[side * 2 + along + 1]
			table.move(data.decor, first, last, #group + 1, group)
			first = last + 1
		end
	end
	for number, group in groups do
		split(pieces, `{prefix}:prop{number}`, false, group)
	end
	return pieces
end

local STRIPS = 12

function MeshShapes.blocks(seed, index, data)
	local blocks = {}
	local length = Config.ChunkLength
	local middle = (index + 0.5) * length
	local function add(size, position, color, transparency, water)
		table.insert(blocks, { size = size, position = position, color = color, transparency = transparency, water = water })
	end
	for _, collider in data.colliders do
		add(collider.size, collider.cframe.Position)
	end
	for _, side in { -1, 1 } do
		add(Vector3.new(2, 160, length), Vector3.new(side * (Config.ShoreStart + 4), 60, middle))
	end
	if index == 0 then
		add(Vector3.new(Config.HalfWidth * 2, 160, 2), Vector3.new(0, 60, Config.StartShore - 4))
	end
	local startZ = index * length
	local nearWater, nearGround = MapGenerator.surface(seed, startZ)
	local farWater, farGround = MapGenerator.surface(seed, startZ + length)
	local middleWater, middleGround = MapGenerator.surface(seed, middle)
	local uniform = nearWater == farWater and nearWater == middleWater and nearGround == farGround and nearGround == middleGround
	local strips = if uniform then 1 else STRIPS
	local depth = length / strips
	for strip = 1, strips do
		local z = startZ + (strip - 0.5) * depth
		local waterColor, groundColor = MapGenerator.surface(seed, z)
		add(Vector3.new(1200, 2, depth), Vector3.new(0, Config.SeaFloor - 1.5, z), groundColor, 0)
		add(Vector3.new(1200, 1, depth), Vector3.new(0, -0.5, z), waterColor, 0.3, true)
	end
	return blocks
end

return MeshShapes
