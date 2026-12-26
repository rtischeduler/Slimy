local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local CoinService = require(ServerScriptService:WaitForChild("Coins"):WaitForChild("CoinService"))
local Slimes = ReplicatedStorage:WaitForChild("Slimes")
local SlimeKinds = require(Slimes:WaitForChild("SlimeKinds"))
local PetConfig = require(Slimes:WaitForChild("PetConfig"))
local PetTrade = require(script.Parent:WaitForChild("PetTrade"))
local TradeRoom = require(script.Parent:WaitForChild("TradeRoom"))
local PetXp = require(script.Parent:WaitForChild("PetXp"))

local TEAM = 2

local storeOk, store = pcall(function()
	return DataStoreService:GetDataStore("PlayerPets_v1")
end)
if not storeOk then
	store = nil
end

local ledgerOk, ledger = pcall(function()
	return DataStoreService:GetDataStore("PetTrades_v1")
end)
if not ledgerOk then
	ledger = nil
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

local fuseRemote = Instance.new("RemoteFunction")
fuseRemote.Name = "FusePet"
fuseRemote.Parent = ReplicatedStorage

local levelRemote = Instance.new("RemoteEvent")
levelRemote.Name = "PetLevelUp"
levelRemote.Parent = ReplicatedStorage

local rng = Random.new()
local sessions = {}

local encode = PetTrade.encode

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
	local strength = PetConfig.strength(pet.biome) * PetConfig.starBoost(pet.star) * PetConfig.levelBoost(PetConfig.level(pet.xp))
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

local function prune(session)
	local free = owned(session)
	local team = {}
	local function claim(matches)
		for index, pet in free do
			if matches(pet) then
				table.remove(free, index)
				return pet
			end
		end
		return nil
	end
	for _, member in session.equipped do
		local key = encode(member)
		local found = claim(function(pet)
			return pet == member
		end) or claim(function(pet)
			return encode(pet) == key
		end) or claim(function(pet)
			return PetConfig.loose(encode(pet)) == PetConfig.loose(key)
		end)
		if found then
			table.insert(team, found)
		end
	end
	if #team ~= #session.equipped then
		session.changes += 1
	end
	session.equipped = team
end

local function replay(list, edits)
	for _, change in edits do
		for _, pet in list do
			if encode(pet) == change.from then
				pet.xp = math.min((pet.xp or 0) + change.amount, PetConfig.MaxXp)
				break
			end
		end
	end
end

local function apply(player, session, data)
	session.stored = data.owned
	replay(session.stored, session.edits)
	session.synced = true
	session.loaded = true
	session.escrow = data.escrow ~= nil and next(data.escrow) ~= nil
	if session.changes == 0 then
		session.equipped = teamOf(data)
	end
	prune(session)
	publish(player, session)
end

local function recover(player, session)
	if session.saving or not store or not ledger then
		return
	end
	session.saving = true
	local data = PetTrade.recover(store, ledger, "p" .. player.UserId)
	if data then
		apply(player, session, data)
	end
	session.saving = false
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
	if count == 0 and changes == session.savedChanges and #session.edits == 0 then
		return true
	end
	session.saving = true
	local added = table.move(session.unsaved, 1, count, 1, {})
	local equipped = table.clone(session.equipped)
	local edits = session.edits
	session.edits = {}
	local ok, result = pcall(function()
		return store:UpdateAsync("p" .. player.UserId, function(old)
			local data = old or { owned = {} }
			local list = table.clone(data.owned)
			replay(list, edits)
			table.move(added, 1, #added, #list + 1, list)
			local keep = if changes > 0 then equipped else teamOf(data)
			-- `equipped` stays readable by servers still running the old script
			return { owned = list, team = keep, equipped = keep[1], escrow = data.escrow }
		end)
	end)
	if ok then
		for _ = 1, count do
			table.remove(session.unsaved, 1)
		end
		session.savedChanges = changes
		apply(player, session, result)
	else
		table.move(session.edits, 1, #session.edits, #edits + 1, edits)
		session.edits = edits
		warn("Pet save failed: " .. tostring(result))
	end
	session.saving = false
	return ok
end

local award

local function join(player)
	local session = { stored = {}, unsaved = {}, equipped = {}, changes = 0, savedChanges = 0, edits = {} }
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
				data.owned = data.owned or {}
				session.stored = data.owned
				session.escrow = data.escrow ~= nil and next(data.escrow) ~= nil
				if session.changes == 0 then
					session.equipped = teamOf(data)
				end
				prune(session)
				publish(player, session)
			end
			session.loaded = true
			if session.escrow then
				recover(player, session)
			end
			return
		end
		task.wait(attempt * 2)
	end
end

local function flush(player)
	award(player)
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

function award(player)
	local session = sessions[player]
	if not session or session.saving or session.escrow then
		return
	end
	local amount = PetXp.take(player)
	if amount == 0 then
		return
	end
	prune(session)
	local saved = {}
	for _, pet in session.stored do
		saved[pet] = true
	end
	local gained = false
	for _, pet in session.equipped do
		local before = pet.xp or 0
		local after = math.min(before + amount, PetConfig.MaxXp)
		if not saved[pet] or after == before then
			continue
		end
		local from = encode(pet)
		pet.xp = after
		local merged = false
		for _, change in session.edits do
			if change.to == from then
				change.amount += after - before
				change.to = encode(pet)
				merged = true
				break
			end
		end
		if not merged then
			table.insert(session.edits, { from = from, to = encode(pet), amount = after - before })
		end
		gained = true
		local level = PetConfig.level(after)
		if level > PetConfig.level(before) then
			levelRemote:FireClient(player, pet.biome, pet.kind, level)
		end
	end
	if gained then
		session.changes += 1
		publish(player, session)
	end
end

local function fuse(data, entry)
	local target = string.split(entry, "|")
	local function group(pet)
		local parts = string.split(encode(pet), "|")
		return table.concat({ parts[1], parts[2], parts[5], parts[6], parts[7], parts[8] }, "|")
	end
	local wanted = table.concat({ target[1], target[2], target[5], target[6], target[7], target[8] }, "|")
	local chosen, others = nil, {}
	for _, pet in data.owned do
		if group(pet) ~= wanted then
			continue
		end
		if not chosen and encode(pet) == entry then
			chosen = pet
		else
			table.insert(others, pet)
		end
	end
	if not chosen or #others < PetConfig.FuseCount - 1 or (chosen.star or 0) >= PetConfig.MaxStar then
		return nil
	end
	table.sort(others, function(a, b)
		if a.rarity ~= b.rarity then
			return a.rarity < b.rarity
		end
		return (a.xp or 0) < (b.xp or 0)
	end)
	local result = table.clone(chosen)
	result.star = (chosen.star or 0) + 1
	result.xp = chosen.xp or 0
	local used = { chosen }
	for index = 1, PetConfig.FuseCount - 1 do
		local pet = others[index]
		result.rarity = math.max(result.rarity, pet.rarity)
		result.xp += pet.xp or 0
		table.insert(used, pet)
	end
	result.xp = math.min(result.xp, PetConfig.MaxXp)
	for _, pet in used do
		table.remove(data.owned, table.find(data.owned, pet))
	end
	table.insert(data.owned, result)
	return result
end

fuseRemote.OnServerInvoke = function(player, entry)
	local session = sessions[player]
	if type(entry) ~= "string" or not session or not session.loaded or session.escrow or not store then
		return false, "Please wait"
	end
	if session.fusing then
		return false, "Please wait"
	end
	session.fusing = true
	local message = "Pets could not be saved, try again"
	local done = false
	if save(player) then
		while session.saving do
			task.wait()
		end
		if sessions[player] == session and not session.escrow then
			session.saving = true
			local made = nil
			local ok, data = pcall(function()
				return store:UpdateAsync("p" .. player.UserId, function(old)
					made = old and fuse(old, entry)
					return if made then old else nil
				end)
			end)
			if ok and data and made then
				local before = #session.equipped
				apply(player, session, data)
				if #session.equipped < before then
					for _, pet in session.stored do
						if encode(pet) == encode(made) and not table.find(session.equipped, pet) then
							table.insert(session.equipped, pet)
							break
						end
					end
					session.changes += 1
					publish(player, session)
				end
				done, message = true, "Fused!"
			elseif ok then
				message = "You need 3 matching pets"
			else
				warn("Fuse failed: " .. tostring(data))
			end
			session.saving = false
			task.spawn(save, player)
		end
	end
	task.delay(2, function()
		session.fusing = false
	end)
	return done, message
end

local function watch(player)
	player:GetAttributeChangedSignal("Paused"):Connect(function()
		if player:GetAttribute("Paused") then
			award(player)
		end
	end)
end

Players.PlayerAdded:Connect(watch)
for _, player in Players:GetPlayers() do
	watch(player)
end

task.spawn(function()
	while true do
		task.wait(5)
		for player in sessions do
			if not player:GetAttribute("Paused") then
				award(player)
			end
		end
	end
end)

local function inventory(player)
	local session = sessions[player]
	if not session or not session.loaded or session.escrow or not store or not ledger then
		return nil
	end
	local list = {}
	for _, pet in owned(session) do
		table.insert(list, encode(pet))
	end
	return list
end

local function trade(first, second, giveFirst, giveSecond)
	if not save(first) or not save(second) then
		return false, "Pets could not be saved, try again"
	end
	local a, b = sessions[first], sessions[second]
	if not a or not b then
		return false, "Your partner left"
	end
	while a.saving or b.saving do
		task.wait()
	end
	if sessions[first] ~= a or sessions[second] ~= b then
		return false, "Your partner left"
	end
	a.saving, b.saving = true, true
	local ran, status, dataA, dataB = pcall(
		PetTrade.execute,
		store,
		ledger,
		game:GetService("HttpService"):GenerateGUID(false),
		"p" .. first.UserId,
		"p" .. second.UserId,
		giveFirst,
		giveSecond
	)
	if ran then
		if dataA then
			apply(first, a, dataA)
		end
		if dataB then
			apply(second, b, dataB)
		end
	else
		warn("Trade failed: " .. tostring(status))
		a.escrow, b.escrow = true, true
	end
	a.saving, b.saving = false, false
	task.spawn(save, first)
	task.spawn(save, second)
	if ran and status == "done" then
		return true, "Trade complete!"
	elseif ran and status == "aborted" then
		return false, "Trade cancelled, no pets moved"
	end
	return false, "Trade delayed, your pets are safe"
end

TradeRoom.start({ inventory = inventory, trade = trade })

Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(function(player)
	flush(player)
	PetXp.take(player)
end)
for _, player in Players:GetPlayers() do
	task.spawn(join, player)
end

task.spawn(function()
	while true do
		task.wait(60)
		for player, session in sessions do
			if session.escrow then
				task.spawn(recover, player, session)
			end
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
