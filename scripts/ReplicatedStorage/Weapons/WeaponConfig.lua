local rgb = Color3.fromRGB

local WeaponConfig = {
	Fists = { damage = 25, speed = 2.5, range = 8, targets = 1, knock = 4 },
	Materials = {
		{ name = "Wood", color = rgb(176, 118, 68), power = 1, haste = 1, price = 40 },
		{ name = "Stone", color = rgb(140, 144, 154), power = 1.25, haste = 0.94, price = 100 },
		{ name = "Copper", color = rgb(222, 126, 76), power = 1.55, haste = 0.97, price = 220 },
		{ name = "Iron", color = rgb(204, 214, 228), power = 1.9, haste = 0.95, price = 450 },
		{ name = "Gold", color = rgb(255, 198, 48), power = 2.3, haste = 0.92, price = 900 },
		{ name = "Diamond", color = rgb(108, 232, 240), power = 2.8, haste = 1.1, price = 1700 },
		{ name = "Obsidian", color = rgb(78, 52, 112), power = 3.4, haste = 1, price = 3200, glow = rgb(190, 90, 255) },
		{ name = "Starforged", color = rgb(74, 88, 190), power = 4.2, haste = 1.15, price = 7500, glow = rgb(140, 255, 240) },
	},
	Types = {
		{ id = "Sword", name = "Sword", damage = 30, speed = 2.5, range = 8, cost = 1, targets = 3, knock = 6 },
		{ id = "Dagger", name = "Dagger", damage = 18, speed = 3.8, range = 6, cost = 0.7, targets = 2, knock = 4 },
		{ id = "Katana", name = "Katana", damage = 27, speed = 2.9, range = 8.5, cost = 1.2, targets = 3, knock = 5 },
		{ id = "Spear", name = "Spear", damage = 34, speed = 1.9, range = 12, cost = 1.1, thrust = true, targets = 3, knock = 8 },
		{ id = "Halberd", name = "Halberd", damage = 46, speed = 1.35, range = 11.5, cost = 1.35, targets = 5, knock = 8 },
		{ id = "Axe", name = "Battle Axe", damage = 50, speed = 1.4, range = 8, cost = 1.15, targets = 4, knock = 8 },
		{ id = "Mace", name = "Mace", damage = 44, speed = 1.6, range = 7.5, cost = 1.05, targets = 3, knock = 9 },
		{ id = "Hammer", name = "War Hammer", damage = 70, speed = 0.95, range = 8, cost = 1.3, targets = 5, knock = 12 },
		{ id = "Scythe", name = "Scythe", damage = 40, speed = 1.7, range = 10.5, cost = 1.4, targets = 6, knock = 7 },
	},
}

-- A weapon key looks like "Sword:3" (type id, material number).
function WeaponConfig.get(key)
	if type(key) ~= "string" then
		return nil
	end
	local id, tier = string.match(key, "^(%a+):(%d+)$")
	local material = WeaponConfig.Materials[tonumber(tier) or 0]
	for _, kind in WeaponConfig.Types do
		if kind.id == id and material then
			return {
				key = id .. ":" .. tonumber(tier),
				kind = kind,
				material = material,
				name = material.name .. " " .. kind.name,
				damage = math.floor(kind.damage * material.power + 0.5),
				speed = kind.speed * material.haste,
				range = kind.range,
				targets = kind.targets,
				knock = kind.knock,
				price = math.floor(material.price * kind.cost + 0.5),
			}
		end
	end
	return nil
end

return WeaponConfig
