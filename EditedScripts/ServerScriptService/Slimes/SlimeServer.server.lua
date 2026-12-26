local Players = game:GetService("Players")
local Gates = require(game:GetService("ServerScriptService"):WaitForChild("Map"):WaitForChild("Gates"))
local PetCombat = require(game:GetService("ServerScriptService"):WaitForChild("Pets"):WaitForChild("PetCombat"))
local CoinService = require(game:GetService("ServerScriptService"):WaitForChild("Coins"):WaitForChild("CoinService"))
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ComboService = require(game:GetService("ServerScriptService"):WaitForChild("Coins"):WaitForChild("ComboService"))
local BiomeEvents = require(game:GetService("ServerScriptService"):WaitForChild("Map"):WaitForChild("BiomeEvents"))
local DailyService = require(game:GetService("ServerScriptService"):WaitForChild("Daily"):WaitForChild("DailyService"))
local PetXp = require(game:GetService("ServerScriptService"):WaitForChild("Pets"):WaitForChild("PetXp"))
local AbilityCombat = require(game:GetService("ServerScriptService"):WaitForChild("Abilities"):WaitForChild("AbilityCombat"))

local Map = ReplicatedStorage:WaitForChild("Map")
local Config = require(Map:WaitForChild("MapConfig"))
local MapGenerator = require(Map:WaitForChild("MapGenerator"))
local Slimes = ReplicatedStorage:WaitForChild("Slimes")
local Events = require(Map:WaitForChild("BiomeEventConfig"))
local Biomes = require(Map:WaitForChild("Biomes"))
local SlimeKinds = require(Slimes:WaitForChild("SlimeKinds"))
local SlimeMotion = require(Slimes:WaitForChild("SlimeMotion"))
local Variants = require(Slimes:WaitForChild("SlimeVariants"))

local WeaponConfig = require(ReplicatedStorage:WaitForChild("Weapons"):WaitForChild("WeaponConfig"))
local Upgrades = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades"):WaitForChild("UpgradeConfig"))
local WeaponAnimations = require(ReplicatedStorage.Weapons:WaitForChild("WeaponAnimations"))

while not ReplicatedStorage:GetAttribute("MapSeed") do
	ReplicatedStorage:GetAttributeChangedSignal("MapSeed"):Wait()
end

local seed = ReplicatedStorage:GetAttribute("MapSeed")
local trail = workspace:WaitForChild("Trail")

local SIZE = 0.8
local SAFE_Z = 100
local SIGHT = 45
local CONTACT_DAMAGE = 8
local CONTACT_COOLDOWN = 1
local WINDUP = 0.18
local REACH_SLACK = 7
local LATE = 0.25
local REPORT_WINDOW = 1.5
local SPIT_RANGE = 65
local SPIT_SPEED = 55
local SPIT_WINDUP = 0.45
local SPIT_DAMAGE = 10
local SPIT_REACH = 2.6
local GOO_TIME = 5
local GOO_RADIUS = 3.5
local GOO_SLOW = 0.55
local POUNCE_WINDUP = 0.7
local POUNCE_TIME = 0.7
local ARENA = 75
local BOSS_SIGHT = 85
local BOSS_RESPAWN = 8
local BOSS_RESET = 6
local EMERGE_WAIT = 0.8
local EMERGE_TIME = 1.1
local SEGMENT = Config.ChunkLength * Config.ChunksPerBiome
local CRIT_CHANCE = 0.18
local CRIT_POWER = 2.5
local Hearts = require(script.Parent:WaitForChild("Hearts"))
local BOSS_POUNCE_TIME = 1.1
local BOSS_SPIT_SPEED = 38
local STUN_TIME = 2
local STUN_POWER = 2
local PARRY_TIME = 0.45

local folder = Instance.new("Folder")
folder.Name = "Slimes"
folder.Parent = workspace

local attack = Instance.new("RemoteEvent")
attack.Name = "SlimeAttack"
attack.Parent = ReplicatedStorage

local report = Instance.new("RemoteEvent")
report.Name = "SlimeHit"
report.Parent = ReplicatedStorage

local spitRemote = Instance.new("RemoteEvent")
spitRemote.Name = "SlimeSpit"
spitRemote.Parent = ReplicatedStorage

local splatRemote = Instance.new("RemoteEvent")
splatRemote.Name = "SlimeSplat"
splatRemote.Parent = ReplicatedStorage

local rng = Random.new()
local blobs = {}
local nextBlob = 0
local goo = {}
local petBlobs = {}
local alive = {}
local chunks = {}
local lastAttack = {}
local swings = {}
local playerSegment = {}
local retired = {}
local waiting = {}
local sliding = {}
local nextSlide = 0
local bosses = {}
local nextAmbush = {}
local parry = {}
local nextGolden = {}

local function segmentAt(z)
	return math.max(math.floor(z / (Config.ChunkLength * Config.ChunksPerBiome)), 0)
end

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = { trail }

local function ground(x, z)
	local result = workspace:Raycast(Vector3.new(x, 200, z), Vector3.new(0, -240, 0), params)
	if result and result.Instance:IsA("WedgePart") and result.Position.Y >= 0.6 then
		return result.Position
	end
	return nil
end

local function reachable(from, to)
	if math.abs(to.Y - from.Y) > 6 then
		return false
	end
	local lift = Vector3.new(0, 2, 0)
	local result = workspace:Raycast(from + lift, to - from, params)
	return not result or result.Instance:IsA("WedgePart")
end

local function roots()
	local list = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if root and humanoid and humanoid.Health > 0 and not player:GetAttribute("Flying") then
			table.insert(list, { player = player, root = root, humanoid = humanoid })
		end
	end
	return list
end

local function flat(vector)
	return Vector3.new(vector.X, 0, vector.Z)
end

local function hop(slime, from, to, delay, duration, height)
	local config = slime.config
	SlimeMotion.begin(config, from)
	config:SetAttribute("To", to)
	config:SetAttribute("HopTime", duration)
	config:SetAttribute("HopHeight", height)
	config:SetAttribute("HopStart", workspace:GetServerTimeNow() + delay)
end

local function makeSlime(biome, choice, size, shade, position, record)
	local kind = SlimeKinds[biome][choice]
	local variant = Variants[size]
	local segment = segmentAt(position.Z)
	local golden = size ~= "Mini" and workspace:GetServerTimeNow() >= (nextGolden[segment] or 0) and rng:NextNumber() < Variants.Golden.chance
	if golden then
		nextGolden[segment] = workspace:GetServerTimeNow() + Variants.Golden.rest
		size, shade, variant = "Normal", 1, Variants.Normal
	end
	local scale = kind.scale * SIZE * variant.scale * rng:NextNumber(0.85, 1.15)
	local health = math.floor(kind.health * variant.health * Variants.healthBoost(segment) * (if golden then Variants.Golden.health else 1))

	local config = Instance.new("Configuration")
	config.Name = "Slime"
	config:SetAttribute("Biome", biome)
	config:SetAttribute("Kind", choice)
	config:SetAttribute("Size", size)
	config:SetAttribute("Shade", shade)
	config:SetAttribute("Scale", scale)
	config:SetAttribute("MaxHealth", health)
	config:SetAttribute("Health", health)
	config:SetAttribute("Dead", false)

	local slime = {
		config = config,
		record = record,
		home = position,
		radius = 2.7 * scale,
		health = health,
		variant = variant,
		damage = CONTACT_DAMAGE * variant.damage * Variants.damageBoost(segment),
		nextHop = workspace:GetServerTimeNow() + rng:NextNumber(0.5, 3),
		lastTouch = 0,
	}
	if golden then
		slime.golden = true
		slime.flights = 0
		slime.hitters = {}
		config:SetAttribute("Golden", true)
	elseif size ~= "Mini" and rng:NextNumber() < Variants.spitterChance(segment) then
		slime.spitter = true
		slime.nextSpit = workspace:GetServerTimeNow() + rng:NextNumber(1, 3)
		config:SetAttribute("Spitter", true)
		if segment >= 2 and rng:NextNumber() < 0.45 then
			slime.leads = true
			config:SetAttribute("Leads", true)
		end
	elseif size ~= "Mini" and rng:NextNumber() < Variants.pouncerChance(segment) then
		slime.pouncer = true
		slime.nextPounce = workspace:GetServerTimeNow() + rng:NextNumber(1, 3)
		config:SetAttribute("Pouncer", true)
	end
	slime.segment = segment
	hop(slime, position, position, -1, 0.5, 0)
	record.count += 1
	return slime
end

local function spawnSlime(index, record, avoid)
	for _ = 1, 12 do
		local z = index * Config.ChunkLength + rng:NextNumber(8, Config.ChunkLength - 8)
		if z < SAFE_Z or retired[segmentAt(z)] or z % SEGMENT > SEGMENT - 60 then
			continue
		end
		local center, width = MapGenerator.trailAt(seed, z)
		local x = math.clamp(center.X + rng:NextNumber(-width - 22, width + 22), -90, 90)
		local position = ground(x, z)
		if not position then
			continue
		end
		local near = false
		for _, entry in avoid do
			if (entry.root.Position - position).Magnitude < 50 then
				near = true
				break
			end
		end
		if near then
			continue
		end

		local biome = MapGenerator.biomeName(seed, z)
		local choice = rng:NextInteger(1, #SlimeKinds[biome])
		local size = Variants.pick(segmentAt(z), rng:NextNumber())
		local slime = makeSlime(biome, choice, size, rng:NextInteger(1, #Variants.Shades), position, record)
		if Biomes.base(biome) == "Snowfield" then
			slime.side = if position.X >= center.X then 1 else -1
			waiting[slime] = true
		else
			slime.config.Parent = folder
			alive[slime] = true
		end
		return
	end
end

local function discardPending(match)
	for _, list in { waiting, sliding } do
		for slime in list do
			if match(slime) then
				list[slime] = nil
				slime.record.count -= 1
				slime.config:Destroy()
			end
		end
	end
end

local function landslides(targets, now)
	for slime, finish in sliding do
		if now >= finish then
			sliding[slime] = nil
			alive[slime] = true
			slime.nextHop = now + 0.5
		end
	end
	if now < nextSlide then
		return
	end
	for slime in waiting do
		for _, entry in targets do
			if flat(entry.root.Position - slime.home).Magnitude < Events.SlideRange then
				local config = slime.config
				local start = now + Events.SlideDelay
				config:SetAttribute("SlideFrom", slime.home + Vector3.new(slime.side * 24, 17, rng:NextNumber(-7, 7)))
				config:SetAttribute("SlideStart", start)
				config.Parent = folder
				waiting[slime] = nil
				sliding[slime] = start + Events.SlideTime
				nextSlide = now + 0.4
				return
			end
		end
	end
end

local function hiding(position)
	for attempt = 1, 16 do
		local z = position.Z + rng:NextNumber(-15, 38)
		local center, width = MapGenerator.trailAt(seed, z)
		local side = if rng:NextNumber() < 0.5 then -1 else 1
		local x = math.clamp(center.X + side * (width + rng:NextNumber(4, 30)), -90, 90)
		local result = workspace:Raycast(Vector3.new(x, 200, z), Vector3.new(0, -240, 0), params)
		if not result or flat(result.Position - position).Magnitude < 10 then
			continue
		end
		local hit, part = result.Position, result.Instance
		local biome = Biomes[MapGenerator.biomeName(seed, z)]
		if hit.Y < -0.6 then
			return Vector3.new(x, -4.5, z), Vector3.new(x, 0.2, z), biome.water:Lerp(Color3.new(1, 1, 1), 0.35)
		elseif attempt > 7 and hit.Y >= 0.6 then
			if part:IsA("WedgePart") then
				return hit - Vector3.new(0, 4, 0), hit, biome.path[1]
			elseif part.Size.Y < 40 then
				return part.Position, hit, biome.ground[1]
			end
		end
	end
	return nil
end

local function ambush(entry, record, now)
	local position = entry.root.Position
	local source, spot, tint = hiding(position)
	if not source then
		return
	end
	local landing
	for _ = 1, 10 do
		local angle = rng:NextNumber(0, math.pi * 2)
		local reach = rng:NextNumber(6, 14)
		local found = ground(position.X + math.cos(angle) * reach, position.Z + math.sin(angle) * reach)
		if found and found.Z > SAFE_Z and segmentAt(found.Z) == segmentAt(position.Z) and (found - source).Magnitude < 38 then
			landing = found
			break
		end
	end
	if not landing then
		return
	end
	local biome = MapGenerator.biomeName(seed, landing.Z)
	local choice = rng:NextInteger(1, #SlimeKinds[biome])
	local size = Variants.pick(segmentAt(landing.Z), rng:NextNumber())
	local slime = makeSlime(biome, choice, size, rng:NextInteger(1, #Variants.Shades), source, record)
	local leap = now + EMERGE_WAIT
	slime.home = landing
	slime.lastTouch = leap + EMERGE_TIME
	slime.config:SetAttribute("EmergeAt", leap)
	slime.config:SetAttribute("EmergeUntil", leap + EMERGE_TIME)
	slime.config:SetAttribute("EmergeSpot", spot)
	slime.config:SetAttribute("EmergeColor", tint)
	slime.config.Parent = folder
	sliding[slime] = leap + EMERGE_TIME
	task.delay(0.2, function()
		if sliding[slime] then
			hop(slime, source, landing, math.max(leap - workspace:GetServerTimeNow(), 0), EMERGE_TIME, 13)
		end
	end)
end

local function ambushes(playing, now)
	for _, entry in playing do
		local position = entry.root.Position
		local segment = segmentAt(position.Z)
		if position.Z <= SAFE_Z or retired[segment] or position.Z % SEGMENT > SEGMENT - ARENA - 10 or now < (nextAmbush[entry.player] or 0) then
			continue
		end
		local record = chunks[math.floor(position.Z / Config.ChunkLength)]
		if not record then
			continue
		end
		local nearby = 0
		for _, list in { alive, sliding } do
			for slime in list do
				if flat(slime.home - position).Magnitude < 55 then
					nearby += 1
				end
			end
		end
		local missing = Variants.crowd(segment) - nearby
		if missing <= 0 then
			nextAmbush[entry.player] = now + 1
			continue
		end
		for _ = 1, math.min(missing, 1 + math.min(segment // 3, 1)) do
			ambush(entry, record, now)
		end
		nextAmbush[entry.player] = now + rng:NextNumber(3, 5)
	end
end

local PET_BIAS = 0.7 -- slimes would rather chase a pet than its owner

local function chasing(player)
	local count = 0
	for other in alive do
		if other.target == player then
			count += 1
		end
	end
	return count
end

local function escape(slime)
	alive[slime] = nil
	slime.record.count -= 1
	slime.config:SetAttribute("Escaped", true)
	slime.config:SetAttribute("Dead", true)
	task.delay(1.5, slime.config.Destroy, slime.config)
end

local function flee(slime, now, targets)
	local from = slime.config:GetAttribute("To")
	local threat, distance = nil, if slime.alarmed then math.huge else 40
	for _, entry in targets do
		local d = flat(entry.root.Position - from).Magnitude
		if d < distance then
			threat, distance = entry, d
		end
	end

	if threat and not slime.alarmed then
		slime.alarmed = true
		slime.config:SetAttribute("Fleeing", true)
	end

	local to = from
	if slime.alarmed then
		slime.flights += 1
		if slime.flights > Variants.Golden.flights then
			escape(slime)
			return
		end
	end

	local away = if threat then flat(from - threat.root.Position) else Vector3.zero
	if away.Magnitude < 0.1 then
		local angle = rng:NextNumber(0, math.pi * 2)
		away = Vector3.new(math.cos(angle), 0, math.sin(angle))
	end
	local step = if slime.alarmed then Variants.Golden.step else 4
	local jitter = rng:NextNumber(-25, 25)
	for _, turn in { 0, 55, -55, 100, -100, 145, -145 } do
		local direction = CFrame.Angles(0, math.rad(turn + jitter), 0):VectorToWorldSpace(away.Unit)
		local spot = ground(from.X + direction.X * step, from.Z + direction.Z * step)
		if spot and spot.Z > SAFE_Z and segmentAt(spot.Z) == slime.segment and reachable(from, spot) then
			to = spot
			break
		end
	end

	local duration = if slime.alarmed then 0.4 else 0.6
	hop(slime, from, to, 0.08, duration, if slime.alarmed then 4.5 else 2.4)
	slime.nextHop = now + 0.08 + duration + (if slime.alarmed then 0.12 else rng:NextNumber(1, 2.5))
end

local function think(slime, now, targets)
	if slime.golden then
		flee(slime, now, targets)
		return
	end
	local from = slime.config:GetAttribute("To")
	local best, distance = nil, if slime.boss then BOSS_SIGHT elseif slime.spitter then SPIT_RANGE else SIGHT
	for _, entry in targets do
		if slime.boss and entry.root.Position.Z < slime.arena then
			continue
		end
		if not slime.boss and not entry.pet and slime.target ~= entry.player and chasing(entry.player) >= Variants.chasers(slime.segment) then
			continue
		end
		local d = flat(entry.root.Position - from).Magnitude * (if entry.pet then PET_BIAS else 1)
		if d < distance and entry.root.Position.Z > SAFE_Z - 20 then
			best, distance = entry, d
		end
	end

	slime.target = if not best then nil elseif best.pet then true else best.player

	local goal
	if best then
		local offset = flat(best.root.Position - from)
		local step = math.min(math.max(offset.Magnitude - slime.radius * 0.5, 0), slime.variant.step)
		if slime.spitter and offset.Magnitude < 32 then
			-- hold its distance: back off when crowded, otherwise stay put
			step = if offset.Magnitude < 14 then -slime.variant.step * 0.6 else 0
		end
		goal = from + (if offset.Magnitude > 0.1 then offset.Unit * step else Vector3.zero)
	else
		goal = slime.home + Vector3.new(rng:NextNumber(-6, 6), 0, rng:NextNumber(-6, 6))
	end
	if slime.boss then
		goal = Vector3.new(goal.X, goal.Y, math.clamp(goal.Z, slime.arena, slime.limit))
	end

	local to = ground(goal.X, goal.Z)
	if not to or not reachable(from, to) then
		local angle = rng:NextNumber(0, math.pi * 2)
		to = ground(from.X + math.cos(angle) * 3, from.Z + math.sin(angle) * 3)
		if not to or not reachable(from, to) then
			to = from
		end
	end

	local duration = if best then slime.variant.hop else slime.variant.hop + 0.1
	hop(slime, from, to, WINDUP, duration, if best then 3.4 else 2.4)
	slime.nextHop = now + WINDUP + duration + (if best then rng:NextNumber(0.3, 0.6) else rng:NextNumber(1.2, 3)) * slime.variant.rest
end

local function remove(slime)
	alive[slime] = nil
	slime.record.count -= 1
	slime.config:Destroy()
end

local function kill(slime, floor, now)
	alive[slime] = nil
	slime.record.count -= 1
	slime.record.nextRespawn = now + (if slime.boss then BOSS_RESPAWN else Variants.respawnTime(slime.segment))
	hop(slime, floor, floor, -1, 0.5, 0)
	slime.config:SetAttribute("Dead", true)
	task.delay(1.5, slime.config.Destroy, slime.config)
end

local function split(parent, floor)
	local count = parent.variant.split
	if count == 0 or not parent.record.model.Parent then
		return
	end
	local config = parent.config
	local biome, choice, shade = config:GetAttribute("Biome"), config:GetAttribute("Kind"), config:GetAttribute("Shade")
	local turn = rng:NextNumber(0, math.pi * 2)
	for index = 1, count do
		local angle = turn + index / count * math.pi * 2
		local spot = ground(floor.X + math.cos(angle) * 8, floor.Z + math.sin(angle) * 8)
		if not spot or not reachable(floor, spot) then
			spot = floor
		end
		local mini = makeSlime(biome, choice, "Mini", shade, floor, parent.record)
		mini.home = spot
		mini.nextHop = workspace:GetServerTimeNow() + 1
		mini.lastTouch = workspace:GetServerTimeNow()
		mini.config.Parent = folder
		alive[mini] = true
		task.delay(0.1, function()
			if alive[mini] then
				hop(mini, floor, spot, 0, 0.6, 7)
			end
		end)
	end
end

local function reward(slime, floor, attacker)
	if slime.boss then
		for hitter, at in slime.hitters do
			if hitter.Parent and at > (hitter:GetAttribute("TeleportedAt") or 0) then
				Gates.kill(hitter, slime.home.Z)
				Gates.boss(hitter, slime.segment)
				DailyService.add(hitter, "kills", 1)
				DailyService.add(hitter, "bosses", 1)
				PetXp.add(hitter, 10)
				CoinService.drop(hitter, floor, slime.stats.coins)
			end
		end
		return
	end
	if slime.golden then
		for hitter, at in slime.hitters do
			if hitter.Parent and at > (hitter:GetAttribute("TeleportedAt") or 0) then
				Gates.kill(hitter, slime.home.Z)
				DailyService.add(hitter, "kills", 1)
				PetXp.add(hitter, 5)
				CoinService.drop(hitter, floor, Variants.goldenCoins(slime.segment))
			end
		end
		return
	end
	task.defer(split, slime, floor)
	Gates.kill(attacker, slime.home.Z)
	local bonus = math.floor(slime.config:GetAttribute("MaxHealth") / 75)
	local coins = ComboService.kill(attacker, rng:NextInteger(1, 3) + bonus, workspace:GetServerTimeNow(), floor)
	CoinService.drop(attacker, floor, coins)
	if attacker then
		DailyService.add(attacker, "kills", 1)
		PetXp.add(attacker, 1)
		DailyService.best(attacker, "combo", attacker:GetAttribute("Combo") or 0)
	end
end

local function burn(slime, amount, attacker)
	if slime.hitters and attacker then
		slime.hitters[attacker] = workspace:GetServerTimeNow()
	end
	slime.health = math.max(slime.health - amount, 0)
	slime.config:SetAttribute("Health", slime.health)
	if slime.health <= 0 then
		local now = workspace:GetServerTimeNow()
		local current = SlimeMotion.sample(slime.config, now)
		local floor = ground(current.X, current.Z) or slime.config:GetAttribute("To")
		kill(slime, floor, now)
		reward(slime, floor, attacker)
	end
end

local function damage(slime, amount, source, attacker, knock)
	if slime.hitters and attacker then
		slime.hitters[attacker] = workspace:GetServerTimeNow()
	end
	local config = slime.config
	if slime.stunUntil and workspace:GetServerTimeNow() < slime.stunUntil then
		amount *= STUN_POWER
	end
	slime.health = math.max(slime.health - amount, 0)
	local now = workspace:GetServerTimeNow()
	local current = SlimeMotion.sample(config, now)
	local floor = ground(current.X, current.Z) or config:GetAttribute("To")
	config:SetAttribute("Health", slime.health)

	if slime.health <= 0 then
		kill(slime, floor, now)
		reward(slime, floor, attacker)
		return
	end
	if slime.boss or slime.landing then
		return
	end

	local away = flat(floor - source)
	away = if away.Magnitude > 0.1 then away.Unit else Vector3.zero
	knock = (knock or 3) / Variants.weight(slime.segment, config:GetAttribute("Size"))
	local to = floor
	for _, share in { 1, 0.6, 0.3 } do
		local spot = ground(floor.X + away.X * knock * share, floor.Z + away.Z * knock * share)
		if spot and reachable(floor, spot) then
			to = spot
			break
		end
	end
	hop(slime, floor, to, 0, 0.35, 1 + knock * 0.15)
	slime.nextHop = now + 0.8
end

local function living(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 then
		return nil
	end
	return character, root
end

attack.OnServerEvent:Connect(function(player, id)
	if type(id) ~= "number" or player:GetAttribute("Paused") then
		return
	end
	local now = os.clock()
	local weapon = WeaponConfig.get(player:GetAttribute("Weapon"))
	local stats = weapon or WeaponConfig.Fists
	local allowed = lastAttack[player] or 0
	if now < allowed - LATE then
		return
	end
	local character = living(player)
	if not character then
		return
	end
	lastAttack[player] = math.max(allowed, now) + 1 / stats.speed - 0.03
	parry[player] = { expires = now + PARRY_TIME, range = stats.range + 5, damage = Upgrades.damage(player, stats.damage) }

	local list = swings[player] or {}
	swings[player] = list
	for key, swing in list do
		if now - swing.at > REPORT_WINDOW then
			list[key] = nil
		end
	end
	list[id] = { at = now, stats = stats }
	character:SetAttribute("Swing", now)
end)

report.OnServerEvent:Connect(function(player, id, claimed)
	local list = swings[player]
	local swing = list and type(id) == "number" and list[id]
	if not swing or type(claimed) ~= "table" then
		return
	end
	list[id] = nil

	local stats = swing.stats
	local age = os.clock() - swing.at
	local impact = WeaponAnimations.duration(stats.speed) * WeaponAnimations.HIT
	local character, root = living(player)
	if not character or age < impact - LATE or age > REPORT_WINDOW then
		return
	end

	local lookup = {}
	for slime in alive do
		lookup[slime.config] = slime
	end

	local time = workspace:GetServerTimeNow()
	local count = 0
	for index = 1, stats.targets do
		local config = claimed[index]
		local slime = typeof(config) == "Instance" and lookup[config]
		if not slime then
			continue
		end
		lookup[config] = nil
		local offset = SlimeMotion.sample(config, time) - root.Position
		local goal = config:GetAttribute("To") - root.Position
		local distance = math.min(flat(offset).Magnitude, flat(goal).Magnitude) - slime.radius
		if distance < stats.range + REACH_SLACK and math.abs(offset.Y) < 14 then
			count += 1
			config:SetAttribute("WeaponHitBy", player.UserId)
			config:SetAttribute("WeaponHit", workspace:GetServerTimeNow())
			local amount = Upgrades.damage(player, stats.damage)
			if rng:NextNumber() < CRIT_CHANCE then
				amount = math.floor(amount * CRIT_POWER)
				config:SetAttribute("CritBy", player.UserId)
				config:SetAttribute("CritDamage", amount)
				config:SetAttribute("CritAt", workspace:GetServerTimeNow())
			end
			damage(slime, amount, root.Position, player, stats.knock)
			if alive[slime] then
				AbilityCombat.ignite(player, slime)
			end
		end
	end
end)

Players.PlayerRemoving:Connect(function(player)
	lastAttack[player] = nil
	swings[player] = nil
end)

local function manageChunks(targets)
	local wanted = {}
	for _, entry in targets do
		local current = math.max(math.floor(entry.root.Position.Z / Config.ChunkLength), 0)
		for index = math.max(current - 1, 0), current + 3 do
			if trail:FindFirstChild("Chunk" .. index) then
				wanted[index] = true
			end
		end
	end

	for index, record in chunks do
		if not wanted[index] or trail:FindFirstChild("Chunk" .. index) ~= record.model then
			for slime in alive do
				if slime.record == record then
					remove(slime)
				end
			end
			discardPending(function(slime)
				return slime.record == record
			end)
			chunks[index] = nil
		end
	end

	local now = workspace:GetServerTimeNow()
	for index in wanted do
		local record = chunks[index]
		if not record then
			record = { model = trail:FindFirstChild("Chunk" .. index), count = 0, nextRespawn = 0 }
			chunks[index] = record
			for _ = 1, Variants.perChunk(segmentAt(index * Config.ChunkLength)) do
				spawnSlime(index, record, targets)
			end
		elseif record.count < Variants.perChunk(segmentAt(index * Config.ChunkLength)) and now >= record.nextRespawn then
			record.nextRespawn = now + Variants.respawnTime(segmentAt(index * Config.ChunkLength))
			spawnSlime(index, record, targets)
		end
	end
end

local function trackBiomes(targets, now)
	local occupied, left, entered = {}, {}, {}
	for _, entry in targets do
		local segment = segmentAt(entry.root.Position.Z)
		local previous = playerSegment[entry.player]
		playerSegment[entry.player] = segment
		occupied[segment] = true
		if previous and previous ~= segment then
			left[previous] = true
		end
		if retired[segment] then
			retired[segment] = nil
			entered[segment] = true
		end
	end

	for segment in left do
		if occupied[segment] then
			continue
		end
		retired[segment] = true
		discardPending(function(slime)
			return segmentAt(slime.home.Z) == segment
		end)
		for slime in alive do
			if segmentAt(slime.home.Z) == segment then
				local current = SlimeMotion.sample(slime.config, now)
				kill(slime, ground(current.X, current.Z) or slime.config:GetAttribute("To"), now)
			end
		end
	end

	for index, record in chunks do
		if entered[segmentAt(index * Config.ChunkLength)] then
			for _ = record.count + 1, Variants.perChunk(segmentAt(index * Config.ChunkLength)) do
				spawnSlime(index, record, targets)
			end
		end
	end
end

Players.PlayerRemoving:Connect(function(player)
	playerSegment[player] = nil
	nextAmbush[player] = nil
	parry[player] = nil
end)

local function spit(slime, targets, now)
	local config = slime.config
	local origin = SlimeMotion.sample(config, now) + Vector3.new(0, slime.radius * 0.8, 0)
	local best, nearest, score = nil, SPIT_RANGE, SPIT_RANGE
	for _, entry in targets do
		local distance = (entry.root.Position - origin).Magnitude
		local weighted = distance * (if entry.pet then PET_BIAS else 1)
		if distance < SPIT_RANGE and weighted < score and entry.root.Position.Z > SAFE_Z and not workspace:Raycast(origin, entry.root.Position - origin, params) then
			best, nearest, score = entry, distance, weighted
		end
	end

	if not slime.spitAt then
		if best and now >= slime.nextSpit then
			slime.spitAt = now + SPIT_WINDUP
			config:SetAttribute("SpitAt", slime.spitAt)
		end
		return
	end
	if now < slime.spitAt then
		return
	end
	slime.spitAt = nil
	slime.nextSpit = now + math.max(3.4 - slime.segment * 0.2, 1.6) + rng:NextNumber(0, 0.8)
	if not best then
		return
	end

	-- aimed once, at where the player is now: moving dodges it
	nextBlob += 1
	local aim = best.root.Position
	if slime.leads then
		-- where they will be if they keep going
		aim += flat(best.root.AssemblyLinearVelocity) * (nearest / SPIT_SPEED)
		nearest = (aim - origin).Magnitude
	end
	local blob = {
		id = nextBlob,
		from = origin,
		to = aim,
		start = now,
		duration = math.max(nearest / SPIT_SPEED, 0.15),
		damage = SPIT_DAMAGE * Variants.damageBoost(slime.segment),
		progress = 0,
		segment = slime.segment,
		color = Variants.shade(SlimeKinds[config:GetAttribute("Biome")][config:GetAttribute("Kind")].color, config:GetAttribute("Shade")),
	}
	blobs[blob] = true
	spitRemote:FireAllClients(blob.id, blob.from, blob.to, blob.duration, blob.start, blob.color)
end

local function reflect(blob, point, player, swing, now)
	local boss = blob.owner
	blobs[blob] = nil
	splatRemote:FireAllClients(blob.id, point, nil, Color3.new(1, 1, 1), nil)
	if not alive[boss] then
		return
	end
	local goal = SlimeMotion.sample(boss.config, now) + Vector3.new(0, boss.radius, 0)
	local duration = math.max((goal - point).Magnitude / 80, 0.15)
	nextBlob += 1
	petBlobs[{ id = nextBlob, from = point, to = goal, lands = now + duration, target = boss, damage = math.max(swing.damage * 2, math.floor(boss.stats.health * 0.04)), player = player, color = Color3.fromRGB(255, 244, 120), sure = true }] = true
	spitRemote:FireAllClients(nextBlob, point, goal, duration, now, Color3.fromRGB(255, 244, 120), 3.2)
end

local function parried(blob, targets, point, now)
	if not blob.owner then
		return false
	end
	for _, entry in targets do
		local swing = entry.player and parry[entry.player]
		if swing and os.clock() < swing.expires and (entry.root.Position - point).Magnitude < swing.range then
			reflect(blob, point, entry.player, swing, now)
			return true
		end
	end
	return false
end

local function flyBlobs(targets, now)
	for blob in blobs do
		local goal = math.min((now - blob.start) / blob.duration, 1.8)
		local previous = Variants.arc(blob.from, blob.to, blob.progress)
		-- small steps so a fast blob cannot skip past anyone
		local steps = math.max(math.ceil((goal - blob.progress) * blob.duration * SPIT_SPEED / 1.5), 1)
		local from = blob.progress
		for index = 1, steps do
			local progress = from + (goal - from) * index / steps
			local point = Variants.arc(blob.from, blob.to, progress)
			if parried(blob, targets, point, now) then
				break
			end
			local struck = nil
			for _, entry in targets do
				if entry.segment == blob.segment and (entry.root.Position - point).Magnitude < SPIT_REACH then
					struck = entry
					break
				end
			end
			local wall = not struck and workspace:Raycast(previous, point - previous, params)
			if struck then
				struck.hurt(blob.damage)
			end
			if struck or wall or progress >= 1.8 then
				blobs[blob] = nil
				local at = if wall then wall.Position else point
				local floor = not struck and ground(at.X, at.Z)
				local sticks = floor and math.abs(at.Y - floor.Y) < 8
				if sticks then
					table.insert(goo, { position = floor, expires = now + GOO_TIME })
				end
				splatRemote:FireAllClients(blob.id, at, if struck and struck.player then struck.player.UserId else nil, blob.color, if sticks then GOO_TIME else nil)
				break
			end
			previous = point
		end
		blob.progress = goal
	end
end

local function slow(targets, now)
	for index = #goo, 1, -1 do
		if now >= goo[index].expires then
			table.remove(goo, index)
		end
	end
	for _, entry in targets do
		local humanoid = entry.humanoid
		local stuck = false
		for _, puddle in goo do
			local offset = entry.root.Position - puddle.position
			if flat(offset).Magnitude < GOO_RADIUS and offset.Y < 5 then
				stuck = true
				break
			end
		end
		local base = humanoid:GetAttribute("BaseSpeed")
		if stuck and not base then
			humanoid:SetAttribute("BaseSpeed", humanoid.WalkSpeed)
			humanoid.WalkSpeed *= GOO_SLOW
		elseif not stuck and base then
			humanoid.WalkSpeed = base
			humanoid:SetAttribute("BaseSpeed", nil)
		end
	end
end

-- crouch, then leap to where the player is heading
local function pounce(slime, targets, now)
	local config = slime.config
	if slime.landing then
		if now >= slime.landing then
			slime.landing = nil
			if slime.boss then
				slime.stunUntil = now + STUN_TIME
				slime.spitAt = nil
				slime.nextHop = slime.stunUntil + 0.3
				slime.nextSpit = math.max(slime.nextSpit, slime.stunUntil + 0.6)
				slime.nextPounce = math.max(slime.nextPounce, slime.stunUntil + 1.5)
				config:SetAttribute("SpitAt", 0)
				config:SetAttribute("StunUntil", slime.stunUntil)
			end
			local here = config:GetAttribute("To")
			for _, entry in targets do
				local offset = entry.root.Position - here
				if flat(offset).Magnitude < slime.radius + 3 and math.abs(offset.Y) < 7 then
					slime.lastTouch = now
					entry.hurt(slime.damage * (if slime.boss then 2 else 1.5))
				end
			end
			if slime.boss then
				local color = SlimeKinds[config:GetAttribute("Biome")][1].color
				local sticks = slime.stats.goo
				if sticks then
					table.insert(goo, { position = here, expires = now + GOO_TIME })
				end
				splatRemote:FireAllClients(0, here + Vector3.new(0, 1, 0), nil, color, if sticks then GOO_TIME else nil)
			end
		end
		return
	end
	local from = config:GetAttribute("To")
	local boss = slime.boss
	if slime.crouch then
		slime.nextHop = now + 1
		if now < slime.crouch.at then
			return
		end
		local entry = slime.crouch.entry
		slime.crouch = nil
		if not entry.root.Parent then
			return
		end
		local airtime = if boss then BOSS_POUNCE_TIME else POUNCE_TIME
		local goal = entry.root.Position + flat(entry.root.AssemblyLinearVelocity) * airtime * 0.7
		if boss then
			goal = Vector3.new(goal.X, goal.Y, math.clamp(goal.Z, slime.arena, slime.limit))
		end
		local to = ground(goal.X, goal.Z)
		if to and flat(to - from).Magnitude < 50 then
			hop(slime, from, to, 0.1, airtime, if boss then 18 else 11)
			slime.landing = now + airtime + 0.2
			slime.nextHop = now + airtime + 0.8
			config:SetAttribute("PounceSpot", to)
			config:SetAttribute("PounceLand", slime.landing)
		end
		return
	end
	if now < slime.nextPounce then
		return
	end
	local ordered = table.clone(targets)
	table.sort(ordered, function(a, b)
		return flat(a.root.Position - from).Magnitude * (if a.pet then PET_BIAS else 1)
			< flat(b.root.Position - from).Magnitude * (if b.pet then PET_BIAS else 1)
	end)
	for _, entry in ordered do
		local distance = flat(entry.root.Position - from).Magnitude
		local near = if boss then slime.radius + 3 else 8
		local far = if boss then 50 else 36
		if distance > near and distance < far and entry.root.Position.Z > (if boss then slime.arena else SAFE_Z) then
			slime.crouch = { at = now + (if boss then slime.stats.windup else POUNCE_WINDUP), entry = entry }
			slime.nextPounce = now + (if boss then slime.stats.pounceRest else rng:NextNumber(3, 4.5))
			slime.nextHop = now + 1
			config:SetAttribute("PounceAt", slime.crouch.at)
			return
		end
	end
end

local function bossSpit(slime, targets, now)
	local config = slime.config
	local stats = slime.stats
	local origin = SlimeMotion.sample(config, now) + Vector3.new(0, slime.radius * 1.1, 0)
	local best, nearest = nil, BOSS_SIGHT
	for _, entry in targets do
		local distance = (entry.root.Position - origin).Magnitude
		if distance < nearest and entry.root.Position.Z > slime.arena and not workspace:Raycast(origin, entry.root.Position - origin, params) then
			best, nearest = entry, distance
		end
	end

	if not slime.spitAt then
		if best and now >= slime.nextSpit and not slime.crouch and not slime.landing then
			slime.spitAt = now + SPIT_WINDUP
			config:SetAttribute("SpitAt", slime.spitAt)
		end
		return
	end
	if now < slime.spitAt then
		return
	end
	slime.spitAt = nil
	slime.nextSpit = now + stats.spitRest
	if not best then
		return
	end

	local aim = best.root.Position
	if stats.leads then
		aim += flat(best.root.AssemblyLinearVelocity) * (nearest / BOSS_SPIT_SPEED)
	end
	local color = SlimeKinds[config:GetAttribute("Biome")][config:GetAttribute("Kind")].color
	for index = 1, stats.volley do
		local turn = math.rad((index - (stats.volley + 1) / 2) * 16)
		local offset = CFrame.Angles(0, turn, 0):VectorToWorldSpace(aim - origin)
		nextBlob += 1
		local blob = {
			id = nextBlob,
			from = origin,
			to = origin + offset,
			start = now,
			duration = math.max(offset.Magnitude / BOSS_SPIT_SPEED, 0.15),
			damage = stats.spit,
			owner = slime,
			progress = 0,
			segment = slime.segment,
			color = color,
		}
		blobs[blob] = true
		spitRemote:FireAllClients(blob.id, blob.from, blob.to, blob.duration, blob.start, blob.color, 2.8)
	end
end

local function spawnBoss(segment, record, now)
	local z = (segment + 1) * SEGMENT - 22
	local center = MapGenerator.trailAt(seed, z)
	local position = ground(center.X, z)
	if not position then
		return nil
	end
	local stats = Variants.boss(segment)
	local biome = MapGenerator.biomeName(seed, z)
	local scale = SlimeKinds[biome][1].scale * SIZE * stats.scale

	local config = Instance.new("Configuration")
	config.Name = "Slime"
	for name, value in { Biome = biome, Kind = 1, Size = "Boss", Shade = 1, Scale = scale, MaxHealth = stats.health, Health = stats.health, Dead = false, Boss = true } do
		config:SetAttribute(name, value)
	end

	local slime = {
		config = config,
		record = record,
		home = position,
		radius = 2.7 * scale,
		health = stats.health,
		variant = Variants.Boss,
		damage = stats.damage,
		nextHop = now + 1,
		lastTouch = 0,
		segment = segment,
		boss = true,
		stats = stats,
		hitters = {},
		arena = (segment + 1) * SEGMENT - ARENA,
		limit = (segment + 1) * SEGMENT - 12,
		pouncer = true,
		nextPounce = now + 3,
		nextSpit = now + 2,
		lastFought = now,
	}
	hop(slime, position, position, -1, 0.5, 0)
	record.count += 1
	config.Parent = folder
	alive[slime] = true
	return slime
end

local function dropHearts(slime, now)
	local share = slime.health / slime.stats.health
	local due = if share <= 0.25 then 3 elseif share <= 0.5 then 2 elseif share <= 0.75 then 1 else 0
	if due <= (slime.dropped or 0) then
		return
	end
	slime.dropped = due
	local here = SlimeMotion.sample(slime.config, now)
	local turn = rng:NextNumber(0, math.pi * 2)
	for index = 1, 2 do
		local angle = turn + index * math.pi + rng:NextNumber(-0.5, 0.5)
		local reach = slime.radius + rng:NextNumber(5, 10)
		local z = math.clamp(here.Z + math.sin(angle) * reach, slime.arena, slime.limit)
		local spot = ground(here.X + math.cos(angle) * reach, z) or ground(MapGenerator.trailAt(seed, z).X, z)
		if spot then
			Hearts.drop(here + Vector3.new(0, slime.radius, 0), spot)
		end
	end
end

local function manageBosses(targets, now)
	local wanted = {}
	for _, entry in targets do
		local segment = segmentAt(entry.root.Position.Z)
		local close = entry.root.Position.Z > (segment + 1) * SEGMENT - 220
		if close and Gates.wantsBoss(entry.player, segment) and trail:FindFirstChild("Chunk" .. math.floor(((segment + 1) * SEGMENT - 22) / Config.ChunkLength)) then
			wanted[segment] = true
		end
	end
	for segment in wanted do
		local boss = bosses[segment]
		if not boss then
			boss = { record = { count = 0, nextRespawn = 0 } }
			bosses[segment] = boss
		end
		if not alive[boss.slime] and now >= boss.record.nextRespawn then
			boss.slime = spawnBoss(segment, boss.record, now)
		end
	end
	for segment, boss in bosses do
		local slime = boss.slime
		if not slime or not alive[slime] then
			continue
		end
		local watched = false
		for _, entry in targets do
			if segmentAt(entry.root.Position.Z) == segment then
				watched = true
				if entry.root.Position.Z >= slime.arena then
					slime.lastFought = now
				end
			end
		end
		if not watched and not wanted[segment] then
			remove(slime)
		elseif now - slime.lastFought > BOSS_RESET and slime.health < slime.stats.health then
			slime.dropped = 0
			slime.health = slime.stats.health
			slime.config:SetAttribute("Health", slime.health)
			table.clear(slime.hitters)
		end
	end
end

local function clear(from, to)
	return not workspace:Raycast(from, to - from, params)
end

local function petSpit(from, to, duration, target, amount, player, color)
	nextBlob += 1
	local now = workspace:GetServerTimeNow()
	duration = math.max(duration, 0.15)
	petBlobs[{ pet = true, id = nextBlob, from = from, to = to, lands = now + duration, target = target, damage = amount, player = player, color = color }] = true
	spitRemote:FireAllClients(nextBlob, from, to, duration, now, color)
end

local function landPetBlobs(now)
	for blob in petBlobs do
		if now < blob.lands then
			continue
		end
		petBlobs[blob] = nil
		local slime = blob.target
		-- a slime that hopped well clear has dodged it
		if alive[slime] and (blob.sure or flat(SlimeMotion.sample(slime.config, now) - blob.to).Magnitude < slime.radius + 4) then
			damage(slime, blob.damage, blob.from, blob.player, 1)
			if blob.pet and alive[slime] then
				AbilityCombat.ignite(blob.player, slime)
			end
		end
		splatRemote:FireAllClients(blob.id, blob.to, nil, blob.color, nil)
	end
end

local nextManage = 0
local world = { alive = alive, damage = damage, ground = ground, segmentAt = segmentAt, burn = burn, clear = clear, petSpit = petSpit, ignite = AbilityCombat.ignite }

while true do
	local now = workspace:GetServerTimeNow()
	local targets = roots()
	trackBiomes(targets, now)
	ComboService.step(now)
	PetCombat.step(targets, now, world)
	AbilityCombat.step(now, world)
	local playing, busy = {}, {}
	for _, entry in targets do
		local segment = segmentAt(entry.root.Position.Z)
		if entry.player:GetAttribute("Paused") then
			busy[segment] = true
		else
			table.insert(playing, entry)
		end
	end
	local active = {}
	for _, entry in playing do
		active[segmentAt(entry.root.Position.Z)] = true
	end
	BiomeEvents.step(seed, playing, now, world)
	ambushes(playing, now)
	Hearts.step(playing, now)
	for _, boss in bosses do
		if boss.slime and alive[boss.slime] then
			dropHearts(boss.slime, now)
		end
	end
	landslides(targets, now)
	local foes = PetCombat.foes(now)
	for _, entry in playing do
		table.insert(foes, {
			player = entry.player,
			segment = segmentAt(entry.root.Position.Z),
			root = entry.root,
			radius = 0,
			hurt = function(amount)
				AbilityCombat.hurt(entry.humanoid, amount)
			end,
		})
	end
	landPetBlobs(now)
	flyBlobs(foes, now)
	local inBiome = {}
	for _, foe in foes do
		inBiome[foe.segment] = inBiome[foe.segment] or {}
		table.insert(inBiome[foe.segment], foe)
	end
	slow(targets, now)
	Gates.step(targets)

	if now >= nextManage then
		nextManage = now + 1
		manageChunks(targets)
		manageBosses(targets, now)
	end

	for slime in alive do
		-- everyone in this biome has a menu open, so it holds still
		if busy[slime.segment] and not active[slime.segment] then
			continue
		end
		if slime.stunUntil and now < slime.stunUntil then
			continue
		end
		local near = inBiome[slime.segment] or {}
		if now >= slime.nextHop then
			think(slime, now, near)
		end
		if slime.spitter and (slime.target or slime.spitAt) then
			spit(slime, near, now)
		end
		if slime.boss then
			bossSpit(slime, near, now)
		end
		if slime.pouncer and (slime.boss or slime.target or slime.crouch or slime.landing) then
			pounce(slime, near, now)
		end
		local position = SlimeMotion.sample(slime.config, now)
		if not slime.golden and now - slime.lastTouch >= CONTACT_COOLDOWN then
			for _, entry in near do
				local offset = entry.root.Position - position
				if flat(offset).Magnitude < slime.radius + 1.2 + entry.radius and math.abs(offset.Y) < 5 then
					slime.lastTouch = now
					entry.hurt(slime.damage * (if entry.pet then 0.6 else 1))
				end
			end
		end
	end

	task.wait(0.1)
end
