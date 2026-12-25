local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Map = ReplicatedStorage:WaitForChild("Map")
local MapGenerator = require(Map:WaitForChild("MapGenerator"))
local Events = require(Map:WaitForChild("BiomeEventConfig"))
local SlimeMotion = require(ReplicatedStorage:WaitForChild("Slimes"):WaitForChild("SlimeMotion"))
local AbilityCombat = require(ServerScriptService:WaitForChild("Abilities"):WaitForChild("AbilityCombat"))

local Meteors = require(ServerScriptService:WaitForChild("Map"):WaitForChild("Meteors"))

local eruption = Instance.new("RemoteEvent")
eruption.Name = "Eruption"
eruption.Parent = ReplicatedStorage

local BiomeEvents = {}

local rng = Random.new()
local nextEruption = {}
local lava = {}

local function scorch(pool, targets, now, world, slimeDamage, playerDamage)
	local hits = {}
	for slime in world.alive do
		local offset = SlimeMotion.sample(slime.config, now) - pool.position
		if Vector3.new(offset.X, 0, offset.Z).Magnitude < Events.LavaRadius + slime.radius * 0.5 and math.abs(offset.Y) < 7 then
			table.insert(hits, slime)
		end
	end
	for _, slime in hits do
		world.burn(slime, slimeDamage, nil)
	end
	for _, entry in targets do
		local offset = entry.root.Position - pool.position
		if Vector3.new(offset.X, 0, offset.Z).Magnitude < Events.LavaRadius and math.abs(offset.Y) < 7 then
			AbilityCombat.hurt(entry.humanoid, playerDamage)
		end
	end
end

local function launch(seed, segment, watchers, anchor, now, world)
	local length = Events.SegmentLength
	for _ = 1, 8 do
		local z = math.clamp(anchor.Z + rng:NextNumber(-25, 65), segment * length + 10, (segment + 1) * length - 10)
		local center, width = MapGenerator.trailAt(seed, z)
		local target = world.ground(center.X + rng:NextNumber(-width, width) * 0.8, z)
		if not target then
			continue
		end
		local volcanoes = Events.volcanoes(segment)
		local source = volcanoes[1]
		for _, volcano in volcanoes do
			if (volcano.base - target).Magnitude < (source.base - target).Magnitude then
				source = volcano
			end
		end
		for _, player in watchers do
			eruption:FireClient(player, source.crater, target)
		end
		table.insert(lava, { position = target, lands = now + Events.EruptionFlight, landed = false, nextTick = 0 })
		return
	end
end

function BiomeEvents.step(seed, targets, now, world)
	Meteors.step(seed, targets, now, world)
	local watchers, anchors = {}, {}
	for _, entry in targets do
		local z = entry.root.Position.Z
		if z >= 0 and MapGenerator.biomeName(seed, z) == "Volcano" then
			local segment = math.floor(z / Events.SegmentLength)
			watchers[segment] = watchers[segment] or {}
			table.insert(watchers[segment], entry.player)
			anchors[segment] = entry.root.Position
		end
	end

	for segment, players in watchers do
		if not nextEruption[segment] then
			nextEruption[segment] = now + 3
		elseif now >= nextEruption[segment] then
			nextEruption[segment] = now + rng:NextNumber(4, 7)
			launch(seed, segment, players, anchors[segment], now, world)
		end
	end
	for segment in nextEruption do
		if not watchers[segment] then
			nextEruption[segment] = nil
		end
	end

	for index = #lava, 1, -1 do
		local pool = lava[index]
		if not pool.landed then
			if now >= pool.lands then
				pool.landed = true
				pool.nextTick = now + 0.5
				scorch(pool, targets, now, world, Events.SlimeImpact, Events.PlayerImpact)
			end
		elseif now > pool.lands + Events.LavaHot then
			table.remove(lava, index)
		elseif now >= pool.nextTick then
			pool.nextTick += 0.5
			scorch(pool, targets, now, world, Events.SlimeTick, Events.PlayerTick)
		end
	end
end

return BiomeEvents
