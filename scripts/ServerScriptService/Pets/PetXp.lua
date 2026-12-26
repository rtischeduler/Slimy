local PetXp = {}

local pending = {}

function PetXp.add(player, amount)
	pending[player] = (pending[player] or 0) + amount
end

function PetXp.take(player)
	local amount = pending[player] or 0
	pending[player] = nil
	return amount
end

return PetXp
