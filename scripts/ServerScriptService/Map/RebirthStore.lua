local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local RebirthStore = {}

local storeOk, store = pcall(function()
	return DataStoreService:GetDataStore("PlayerRebirths_v1")
end)
if not storeOk then
	warn("Rebirths are unavailable: " .. tostring(store))
	store = nil
end

local counts = {}

-- the count stays unknown until it loads, so a failed read can never overwrite it
function RebirthStore.load(player)
	local attempt = 0
	while store and player.Parent and not counts[player] do
		attempt += 1
		local ok, value = pcall(function()
			return store:GetAsync("p" .. player.UserId)
		end)
		if ok and player.Parent then
			counts[player] = value or 0
			player:SetAttribute("Rebirths", counts[player])
		elseif not ok then
			warn("Rebirth load failed: " .. tostring(value))
			task.wait(math.min(attempt * 2, 30))
		end
	end
end

function RebirthStore.count(player)
	return counts[player]
end

-- true only once the new count is safely saved
function RebirthStore.add(player)
	local count = counts[player]
	if not count then
		return false
	end
	local ok, result = pcall(function()
		return store:UpdateAsync("p" .. player.UserId, function(old)
			return math.max(old or 0, count + 1)
		end)
	end)
	if not ok then
		warn("Rebirth save failed: " .. tostring(result))
		return false
	end
	if player.Parent then
		counts[player] = result
		player:SetAttribute("Rebirths", result)
	end
	return true
end

Players.PlayerRemoving:Connect(function(player)
	counts[player] = nil
end)

return RebirthStore
