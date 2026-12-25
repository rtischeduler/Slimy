local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AUTOSAVE = 60
local LIFETIME = 60
local REACH = 24
local DOUBLE_COINS_PASS = 2133077435

local Upgrades = require(ReplicatedStorage:WaitForChild("Upgrades"):WaitForChild("UpgradeConfig"))

local SlimeMotion = require(ReplicatedStorage:WaitForChild("Slimes"):WaitForChild("SlimeMotion"))
local PetConfig = require(ReplicatedStorage:WaitForChild("Slimes"):WaitForChild("PetConfig"))

local CoinService = {}

local storeOk, store = pcall(function()
	return DataStoreService:GetDataStore("PlayerCoins_v1")
end)
if not storeOk then
	warn("Coins will not save: " .. tostring(store))
	store = nil
end

local remote = Instance.new("RemoteEvent")
remote.Name = "CoinDrop"
remote.Parent = ReplicatedStorage

local sessions = {}
local drops = {}
local nextId = 0

local function publish(session)
	session.player:SetAttribute("Coins", session.stored + session.pending)
end

local function save(session)
	while session.saving do
		task.wait()
	end
	local amount = session.pending
	if not store or amount == 0 then
		return true
	end
	session.saving = true
	local ok, result = pcall(function()
		return store:UpdateAsync(session.key, function(old)
			return math.max((old or 0) + amount, 0)
		end)
	end)
	if ok then
		session.pending -= amount
		session.stored = result
		session.synced = true
		publish(session)
	else
		warn("Coin save failed: " .. tostring(result))
	end
	session.saving = false
	return ok
end

local function load(session)
	for attempt = 1, 4 do
		local ok, value = pcall(function()
			return store:GetAsync(session.key)
		end)
		if ok then
			if not session.synced then
				session.stored = value or 0
				publish(session)
			end
			session.loaded = true
			return
		end
		warn("Coin load failed: " .. tostring(value))
		task.wait(attempt * 2)
	end
end

-- DoubleCoins is only ever set to true, so a slow check cannot undo a purchase
local function checkPass(player)
	for attempt = 1, 4 do
		local ok, owned = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, DOUBLE_COINS_PASS)
		end)
		if ok then
			if owned then
				player:SetAttribute("DoubleCoins", true)
			end
			return
		end
		warn("2x Coins check failed: " .. tostring(owned))
		task.wait(attempt * 2)
	end
end

local function join(player)
	if sessions[player] then
		return
	end
	local session = { player = player, key = "p" .. player.UserId, stored = 0, pending = 0, loaded = not store }
	sessions[player] = session
	publish(session)
	task.spawn(checkPass, player)
	if store then
		task.spawn(load, session)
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

function CoinService.add(player, amount)
	local session = sessions[player]
	if session then
		session.pending += amount
		publish(session)
	end
end

function CoinService.spend(player, price)
	local session = sessions[player]
	if not session or session.stored + session.pending < price then
		return false
	end
	session.pending -= price
	publish(session)
	task.spawn(save, session)
	return true
end

-- empties the whole balance if it holds at least `least`; returns what was taken
function CoinService.takeAll(player, least)
	local session = sessions[player]
	if not session or not session.loaded then
		return nil
	end
	while session.saving do
		task.wait()
	end
	local total = session.stored + session.pending
	if total < least then
		return nil
	end
	session.pending -= total
	publish(session)
	task.spawn(save, session)
	return total
end

-- forgets coins still lying on the ground
function CoinService.clearDrops(player)
	for id, drop in drops do
		if drop.player == player then
			drops[id] = nil
		end
	end
	remote:FireClient(player, "clear")
end

function CoinService.save(player)
	local session = sessions[player]
	return session ~= nil and save(session)
end

function CoinService.drop(player, position, count)
	local session = sessions[player]
	if not session then
		return
	end
	local exact = count * PetConfig.bonus(player, "coins") + (session.spare or 0)
	count = math.floor(exact)
	session.spare = exact - count
	for _ = 1, count do
		nextId += 1
		drops[nextId] = { player = player, position = position, expires = os.clock() + LIFETIME }
		remote:FireClient(player, "drop", nextId, position)
	end
end

-- whether one of the player's living pets is close enough to a drop to fetch it
local function petNear(player, position, reach)
	local pets = workspace:FindFirstChild("Pets")
	local now = workspace:GetServerTimeNow()
	for _, pet in if pets then pets:GetChildren() else {} do
		if pet:GetAttribute("Owner") == player.UserId and not pet:GetAttribute("Dead") then
			if (SlimeMotion.sample(pet, now) - position).Magnitude <= reach then
				return true
			end
		end
	end
	return false
end

remote.OnServerEvent:Connect(function(player, id)
	local drop = type(id) == "number" and drops[id]
	if not drop or drop.player ~= player or os.clock() > drop.expires then
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 then
		return
	end
	local reach = REACH * Upgrades.value(player, "CoinMagnet")
	if (root.Position - drop.position).Magnitude > reach and not petNear(player, drop.position, reach) then
		return
	end
	drops[id] = nil
	-- doubled here, so every coin (kills, combos, bosses) counts twice for pass owners
	local value = if player:GetAttribute("DoubleCoins") then 2 else 1
	remote:FireClient(player, "taken", id, value)
	CoinService.add(player, value)
	if CoinService.collected then
		CoinService.collected(player, value)
	end
end)

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, bought)
	if passId == DOUBLE_COINS_PASS and bought then
		player:SetAttribute("DoubleCoins", true)
	end
end)

Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(flush)
for _, player in Players:GetPlayers() do
	join(player)
end

task.spawn(function()
	while true do
		task.wait(AUTOSAVE)
		local now = os.clock()
		for id, drop in drops do
			if now > drop.expires or not drop.player.Parent then
				drops[id] = nil
			end
		end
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

return CoinService
