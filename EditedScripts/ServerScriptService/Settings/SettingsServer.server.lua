-- Saves each player's options.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local storeOk, store = pcall(function()
	return DataStoreService:GetDataStore("PlayerSettings_v1")
end)
if not storeOk then
	store = nil
end

local remote = Instance.new("RemoteEvent")
remote.Name = "SaveSettings"
remote.Parent = ReplicatedStorage

local changed = {} -- settings not yet written

local function clean(data)
	local result = {}
	for _, key in { "master", "music", "sfx" } do
		local value = data[key]
		if type(value) == "number" and value == value then
			result[key] = math.clamp(value, 0, 1)
		end
	end
	for _, key in { "vfx", "indicators", "flash" } do
		if type(data[key]) == "boolean" then
			result[key] = data[key]
		end
	end
	local color = data.flashColor
	if type(color) == "number" and color % 1 == 0 and color >= 1 and color <= 6 then
		result.flashColor = color
	end
	return result
end

local function save(player)
	local text = changed[player]
	if not text or not store then
		return
	end
	changed[player] = nil
	local ok, problem = pcall(function()
		store:SetAsync("p" .. player.UserId, text)
	end)
	if not ok then
		changed[player] = changed[player] or text
		warn("Settings save failed: " .. tostring(problem))
	end
end

local function join(player)
	if not store then
		return
	end
	local ok, text = pcall(function()
		return store:GetAsync("p" .. player.UserId)
	end)
	if ok and text and not changed[player] then
		player:SetAttribute("SavedSettings", text)
	end
end

remote.OnServerEvent:Connect(function(player, data)
	if type(data) == "table" then
		changed[player] = HttpService:JSONEncode(clean(data))
	end
end)

Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(function(player)
	save(player)
	changed[player] = nil
end)
for _, player in Players:GetPlayers() do
	task.spawn(join, player)
end

game:BindToClose(function()
	for player in changed do
		save(player)
	end
end)

task.spawn(function()
	while true do
		task.wait(60)
		for player in changed do
			task.spawn(save, player)
		end
	end
end)
