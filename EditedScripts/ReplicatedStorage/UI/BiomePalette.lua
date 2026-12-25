local rgb = Color3.fromRGB

local styles = {
	Meadow = { "Meadow", rgb(96, 192, 66), rgb(224, 255, 180) },
	Beach = { "Sunny Beach", rgb(46, 184, 206), rgb(255, 236, 170) },
	Forest = { "Deep Forest", rgb(42, 128, 84), rgb(196, 246, 190) },
	Peaks = { "High Peaks", rgb(80, 138, 168), rgb(214, 250, 255) },
	Autumn = { "Autumn Woods", rgb(214, 108, 46), rgb(255, 228, 150) },
	Snowfield = { "Snowfield", rgb(112, 164, 224), rgb(236, 248, 255) },
	Desert = { "Dry Desert", rgb(214, 148, 70), rgb(255, 238, 184) },
	Swamp = { "Murky Swamp", rgb(100, 118, 66), rgb(214, 236, 140) },
	CherryBlossom = { "Cherry Blossom", rgb(232, 118, 164), rgb(255, 230, 240) },
	Volcano = { "Volcano", rgb(104, 62, 70), rgb(255, 172, 72) },
	CrystalCaves = { "Crystal Caves", rgb(86, 72, 156), rgb(160, 244, 248) },
	MushroomGrove = { "Mushroom Grove", rgb(128, 92, 172), rgb(255, 204, 226) },
	CandyLand = { "Candy Land", rgb(255, 130, 180), rgb(255, 248, 196) },
}

local Biomes = require(game:GetService("ReplicatedStorage"):WaitForChild("Map"):WaitForChild("Biomes"))
for name, info in Biomes.PlanetInfo do
	styles[name] = { info.title, info.main:Lerp(rgb(30, 20, 70), 0.25), info.accent }
end

return styles
