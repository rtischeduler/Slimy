-- Sizes, difficulty by distance, and colour shades. Pure, so it can be tested.
local Variants = {
	Mini = { scale = 0.6, health = 0.4, damage = 0.6, step = 11, hop = 0.4, rest = 0.4, split = 0 },
	Normal = { scale = 1, health = 1, damage = 1, step = 7, hop = 0.55, rest = 1, split = 0 },
	Big = { scale = 1.6, health = 2.2, damage = 1.6, step = 6.5, hop = 0.65, rest = 1.2, split = 2 },
	Giant = { scale = 2.4, health = 4.5, damage = 2.4, step = 6, hop = 0.8, rest = 1.5, split = 4 },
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

function Variants.shade(color, index)
	local shade = Variants.Shades[index] or Variants.Shades[1]
	local h, s, v = color:ToHSV()
	return Color3.fromHSV((h + shade[1]) % 1, math.clamp(s * shade[2], 0, 1), math.clamp(v * shade[3], 0, 1))
end

return Variants
