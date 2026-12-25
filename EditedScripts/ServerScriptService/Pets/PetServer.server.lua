local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local CoinService = require(ServerScriptService:WaitForChild("Coins"):WaitForChild("CoinService"))
local Slimes = ReplicatedStorage:WaitForChild("Slimes")
local SlimeKinds = require(Slimes:WaitForChild("SlimeKinds"))
local PetConfig = require(Slimes:WaitForChild("PetConfig"))

local TEAM = 2

local storeOk, store = pcall(function()
	return DataStoreService:GetDataStore("PlayerPets_v1")
end)
if not storeOk then
	store = nil
end

local buy = Instance.new("RemoteFunction")
buy.Name = "BuyPetJar"
buy.Parent = ReplicatedStorage

local equipRemote = Instance.new("RemoteEvent")
equipRemote.Name = "EquipPet"
equipRemote.Parent = ReplicatedStorage

local best = Instance.new("RemoteEvent")
best.Name = "EquipBest"
best.Parent = ReplicatedStorage

local rng = Random.new()
local sessions = {}

local function encode(pet)
	-- pets saved before variants existed are plain singles
	return table.concat({ pet.biome, pet.kind, pet.face, pet.rarity, pet.type or "Normal", pet.size or "Normal", pet.count or 1 }, "|")
end

local function owned(session)
	local list = table.clone(session.stored)
	table.move(session.unsaved, 1, #session.unsaved, #list + 1, list)
	return list
end

-- saves from before teams hold a single pet under `equipped`
local function teamOf(data)
	return table.clone(data.team or { data.equipped })
end

-- rough strength: damage rate times total health, spitters favoured for their range
local function power(pet)
	local size = PetConfig.size(pet.size)
	local count = pet.count or 1
	local group = PetConfig.Groups[count]
	local weight = if pet.type == "Spitter" then 1.3 elseif pet.type == "Bouncer" then 1.1 else 1
	local damage = (10 + 5 * pet.rarity) * size.damage * group.damage * count * size.speed * group.speed * weight
	local health = (75 + 25 * pet.rarity) * size.health * group.health * count
	local strength = PetConfig.strength(pet.biome)
	return damage * strength * math.sqrt(health * strength)
end

local function publish(player, session)
	local list = {}
	for _, pet in owned(session) do
		table.insert(list, encode(pet))
	end
	player:SetAttribute("PetInventory", table.concat(list, ";"))
	local team = {}
	for _, pet in session.equipped do
		table.insert(team, encode(pet))
	end
	player:SetAttribute("Pet", if #team > 0 then table.concat(team, ";") else nil)
	local found = {}
	for _, pet in owned(session) do
		found[pet.biome] = true
	end
	for _, set in PetConfig.Sets do
		player:SetAttribute(set.attribute, PetConfig.collected(set, found) == #set.biomes)
	end
end

local function save(player)
	local session = sessions[player]
	if not session or not store then
		return true
	end
	while session.saving do
		task.wait()
	end
	local count = #session.unsaved
	local changes = session.changes
	if count == 0 and changes == session.savedChanges then
		return true
	end
	session.saving = true
	local added = table.move(session.unsaved, 1, count, 1, {})
	local equipped = table.clone(session.equipped)
	local ok, result = pcall(function()
		return store:UpdateAsync("p" .. player.UserId, function(old)
			local data = old or { owned = {} }
			local list = table.clone(data.owned)
			table.move(added, 1, #added, #list + 1, list)
			local keep = if changes > 0 then equipped else teamOf(data)
			-- `equipped` stays readable by servers still running the old script
			return { owned = list, team = keep, equipped = keep[1] }
		end)
	end)
	if ok then
		for _ = 1, count do
			table.remove(session.unsaved, 1)
		end
		session.stored = result.owned
		session.synced = true
		session.savedChanges = changes
		if session.changes == 0 then
			session.equipped = teamOf(result)
		end
		publish(player, session)
	else
		warn("Pet save failed: " .. tostring(result))
	end
	session.saving = false
	return ok
end

local function join(player)
	local session = { stored = {}, unsaved = {}, equipped = {}, changes = 0, savedChanges = 0 }
	sessions[player] = session
	publish(player, session)
	if not store then
		return
	end
	for attempt = 1, 4 do
		local ok, data = pcall(function()
			return store:GetAsync("p" .. player.UserId)
		end)
		if ok then
			if data and not session.synced then
				session.stored = data.owned or {}
				if session.changes == 0 then
					session.equipped = teamOf(data)
				end
				publish(player, session)
			end
			return
		end
		task.wait(attempt * 2)
	end
end

local function flush(player)
	for attempt = 1, 4 do
		if save(player) then
			break
		end
		task.wait(attempt)
	end
	sessions[player] = nil
end

buy.OnServerInvoke = function(player, choice)
	local jar = type(choice) == "number" and PetConfig.Jars[choice]
	if not jar then
		return nil, "Unknown jar"
	end
	local session = sessions[player]
	if not session or session.busy then
		return nil, "Please wait"
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if jar.world == 2 and (not root or player:GetAttribute("Flying") or not PetConfig.jarOpen(jar, root.Position.Z)) then
		return nil, "World 2 only"
	end
	if not CoinService.spend(player, jar.price) then
		return nil, "Not enough coins"
	end
	session.busy = true
	local biomes = PetConfig.jarBiomes(jar)
	local biome = biomes[rng:NextInteger(1, #biomes)]
	local pet = {
		biome = biome,
		kind = rng:NextInteger(1, #SlimeKinds[biome]),
		face = PetConfig.Faces[rng:NextInteger(1, #PetConfig.Faces)],
		rarity = PetConfig.rarity(jar.odds, rng:NextNumber(0, 100)),
	}
	for key, value in PetConfig.variant(jar.luck, rng) do
		pet[key] = value
	end
	table.insert(session.unsaved, pet)
	publish(player, session)
	task.spawn(save, player)
	task.delay(5, function()
		session.busy = false
	end)
	return pet
end

equipRemote.OnServerEvent:Connect(function(player, value, on)
	local session = sessions[player]
	if not session or type(value) ~= "string" then
		return
	end
	local team = session.equipped
	if on == true then
		local used = 0
		for _, pet in team do
			if encode(pet) == value then
				used += 1
			end
		end
		-- a second copy can only be equipped if a second copy is owned
		for _, pet in owned(session) do
			if encode(pet) == value then
				if used == 0 then
					table.insert(team, pet)
					if #team > TEAM then
						table.remove(team, 1)
					end
					session.changes += 1
					publish(player, session)
					return
				end
				used -= 1
			end
		end
	else
		for index, pet in team do
			if encode(pet) == value then
				table.remove(team, index)
				session.changes += 1
				publish(player, session)
				return
			end
		end
	end
end)

best.OnServerEvent:Connect(function(player)
	local session = sessions[player]
	if not session then
		return
	end
	local list = owned(session)
	if #list == 0 then
		return
	end
	table.sort(list, function(a, b)
		return power(a) > power(b)
	end)
	session.equipped = table.move(list, 1, math.min(TEAM, #list), 1, {})
	session.changes += 1
	publish(player, session)
end)

Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(flush)
for _, player in Players:GetPlayers() do
	task.spawn(join, player)
end

task.spawn(function()
	while true do
		task.wait(60)
		for player in sessions do
			task.spawn(save, player)
		end
	end
end)

game:BindToClose(function()
	for player in sessions do
		task.spawn(flush, player)
	end
	while next(sessions) do
		task.wait()
	end
end)
