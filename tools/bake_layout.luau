local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Map = ReplicatedStorage:WaitForChild("Map")
local Config = require(Map:WaitForChild("MapConfig"))
local MapGenerator = require(Map:WaitForChild("MapGenerator"))
local Biomes = require(Map:WaitForChild("Biomes"))
local Meshes = ReplicatedStorage:WaitForChild("Meshes")
local MeshStore = require(Meshes:WaitForChild("MeshStore"))
local MeshShapes = require(Meshes:WaitForChild("MeshShapes"))

local saved = HttpService:JSONDecode([==[__SAVED__]==])
local total = #Biomes.Order * Config.ChunksPerBiome * 2

local function round(number)
	return math.round(number * 1000) / 1000
end

local function vector(value)
	return { round(value.X), round(value.Y), round(value.Z) }
end

local chunks = {}
for index = __FIRST__, math.min(__FIRST__ + __COUNT__, total) - 1 do
	local data = MapGenerator.generate(Config.Seed, index)
	local meshes = {}
	local complete = true
	for _, piece in MeshShapes.chunk(Config.Seed, index, data) do
		local entry = saved[piece.name]
		if not entry or entry.count ~= #piece.triangles then
			complete = false
			break
		end
		local center, size = MeshStore.bounds(piece.triangles)
		table.insert(meshes, { id = string.format("%d", entry.id), position = vector(center), size = vector(size), ground = piece.ground })
	end
	if not complete then
		continue
	end
	local triangles = {}
	local edge = Config.ShoreStart + 6
	for _, tri in data.terrain do
		local a, b, c = tri[1], tri[2], tri[3]
		if math.min(a.X, b.X, c.X) > edge or math.max(a.X, b.X, c.X) < -edge then
			continue
		end
		for i = 1, 3 do
			for _, value in vector(tri[i]) do
				table.insert(triangles, value)
			end
		end
	end
	local blocks = {}
	for _, spec in MeshShapes.blocks(Config.Seed, index, data) do
		table.insert(blocks, {
			size = vector(spec.size),
			position = vector(spec.position),
			color = if spec.color then spec.color:ToHex() else nil,
			transparency = spec.transparency,
			water = spec.water,
		})
	end
	local seas = {}
	local apron = data.apron
	if apron then
		for _, layer in { { 2, Config.SeaFloor - 1.5, apron.bed, 0 }, { 1, -0.5, apron.water, 0.3 } } do
			table.insert(seas, {
				size = { 1200, layer[1], 700 },
				position = { 0, layer[2], apron.edge + apron.direction * 350 },
				color = layer[3]:ToHex(),
				transparency = layer[4],
			})
		end
	end
	table.insert(chunks, {
		index = index,
		seed = Config.Seed,
		biome = data.biome,
		segment = index // Config.ChunksPerBiome,
		triangles = triangles,
		blocks = blocks,
		seas = seas,
		meshes = meshes,
	})
	task.wait()
end

return { chunks = chunks, total = total }
