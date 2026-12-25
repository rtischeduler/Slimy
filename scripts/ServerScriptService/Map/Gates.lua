-- Each player has their own gate: enough kills in the biome and a strong enough weapon.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Map"):WaitForChild("MapConfig"))
local Variants = require(ReplicatedStorage:WaitForChild("Slimes"):WaitForChild("SlimeVariants"))
local WeaponConfig = require(ReplicatedStorage:WaitForChild("Weapons"):WaitForChild("WeaponConfig"))
local Biomes = require(ReplicatedStorage.Map:WaitForChild("Biomes"))
local RebirthConfig = require(ReplicatedStorage:WaitForChild("Rebirth"):WaitForChild("RebirthConfig"))
local ProgressStore = require(script.Parent:WaitForChild("ProgressStore"))

local SEGMENT = Config.ChunkLength * Config.ChunksPerBiome
local Gates = {}
local open = {} -- the farthest segment each player may be in
local kills = {}
local bosses = {}

local function segmentOf(z)
	return math.max(math.floor(z / SEGMENT), 0)
end

local function tierOf(player)
	local weapon = WeaponConfig.get(player:GetAttribute("Weapon"))
	return weapon and table.find(WeaponConfig.Materials, weapon.material) or 0
end

function Gates.kill(player, z)
	if not player then
		return
	end
	local list = kills[player] or {}
	kills[player] = list
	local segment = segmentOf(z)
	list[segment] = (list[segment] or 0) + 1
end

function Gates.boss(player, segment)
	local list = bosses[player] or {}
	bosses[player] = list
	list[segment] = true
end

function Gates.wantsBoss(player, segment)
	return open[player] == segment and not (bosses[player] and bosses[player][segment])
end

function Gates.reset(player, segment)
	if kills[player] then
		kills[player][segment] = nil
	end
	if open[player] == segment then
		player:SetAttribute("GateKills", 0)
	end
end

-- the rocket off Earth (and every one after it) needs a rebirth
local function grounded(player, segment)
	return segment >= #Biomes.Order - 1 and (player:GetAttribute("Rebirths") or 0) < RebirthConfig.SpaceRebirths
end

-- rebirth: kills, bosses and the open gate all start over
function Gates.forget(player)
	open[player] = nil
	kills[player] = nil
	bosses[player] = nil
	player:SetAttribute("RocketReady", false)
	player:SetAttribute("GateBoss", false)
	player:SetAttribute("GateKills", 0)
	player:SetAttribute("GateSegment", 0)
	player:SetAttribute("GateLimit", SEGMENT - 1)
end

-- true when this player may board the rocket at the end of `segment`
function Gates.canLaunch(player, segment)
	local at = open[player]
	if not at or not Biomes.isRocket(segment) or grounded(player, segment) then
		return false
	end
	return segment < at or (segment == at and player:GetAttribute("RocketReady") == true)
end

function Gates.launched(player, segment)
	if open[player] == segment then
		open[player] = segment + 1
		player:SetAttribute("RocketReady", false)
		player:SetAttribute("GateSegment", segment + 1)
		player:SetAttribute("GateLimit", (segment + 2) * SEGMENT - 1)
	end
end

function Gates.step(targets)
	for _, entry in targets do
		local player, root = entry.player, entry.root
		local furthest = ProgressStore.furthest(player)
		if not furthest or not player:GetAttribute("ProgressChecked") or player:GetAttribute("Rebirthing") then
			continue
		end
		local segment = open[player] or segmentOf(furthest)
		local need = Variants.gate(segment)
		local count = kills[player] and kills[player][segment] or 0
		local beaten = bosses[player] and bosses[player][segment] or false
		local met = beaten and count >= need.kills and tierOf(player) >= need.tier
		player:SetAttribute("RocketReady", met and Biomes.isRocket(segment) and not grounded(player, segment))
		-- rocket segments only advance by flying
		if met and not Biomes.isRocket(segment) then
			segment += 1
			need = Variants.gate(segment)
			count = kills[player] and kills[player][segment] or 0
			beaten = bosses[player] and bosses[player][segment] or false
		end
		open[player] = segment
		player:SetAttribute("GateBoss", beaten)
		player:SetAttribute("GateSegment", segment)
		player:SetAttribute("GateKills", count)
		player:SetAttribute("GateLimit", (segment + 1) * SEGMENT - 1)

		-- the wall is drawn by the client, so the server checks it too
		if root.Position.Z >= (segment + 1) * SEGMENT + 2 then
			local back = (segment + 1) * SEGMENT - 6 - root.Position.Z
			entry.humanoid.Parent:PivotTo(entry.humanoid.Parent:GetPivot() + Vector3.new(0, 4, back))
		end
	end
end

Players.PlayerRemoving:Connect(function(player)
	open[player] = nil
	kills[player] = nil
	bosses[player] = nil
end)

return Gates
