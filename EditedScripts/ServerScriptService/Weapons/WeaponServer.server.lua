local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local CoinService = require(ServerScriptService:WaitForChild("Coins"):WaitForChild("CoinService"))
local Weapons = ReplicatedStorage:WaitForChild("Weapons")
local WeaponConfig = require(Weapons:WaitForChild("WeaponConfig"))
local WeaponModel = require(Weapons:WaitForChild("WeaponModel"))

local storeOk, store = pcall(function()
	return DataStoreService:GetDataStore("PlayerWeapons_v1")
end)
if not storeOk then
	store = nil
end

local buy = Instance.new("RemoteFunction")
buy.Name = "BuyWeapon"
buy.Parent = ReplicatedStorage

local equip = Instance.new("RemoteEvent")
equip.Name = "EquipWeapon"
equip.Parent = ReplicatedStorage

local STARTER = "Sword:1"
local sessions = {}

local function hold(player)
	local character = player.Character
	if not character then
		return
	end
	local old = character:FindFirstChild("Weapon")
	if old then
		old:Destroy()
	end
	local weapon = WeaponConfig.get(player:GetAttribute("Weapon"))
	local hand = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
	if not weapon or not hand then
		return
	end
	local model = WeaponModel.build(weapon)
	model:PivotTo(hand.CFrame)
	local weld = Instance.new("Weld")
	weld.Name = "Hold"
	weld.Part0 = hand
	weld.Part1 = model.PrimaryPart
	weld.C0 = CFrame.new(0, if hand.Name == "Right Arm" then -1 else 0, 0) * CFrame.Angles(-math.pi / 2, 0, 0) * CFrame.Angles(0, math.pi / 2, 0)
	weld.Parent = model.PrimaryPart
	model.Parent = character
end

local function publish(player, session)
	local list = {}
	for key in session.owned do
		table.insert(list, key)
	end
	table.sort(list)
	player:SetAttribute("Weapons", table.concat(list, ";"))
	player:SetAttribute("Weapon", session.equipped)
	player:SetAttribute("WeaponsLoaded", session.loaded)
	hold(player)
end

local function save(player)
	local session = sessions[player]
	if not session or not store or not session.dirty then
		return true
	end
	session.dirty = false
	local wiped = 0
	local ok, problem = pcall(function()
		store:UpdateAsync("p" .. player.UserId, function(old)
			-- after a rebirth the saved weapons are replaced, not merged
			wiped = session.wipes
			local owned = wiped == 0 and old and old.owned or {}
			for key in session.owned do
				owned[key] = true
			end
			return { owned = owned, equipped = session.equipped }
		end)
	end)
	if ok and session.wipes == wiped then
		session.wipes = 0
	end
	if not ok then
		session.dirty = true
		warn("Weapon save failed: " .. tostring(problem))
	end
	return ok
end

local function join(player)
	local session = { owned = { [STARTER] = true }, equipped = STARTER, loaded = not store, wipes = 0 }
	sessions[player] = session
	player.CharacterAdded:Connect(function(character)
		character:WaitForChild("Humanoid")
		if not player:HasAppearanceLoaded() then
			player.CharacterAppearanceLoaded:Wait()
		end
		hold(player)
	end)
	publish(player, session)
	local attempt = 0
	while not session.loaded and player.Parent do
		attempt += 1
		local ok, data = pcall(function()
			return store:GetAsync("p" .. player.UserId)
		end)
		if ok then
			session.owned = data and data.owned or {}
			session.owned[STARTER] = true
			session.equipped = data and data.equipped or STARTER
			session.loaded = true
			publish(player, session)
		else
			task.wait(math.min(attempt * 2, 30))
		end
	end
end

buy.OnServerInvoke = function(player, key)
	local session = sessions[player]
	local weapon = WeaponConfig.get(key)
	if not weapon then
		return false, "Unknown weapon"
	end
	if not session or not session.loaded then
		return false, "Please wait"
	end
	if session.owned[weapon.key] then
		return false, "Already owned"
	end
	if not CoinService.spend(player, weapon.price) then
		return false, "Not enough coins"
	end
	session.owned[weapon.key] = true
	session.equipped = weapon.key
	session.dirty = true
	publish(player, session)
	task.spawn(save, player)
	return true
end

equip.OnServerEvent:Connect(function(player, key)
	local session = sessions[player]
	if not session or type(key) ~= "string" or not session.owned[key] then
		return
	end
	session.equipped = key
	session.dirty = true
	publish(player, session)
end)

-- used by rebirth: back to the starter weapon only
local reset = Instance.new("BindableFunction")
reset.Name = "ResetWeapons"
reset.OnInvoke = function(player)
	local session = sessions[player]
	if not session or not session.loaded then
		return false
	end
	session.owned = { [STARTER] = true }
	session.equipped = STARTER
	session.wipes += 1
	session.dirty = true
	publish(player, session)
	task.spawn(save, player)
	return true
end
reset.Parent = script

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
