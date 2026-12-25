local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Daily"):WaitForChild("DailyConfig"))
local CoinService = require(game:GetService("ServerScriptService"):WaitForChild("Coins"):WaitForChild("CoinService"))

local AUTOSAVE = 60

local DailyService = {}

local storeOk, store = pcall(function()
	return DataStoreService:GetDataStore("PlayerDaily_v1")
end)
if not storeOk then
	warn("Daily rewards will not save: " .. tostring(store))
	store = nil
end

local remote = Instance.new("RemoteFunction")
remote.Name = "DailyClaim"

local sessions = {}

local function fresh(day, streak)
	return { day = day, streak = streak, progress = { 0, 0, 0 }, claimed = { false, false, false, false } }
end

local function roll(data, day)
	if data and data.day >= day then
		return data
	end
	return fresh(day, if data and data.day == day - 1 then data.streak + 1 else 1)
end

local function merge(old, data)
	if old and old.day > data.day then
		return old
	end
	local result = fresh(data.day, data.streak)
	local same = old and old.day == data.day
	if same then
		result.streak = math.max(old.streak, data.streak)
	end
	for index = 1, 3 do
		result.progress[index] = math.max(data.progress[index], same and old.progress[index] or 0)
	end
	for index = 1, 4 do
		result.claimed[index] = data.claimed[index] or (same and old.claimed[index]) or false
	end
	return result
end

local function publish(session)
	local player, data = session.player, session.data
	for index = 1, 3 do
		player:SetAttribute("DailyProgress" .. index, data.progress[index])
	end
	for index = 1, 4 do
		player:SetAttribute("DailyClaimed" .. index, data.claimed[index])
	end
	player:SetAttribute("DailyStreak", data.streak)
	player:SetAttribute("DailyDay", data.day)
end

local function current(session)
	local data = session.data
	local rolled = roll(data, Config.today(os.time()))
	if rolled ~= data then
		session.data = rolled
		session.dirty = true
		publish(session)
	end
	return rolled
end

local function save(session)
	if not store or not session.data or not session.dirty then
		return true
	end
	session.dirty = false
	local data = session.data
	local ok, problem = pcall(function()
		store:UpdateAsync(session.key, function(old)
			return merge(old, data)
		end)
	end)
	if not ok then
		session.dirty = true
		warn("Daily save failed: " .. tostring(problem))
	end
	return ok
end

local function join(player)
	if sessions[player] then
		return
	end
	local session = { player = player, key = "p" .. player.UserId }
	sessions[player] = session
	local saved = nil
	local attempt = 0
	while store do
		attempt += 1
		local ok, value = pcall(function()
			return store:GetAsync(session.key)
		end)
		if ok then
			saved = value
			break
		end
		warn("Daily load failed: " .. tostring(value))
		task.wait(math.min(attempt * 2, 30))
		if sessions[player] ~= session then
			return
		end
	end
	if sessions[player] ~= session then
		return
	end
	session.data = roll(saved, Config.today(os.time()))
	session.dirty = session.data ~= saved
	publish(session)
	save(session)
end

local function progress(player, kind, amount, best)
	local session = sessions[player]
	if not session or not session.data then
		return
	end
	local data = current(session)
	for index, quest in Config.quests(data.day) do
		if quest.kind == kind then
			local before = data.progress[index]
			local after = math.min(if best then math.max(before, amount) else before + amount, quest.target)
			if after ~= before then
				data.progress[index] = after
				session.dirty = true
				publish(session)
			end
		end
	end
end

function DailyService.add(player, kind, amount)
	progress(player, kind, amount, false)
end

function DailyService.best(player, kind, amount)
	progress(player, kind, amount, true)
end

local function commit(session, data, slot)
	if not store then
		data.claimed[slot] = true
		return true
	end
	local taken = false
	local ok, problem = pcall(function()
		store:UpdateAsync(session.key, function(old)
			taken = false
			local merged = merge(old, data)
			if merged.day ~= data.day or (old and old.day == data.day and old.claimed[slot]) then
				taken = true
				return nil
			end
			merged.claimed[slot] = true
			return merged
		end)
	end)
	if not ok then
		warn("Daily claim failed: " .. tostring(problem))
		return false, "Try again"
	end
	data.claimed[slot] = true
	if taken then
		return false, "Already claimed"
	end
	return true
end

remote.OnServerInvoke = function(player, slot)
	local session = sessions[player]
	if type(slot) ~= "number" or not table.find({ 1, 2, 3, 4 }, slot) then
		return false, "Unknown reward"
	end
	if not session or not session.data then
		return false, "Please wait"
	end
	if session.busy then
		return false, "Please wait"
	end
	local data = current(session)
	if data.claimed[slot] then
		return false, "Already claimed"
	end
	local reward
	if slot == 1 then
		reward = Config.reward(Config.position(data.streak))
	else
		local quest = Config.quests(data.day)[slot - 1]
		if data.progress[slot - 1] < quest.target then
			return false, "Not finished yet"
		end
		reward = quest.reward
	end
	session.busy = true
	local done, reason = commit(session, data, slot)
	session.busy = false
	if done then
		CoinService.add(player, reward * (if player:GetAttribute("DoubleCoins") then 2 else 1))
		task.spawn(CoinService.save, player)
	end
	if player.Parent then
		publish(session)
	end
	return done, reason
end
remote.Parent = ReplicatedStorage

CoinService.collected = function(player, value)
	DailyService.add(player, "coins", value)
end

Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(function(player)
	local session = sessions[player]
	if session then
		save(session)
		sessions[player] = nil
	end
end)
for _, player in Players:GetPlayers() do
	task.spawn(join, player)
end

task.spawn(function()
	local nextSave = os.clock() + AUTOSAVE
	while true do
		task.wait(5)
		local saving = os.clock() >= nextSave
		if saving then
			nextSave = os.clock() + AUTOSAVE
		end
		for _, session in sessions do
			if session.data then
				current(session)
				if saving then
					task.spawn(save, session)
				end
			end
		end
	end
end)

game:BindToClose(function()
	for _, session in sessions do
		save(session)
	end
end)

return DailyService
