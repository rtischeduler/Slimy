local rgb = Color3.fromRGB

local trunk = rgb(140, 90, 52)

local Biomes = {
	Order = { "Meadow", "Beach", "Forest", "Peaks", "Autumn", "Snowfield", "Desert", "Swamp", "CherryBlossom", "Volcano", "CrystalCaves", "MushroomGrove", "CandyLand" },

	Meadow = {
		left = 9,
		right = 9,
		hills = 7,
		rim = 14,
		ground = { rgb(132, 222, 62), rgb(112, 205, 56) },
		shore = { rgb(255, 222, 140), rgb(246, 208, 122) },
		path = { rgb(196, 132, 72), rgb(214, 150, 84) },
		rock = { rgb(78, 150, 148), rgb(62, 124, 130) },
		peak = rgb(150, 220, 208),
		water = rgb(48, 200, 214),
		cloud = { rgb(255, 255, 255), rgb(196, 226, 255) },
		decor = {
			{ kind = "Tree", count = 16, colors = { trunk, rgb(70, 190, 70), rgb(150, 230, 70) } },
			{ kind = "Rock", count = 7, colors = { rgb(78, 150, 148), rgb(62, 124, 130) } },
			{ kind = "Flower", count = 40, colors = { rgb(255, 108, 140), rgb(255, 214, 60), rgb(250, 250, 255) } },
		},
	},

	Beach = {
		left = -14,
		right = 6,
		hills = 4,
		rim = 8,
		ground = { rgb(255, 222, 140), rgb(246, 208, 122) },
		shore = { rgb(255, 222, 140), rgb(246, 208, 122) },
		path = { rgb(214, 150, 84), rgb(196, 132, 72) },
		rock = { rgb(78, 150, 148), rgb(62, 124, 130) },
		peak = rgb(150, 220, 208),
		water = rgb(48, 200, 214),
		cloud = { rgb(255, 250, 234), rgb(255, 206, 170) },
		decor = {
			{ kind = "Palm", count = 12, colors = { trunk, rgb(62, 200, 90) } },
			{ kind = "Rock", count = 9, colors = { rgb(78, 150, 148), rgb(214, 190, 130) } },
			{ kind = "Flower", count = 14, colors = { rgb(255, 146, 120), rgb(255, 244, 220) } },
		},
	},

	Forest = {
		left = 13,
		right = 13,
		hills = 8,
		rim = 18,
		ground = { rgb(58, 160, 66), rgb(44, 138, 62) },
		shore = { rgb(255, 222, 140), rgb(246, 208, 122) },
		path = { rgb(176, 116, 66), rgb(190, 130, 74) },
		rock = { rgb(70, 132, 120), rgb(56, 110, 104) },
		peak = rgb(130, 204, 180),
		water = rgb(40, 170, 180),
		cloud = { rgb(232, 250, 236), rgb(150, 208, 180) },
		decor = {
			{ kind = "Pine", count = 46, colors = { trunk, rgb(34, 140, 90), rgb(40, 162, 92) } },
			{ kind = "Tree", count = 8, colors = { trunk, rgb(70, 190, 70), rgb(96, 200, 62) } },
			{ kind = "Mushroom", count = 14, colors = { rgb(244, 232, 208), rgb(236, 72, 66), rgb(255, 166, 52) } },
		},
	},

	Peaks = {
		left = 34,
		right = 34,
		hills = 16,
		rim = 24,
		ground = { rgb(78, 150, 148), rgb(62, 124, 130) },
		shore = { rgb(255, 222, 140), rgb(246, 208, 122) },
		path = { rgb(214, 164, 108), rgb(196, 146, 96) },
		rock = { rgb(70, 138, 142), rgb(56, 112, 122) },
		peak = rgb(176, 236, 224),
		water = rgb(60, 180, 214),
		cloud = { rgb(230, 252, 250), rgb(150, 200, 226) },
		decor = {
			{ kind = "Rock", count = 26, colors = { rgb(92, 168, 164), rgb(62, 124, 130) } },
			{ kind = "Crystal", count = 9, colors = { rgb(120, 244, 232), rgb(170, 150, 255) } },
			{ kind = "Pine", count = 8, colors = { trunk, rgb(34, 140, 90), rgb(40, 162, 92) } },
		},
	},

	Autumn = {
		left = 10,
		right = 10,
		hills = 8,
		rim = 15,
		ground = { rgb(214, 178, 62), rgb(196, 160, 54) },
		shore = { rgb(255, 222, 140), rgb(246, 208, 122) },
		path = { rgb(150, 96, 60), rgb(166, 108, 68) },
		rock = { rgb(130, 122, 138), rgb(110, 102, 120) },
		peak = rgb(186, 178, 196),
		water = rgb(60, 172, 200),
		cloud = { rgb(255, 236, 210), rgb(246, 162, 116) },
		decor = {
			{ kind = "Tree", count = 26, colors = { trunk, rgb(244, 120, 40), rgb(226, 66, 52) } },
			{ kind = "Rock", count = 8, colors = { rgb(130, 122, 138), rgb(110, 102, 120) } },
			{ kind = "Mushroom", count = 8, colors = { rgb(244, 232, 208), rgb(204, 90, 50), rgb(236, 168, 60) } },
		},
	},

	Snowfield = {
		left = 16,
		right = 16,
		hills = 10,
		rim = 20,
		ground = { rgb(240, 248, 255), rgb(222, 238, 252) },
		shore = { rgb(196, 232, 248), rgb(176, 218, 240) },
		path = { rgb(170, 190, 214), rgb(154, 174, 200) },
		rock = { rgb(130, 170, 196), rgb(108, 146, 176) },
		peak = rgb(255, 255, 255),
		water = rgb(130, 214, 244),
		cloud = { rgb(250, 253, 255), rgb(170, 198, 242) },
		decor = {
			{ kind = "Pine", count = 26, colors = { trunk, rgb(52, 130, 118), rgb(228, 242, 252) } },
			{ kind = "Rock", count = 10, colors = { rgb(240, 248, 255), rgb(130, 170, 196) } },
			{ kind = "Crystal", count = 7, colors = { rgb(150, 226, 255), rgb(206, 244, 255) } },
		},
	},

	Desert = {
		left = 12,
		right = 12,
		hills = 9,
		rim = 17,
		ground = { rgb(240, 184, 96), rgb(228, 168, 84) },
		shore = { rgb(255, 222, 140), rgb(246, 208, 122) },
		path = { rgb(178, 112, 68), rgb(192, 124, 76) },
		rock = { rgb(204, 108, 72), rgb(176, 88, 64) },
		peak = rgb(244, 164, 112),
		water = rgb(48, 200, 214),
		cloud = { rgb(255, 232, 192), rgb(236, 164, 108) },
		decor = {
			{ kind = "Cactus", count = 16, colors = { rgb(64, 172, 92), rgb(52, 148, 80) } },
			{ kind = "Rock", count = 16, colors = { rgb(204, 108, 72), rgb(176, 88, 64) } },
		},
	},

	Swamp = {
		left = -5,
		right = -5,
		hills = 9,
		rim = 12,
		ground = { rgb(112, 150, 66), rgb(94, 132, 60) },
		shore = { rgb(142, 118, 78), rgb(124, 102, 68) },
		path = { rgb(124, 92, 66), rgb(140, 104, 74) },
		rock = { rgb(84, 112, 96), rgb(70, 94, 84) },
		peak = rgb(140, 176, 150),
		water = rgb(86, 160, 110),
		cloud = { rgb(208, 222, 188), rgb(126, 150, 120) },
		decor = {
			{ kind = "DeadTree", count = 16, colors = { rgb(104, 82, 66) } },
			{ kind = "Tree", count = 10, colors = { rgb(104, 82, 66), rgb(82, 140, 60), rgb(122, 164, 60) } },
			{ kind = "Mushroom", count = 18, colors = { rgb(220, 210, 190), rgb(160, 92, 214), rgb(96, 214, 170) } },
		},
	},
	CherryBlossom = {
		left = 10,
		right = 10,
		hills = 7,
		rim = 15,
		ground = { rgb(160, 224, 120), rgb(142, 210, 108) },
		shore = { rgb(255, 224, 200), rgb(246, 208, 184) },
		path = { rgb(206, 150, 128), rgb(220, 166, 142) },
		rock = { rgb(150, 130, 160), rgb(128, 110, 140) },
		peak = rgb(232, 214, 232),
		water = rgb(110, 206, 226),
		cloud = { rgb(255, 240, 248), rgb(255, 178, 208) },
		decor = {
			{ kind = "Tree", count = 24, colors = { trunk, rgb(255, 150, 192), rgb(255, 190, 218) } },
			{ kind = "Rock", count = 6, colors = { rgb(150, 130, 160), rgb(128, 110, 140) } },
			{ kind = "Flower", count = 48, colors = { rgb(255, 120, 170), rgb(255, 200, 224), rgb(255, 250, 252) } },
		},
	},
	Volcano = {
		left = 22,
		right = 22,
		hills = 13,
		rim = 24,
		ground = { rgb(88, 70, 76), rgb(74, 58, 66) },
		shore = { rgb(62, 46, 52), rgb(52, 38, 44) },
		path = { rgb(150, 96, 80), rgb(168, 108, 86) },
		rock = { rgb(56, 44, 54), rgb(44, 34, 44) },
		peak = rgb(110, 72, 72),
		water = rgb(255, 112, 36),
		cloud = { rgb(150, 128, 132), rgb(232, 108, 62) },
		decor = {
			{ kind = "Cone", count = 7, colors = { rgb(70, 52, 62), rgb(255, 122, 32), rgb(255, 206, 64) } },
			{ kind = "Rock", count = 18, colors = { rgb(64, 50, 60), rgb(92, 66, 70) } },
			{ kind = "DeadTree", count = 9, colors = { rgb(52, 38, 40) } },
			{ kind = "Crystal", count = 4, colors = { rgb(255, 110, 40), rgb(255, 180, 50) } },
		},
	},
	CrystalCaves = {
		left = 24,
		right = 24,
		hills = 14,
		rim = 26,
		ground = { rgb(84, 84, 138), rgb(72, 72, 122) },
		shore = { rgb(112, 128, 176), rgb(96, 112, 160) },
		path = { rgb(134, 122, 170), rgb(148, 136, 184) },
		rock = { rgb(62, 58, 104), rgb(50, 46, 88) },
		peak = rgb(150, 130, 210),
		water = rgb(70, 220, 230),
		cloud = { rgb(198, 184, 246), rgb(108, 96, 184) },
		decor = {
			{ kind = "Crystal", count = 26, colors = { rgb(120, 244, 232), rgb(186, 130, 255), rgb(255, 130, 220) } },
			{ kind = "Stalagmite", count = 22, colors = { rgb(96, 90, 146), rgb(76, 70, 122), rgb(120, 244, 232) } },
			{ kind = "Rock", count = 12, colors = { rgb(84, 78, 132), rgb(62, 58, 104) } },
		},
	},
	MushroomGrove = {
		left = 8,
		right = 8,
		hills = 8,
		rim = 16,
		ground = { rgb(106, 92, 150), rgb(92, 80, 134) },
		shore = { rgb(180, 160, 190), rgb(164, 144, 176) },
		path = { rgb(200, 170, 140), rgb(214, 184, 152) },
		rock = { rgb(90, 100, 130), rgb(74, 82, 112) },
		peak = rgb(170, 180, 210),
		water = rgb(90, 190, 200),
		cloud = { rgb(226, 206, 250), rgb(150, 132, 200) },
		decor = {
			{ kind = "GiantMushroom", count = 16, colors = { rgb(236, 226, 208), rgb(226, 70, 100), rgb(170, 96, 222), rgb(70, 190, 200) } },
			{ kind = "Mushroom", count = 34, colors = { rgb(236, 226, 208), rgb(255, 150, 60), rgb(236, 100, 180), rgb(100, 224, 190) } },
			{ kind = "Rock", count = 6, colors = { rgb(90, 100, 130), rgb(74, 82, 112) } },
		},
	},
	CandyLand = {
		left = 7,
		right = 7,
		hills = 9,
		rim = 14,
		ground = { rgb(255, 172, 208), rgb(255, 154, 196) },
		shore = { rgb(255, 236, 206), rgb(250, 222, 188) },
		path = { rgb(150, 94, 70), rgb(168, 108, 80) },
		rock = { rgb(150, 220, 214), rgb(128, 202, 198) },
		peak = rgb(255, 250, 252),
		water = rgb(196, 150, 255),
		cloud = { rgb(255, 255, 255), rgb(255, 182, 220) },
		decor = {
			{ kind = "Lollipop", count = 16, colors = { rgb(255, 250, 244), rgb(255, 86, 130), rgb(110, 190, 255), rgb(255, 206, 70), rgb(130, 222, 120) } },
			{ kind = "CandyCane", count = 14, colors = { rgb(255, 250, 250), rgb(232, 48, 72) } },
			{ kind = "Gumdrop", count = 26, colors = { rgb(255, 90, 110), rgb(110, 210, 110), rgb(255, 190, 50), rgb(140, 130, 255) } },
		},
	},
}

-- World 2: one planet per biome. `base` supplies the slimes and music.
local specs = {
	-- name, title, ground, rock, accent, glow, prop, second prop
	{ "Verdara", "Verdara", rgb(70, 200, 150), rgb(40, 110, 110), rgb(160, 255, 120), rgb(255, 120, 210), "GiantMushroom", "Crystal" },
	{ "Aquaris", "Aquaris", rgb(70, 160, 220), rgb(36, 80, 150), rgb(130, 240, 255), rgb(255, 255, 255), "Crystal", "Rock" },
	{ "Junglon", "Junglon", rgb(52, 140, 90), rgb(60, 62, 100), rgb(120, 255, 170), rgb(200, 110, 255), "GiantMushroom", "Stalagmite" },
	{ "Lunaris", "Lunaris", rgb(176, 180, 196), rgb(110, 114, 134), rgb(230, 234, 255), rgb(140, 200, 255), "Rock", "Stalagmite" },
	{ "Rustara", "Rustara", rgb(206, 96, 58), rgb(132, 56, 46), rgb(255, 160, 90), rgb(255, 220, 140), "Rock", "Stalagmite" },
	{ "Glacion", "Glacion", rgb(200, 232, 255), rgb(100, 150, 206), rgb(150, 226, 255), rgb(206, 244, 255), "Crystal", "Stalagmite" },
	{ "Saturnia", "Saturnia", rgb(224, 190, 120), rgb(160, 122, 90), rgb(255, 232, 170), rgb(190, 160, 255), "Stalagmite", "Rock" },
	{ "Toxis", "Toxis", rgb(120, 170, 50), rgb(70, 74, 60), rgb(190, 255, 60), rgb(160, 92, 214), "GiantMushroom", "DeadTree" },
	{ "Rosalia", "Rosalia", rgb(230, 140, 196), rgb(130, 90, 150), rgb(255, 170, 220), rgb(255, 240, 250), "Crystal", "Rock" },
	{ "Pyron", "Pyron", rgb(96, 52, 56), rgb(52, 34, 44), rgb(255, 122, 32), rgb(255, 206, 64), "Cone", "Stalagmite" },
	{ "Prisma", "Prisma", rgb(92, 76, 160), rgb(52, 44, 100), rgb(120, 244, 232), rgb(255, 130, 220), "Crystal", "Stalagmite" },
	{ "Sporus", "Sporus", rgb(128, 80, 140), rgb(74, 58, 100), rgb(255, 120, 140), rgb(100, 224, 190), "GiantMushroom", "Rock" },
	{ "Nebulon", "Nebulon", rgb(70, 52, 130), rgb(36, 30, 74), rgb(255, 110, 200), rgb(110, 210, 255), "Crystal", "GiantMushroom" },
}

Biomes.Planets = {}
Biomes.PlanetInfo = {}
for index, spec in specs do
	local name, title, ground, rock, accent, glow, first, second = table.unpack(spec)
	local dark = ground:Lerp(Color3.new(0, 0, 0), 0.14)
	local function colors(kind)
		if kind == "GiantMushroom" then
			return { rgb(226, 220, 240), accent, glow, rock }
		elseif kind == "Cone" then
			return { rock, accent, glow }
		elseif kind == "DeadTree" then
			return { rock }
		end
		return { accent, glow, rock }
	end
	Biomes.Planets[index] = name
	Biomes.PlanetInfo[name] = { title = title, base = Biomes.Order[index], main = ground, accent = accent, glow = glow }
	Biomes[name] = {
		left = -12,
		right = -12,
		hills = 9,
		rim = 10,
		ground = { ground, dark },
		shore = { dark, rock },
		path = { ground:Lerp(Color3.new(1, 1, 1), 0.3), ground:Lerp(Color3.new(1, 1, 1), 0.2) },
		rock = { rock, rock:Lerp(Color3.new(0, 0, 0), 0.2) },
		peak = accent,
		water = rgb(16, 10, 40), -- the void of space
		seabed = rgb(8, 6, 22),
		cloud = { accent, rock },
		decor = {
			{ kind = first, count = 14, colors = colors(first) },
			{ kind = second, count = 12, colors = colors(second) },
			{ kind = "Rock", count = 10, colors = { rock, ground } },
		},
	}
end

-- segments count from the start: every biome, then every planet
function Biomes.segmentName(segment)
	local count = #Biomes.Order
	segment = math.max(segment, 0)
	if segment < count then
		return Biomes.Order[segment + 1]
	end
	return Biomes.Planets[(segment - count) % #Biomes.Planets + 1]
end

function Biomes.base(name)
	local info = Biomes.PlanetInfo[name]
	return if info then info.base else name
end

-- the last biome launches to space, and every planet launches to the next
function Biomes.isRocket(segment)
	return segment >= #Biomes.Order - 1
end

return Biomes
