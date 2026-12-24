local rgb = Color3.fromRGB

local trunk = rgb(140, 90, 52)

return {
	Order = { "Meadow", "Beach", "Forest", "Peaks", "Autumn", "Snowfield", "Desert", "Swamp" },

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
		decor = {
			{ kind = "DeadTree", count = 16, colors = { rgb(104, 82, 66) } },
			{ kind = "Tree", count = 10, colors = { rgb(104, 82, 66), rgb(82, 140, 60), rgb(122, 164, 60) } },
			{ kind = "Mushroom", count = 18, colors = { rgb(220, 210, 190), rgb(160, 92, 214), rgb(96, 214, 170) } },
		},
	},
}
