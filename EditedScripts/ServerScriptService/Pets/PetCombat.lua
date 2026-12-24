local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Slimes = ReplicatedStorage:WaitForChild("Slimes")
local SlimeKinds = require(Slimes:WaitForChild("SlimeKinds"))
local SlimeMotion = require(Slimes:WaitForChild("SlimeMotion"))
local PetState = require(script.Parent:WaitForChild("PetState"))

local HUNT = 22
local REACH = 9
local RETALIATE = 10
local TOUCH = 6
local COOLDOWN = 0.5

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
	local pet = pets[player]
	if pet then
		pet.config:Destroy()
		pets[player] = nil
	end
end

local function sync(pet)
	pet.config:SetAttribute("Health", pet.state.health)
	pet.config:SetAttribute("Dead", pet.state.dead)
end

local function create(player, root, value, segment)
	local data = string.split(value, "|")
	local kinds = SlimeKinds[data[1]]
	local kind = kinds and kinds[tonumber(data[2])]
	if not kind then
		return nil
	end
	states[player] = states[player] or {}
	local state = states[player][value]
	if not state then
		state = PetState.new(tonumber(data[4]) or 1, segment)
		states[player][value] = state
	end

	local config = Instance.new("Configuration")
	config.Name = "Pet"
	local position = root.Position - Vector3.new(0, 3, 0)
	local scale = kind.scale * 0.42
	for key, attribute in {
		Owner = player.UserId,
		Biome = data[1],
		Kind = tonumber(data[2]),
		Face = data[3],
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
		config:SetAttribute(key, attribute)
	end
	config.Parent = folder

	local pet = { config = config, value = value, state = state, radius = 2.7 * scale, nextHop = 0, nextAttack = 0, touched = 0 }
	pets[player] = pet
	return pet
end

local function hurt(pet, amount)
	PetState.hurt(pet.state, amount)
	if pet.state.dead then
		pet.strike = nil
	end
	sync(pet)
end

local function move(pet, root, now, world)
	local from = pet.config:GetAttribute("To")

	local strike = pet.strike
	if strike then
		pet.strike = nil
		local slime = strike.slime
		if world.alive[slime] then
			local position = SlimeMotion.sample(slime.config, now)
			if flat(position - from).Magnitude < slime.radius + 3 then
				world.damage(slime, pet.state.damage, strike.origin, strike.player)
				hurt(pet, RETALIATE)
			end
		end
		if not pet.state.dead then
			hop(pet, strike.origin, 0, 0.3, 2, true)
			pet.nextAttack = now + 0.3 + COOLDOWN
		end
		return
	end

	local home = root.CFrame:PointToWorldSpace(Vector3.new(3, -3, 4))
	local goal, target = home, nil
	if not pet.state.dead then
		local best = HUNT
		for slime in world.alive do
			local position = SlimeMotion.sample(slime.config, now)
			local distance = flat(position - root.Position).Magnitude
			if distance < best and math.abs(position.Y - root.Position.Y) < 9 then
				best, target = distance, slime
				goal = position
			end
		end
	end

	local offset = goal - from
	local distance = flat(offset).Magnitude
	if (home - from).Magnitude > 60 then
		pet.config:SetAttribute("To", home)
		hop(pet, home, 0, 0.2, 0)
		return
	end

	if target and distance <= REACH then
		if now >= pet.nextAttack then
			local away = if distance > 0.1 then flat(offset).Unit else Vector3.zero
			local impact = goal - away * target.radius * 0.6
			hop(pet, impact, 0.08, 0.26, 3)
			pet.strike = { slime = target, origin = from, player = Players:GetPlayerByUserId(pet.config:GetAttribute("Owner")) }
		end
		return
	end

	if distance > 1.5 then
		local spot = from + offset.Unit * math.min(offset.Magnitude, 8)
		local floor = world.ground(spot.X, spot.Z) or Vector3.new(spot.X, home.Y, spot.Z)
		hop(pet, floor, 0.08, if pet.state.dead then 0.32 else 0.24, if pet.state.dead then 0 else 1.6)
	end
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
		local pet = pets[player]
		if pet and pet.value ~= value then
			discard(player)
			pet = nil
		end
		pet = pet or create(player, root, value, segment)
		if not pet then
			continue
		end

		for _, state in states[player] do
			if PetState.enter(state, segment) and state == pet.state then
				sync(pet)
			end
		end

		if now >= pet.nextHop then
			move(pet, root, now, world)
		end

		if not pet.state.dead and not pet.strike and now - pet.touched >= 1 then
			local position = SlimeMotion.sample(pet.config, now)
			for slime in world.alive do
				local offset = SlimeMotion.sample(slime.config, now) - position
				if flat(offset).Magnitude < slime.radius + pet.radius and math.abs(offset.Y) < 5 then
					pet.touched = now
					hurt(pet, TOUCH)
					break
				end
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
