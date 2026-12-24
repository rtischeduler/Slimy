local rgb = Color3.fromRGB

local PetConfig = {
	Jars = {
		{ name = "Clay Jar", price = 25, odds = { 70, 22, 6, 1.6, 0.4 }, lid = rgb(190, 122, 72) },
		{ name = "Silver Jar", price = 75, odds = { 40, 38, 16, 5, 1 }, lid = rgb(196, 208, 224) },
		{ name = "Royal Jar", price = 200, odds = { 10, 30, 40, 16, 4 }, lid = rgb(150, 92, 220) },
		{ name = "Golden Jar", price = 500, odds = { 0, 10, 40, 35, 15 }, lid = rgb(255, 196, 44) },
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
