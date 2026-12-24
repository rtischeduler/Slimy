local MapConfig = require(script.Parent:WaitForChild("MapConfig"))

local BiomeEventConfig = {
	SlideDelay = 0.55,
	SlideTime = 2.2,
	SlideRange = 85,
	EruptionFlight = 2,
	LavaRadius = 6.5,
	LavaHot = 3,
	LavaCool = 4,
	LavaShrink = 1.6,
	SlimeImpact = 60,
	SlimeTick = 8,
	PlayerImpact = 20,
	PlayerTick = 4,
}

BiomeEventConfig.SegmentLength = MapConfig.ChunkLength * MapConfig.ChunksPerBiome

function BiomeEventConfig.volcanoes(segment)
	local start = segment * BiomeEventConfig.SegmentLength
	local list = {}
	for index, data in { { -1, 0.2, 158, 1 }, { 1, 0.5, 172, 1.25 }, { -1, 0.8, 166, 0.9 } } do
		local base = Vector3.new(data[1] * data[3], -6, start + data[2] * BiomeEventConfig.SegmentLength)
		list[index] = { base = base, scale = data[4], crater = base + Vector3.new(0, 90 * data[4], 0) }
	end
	return list
end

function BiomeEventConfig.slide(from, to, t)
	local s = math.clamp(t, 0, 1) ^ 1.5
	local flat = from:Lerp(to, s)
	return Vector3.new(flat.X, to.Y + (from.Y - to.Y) * (1 - s) ^ 2, flat.Z)
end

return BiomeEventConfig
