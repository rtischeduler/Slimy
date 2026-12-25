local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local CoinService = require(ServerScriptService:WaitForChild("Coins"):WaitForChild("CoinService"))
local Config = require(ReplicatedStorage:WaitForChild("Abilities"):WaitForChild("AbilityConfig"))

local storeOk, store = pcall(function()
	return DataStoreService:GetDataStore("PlayerAbilities_v1")
end)
if not storeOk then
	store = nil
end

local buy = Instance.new("RemoteFunction")
buy.Name = "BuyAbility"
buy.Parent = ReplicatedStorage

local assign = Instance.new("RemoteEvent")
assign.Name = "SlotAbility"
assign.Parent = ReplicatedStorage

local sessions = {}

local function publish(player, session)
	local list = {}
	for id, level in session.levels do
		table.insert(list, `{id}:{level}`)
	end
	table.sort(list)
	player:SetAttribute("Abilities", table.concat(list, ";"))
	player:SetAttribute("Hotbar", table.concat(session.slots, ";"))
end

local function save(player)
	local session = sessions[player]
	if not session or not store or not session.dirty then
		return
	end
	session.dirty = false
	local ok, problem = pcall(function()
		store:UpdateAsync("p" .. player.UserId, function(old)
			local levels = old and old.levels or {}
			for id, level in session.levels do
				levels[id] = math.max(levels[id] or 0, level)
			end
			return { levels = levels, slots = session.slots }
		end)
	end)
	if not ok then
		session.dirty = true
		warn("Ability save failed: " .. tostring(problem))
	end
end

local function join(player)
	if sessions[player] then
		return
	end
	local session = { levels = { Heal = 1 }, slots = table.clone(Config.DefaultSlots), loaded = not store }
	sessions[player] = session
	publish(player, session)
	local attempt = 0
	while not session.loaded and player.Parent do
		attempt += 1
		local ok, data = pcall(function()
			return store:GetAsync("p" .. player.UserId)
		end)
		if ok then
			if data then
				session.levels = data.levels or {}
				session.levels.Heal = math.max(session.levels.Heal or 0, 1)
				session.slots = data.slots or session.slots
				-- saves from before the third slot
				for index = 1, Config.SlotCount do
					session.slots[index] = session.slots[index] or ""
				end
			end
			session.loaded = true
			publish(player, session)
		else
			task.wait(math.min(attempt * 2, 30))
		end
	end
end

local function place(session, id)
	if table.find(session.slots, id) then
		return
	end
	for index = 1, Config.SlotCount do
		if session.slots[index] == "" then
			session.slots[index] = id
			return
		end
	end
	for index = 1, Config.SlotCount do
		if not session.levels[session.slots[index]] then
			session.slots[index] = id
			return
		end
	end
end

buy.OnServerInvoke = function(player, id)
	local session = sessions[player]
	local ability = type(id) == "string" and Config.get(id)
	if not ability then
		return false, "Unknown ability"
	end
	if not session or not session.loaded then
		return false, "Please wait"
	end
	local level = (session.levels[id] or 0) + 1
	if level > Config.MaxLevel then
		return false, "Max level"
	end
	if not CoinService.spend(player, Config.cost(ability, level)) then
		return false, "Not enough coins"
	end
	session.levels[id] = level
	place(session, id)
	session.dirty = true
	publish(player, session)
	task.spawn(save, player)
	return true
end

assign.OnServerEvent:Connect(function(player, id, slot)
	local session = sessions[player]
	if not session or type(id) ~= "string" or not session.levels[id] then
		return
	end
	if not table.find({ 1, 2, 3 }, slot) then
		return
	end
	local previous = table.find(session.slots, id)
	if previous then
		session.slots[previous] = session.slots[slot]
	end
	session.slots[slot] = id
	session.dirty = true
	publish(player, session)
end)

Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(function(player)
	save(player)
	sessions[player] = nil
end)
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
		save(player)
	end
end)
