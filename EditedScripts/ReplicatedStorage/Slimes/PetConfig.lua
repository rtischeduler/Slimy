local rgb = Color3.fromRGB

local PetConfig = {
	Price = 25,
	Faces = { "> <", "^ ^", ":3" },
	Rarities = {
		{ name = "Common", chance = 60, color = rgb(198, 204, 214) },
		{ name = "Uncommon", chance = 25, color = rgb(92, 214, 96) },
		{ name = "Rare", chance = 10, color = rgb(70, 156, 255) },
		{ name = "Epic", chance = 4, color = rgb(178, 98, 250) },
		{ name = "Legendary", chance = 1, color = rgb(255, 196, 44) },
	},
}

function PetConfig.rarity(roll)
	local total = 0
	for index, rarity in PetConfig.Rarities do
		total += rarity.chance
		if roll <= total then
			return index
		end
	end
	return #PetConfig.Rarities
end

return PetConfig
