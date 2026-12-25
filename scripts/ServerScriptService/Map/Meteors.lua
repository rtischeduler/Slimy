-- Now and then a meteor drops out of orbit onto an occupied planet.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Map = ReplicatedStorage:WaitForChild("Map")
local MapGenerator = require(Map:WaitForChild("MapGenerator"))
local Biomes = require(Map:WaitForChild("Biomes"))
local Events = require(Map:WaitForChild("BiomeEventConfig"))
local SlimeMotion = require(ReplicatedStorage:WaitForChild("Slimes"):WaitForChild("SlimeMotion"))
local AbilityCombat = require(ServerScriptService:WaitForChild("Abilities"):WaitForChild("AbilityCombat"))

local remote = Instance.new("RemoteEvent")
remote.Name = "Meteor"
remote.Parent = ReplicatedStorage

local FLIGHT = 2.4 -- also the warning time
local RADIUS = 9

local Meteors = {}
local rng = Random.new()
local nextFall = {}
local falling = {}

local function within(position, target, radius)
	local offset = position - target
	return Vector3.new(offset.X, 0, offset.Z).Magnitude < radius and math.abs(offset.Y) < 9
end

local function impact(target, targets, now, world)
	local hits = {}
	for slime in world.alive do
		if within(SlimeMotion.sample(slime.config, now), target, RADIUS + slime.radius * 0.5) then
			table.insert(hits, slime)
		end
	end
	for _, slime in hits do
		world.burn(slime, Events.SlimeImpact, nil)
	end
	for _, entry in targets do
		if within(entry.root.Position, target, RADIUS) then
			AbilityCombat.hurt(entry.humanoid, Events.PlayerImpact)
		end
	end
end

local function drop(seed, segment, anchor, now, world, watchers)
	local length = Events.SegmentLength
	for _ = 1, 8 do
		-- keep clear of the landing spot at the start of the planet
		local z = math.clamp(anchor.Z + rng:NextNumber(-30, 55), segment * length + 70, (segment + 1) * length - 30)
		local x = MapGenerator.trailAt(seed, z).X + rng:NextNumber(-22, 22)
		local target = world.ground(x, z)
		if target then
			for _, player in watchers do
				remote:FireClient(player, target, now + FLIGHT)
			end
			table.insert(falling, { target = target, lands = now + FLIGHT })
			return
		end
	end
end

function Meteors.step(seed, targets, now, world)
	local watchers, anchors = {}, {}
	for _, entry in targets do
		local segment = math.floor(entry.root.Position.Z / Events.SegmentLength)
		if segment >= #Biomes.Order then
			watchers[segment] = watchers[segment] or {}
			table.insert(watchers[segment], entry.player)
			anchors[segment] = anchors[segment] or {}
			table.insert(anchors[segment], entry.root.Position)
		end
	end

	for segment, players in watchers do
		if not nextFall[segment] then
			nextFall[segment] = now + 4
		elseif now >= nextFall[segment] then
			nextFall[segment] = now + rng:NextNumber(3, 6)
			local near = anchors[segment]
			drop(seed, segment, near[rng:NextInteger(1, #near)], now, world, players)
		end
	end
	for segment in nextFall do
		if not watchers[segment] then
			nextFall[segment] = nil
		end
	end

	for index = #falling, 1, -1 do
		local meteor = falling[index]
		if now >= meteor.lands then
			table.remove(falling, index)
			impact(meteor.target, targets, now, world)
		end
	end
end

return Meteors
