local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Abilities"):WaitForChild("AbilityConfig"))
local SlimeMotion = require(ReplicatedStorage:WaitForChild("Slimes"):WaitForChild("SlimeMotion"))

local Upgrades = require(ReplicatedStorage:WaitForChild("Upgrades"):WaitForChild("UpgradeConfig"))

local use = Instance.new("RemoteEvent")
use.Name = "UseAbility"
use.Parent = ReplicatedStorage

local effect = Instance.new("RemoteEvent")
effect.Name = "AbilityEffect"
effect.Parent = ReplicatedStorage

local AbilityCombat = {}

local world = nil
local ready = {}

local function fireStats(player)
	local character = player.Character
	if not character or (character:GetAttribute("FireUntil") or 0) <= workspace:GetServerTimeNow() then
		return nil
	end
	return character:GetAttribute("FireDamage")
end

local casts = {}

function casts.Heal(player, character, root, humanoid, ability, level)
	if humanoid.Health >= humanoid.MaxHealth then
		return false
	end
	humanoid.Health = math.min(humanoid.Health + ability.amount[level], humanoid.MaxHealth)
	effect:FireAllClients("Heal", root.Position, 4, player)
	return true
end

function casts.Shield(player, character, root, humanoid, ability, level, now)
	character:SetAttribute("ShieldHealth", ability.amount[level])
	character:SetAttribute("ShieldUntil", now + ability.duration[level])
	return true
end

function casts.Shockwave(player, character, root, humanoid, ability, level, now)
	if not world then
		return false
	end
	local radius = ability.radius[level]
	local hits = {}
	for slime in world.alive do
		local offset = SlimeMotion.sample(slime.config, now) - root.Position
		if Vector3.new(offset.X, 0, offset.Z).Magnitude - slime.radius < radius and math.abs(offset.Y) < 10 then
			table.insert(hits, slime)
		end
	end
	for _, slime in hits do
		world.damage(slime, Upgrades.damage(player, ability.amount[level]), root.Position, player, ability.knock[level])
	end
	effect:FireAllClients("Shockwave", root.Position, radius, player)
	return true
end

function casts.Fire(player, character, root, humanoid, ability, level, now)
	character:SetAttribute("FireDamage", Upgrades.damage(player, ability.amount[level]))
	character:SetAttribute("FireUntil", now + ability.duration[level])
	return true
end

use.OnServerEvent:Connect(function(player, slot)
	if (slot ~= 1 and slot ~= 2) or player:GetAttribute("Paused") then
		return
	end
	local id = Config.slots(player)[slot]
	local ability = id and Config.get(id)
	local level = ability and Config.levels(player)[id]
	if not level then
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 then
		return
	end
	local now = workspace:GetServerTimeNow()
	ready[player] = ready[player] or {}
	if now < (ready[player][id] or 0) then
		return
	end
	if casts[id](player, character, root, humanoid, ability, level, now) then
		ready[player][id] = now + ability.cooldown[level]
		player:SetAttribute("Cooldown_" .. id, ready[player][id])
	end
end)

function AbilityCombat.hurt(humanoid, amount)
	local character = humanoid.Parent
	local owner = character and Players:GetPlayerFromCharacter(character)
	if owner and owner:GetAttribute("Paused") then
		return
	end
	if character and (character:GetAttribute("ShieldUntil") or 0) > workspace:GetServerTimeNow() then
		local left = character:GetAttribute("ShieldHealth") or 0
		local blocked = math.min(left, amount)
		amount -= blocked
		character:SetAttribute("ShieldHealth", left - blocked)
		if left - blocked <= 0 then
			character:SetAttribute("ShieldUntil", 0)
		end
	end
	if amount > 0 then
		humanoid:TakeDamage(amount)
	end
end

function AbilityCombat.ignite(player, slime)
	local damage = fireStats(player)
	if not damage then
		return
	end
	local now = workspace:GetServerTimeNow()
	local burn = slime.burn
	if not burn then
		burn = { nextTick = now + Config.BurnTick }
		slime.burn = burn
	end
	burn.ticks = math.floor(Config.BurnTime / Config.BurnTick)
	burn.damage = damage
	burn.player = player
	slime.config:SetAttribute("Burning", true)
end

function AbilityCombat.step(now, current)
	world = current
	for slime in current.alive do
		local burn = slime.burn
		if burn and now >= burn.nextTick then
			burn.nextTick += Config.BurnTick
			burn.ticks -= 1
			if burn.ticks <= 0 then
				slime.burn = nil
				slime.config:SetAttribute("Burning", false)
			end
			current.burn(slime, burn.damage, burn.player)
		end
	end
end

Players.PlayerRemoving:Connect(function(player)
	ready[player] = nil
end)

return AbilityCombat
