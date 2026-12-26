local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Map = ReplicatedStorage:WaitForChild("Map")
local Biomes = require(Map:WaitForChild("Biomes"))
local MapConfig = require(Map:WaitForChild("MapConfig"))

local rgb = Color3.fromRGB

local ALIEN_STRENGTH = 1.75
local SPACE_Z = #Biomes.Order * MapConfig.ChunkLength * MapConfig.ChunksPerBiome

local PetConfig = {
	Jars = {
		{ name = "Clay Jar", luck = 1, price = 25, odds = { 70, 22, 6, 1.6, 0.4 }, lid = rgb(190, 122, 72) },
		{ name = "Silver Jar", luck = 1.3, price = 75, odds = { 40, 38, 16, 5, 1 }, lid = rgb(196, 208, 224) },
		{ name = "Royal Jar", luck = 1.7, price = 200, odds = { 10, 30, 40, 16, 4 }, lid = rgb(150, 92, 220) },
		{ name = "Golden Jar", luck = 2.2, price = 500, odds = { 0, 10, 40, 35, 15 }, lid = rgb(255, 196, 44) },
		{ name = "Cosmic Jar", luck = 2.6, price = 1000, odds = { 0, 0, 35, 45, 20 }, lid = rgb(70, 232, 200), world = 2 },
	},
	Faces = { "> <", "^ ^", ":3" },
	Rarities = {
		{ name = "Common", color = rgb(198, 204, 214) },
		{ name = "Uncommon", color = rgb(92, 214, 96) },
		{ name = "Rare", color = rgb(70, 156, 255) },
		{ name = "Epic", color = rgb(178, 98, 250) },
		{ name = "Legendary", color = rgb(255, 196, 44) },
	},
}

-- weights; a jar's luck multiplies the weight of everything after the first
PetConfig.Types = { { name = "Normal", weight = 60 }, { name = "Bouncer", weight = 25 }, { name = "Spitter", weight = 15 } }
PetConfig.Sizes = {
	{ name = "Normal", weight = 85, scale = 1, health = 1, damage = 1, speed = 1 },
	{ name = "Big", weight = 12.5, scale = 1.35, health = 1.6, damage = 1.4, speed = 0.95 },
	{ name = "Giant", weight = 2.5, scale = 1.8, health = 2.5, damage = 2, speed = 0.9 },
}
-- health and damage are per slime; speed covers both moving and attacking
PetConfig.Groups = {
	{ name = "", weight = 85, health = 1, damage = 1, speed = 1 },
	{ name = "Twins", weight = 11, health = 0.7, damage = 0.7, speed = 1.25 },
	{ name = "Triplets", weight = 4, health = 0.6, damage = 0.6, speed = 1.5 },
}

PetConfig.Sets = {
	{ name = "Earth Slimes", attribute = "SetEarth", biomes = Biomes.Order, stat = "coins", amount = 0.25, text = "+25% coins" },
	{ name = "Alien Slimes", attribute = "SetAlien", biomes = Biomes.Planets, stat = "damage", amount = 0.25, text = "+25% damage" },
}

PetConfig.MaxLevel = 10
PetConfig.MaxStar = 3
PetConfig.FuseCount = 3

function PetConfig.xpFor(level)
	return 10 * level * (level - 1)
end

PetConfig.MaxXp = PetConfig.xpFor(PetConfig.MaxLevel)

function PetConfig.level(xp)
	local level = 1
	while level < PetConfig.MaxLevel and (xp or 0) >= PetConfig.xpFor(level + 1) do
		level += 1
	end
	return level
end

function PetConfig.starBoost(star)
	return 1 + 0.5 * (star or 0)
end

function PetConfig.levelBoost(level)
	return 1 + 0.05 * (level - 1)
end

function PetConfig.loose(entry)
	return string.match(entry, "^(.*)|[^|]*$") or entry
end

function PetConfig.strength(biome)
	return if Biomes.PlanetInfo[biome] then ALIEN_STRENGTH else 1
end

function PetConfig.jarOpen(jar, z)
	return jar.world ~= 2 or (z ~= nil and z >= SPACE_Z)
end

function PetConfig.jarBiomes(jar)
	return if jar.world == 2 then Biomes.Planets else Biomes.Order
end

function PetConfig.collected(set, found)
	local total = 0
	for _, biome in set.biomes do
		if found[biome] then
			total += 1
		end
	end
	return total
end

function PetConfig.bonus(player, stat)
	local total = 1
	for _, set in PetConfig.Sets do
		if set.stat == stat and player:GetAttribute(set.attribute) then
			total += set.amount
		end
	end
	return total
end

local function pick(list, luck, roll)
	local weights, total = {}, 0
	for index, item in list do
		weights[index] = item.weight * (if index > 1 then luck else 1)
		total += weights[index]
	end
	local left = roll * total
	for index, weight in weights do
		left -= weight
		if left < 0 then
			return index
		end
	end
	return #list
end

function PetConfig.variant(luck, rng)
	return {
		type = PetConfig.Types[pick(PetConfig.Types, luck, rng:NextNumber())].name,
		size = PetConfig.Sizes[pick(PetConfig.Sizes, luck, rng:NextNumber())].name,
		count = pick(PetConfig.Groups, luck, rng:NextNumber()),
	}
end

function PetConfig.size(name)
	for _, size in PetConfig.Sizes do
		if size.name == name then
			return size
		end
	end
	return PetConfig.Sizes[1]
end

-- e.g. "Giant Spitter Triplets", or "" for a plain single pet
function PetConfig.title(kind, size, count)
	local words = {}
	if size and size ~= "Normal" then
		table.insert(words, size)
	end
	if kind and kind ~= "Normal" then
		table.insert(words, kind)
	end
	local group = PetConfig.Groups[count or 1]
	if group and group.name ~= "" then
		table.insert(words, group.name)
	end
	return table.concat(words, " ")
end

-- spitters are paler, bouncers are flushed; the new name keeps model caches apart
function PetConfig.look(kind, variant)
	if variant ~= "Spitter" and variant ~= "Bouncer" then
		return kind
	end
	local copy = table.clone(kind)
	copy.name = kind.name .. variant
	copy.color = if variant == "Spitter"
		then kind.color:Lerp(rgb(255, 255, 255), 0.5)
		else kind.color:Lerp(rgb(255, 80, 60), 0.35)
	return copy
end

function PetConfig.rarity(odds, roll)
	local total = 0
	local last = 1
	for index, chance in odds do
		if chance > 0 then
			total += chance
			last = index
			if roll <= total then
				return index
			end
		end
	end
	return last
end

return PetConfig
