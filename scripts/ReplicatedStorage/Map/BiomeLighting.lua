local rgb = Color3.fromRGB

local function preset(data)
	return {
		Lighting = {
			ClockTime = data.clock,
			Brightness = data.brightness,
			ExposureCompensation = data.exposure,
			Ambient = data.ambient,
			OutdoorAmbient = data.outdoor,
			ColorShift_Top = data.sun,
			ColorShift_Bottom = data.bounce,
		},
		Atmosphere = {
			Density = data.density,
			Offset = 0,
			Color = data.air,
			Decay = data.decay,
			Glare = data.glare,
			Haze = data.haze * 0.4,
		},
		ColorCorrectionEffect = {
			TintColor = data.tint,
			Saturation = data.saturation,
			Contrast = data.contrast,
			Brightness = 0.02,
		},
		BloomEffect = {
			Intensity = data.bloom,
			Size = 20,
			Threshold = 1.7,
		},
		SunRaysEffect = {
			Intensity = data.rays,
			Spread = 0.6,
		},
	}
end

local presets = {
	Meadow = preset({
		clock = 14.2, brightness = 2.6, exposure = 0.05,
		ambient = rgb(120, 128, 150), outdoor = rgb(150, 165, 185), sun = rgb(255, 236, 190), bounce = rgb(120, 180, 200),
		density = 0.43, air = rgb(188, 222, 250), decay = rgb(120, 170, 224), glare = 0.2, haze = 1.6,
		tint = rgb(255, 250, 238), saturation = 0.18, contrast = 0.06, bloom = 0.25, rays = 0.05,
	}),
	Beach = preset({
		clock = 13.2, brightness = 3, exposure = 0.1,
		ambient = rgb(140, 138, 146), outdoor = rgb(182, 176, 170), sun = rgb(255, 232, 170), bounce = rgb(120, 214, 224),
		density = 0.42, air = rgb(202, 238, 250), decay = rgb(255, 214, 160), glare = 0.45, haze = 1.5,
		tint = rgb(255, 247, 232), saturation = 0.22, contrast = 0.05, bloom = 0.35, rays = 0.09,
	}),
	Forest = preset({
		clock = 15.2, brightness = 2.1, exposure = -0.05,
		ambient = rgb(86, 116, 104), outdoor = rgb(108, 146, 128), sun = rgb(216, 255, 190), bounce = rgb(60, 130, 100),
		density = 0.48, air = rgb(150, 204, 176), decay = rgb(66, 122, 100), glare = 0.1, haze = 2.2,
		tint = rgb(232, 255, 238), saturation = 0.14, contrast = 0.1, bloom = 0.25, rays = 0.13,
	}),
	Peaks = preset({
		clock = 10.2, brightness = 2.8, exposure = 0.05,
		ambient = rgb(108, 128, 160), outdoor = rgb(134, 164, 198), sun = rgb(224, 244, 255), bounce = rgb(90, 160, 180),
		density = 0.44, air = rgb(160, 206, 244), decay = rgb(90, 130, 200), glare = 0.3, haze = 1.4,
		tint = rgb(236, 248, 255), saturation = 0.12, contrast = 0.12, bloom = 0.25, rays = 0.06,
	}),
	Autumn = preset({
		clock = 16.6, brightness = 2.5, exposure = 0.05,
		ambient = rgb(140, 108, 100), outdoor = rgb(172, 132, 112), sun = rgb(255, 184, 104), bounce = rgb(190, 110, 70),
		density = 0.46, air = rgb(250, 200, 150), decay = rgb(208, 108, 72), glare = 0.6, haze = 2,
		tint = rgb(255, 232, 208), saturation = 0.2, contrast = 0.08, bloom = 0.4, rays = 0.14,
	}),
	Snowfield = preset({
		clock = 11.4, brightness = 2.2, exposure = -0.1,
		ambient = rgb(132, 146, 180), outdoor = rgb(158, 176, 210), sun = rgb(230, 240, 255), bounce = rgb(160, 190, 236),
		density = 0.5, air = rgb(216, 232, 250), decay = rgb(150, 176, 220), glare = 0.1, haze = 2.4,
		tint = rgb(232, 242, 255), saturation = 0.04, contrast = 0.08, bloom = 0.3, rays = 0.02,
	}),
	Desert = preset({
		clock = 12.6, brightness = 3.1, exposure = 0.08,
		ambient = rgb(152, 124, 104), outdoor = rgb(190, 154, 122), sun = rgb(255, 214, 140), bounce = rgb(228, 150, 90),
		density = 0.45, air = rgb(248, 212, 160), decay = rgb(226, 142, 90), glare = 0.7, haze = 2.3,
		tint = rgb(255, 238, 214), saturation = 0.16, contrast = 0.1, bloom = 0.4, rays = 0.1,
	}),
	Swamp = preset({
		clock = 17.2, brightness = 1.8, exposure = -0.1,
		ambient = rgb(96, 106, 90), outdoor = rgb(116, 128, 104), sun = rgb(206, 220, 140), bounce = rgb(110, 90, 140),
		density = 0.54, air = rgb(148, 168, 118), decay = rgb(92, 86, 112), glare = 0.1, haze = 2.8,
		tint = rgb(234, 240, 214), saturation = 0.02, contrast = 0.1, bloom = 0.35, rays = 0.04,
	}),
	CherryBlossom = preset({
		clock = 15.8, brightness = 2.5, exposure = 0.05,
		ambient = rgb(148, 122, 140), outdoor = rgb(184, 154, 172), sun = rgb(255, 214, 220), bounce = rgb(220, 150, 180),
		density = 0.44, air = rgb(252, 214, 230), decay = rgb(226, 150, 190), glare = 0.4, haze = 1.8,
		tint = rgb(255, 238, 244), saturation = 0.14, contrast = 0.05, bloom = 0.4, rays = 0.09,
	}),
	Volcano = preset({
		clock = 17.4, brightness = 2.2, exposure = 0,
		ambient = rgb(128, 84, 76), outdoor = rgb(150, 100, 88), sun = rgb(255, 140, 80), bounce = rgb(255, 90, 40),
		density = 0.5, air = rgb(170, 100, 84), decay = rgb(90, 44, 48), glare = 0.5, haze = 2.6,
		tint = rgb(255, 226, 210), saturation = 0.14, contrast = 0.14, bloom = 0.55, rays = 0.08,
	}),
	CrystalCaves = preset({
		clock = 18, brightness = 2, exposure = 0.15,
		ambient = rgb(112, 104, 172), outdoor = rgb(128, 120, 190), sun = rgb(170, 190, 255), bounce = rgb(120, 230, 240),
		density = 0.5, air = rgb(100, 88, 160), decay = rgb(52, 40, 104), glare = 0.1, haze = 2.4,
		tint = rgb(232, 232, 255), saturation = 0.18, contrast = 0.1, bloom = 0.6, rays = 0.02,
	}),
	MushroomGrove = preset({
		clock = 16.8, brightness = 2.1, exposure = 0.05,
		ambient = rgb(120, 100, 152), outdoor = rgb(142, 122, 176), sun = rgb(222, 190, 255), bounce = rgb(110, 190, 190),
		density = 0.49, air = rgb(178, 156, 214), decay = rgb(110, 82, 160), glare = 0.2, haze = 2.2,
		tint = rgb(244, 234, 255), saturation = 0.18, contrast = 0.08, bloom = 0.45, rays = 0.08,
	}),
	CandyLand = preset({
		clock = 13.6, brightness = 2.6, exposure = 0.05,
		ambient = rgb(156, 136, 160), outdoor = rgb(188, 166, 190), sun = rgb(255, 230, 240), bounce = rgb(255, 160, 210),
		density = 0.42, air = rgb(222, 226, 255), decay = rgb(255, 170, 220), glare = 0.3, haze = 1.5,
		tint = rgb(255, 244, 252), saturation = 0.2, contrast = 0.04, bloom = 0.35, rays = 0.06,
	}),
}

local Biomes = require(script.Parent.Biomes)
for name, info in Biomes.PlanetInfo do
	local main, accent = info.main, info.accent
	presets[name] = preset({
		clock = 0, brightness = 2.2, exposure = 0.25,
		ambient = main:Lerp(rgb(150, 150, 180), 0.6), outdoor = rgb(150, 146, 190), sun = accent, bounce = info.glow,
		density = 0.18, air = main:Lerp(rgb(30, 20, 70), 0.6), decay = rgb(14, 8, 36), glare = 0, haze = 0.6,
		tint = rgb(240, 240, 255), saturation = 0.18, contrast = 0.1, bloom = 0.6, rays = 0,
	})
end

return presets
