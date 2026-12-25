local rgb = Color3.fromRGB

local AbilityConfig = {
	SlotCount = 3,
	MaxLevel = 5,
	DefaultSlots = { "Heal", "", "" },
	BurnTime = 3,
	BurnTick = 0.5,
	Costs = { 1, 1.5, 2.5, 4, 6 },
	List = {
		{ id = "Heal", name = "Heal", color = rgb(96, 220, 110), price = 60, cooldown = { 14, 13, 12, 11, 10 }, amount = { 30, 40, 50, 60, 75 } },
		{ id = "Shield", name = "Shield", color = rgb(100, 180, 255), price = 150, cooldown = { 20, 19, 18, 17, 16 }, amount = { 30, 45, 60, 75, 95 }, duration = { 6, 7, 8, 9, 10 } },
		{ id = "Shockwave", name = "Shockwave", color = rgb(190, 140, 255), price = 250, cooldown = { 12, 11, 10, 9, 8 }, amount = { 10, 16, 22, 30, 40 }, radius = { 14, 16, 18, 20, 23 }, knock = { 10, 12, 14, 16, 19 } },
		{ id = "Fire", name = "Fire Blade", color = rgb(255, 130, 40), price = 400, cooldown = { 24, 23, 22, 21, 20 }, amount = { 5, 7, 9, 12, 15 }, duration = { 8, 9, 10, 12, 14 } },
	},
}

function AbilityConfig.get(id)
	for _, ability in AbilityConfig.List do
		if ability.id == id then
			return ability
		end
	end
	return nil
end

function AbilityConfig.cost(ability, level)
	return math.floor(ability.price * AbilityConfig.Costs[level] + 0.5)
end

function AbilityConfig.describe(ability, level)
	local amount = ability.amount[level]
	if ability.id == "Heal" then
		return `Restores {amount} health`
	elseif ability.id == "Shield" then
		return `Blocks {amount} damage for {ability.duration[level]}s`
	elseif ability.id == "Shockwave" then
		return `{amount} damage, big knockback`
	end
	return `Burns {amount} per 0.5s for {ability.duration[level]}s`
end

function AbilityConfig.levels(player)
	local levels = {}
	for _, entry in string.split(player:GetAttribute("Abilities") or "", ";") do
		local id, level = string.match(entry, "^(%a+):(%d+)$")
		if id then
			levels[id] = tonumber(level)
		end
	end
	return levels
end

function AbilityConfig.slots(player)
	local value = player:GetAttribute("Hotbar")
	if not value then
		return table.clone(AbilityConfig.DefaultSlots)
	end
	return string.split(value, ";")
end

return AbilityConfig
