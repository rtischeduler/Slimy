local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local CoinService = require(ServerScriptService:WaitForChild("Coins"):WaitForChild("CoinService"))
local Slimes = ReplicatedStorage:WaitForChild("Slimes")
local SlimeKinds = require(Slimes:WaitForChild("SlimeKinds"))
local PetConfig = require(Slimes:WaitForChild("PetConfig"))

local storeOk, store = pcall(function()
	return DataStoreService:GetDataStore("PlayerPets_v1")
end)
if not storeOk then
	store = nil
end

local buy = Instance.new("RemoteFunction")
buy.Name = "BuyPetJar"
buy.Parent = ReplicatedStorage

local biomes = {}
for biome in SlimeKinds do
	table.insert(biomes, biome)
end

local rng = Random.new()
local sessions = {}

local function equip(player, pet)
	player:SetAttribute("Pet", table.concat({ pet.biome, pet.kind, pet.face, pet.rarity }, "|"))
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
	if count == 0 then
		return true
	end
	session.saving = true
	local added = table.move(session.unsaved, 1, count, 1, {})
	local ok, message = pcall(function()
		store:UpdateAsync("p" .. player.UserId, function(old)
			local data = old or { owned = {} }
			local owned = table.clone(data.owned)
			table.move(added, 1, #added, #owned + 1, owned)
			return { owned = owned, equipped = added[#added] }
		end)
	end)
	if ok then
		for _ = 1, count do
			table.remove(session.unsaved, 1)
		end
	else
		warn("Pet save failed: " .. tostring(message))
	end
	session.saving = false
	return ok
end

local function join(player)
	local session = { unsaved = {}, bought = false }
	sessions[player] = session
	if not store then
		return
	end
	for attempt = 1, 4 do
		local ok, data = pcall(function()
			return store:GetAsync("p" .. player.UserId)
		end)
		if ok then
			if data and data.equipped and not session.bought then
				equip(player, data.equipped)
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

buy.OnServerInvoke = function(player)
	local session = sessions[player]
	if not session or session.busy then
		return nil, "Please wait"
	end
	if not CoinService.spend(player, PetConfig.Price) then
		return nil, "Not enough coins"
	end
	session.busy = true
	local biome = biomes[rng:NextInteger(1, #biomes)]
	local pet = {
		biome = biome,
		kind = rng:NextInteger(1, #SlimeKinds[biome]),
		face = PetConfig.Faces[rng:NextInteger(1, #PetConfig.Faces)],
		rarity = PetConfig.rarity(rng:NextNumber(0, 100)),
	}
	session.bought = true
	table.insert(session.unsaved, pet)
	equip(player, pet)
	task.spawn(save, player)
	task.delay(5, function()
		session.busy = false
	end)
	return pet
end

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
