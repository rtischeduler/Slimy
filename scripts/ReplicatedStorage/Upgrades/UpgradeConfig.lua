local PetConfig = require(game:GetService("ReplicatedStorage"):WaitForChild("Slimes"):WaitForChild("PetConfig"))

local rgb = Color3.fromRGB

local UpgradeConfig = {
	MaxLevel = 10,
	List = {
		{ id = "WalkSpeed", name = "Walk Speed", base = 16, step = 1, price = 40, format = "%.0f", color = rgb(130, 210, 255) },
		{ id = "JumpHeight", name = "Jump Height", base = 7.2, step = 0.5, price = 40, format = "%.1f", color = rgb(160, 235, 150) },
		{ id = "Damage", name = "Damage", base = 1, step = 0.1, price = 100, format = "%.1fx", color = rgb(255, 140, 130) },
		{ id = "Health", name = "Health", base = 100, step = 10, price = 60, format = "%.0f", color = rgb(255, 110, 140) },
		{ id = "PetSpeed", name = "Pet Speed", base = 1, step = 0.05, price = 50, format = "%.2fx", color = rgb(150, 190, 255) },
		{ id = "PetDamage", name = "Pet Damage", base = 1, step = 0.1, price = 75, format = "%.1fx", color = rgb(255, 180, 110) },
		{ id = "PetDodge", name = "Pet Dodge", base = 0, step = 3, price = 60, format = "%.0f%%", color = rgb(214, 170, 255) },
		{ id = "PetHealth", name = "Pet Health", base = 1, step = 0.1, price = 60, format = "%.1fx", color = rgb(255, 150, 190) },
		{ id = "CoinMagnet", name = "Coin Magnet", base = 1, step = 0.2, price = 50, format = "%.1fx", color = rgb(255, 215, 90) },
	},
}

function UpgradeConfig.get(id)
	for _, upgrade in UpgradeConfig.List do
		if upgrade.id == id then
			return upgrade
		end
	end
	return nil
end

function UpgradeConfig.attribute(id)
	return "Upgrade_" .. id
end

function UpgradeConfig.level(player, id)
	return math.clamp(player:GetAttribute(UpgradeConfig.attribute(id)) or 0, 0, UpgradeConfig.MaxLevel)
end

function UpgradeConfig.valueAt(upgrade, level)
	return upgrade.base + upgrade.step * level
end

function UpgradeConfig.value(player, id)
	return UpgradeConfig.valueAt(UpgradeConfig.get(id), UpgradeConfig.level(player, id))
end

function UpgradeConfig.cost(upgrade, level)
	return upgrade.price * level
end

function UpgradeConfig.damage(player, amount)
	return math.floor(amount * UpgradeConfig.value(player, "Damage") * PetConfig.bonus(player, "damage") + 0.5)
end

return UpgradeConfig
