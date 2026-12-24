local PetState = {}

function PetState.new(rarity, segment)
	local health = 75 + 25 * rarity
	return { health = health, max = health, damage = 10 + 5 * rarity, segment = segment, dead = false }
end

function PetState.hurt(state, amount)
	if state.dead then
		return
	end
	state.health = math.max(state.health - amount, 0)
	state.dead = state.health == 0
end

function PetState.enter(state, segment)
	if segment <= state.segment then
		return false
	end
	state.segment = segment
	state.health = state.max
	state.dead = false
	return true
end

return PetState
