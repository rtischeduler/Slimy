local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Slimes = ReplicatedStorage:WaitForChild("Slimes")
local SlimeKinds = require(Slimes:WaitForChild("SlimeKinds"))
local SlimeMotion = require(Slimes:WaitForChild("SlimeMotion"))
local PetConfig = require(Slimes:WaitForChild("PetConfig"))
local PetState = require(script.Parent:WaitForChild("PetState"))
local Upgrades = require(ReplicatedStorage:WaitForChild("Upgrades"):WaitForChild("UpgradeConfig"))

local HUNT = 22
local REACH = 9
local RETALIATE = 5
local SPIT_RANGE = 30
local SPIT_SPEED = 60
local LEAP = 15
local DANGER = 2.5 -- gap at which a pet backs off
local RETREAT = 10
local RETREAT_COOLDOWN = 4
local COOLDOWNS = { Normal = 0.6, Bouncer = 1.1, Spitter = 1.3 }
local SLOTS = {
	Vector3.new(3, -3, 4), Vector3.new(-3, -3, 4), Vector3.new(0, -3, 7),
	Vector3.new(6, -3, 6), Vector3.new(-6, -3, 6), Vector3.new(0, -3, 10),
}

local PetCombat = {}

local folder = Instance.new("Folder")
folder.Name = "Pets"
folder.Parent = workspace

local pets = {}
local states = {}
local bodies = {} -- the root each pet belongs to; a new one means a respawn
local away = {} -- when each owner stopped being alive
local LINGER = 0.8 -- the death screen covers the pet before it goes

local function flat(vector)
	return Vector3.new(vector.X, 0, vector.Z)
end

local function hop(pet, to, delay, duration, height, reverse)
	local config = pet.config
	local from = config:GetAttribute("To")
	local now = workspace:GetServerTimeNow()
	config:SetAttribute("Reverse", reverse == true)
	SlimeMotion.begin(config, from)
	config:SetAttribute("To", to)
	config:SetAttribute("HopTime", duration)
	config:SetAttribute("HopHeight", height)
	config:SetAttribute("HopStart", now + delay)
	pet.nextHop = now + delay + duration
end

local function discard(player)
	for _, pet in ipairs(pets[player] or {}) do
		pet.config:Destroy()
	end
	pets[player] = nil
end

local function sync(pet)
	pet.config:SetAttribute("Health", pet.state.health)
	pet.config:SetAttribute("Dead", pet.state.dead)
end

local function fortify(player, state)
	local max = math.floor(state.base * Upgrades.value(player, "PetHealth") + 0.5)
	if state.max == max then
		return false
	end
	state.health = math.floor(state.health * max / state.max + 0.5)
	state.max = max
	return true
end

local function shape(value)
	local list = {}
	for _, entry in string.split(value, ";") do
		table.insert(list, PetConfig.loose(entry))
	end
	return table.concat(list, ";")
end

local function train(state, xp)
	local boost = PetConfig.levelBoost(PetConfig.level(xp))
	state.base = math.floor(state.core * boost)
	state.damage = state.power * boost
end

local function create(player, root, value, segment)
	states[player] = states[player] or {}
	local list, seen = {}, {}
	for slot, entry in string.split(value, ";") do
		local data = string.split(entry, "|")
		local kinds = SlimeKinds[data[1]]
		local kind = kinds and kinds[tonumber(data[2])]
		if not kind then
			continue
		end
		local variant = data[5] or "Normal"
		local size = PetConfig.size(data[6])
		local count = math.clamp(tonumber(data[7]) or 1, 1, #PetConfig.Groups)
		local group = PetConfig.Groups[count]
		local identity = PetConfig.loose(entry)
		seen[identity] = (seen[identity] or 0) + 1

		for index = 1, count do
			local key = identity .. "#" .. seen[identity] .. "#" .. index
			local state = states[player][key]
			if not state then
				state = PetState.new(tonumber(data[4]) or 1, segment)
				state.max = math.floor(state.max * size.health * group.health)
				state.health = state.max
				local strength = PetConfig.strength(data[1])
				state.max = math.floor(state.max * strength)
				state.health = state.max
				local boost = PetConfig.starBoost(tonumber(data[8]))
				state.core = math.floor(state.max * boost)
				state.power = state.damage * size.damage * group.damage * strength * boost
				state.base = state.core
				state.max = state.core
				state.health = state.core
				states[player][key] = state
			end

			train(state, tonumber(data[9]))
			fortify(player, state)

			local config = Instance.new("Configuration")
			config.Name = "Pet"
			local offset = SLOTS[#list + 1]
			local position = root.CFrame:PointToWorldSpace(offset)
			local scale = kind.scale * 0.42 * size.scale
			for name, attribute in {
				Owner = player.UserId,
				Biome = data[1],
				Kind = tonumber(data[2]),
				Face = data[3],
				Variant = variant,
				Slot = slot,
				Scale = scale,
				MaxHealth = state.max,
				Health = state.health,
				Dead = state.dead,
				To = position,
				HopTime = 0.2,
				HopHeight = 0,
				HopStart = 0,
				Reverse = false,
			} do
				config:SetAttribute(name, attribute)
			end
			config.Parent = folder

			table.insert(list, {
				config = config,
				state = state,
				order = slot,
				variant = variant,
				speed = size.speed * group.speed,
				slot = offset,
				color = PetConfig.look(kind, variant).color,
				radius = 2.7 * scale,
				nextHop = 0,
				nextAttack = 0,
				nextRetreat = 0,
			})
		end
	end
	list.value = value
	list.shape = shape(value)
	pets[player] = list
	return list
end

local function hurt(pet, amount)
	local config = pet.config
	if (config:GetAttribute("ShieldUntil") or 0) > workspace:GetServerTimeNow() then
		local left = config:GetAttribute("ShieldHealth") or 0
		local blocked = math.min(left, amount)
		amount -= blocked
		config:SetAttribute("ShieldHealth", left - blocked)
		if left - blocked <= 0 then
			config:SetAttribute("ShieldUntil", 0)
		end
	end
	PetState.hurt(pet.state, amount)
	if pet.state.dead then
		pet.strike = nil
	end
	sync(pet)
end

-- bounce away from a slime that is too close, staying near the owner
local function retreat(pet, root, from, now, world, dodge)
	if now < pet.nextRetreat then
		return false
	end
	local threat, closest = nil, DANGER
	for slime in world.alive do
		local offset = from - SlimeMotion.sample(slime.config, now)
		local gap = flat(offset).Magnitude - slime.radius - pet.radius
		if gap < closest and math.abs(offset.Y) < 6 then
			threat, closest = flat(offset), gap
		end
	end
	if not threat then
		return false
	end
	local away = if threat.Magnitude > 0.1 then threat.Unit else -root.CFrame.LookVector
	for _, angle in { 0, 60, -60, 110, -110 } do
		local direction = CFrame.Angles(0, math.rad(angle), 0):VectorToWorldSpace(away)
		local spot = from + direction * RETREAT
		local floor = world.ground(spot.X, spot.Z)
		if floor and math.abs(floor.Y - from.Y) < 6 and flat(floor - root.Position).Magnitude < 35 then
			pet.nextRetreat = now + RETREAT_COOLDOWN * (1 - dodge * 1.5)
			hop(pet, floor, 0, 0.35, 4.5, true)
			return true
		end
	end
	return false
end

local function move(pet, player, root, now, world)
	local from = pet.config:GetAttribute("To")
	local speed = pet.speed * Upgrades.value(player, "PetSpeed")
	local power = Upgrades.value(player, "PetDamage") * PetConfig.bonus(player, "damage")
	local cooldown = (COOLDOWNS[pet.variant] or COOLDOWNS.Normal) / speed

	local strike = pet.strike
	if strike then
		pet.strike = nil
		local slime = strike.slime
		if world.alive[slime] then
			local position = SlimeMotion.sample(slime.config, now)
			if flat(position - from).Magnitude < slime.radius + 3 then
				world.damage(slime, strike.damage, strike.origin, player)
				if world.alive[slime] then
					world.ignite(player, slime)
				end
				hurt(pet, RETALIATE)
			end
		end
		if not pet.state.dead then
			hop(pet, strike.origin, 0, 0.3 / speed, 2, true)
			pet.nextAttack = now + 0.3 / speed + cooldown
		end
		return
	end

	local home = root.CFrame:PointToWorldSpace(pet.slot)
	if (home - from).Magnitude > 60 then
		pet.config:SetAttribute("To", home)
		hop(pet, home, 0, 0.2, 0)
		return
	end

	local goal, target = home, nil
	if not pet.state.dead then
		if retreat(pet, root, from, now, world, Upgrades.value(player, "PetDodge") / 100) then
			return
		end
		local best = if pet.variant == "Spitter" then SPIT_RANGE else HUNT
		for slime in world.alive do
			local position = SlimeMotion.sample(slime.config, now)
			local distance = flat(position - root.Position).Magnitude
			if slime.segment == pet.segment and distance < best and math.abs(position.Y - root.Position.Y) < 9 then
				best, target, goal = distance, slime, position
			end
		end
	end

	local offset = goal - from
	local distance = flat(offset).Magnitude

	if target and pet.variant == "Spitter" then
		if distance <= SPIT_RANGE then
			local origin = from + Vector3.new(0, pet.radius + 1, 0)
			local aim = goal + Vector3.new(0, target.radius * 0.6, 0)
			if now >= pet.nextAttack and world.clear(origin, aim) then
				pet.nextAttack = now + cooldown
				world.petSpit(origin, aim, (aim - origin).Magnitude / SPIT_SPEED, target, pet.state.damage * power, player, pet.color)
			end
			-- shoot from beside the owner rather than charging in
			goal, target = home, nil
			offset = goal - from
			distance = flat(offset).Magnitude
		end
	end

	local bouncer = pet.variant == "Bouncer"
	if target and distance <= (if bouncer then LEAP else REACH) then
		if now >= pet.nextAttack then
			local toward = if distance > 0.1 then flat(offset).Unit else Vector3.zero
			local impact = goal - toward * target.radius * 0.6
			hop(pet, impact, 0.08 / speed, (if bouncer then 0.4 else 0.26) / speed, if bouncer then 7 else 3)
			pet.strike = { slime = target, origin = from, damage = pet.state.damage * power * (if bouncer then 1.4 else 1) }
		end
		return
	end

	if distance > 1.5 then
		local spot = from + offset.Unit * math.min(offset.Magnitude, 8 * speed)
		local floor = world.ground(spot.X, spot.Z) or Vector3.new(spot.X, home.Y, spot.Z)
		if pet.state.dead then
			hop(pet, floor, 0.08, 0.32, 0)
		else
			hop(pet, floor, 0.08 / speed, 0.24 / speed, if bouncer then 3.5 else 1.6)
		end
	end
end

-- living pets, shaped like player targets so slimes can hunt them
function PetCombat.foes(now)
	local list = {}
	for player, members in pets do
		for _, pet in ipairs(members) do
			if not pet.state.dead and not player:GetAttribute("Paused") then
				local position = SlimeMotion.sample(pet.config, now) + Vector3.new(0, 1.5, 0)
				table.insert(list, {
					pet = true,
					segment = pet.segment,
					radius = pet.radius,
					root = { Position = position, AssemblyLinearVelocity = Vector3.zero, Parent = pet.config },
					hurt = function(amount)
						if math.random() * 100 < Upgrades.value(player, "PetDodge") then
							return
						end
						hurt(pet, amount)
					end,
				})
			end
		end
	end
	return list
end

-- a player's living pets, for abilities
function PetCombat.living(player, now)
	local list = {}
	for _, pet in ipairs(pets[player] or {}) do
		if not pet.state.dead then
			table.insert(list, { pet = pet, position = SlimeMotion.sample(pet.config, now) })
		end
	end
	return list
end

-- returns false if the pet was already at full health
function PetCombat.heal(pet, amount)
	local state = pet.state
	if state.dead or state.health >= state.max then
		return false
	end
	state.health = math.min(state.health + amount, state.max)
	sync(pet)
	return true
end

function PetCombat.shield(pet, amount, ends)
	pet.config:SetAttribute("ShieldHealth", amount)
	pet.config:SetAttribute("ShieldUntil", ends)
end

function PetCombat.reset(player)
	discard(player)
	states[player] = nil
	away[player] = nil
end

function PetCombat.step(targets, now, world)
	local present = {}
	for _, entry in targets do
		local player, root = entry.player, entry.root
		if bodies[player] and bodies[player] ~= root then
			discard(player)
			states[player] = nil
		end
		bodies[player] = root
		local value = player:GetAttribute("Pet")
		if not value then
			continue
		end
		present[player] = true
		local segment = world.segmentAt(root.Position.Z)
		local members = pets[player]
		if members and members.value ~= value then
			if members.shape ~= shape(value) then
				discard(player)
				members = nil
			else
				local entries = string.split(value, ";")
				for _, pet in ipairs(members) do
					train(pet.state, tonumber(string.split(entries[pet.order], "|")[9]))
				end
				members.value = value
			end
		end
		members = members or create(player, root, value, segment)
		if not members then
			continue
		end

		for _, state in states[player] do
			PetState.enter(state, segment)
		end

		for _, pet in ipairs(members) do
			pet.segment = segment
			if fortify(player, pet.state) then
				pet.config:SetAttribute("MaxHealth", pet.state.max)
			end
			if pet.state.health ~= pet.config:GetAttribute("Health") then
				sync(pet)
			end
			if now >= pet.nextHop and not player:GetAttribute("Paused") then
				move(pet, player, root, now, world)
			end
		end
	end

	for player in pets do
		if present[player] then
			away[player] = nil
		else
			away[player] = away[player] or now
			if now - away[player] >= LINGER then
				discard(player)
				away[player] = nil
			end
		end
	end
end

Players.PlayerRemoving:Connect(function(player)
	discard(player)
	states[player] = nil
	bodies[player] = nil
	away[player] = nil
end)

return PetCombat
