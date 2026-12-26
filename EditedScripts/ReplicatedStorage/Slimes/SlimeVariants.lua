-- Sizes, difficulty by distance, and colour shades. Pure, so it can be tested.
local Variants = {
	Mini = { scale = 0.6, health = 0.4, damage = 0.6, step = 11, hop = 0.4, rest = 0.4, split = 0 },
	Normal = { scale = 1, health = 1, damage = 1, step = 7, hop = 0.55, rest = 1, split = 0 },
	Big = { scale = 1.6, health = 2.2, damage = 1.6, step = 6.5, hop = 0.65, rest = 1.2, split = 2 },
	Giant = { scale = 2.4, health = 4.5, damage = 2.4, step = 6, hop = 0.8, rest = 1.5, split = 4 },
	Boss = { scale = 1, health = 1, damage = 1, step = 8, hop = 0.7, rest = 0.7, split = 0 },
}

-- hue shift, saturation and brightness multipliers
Variants.Shades = {
	{ 0, 1, 1 },
	{ 0.07, 1, 1 },
	{ -0.07, 1, 1 },
	{ 0.03, 0.7, 1.2 },
	{ -0.03, 1.15, 0.75 },
}

-- segment is how many biomes from the start; roll is from 0 to 1
function Variants.pick(segment, roll)
	local giant = math.min(0.01 + 0.015 * segment, 0.18)
	local big = math.min(0.05 + 0.035 * segment, 0.35)
	if roll < giant then
		return "Giant"
	elseif roll < giant + big then
		return "Big"
	end
	return "Normal"
end

function Variants.healthBoost(segment)
	return math.min(1 + 0.15 * segment, 4)
end

function Variants.damageBoost(segment)
	return math.min(1 + 0.1 * segment, 2.5)
end

-- none in the first biome, more the farther out
function Variants.spitterChance(segment)
	return math.min(0.12 * segment, 0.4)
end

-- how much a slime resists being knocked back
function Variants.weight(segment, size)
	local bulk = if size == "Giant" then 3 elseif size == "Big" then 1.8 else 1
	return bulk * math.min(1 + 0.25 * segment, 3.5)
end

-- an arc from `from` through `to` at progress 1; past 1 it keeps falling
function Variants.arc(from, to, progress)
	local lift = (to - from).Magnitude * 0.08
	return from:Lerp(to, progress) + Vector3.new(0, lift * 4 * progress * (1 - progress), 0)
end

function Variants.pouncerChance(segment)
	return math.min(0.08 * segment, 0.3)
end

-- what the gate at the end of a biome asks for; the first biome has none
function Variants.gate(segment)
	if segment < 1 then
		return { kills = 0, tier = 0 }
	end
	return { kills = math.min(6 + 2 * segment, 24), tier = math.min(1 + math.ceil(segment / 2), 8) }
end

-- the farthest biome (0 is the first) that a weapon tier can have reached
function Variants.reach(tier)
	if tier >= 8 then
		return math.huge
	end
	local segment = 1
	while Variants.gate(segment).tier <= tier do
		segment += 1
	end
	return segment
end

function Variants.perChunk(segment)
	return math.min(5 + segment, 11)
end

function Variants.respawnTime(segment)
	return math.max(20 - 2 * segment, 8)
end

function Variants.crowd(segment)
	return math.min(2 + math.ceil(segment / 2), 6)
end

function Variants.chasers(segment)
	return math.min(3 + math.floor(segment / 2), 7)
end

function Variants.boss(segment)
	local level = math.min(segment, 14)
	return {
		health = math.floor(600 * (1 + 0.6 * level + 0.04 * level * level)),
		scale = 2.6 + 0.2 * math.min(level, 6),
		damage = math.min(6 + level, 18),
		spit = math.min(6 + level, 16),
		volley = if level >= 8 then 5 elseif level >= 2 then 3 else 1,
		spitRest = math.max(4 - 0.25 * level, 1.6),
		pounceRest = math.max(7 - 0.4 * level, 3.5),
		windup = math.max(1.2 - 0.07 * level, 0.65),
		leads = level >= 3,
		goo = level >= 2,
		coins = 20 + 15 * level,
	}
end

Variants.Golden = { chance = 0.02, rest = 90, health = 2.5, step = 9, flights = 22 }

function Variants.goldenCoins(segment)
	return math.min(30 + 8 * segment, 80)
end

function Variants.shade(color, index)
	local shade = Variants.Shades[index] or Variants.Shades[1]
	local h, s, v = color:ToHSV()
	return Color3.fromHSV((h + shade[1]) % 1, math.clamp(s * shade[2], 0, 1), math.clamp(v * shade[3], 0, 1))
end

return Variants
