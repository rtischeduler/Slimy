local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local CoinService = require(ServerScriptService:WaitForChild("Coins"):WaitForChild("CoinService"))
local Config = require(ReplicatedStorage:WaitForChild("Upgrades"):WaitForChild("UpgradeConfig"))

local storeOk, store = pcall(function()
	return DataStoreService:GetDataStore("PlayerUpgrades_v1")
end)
if not storeOk then
	store = nil
end

local buy = Instance.new("RemoteFunction")
buy.Name = "BuyUpgrade"
buy.Parent = ReplicatedStorage

local sessions = {}

local function move(player, humanoid)
	local speed = Config.value(player, "WalkSpeed")
	local base = humanoid:GetAttribute("BaseSpeed")
	if base then
		humanoid.WalkSpeed *= speed / base
		humanoid:SetAttribute("BaseSpeed", speed)
	else
		humanoid.WalkSpeed = speed
	end
	humanoid.UseJumpPower = false
	humanoid.JumpHeight = Config.value(player, "JumpHeight")
	local health = Config.value(player, "Health")
	if humanoid.MaxHealth ~= health then
		local share = humanoid.Health / humanoid.MaxHealth
		humanoid.MaxHealth = health
		humanoid.Health = health * share
	end
end

local function apply(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		move(player, humanoid)
	end
end

local function publish(player, session)
	for _, upgrade in Config.List do
		player:SetAttribute(Config.attribute(upgrade.id), session.levels[upgrade.id] or 0)
	end
	apply(player)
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
			return { levels = levels }
		end)
	end)
	if not ok then
		session.dirty = true
		warn("Upgrade save failed: " .. tostring(problem))
	end
end

local function join(player)
	if sessions[player] then
		return
	end
	local session = { levels = {}, loaded = not store }
	sessions[player] = session
	player.CharacterAdded:Connect(function(character)
		character:WaitForChild("Humanoid")
		if not player:HasAppearanceLoaded() then
			player.CharacterAppearanceLoaded:Wait()
		end
		apply(player)
	end)
	publish(player, session)
	local attempt = 0
	while not session.loaded and player.Parent do
		attempt += 1
		local ok, data = pcall(function()
			return store:GetAsync("p" .. player.UserId)
		end)
		if ok then
			session.levels = data and data.levels or {}
			session.loaded = true
			publish(player, session)
		else
			task.wait(math.min(attempt * 2, 30))
		end
	end
end

buy.OnServerInvoke = function(player, id)
	local session = sessions[player]
	local upgrade = type(id) == "string" and Config.get(id)
	if not upgrade then
		return false, "Unknown upgrade"
	end
	if not session or not session.loaded then
		return false, "Please wait"
	end
	local level = (session.levels[id] or 0) + 1
	if level > Config.MaxLevel then
		return false, "Max level"
	end
	if not CoinService.spend(player, Config.cost(upgrade, level)) then
		return false, "Not enough coins"
	end
	session.levels[id] = level
	session.dirty = true
	publish(player, session)
	task.spawn(save, player)
	return true
end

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
