local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Map"):WaitForChild("MapConfig"))

local AUTOSAVE = 60
local SEGMENT = Config.ChunkLength * Config.ChunksPerBiome

local ProgressStore = {}

local storeOk, store = pcall(function()
	return DataStoreService:GetDataStore("PlayerProgress_v1")
end)
if not storeOk then
	warn("Progress will not save: " .. tostring(store))
	store = nil
end

local sessions = {}

local function save(session)
	local value = session.furthest
	if not store or value <= session.written then
		return true
	end
	local ok, message = pcall(function()
		store:UpdateAsync(session.key, function(old)
			return math.max(old or 0, value)
		end)
	end)
	if ok then
		session.written = math.max(session.written, value)
	else
		warn("Progress save failed: " .. tostring(message))
	end
	return ok
end

function ProgressStore.load(player)
	if sessions[player] then
		return
	end
	local session = { key = "p" .. player.UserId, furthest = 0, written = 0, ready = false }
	sessions[player] = session
	if store then
		for attempt = 1, 4 do
			local ok, value = pcall(function()
				return store:GetAsync(session.key)
			end)
			if ok then
				session.furthest = value or 0
				session.written = session.furthest
				break
			end
			warn("Progress load failed: " .. tostring(value))
			task.wait(attempt)
		end
	end
	session.ready = true
	player:SetAttribute("Furthest", session.furthest)
	player:SetAttribute("SavedDistance", session.furthest)
end

function ProgressStore.furthest(player)
	local session = sessions[player]
	return if session and session.ready then session.furthest else nil
end

-- lowers saved progress; normal saves only ever raise it
function ProgressStore.setBack(player, distance)
	local session = sessions[player]
	if not session or not session.ready then
		return
	end
	session.furthest = distance
	session.written = distance
	player:SetAttribute("Furthest", distance)
	player:SetAttribute("SavedDistance", distance)
	if store then
		task.spawn(function()
			local ok, message = pcall(function()
				store:UpdateAsync(session.key, function()
					return distance
				end)
			end)
			if not ok then
				warn("Progress set back failed: " .. tostring(message))
			end
		end)
	end
end

function ProgressStore.reach(player, z)
	local session = sessions[player]
	local distance = math.floor(z)
	-- never save progress past a gate that is still shut
	distance = math.min(distance, player:GetAttribute("GateLimit") or distance)
	if not session or not session.ready or distance <= session.furthest then
		return
	end
	local entered = distance // SEGMENT > session.furthest // SEGMENT
	session.furthest = distance
	player:SetAttribute("Furthest", distance)
	if entered then
		task.spawn(save, session)
	end
end

local function flush(player)
	local session = sessions[player]
	if not session then
		return
	end
	for attempt = 1, 4 do
		if save(session) then
			break
		end
		task.wait(attempt)
	end
	sessions[player] = nil
end

Players.PlayerRemoving:Connect(flush)

task.spawn(function()
	while true do
		task.wait(AUTOSAVE)
		for _, session in sessions do
			task.spawn(save, session)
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

return ProgressStore
