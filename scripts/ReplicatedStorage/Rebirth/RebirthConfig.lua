-- Tuning for rebirths.
local RebirthConfig = {
	BaseCost = 5000,
	Multiplier = 2,
	SpaceRebirths = 1, -- needed to fly to World 2
}

-- price of the next rebirth for someone who has done `count` of them
function RebirthConfig.cost(count)
	return RebirthConfig.BaseCost * RebirthConfig.Multiplier ^ count
end

return RebirthConfig
