local AssetService = game:GetService("AssetService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Map = ReplicatedStorage:WaitForChild("Map")
local Config = require(Map:WaitForChild("MapConfig"))
local MapGenerator = require(Map:WaitForChild("MapGenerator"))
local Biomes = require(Map:WaitForChild("Biomes"))
local Slimes = ReplicatedStorage:WaitForChild("Slimes")
local SlimeKinds = require(Slimes:WaitForChild("SlimeKinds"))
local SlimeModel = require(Slimes:WaitForChild("SlimeModel"))
local PetConfig = require(Slimes:WaitForChild("PetConfig"))
local Meshes = ReplicatedStorage:WaitForChild("Meshes")
local MeshStore = require(Meshes:WaitForChild("MeshStore"))
local MeshShapes = require(Meshes:WaitForChild("MeshShapes"))

local saved = HttpService:JSONDecode([==[__SAVED__]==])
local creatorId = __CREATOR_ID__
local creatorType = Enum.AssetCreatorType.__CREATOR_TYPE__
local BUDGET = 220

local started = os.clock()
local added = {}
local keys = {}
local failure = nil

local function hash(triangles, options)
	local value = if options.uv then 7 else 3
	if options.colored == false then
		value += 11
	end
	local function mix(number)
		value = (value * 31 + number) % 2147483647
	end
	for _, tri in triangles do
		for i = 1, 3 do
			mix(math.round(tri[i].X * 100))
			mix(math.round(tri[i].Y * 100))
			mix(math.round(tri[i].Z * 100))
		end
		if options.colored ~= false then
			mix(tonumber(tri[4]:ToHex(), 16))
		end
	end
	return value
end

local function bake(name, triangles, options)
	options = options or {}
	table.insert(keys, name)
	local digest = hash(triangles, options)
	local old = saved[name]
	if old and old.hash == digest and old.count == #triangles then
		return true
	end
	if os.clock() - started > BUDGET then
		return false
	end
	local ok, message = pcall(function()
		local mesh = MeshStore.editable(triangles, options)
		local result, id = AssetService:CreateAssetAsync(mesh, Enum.AssetType.Mesh, {
			Name = string.sub("Slimy " .. name, 1, 50),
			Description = "Slimy baked mesh",
			CreatorId = creatorId,
			CreatorType = creatorType,
		})
		mesh:Destroy()
		assert(result == Enum.CreateAssetResult.Success, `{result} {id}`)
		added[name] = { id = id, count = #triangles, hash = digest }
	end)
	if not ok then
		failure = `{name}: {message}`
		return false
	end
	return true
end

local biomeNames = {}
for _, list in { Biomes.Order, Biomes.Planets } do
	for _, name in list do
		if SlimeKinds[name] then
			table.insert(biomeNames, name)
		end
	end
end

local function chunks(first, last)
	for index = first, last do
		local data = MapGenerator.generate(Config.Seed, index)
		for _, piece in MeshShapes.chunk(Config.Seed, index, data) do
			if not bake(piece.name, piece.triangles) then
				return false
			end
		end
		task.wait()
	end
	return true
end

local function pets(faces)
	for _, biome in biomeNames do
		for _, kind in SlimeKinds[biome] do
			for _, variant in PetConfig.Types do
				local look = PetConfig.look(kind, variant.name)
				for _, face in faces do
					if not bake(SlimeModel.petName(look, face), SlimeModel.petTriangles(look, face)) then
						return false
					end
				end
			end
		end
	end
	return true
end

local function essentials()
	for variant = 1, 5 do
		if not bake(`cloud:{variant}`, MeshShapes.cloud(variant), { colored = false, uv = MeshShapes.CloudImage }) then
			return false
		end
	end
	if not bake("coin", MeshShapes.coin()) or not bake("rocket", MeshShapes.rocket()) then
		return false
	end
	if not bake("shard", MeshShapes.shard(), { colored = false }) then
		return false
	end
	local function jar(from, to, radius, color)
		return bake(MeshShapes.jarName(from, to, radius, color), MeshShapes.jar(from, to, radius, 8, color))
	end
	for _, rarity in PetConfig.Rarities do
		if not jar(0.2, 2.5, 1.5, rarity.color) then
			return false
		end
	end
	for _, jarType in PetConfig.Jars do
		if not jar(3.55, 4.2, 1.6, jarType.lid) then
			return false
		end
	end
	if not jar(0, 3.2, 1.75, Color3.fromRGB(210, 240, 255)) or not jar(3.2, 3.55, 1.35, Color3.fromRGB(170, 214, 236)) then
		return false
	end
	for _, biome in biomeNames do
		for index, kind in SlimeKinds[biome] do
			if not bake(MeshShapes.slimeName(biome, index, 1), MeshShapes.slime(kind, index, 1)) then
				return false
			end
		end
	end
	return true
end

local world = #Biomes.Order * Config.ChunksPerBiome
local otherFaces = {}
for _, face in PetConfig.Faces do
	if face ~= "^ ^" then
		table.insert(otherFaces, face)
	end
end

local done = essentials()
	and pets({ "^ ^" })
	and chunks(0, world - 1)
	and pets(otherFaces)
	and chunks(world, world * 2 - 1)

return { meshes = added, keys = keys, done = done == true, failure = failure }
