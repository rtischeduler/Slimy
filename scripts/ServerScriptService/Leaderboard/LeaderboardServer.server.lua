local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserService = game:GetService("UserService")

local SAVE_EVERY = 60
local SETTLE = 20 -- give saved data time to load before recording it
local TOP = 100
local MAX_PAGES = 10 -- exact place is searched this deep (1000 players)

local BOARDS = { Distance = "Furthest", Rebirths = "Rebirths", Coins = "Coins" }

local stores = {}
for board in BOARDS do
	local ok, store = pcall(DataStoreService.GetOrderedDataStore, DataStoreService, "Leaderboard_" .. board .. "_v1")
	if ok then
		stores[board] = store
	end
end

local joined, written, names, tops, places, asked = {}, {}, {}, {}, {}, {}

local function value(player, board)
	local amount = player:GetAttribute(BOARDS[board])
	return if amount then math.max(math.floor(amount), 0) else nil
end

local function ready(player)
	return joined[player] and os.clock() - joined[player] >= SETTLE
end

local function record(player)
	if not ready(player) then
		return
	end
	for board, store in stores do
		local amount = value(player, board)
		local last = written[player.UserId]
		if amount and last and last[board] ~= amount then
			local ok = pcall(store.SetAsync, store, tostring(player.UserId), amount)
			if ok then
				last[board] = amount
			end
		end
	end
end

local function join(player)
	joined[player] = os.clock()
	written[player.UserId] = {}
end

Players.PlayerAdded:Connect(join)
for _, player in Players:GetPlayers() do
	join(player)
end

Players.PlayerRemoving:Connect(function(player)
	record(player)
	joined[player], asked[player] = nil, nil
	written[player.UserId], places[player.UserId] = nil, nil
end)

task.spawn(function()
	while true do
		task.wait(SAVE_EVERY)
		for _, player in Players:GetPlayers() do
			task.spawn(record, player)
		end
	end
end)

local function saved(board)
	local cache = tops[board]
	if cache and os.clock() - cache.time < 60 then
		return cache.list
	end
	local ok, list = pcall(function()
		return stores[board]:GetSortedAsync(false, TOP):GetCurrentPage()
	end)
	if not ok then
		return if cache then cache.list else nil
	end
	tops[board] = { time = os.clock(), list = list }
	return list
end

local function lookUp(ids)
	local missing = {}
	for _, id in ids do
		if not names[id] then
			table.insert(missing, id)
		end
	end
	if #missing == 0 then
		return
	end
	local ok, infos = pcall(UserService.GetUserInfosByUserIdsAsync, UserService, missing)
	if ok then
		for _, info in infos do
			names[info.Id] = info.DisplayName
		end
	end
end

local function search(board, amount)
	local cached = places[amount.id] and places[amount.id][board]
	if cached and cached.value == amount.value and os.clock() - cached.time < 120 then
		return cached.rank
	end
	local rank = nil
	pcall(function()
		local pages = stores[board]:GetSortedAsync(false, 100)
		local above = 0
		for _ = 1, MAX_PAGES do
			for _, entry in pages:GetCurrentPage() do
				if entry.value <= amount.value or tonumber(entry.key) == amount.id then
					if tonumber(entry.key) ~= amount.id and entry.value > amount.value then
						continue
					end
					rank = above + 1
					return
				end
				above += 1
			end
			if pages.IsFinished then
				rank = above + 1
				return
			end
			pages:AdvanceToNextPageAsync()
		end
	end)
	places[amount.id] = places[amount.id] or {}
	places[amount.id][board] = { value = amount.value, rank = rank, time = os.clock() }
	return rank
end

local function build(player, board)
	local list = saved(board)
	if not list then
		return nil
	end
	local amounts = {}
	for _, entry in list do
		amounts[tonumber(entry.key)] = entry.value
	end
	-- players in this server show their live numbers
	for _, other in Players:GetPlayers() do
		local amount = value(other, board)
		if amount and ready(other) then
			amounts[other.UserId] = amount
			names[other.UserId] = other.DisplayName
		end
	end
	local rows = {}
	for id, amount in amounts do
		if amount > 0 then
			table.insert(rows, { id = id, value = amount })
		end
	end
	table.sort(rows, function(a, b)
		return if a.value == b.value then a.id < b.id else a.value > b.value
	end)
	while #rows > TOP do
		table.remove(rows)
	end
	local ids, mine = {}, nil
	for rank, row in rows do
		table.insert(ids, row.id)
		if row.id == player.UserId then
			mine = rank
		end
	end
	lookUp(ids)
	for _, row in rows do
		row.name = names[row.id] or ("Player " .. row.id)
	end
	local own = value(player, board) or 0
	if not mine and own > 0 then
		mine = search(board, { id = player.UserId, value = own })
		if mine and #rows >= TOP then
			mine = math.max(mine, TOP + 1)
		end
	end
	return { rows = rows, rank = mine, value = own }
end

local remote = Instance.new("RemoteFunction")
remote.Name = "LeaderboardRequest"
remote.Parent = ReplicatedStorage

remote.OnServerInvoke = function(player, board)
	if type(board) ~= "string" or not stores[board] then
		return nil
	end
	asked[player] = asked[player] or {}
	local last = asked[player][board]
	if last and os.clock() - last.time < 10 then
		return last.result
	end
	local entry = { time = os.clock(), result = last and last.result }
	asked[player][board] = entry
	entry.result = build(player, board)
	return entry.result
end
