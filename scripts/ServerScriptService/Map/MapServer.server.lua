local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Map = ReplicatedStorage:WaitForChild("Map")
local Variants = require(game:GetService("ReplicatedStorage"):WaitForChild("Slimes"):WaitForChild("SlimeVariants"))
local Config = require(Map:WaitForChild("MapConfig"))
local MapGenerator = require(Map:WaitForChild("MapGenerator"))
local ProgressStore = require(script.Parent:WaitForChild("ProgressStore"))
local Gates = require(script.Parent:WaitForChild("Gates"))
local RebirthStore = require(script.Parent:WaitForChild("RebirthStore"))
local RebirthConfig = require(ReplicatedStorage:WaitForChild("Rebirth"):WaitForChild("RebirthConfig"))
local Biomes = require(Map:WaitForChild("Biomes"))
local ServerScriptService = game:GetService("ServerScriptService")
local CoinService = require(ServerScriptService:WaitForChild("Coins"):WaitForChild("CoinService"))
local resetWeapons = ServerScriptService:WaitForChild("Weapons"):WaitForChild("WeaponServer"):WaitForChild("ResetWeapons")
local PetCombat = require(game:GetService("ServerScriptService"):WaitForChild("Pets"):WaitForChild("PetCombat"))

local seed = if Config.Seed ~= 0 then Config.Seed else Random.new():NextInteger(1, 1000000)
local THICKNESS = 1
local ALWAYS_LOADED = 5
local STRIPS = 12

local baseplate = workspace:FindFirstChild("Baseplate")
if baseplate then
	baseplate:Destroy()
end

local trail = Instance.new("Folder")
trail.Name = "Trail"
trail.Parent = workspace

local function setup(part, parent)
	part.Anchored = true
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Parent = parent
	return part
end

local function block(parent, size, cframe)
	local part = Instance.new("Part")
	part.Size = size
	part.CFrame = cframe
	return setup(part, parent)
end

local function wedge(parent, size, cframe, color)
	local part = Instance.new("WedgePart")
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	setup(part, parent)
end

local function triangle(parent, a, b, c, color)
	local normal = (b - a):Cross(c - a).Unit
	local drop = normal * (THICKNESS / 2)
	a, b, c = a - drop, b - drop, c - drop
	local ab, ac, bc = b - a, c - a, c - b
	local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abd > acd and abd > bcd then
		c, a = a, c
	elseif acd > bcd and acd > abd then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	local right = ac:Cross(ab).Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local height = math.abs(ab:Dot(up))
	wedge(parent, Vector3.new(THICKNESS, height, math.abs(ab:Dot(back))), CFrame.fromMatrix((a + b) / 2, right, up, back), color)
	wedge(parent, Vector3.new(THICKNESS, height, math.abs(ac:Dot(back))), CFrame.fromMatrix((a + c) / 2, -right, up, -back), color)
end

local chunks = {}
local held = {}
local placed = {}

local function buildChunk(index)
	if chunks[index] then
		return
	end
	local data = MapGenerator.generate(seed, index)
	local length = Config.ChunkLength
	local middle = (index + 0.5) * length

	local model = Instance.new("Model")
	model.Name = "Chunk" .. index
	model:SetAttribute("Index", index)
	model:SetAttribute("Biome", data.biome)
	pcall(function()
		model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	end)

	for _, tri in data.terrain do
		triangle(model, tri[1], tri[2], tri[3], tri[4])
	end

	for _, collider in data.colliders do
		block(model, collider.size, collider.cframe)
	end

	for _, side in { -1, 1 } do
		block(model, Vector3.new(2, 160, length), CFrame.new(side * (Config.ShoreStart + 4), 60, middle))
	end
	if index == 0 then
		block(model, Vector3.new(Config.HalfWidth * 2, 160, 2), CFrame.new(0, 60, Config.StartShore - 4))
	end

	local startZ = index * length
	local nearWater, nearGround = MapGenerator.surface(seed, startZ)
	local farWater, farGround = MapGenerator.surface(seed, startZ + length)
	local middleWater, middleGround = MapGenerator.surface(seed, middle)
	local uniform = nearWater == farWater and nearWater == middleWater and nearGround == farGround and nearGround == middleGround
	local strips = if uniform then 1 else STRIPS
	local depth = length / strips

	for strip = 1, strips do
		local z = startZ + (strip - 0.5) * depth
		local waterColor, groundColor = MapGenerator.surface(seed, z)

		local seabed = block(model, Vector3.new(1200, 2, depth), CFrame.new(0, Config.SeaFloor - 1.5, z))
		seabed.Color = groundColor
		seabed.Transparency = 0

		local water = block(model, Vector3.new(1200, 1, depth), CFrame.new(0, -0.5, z))
		water.Name = "Water"
		water.Color = waterColor
		water.Transparency = 0.3
		water.CanCollide = false
		water.CanQuery = false
	end

	model.Parent = trail
	chunks[index] = model
end

local spawnCFrame = MapGenerator.spawnCFrame(seed)

local spawnLocation = workspace:FindFirstChildOfClass("SpawnLocation")
if not spawnLocation then
	spawnLocation = Instance.new("SpawnLocation")
	spawnLocation.Parent = workspace
end
for _, child in spawnLocation:GetChildren() do
	if child:IsA("Decal") then
		child:Destroy()
	end
end
spawnLocation.Anchored = true
spawnLocation.CanCollide = false
spawnLocation.Transparency = 1
spawnLocation.Size = Vector3.new(8, 1, 8)
spawnLocation.CFrame = spawnCFrame
spawnLocation.Enabled = true

for _, other in workspace:GetDescendants() do
	if other:IsA("SpawnLocation") and other ~= spawnLocation then
		other.Enabled = false
	end
end

for index = 0, ALWAYS_LOADED do
	buildChunk(index)
end

ReplicatedStorage:SetAttribute("MapSeed", seed)

local function isHeld(index)
	for _, centre in held do
		if index >= centre - 1 and index <= centre + Config.ChunksAhead then
			return true
		end
	end
	return false
end

-- once per visit: nobody starts past what their best weapon could have opened
local function checkProgress(player)
	if player:GetAttribute("ProgressChecked") then
		return
	end
	local deadline = os.clock() + 10
	while player.Parent and not (player:GetAttribute("WeaponsLoaded") and RebirthStore.count(player)) and os.clock() < deadline do
		task.wait(0.1)
	end
	if not player:GetAttribute("WeaponsLoaded") then
		return -- never set anyone back on a guess
	end
	local best = 1
	for tier in string.gmatch(player:GetAttribute("Weapons") or "", ":(%d+)") do
		best = math.max(best, tonumber(tier))
	end
	local segment = Config.ChunkLength * Config.ChunksPerBiome
	local limit = Variants.reach(best)
	if ProgressStore.furthest(player) // segment > limit then
		ProgressStore.setBack(player, limit * segment + 30)
	end
	-- World 2 needs a rebirth, even for those who flew there before rebirths existed
	local rebirths = RebirthStore.count(player)
	if rebirths and rebirths < RebirthConfig.SpaceRebirths and ProgressStore.furthest(player) // segment >= #Biomes.Order then
		ProgressStore.setBack(player, (#Biomes.Order - 1) * segment + 30)
	end
	player:SetAttribute("ProgressChecked", true)
end

local function sendToSaved(player, character)
	placed[player] = nil
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not root then
		return
	end
	while not character:IsDescendantOf(workspace) do
		character.AncestryChanged:Wait()
	end
	task.wait(0.1)
	root.Anchored = true
	while player.Parent and not ProgressStore.furthest(player) do
		task.wait(0.1)
	end
	checkProgress(player)
	if player.Character ~= character or not root.Parent then
		return
	end
	local length = Config.ChunkLength * Config.ChunksPerBiome
	local saved = ProgressStore.furthest(player)
	saved = math.min(saved, saved // length * length + length - 100)
	local target = MapGenerator.spawnCFrame(seed, saved)
	local centre = math.floor(target.Position.Z / Config.ChunkLength)
	held[player] = centre
	for index = math.max(centre - 1, 0), centre + Config.ChunksAhead do
		buildChunk(index)
	end
	pcall(function()
		player:RequestStreamAroundAsync(target.Position, 5)
	end)
	if player.Character ~= character or not root.Parent then
		return
	end
	character:PivotTo(target + Vector3.new(0, 4, 0))
	root.Anchored = false
	root.AssemblyLinearVelocity = Vector3.zero
	placed[player] = character
	character:SetAttribute("Placed", true)
	task.wait(2)
	if player.Character == character then
		held[player] = nil
	end
end

local teleport = Instance.new("RemoteEvent")
teleport.Name = "BiomeTeleport"
teleport.Parent = ReplicatedStorage

local teleporting = {}

teleport.OnServerEvent:Connect(function(player, segment)
	if type(segment) ~= "number" or segment % 1 ~= 0 or segment < 0 or teleporting[player] then
		return
	end
	local length = Config.ChunkLength * Config.ChunksPerBiome
	local furthest = ProgressStore.furthest(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if segment >= #Biomes.Order and (RebirthStore.count(player) or 0) < RebirthConfig.SpaceRebirths then
		return
	end
	if not furthest or segment > furthest // length or not root or not humanoid or humanoid.Health <= 0 or placed[player] ~= character then
		return
	end

	teleporting[player] = true
	placed[player] = nil
	local from = math.max(math.floor(root.Position.Z / length), 0)
	local target = MapGenerator.spawnCFrame(seed, segment * length + 30)
	local centre = math.floor(target.Position.Z / Config.ChunkLength)
	held[player] = centre
	root.Anchored = true
	for index = math.max(centre - 1, 0), centre + Config.ChunksAhead do
		buildChunk(index)
	end
	pcall(function()
		player:RequestStreamAroundAsync(target.Position, 5)
	end)

	if player.Character == character and root.Parent and humanoid.Health > 0 then
		player:SetAttribute("TeleportedAt", workspace:GetServerTimeNow())
		Gates.reset(player, from)
		character:PivotTo(target + Vector3.new(0, 4, 0))
		root.Anchored = false
		root.AssemblyLinearVelocity = Vector3.zero
		humanoid.Health = humanoid.MaxHealth
		PetCombat.reset(player)
		placed[player] = character
		task.wait(2)
	elseif root.Parent then
		root.Anchored = false
	end
	if player.Character == character then
		held[player] = nil
	end
	teleporting[player] = nil
end)

local FLIGHT = 11.2
local launch = Instance.new("RemoteEvent")
launch.Name = "RocketLaunch"
launch.Parent = ReplicatedStorage

launch.OnServerEvent:Connect(function(player, segment)
	if type(segment) ~= "number" or segment % 1 ~= 0 or segment < 0 or teleporting[player] then
		return
	end
	local length = Config.ChunkLength * Config.ChunksPerBiome
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 or placed[player] ~= character or not Gates.canLaunch(player, segment) then
		return
	end
	local padZ = (segment + 1) * length - 12
	local pad = MapGenerator.trailAt(seed, padZ)
	if (root.Position - pad).Magnitude > 30 then
		return
	end

	teleporting[player] = true
	placed[player] = nil
	player:SetAttribute("Flying", true)
	root.Anchored = true
	local target = MapGenerator.spawnCFrame(seed, (segment + 1) * length + 30)
	local centre = math.floor(target.Position.Z / Config.ChunkLength)
	held[player] = centre
	for index = math.max(centre - 1, 0), centre + Config.ChunksAhead do
		buildChunk(index)
	end
	pcall(function()
		player:RequestStreamAroundAsync(target.Position, 5)
	end)
	launch:FireAllClients(player, segment, FLIGHT)
	task.wait(FLIGHT)

	if player.Character == character and root.Parent and humanoid.Health > 0 then
		player:SetAttribute("TeleportedAt", workspace:GetServerTimeNow())
		Gates.launched(player, segment)
		character:PivotTo(target + Vector3.new(0, 4, 0))
		root.Anchored = false
		root.AssemblyLinearVelocity = Vector3.zero
		PetCombat.reset(player)
		placed[player] = character
	elseif root.Parent then
		root.Anchored = false
	end
	player:SetAttribute("Flying", false)
	task.wait(2)
	if player.Character == character then
		held[player] = nil
	end
	teleporting[player] = nil
end)

-- Rebirth: pay, lose coins, weapons and map progress, then die and respawn in Meadow.
-- Upgrades, abilities and pets are left alone.
local rebirth = Instance.new("RemoteFunction")
rebirth.Name = "RebirthRequest"
rebirth.Parent = ReplicatedStorage

local function respawnReborn(player)
	task.wait(0.6) -- time for the menu to close and let go of the character
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		local root = character:FindFirstChild("HumanoidRootPart")
		if root then
			root.Anchored = false
		end
		humanoid.Health = 0
	end
	while player.Parent and player.Character == character do
		task.wait(0.1)
	end
	player:SetAttribute("Rebirthing", nil)
	teleporting[player] = nil
end

rebirth.OnServerInvoke = function(player)
	local count = RebirthStore.count(player)
	if not count or not player:GetAttribute("WeaponsLoaded") or not ProgressStore.furthest(player) then
		return false, "Still loading, try again"
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if teleporting[player] or not humanoid or humanoid.Health <= 0 or placed[player] ~= character then
		return false, "Try again in a moment"
	end
	local price = RebirthConfig.cost(count)
	if (player:GetAttribute("Coins") or 0) < price then
		return false, "Not enough coins"
	end

	teleporting[player] = true -- no teleports or launches meanwhile
	player:SetAttribute("Rebirthing", true)
	local taken = CoinService.takeAll(player, price)
	if not taken or not RebirthStore.add(player) then
		if taken then
			CoinService.add(player, taken)
		end
		player:SetAttribute("Rebirthing", nil)
		teleporting[player] = nil
		return false, "Could not save, try again"
	end

	placed[player] = nil -- stop recording this character's position as progress
	CoinService.clearDrops(player)
	resetWeapons:Invoke(player)
	ProgressStore.setBack(player, 0)
	Gates.forget(player)
	player:SetAttribute("TeleportedAt", workspace:GetServerTimeNow())
	task.spawn(respawnReborn, player)
	return true
end

local function onPlayer(player)
	player.RespawnLocation = spawnLocation
	task.spawn(ProgressStore.load, player)
	task.spawn(RebirthStore.load, player)
	player.CharacterAdded:Connect(function(character)
		sendToSaved(player, character)
	end)
	if player.Character then
		task.spawn(sendToSaved, player, player.Character)
	end
end

Players.PlayerAdded:Connect(onPlayer)
Players.PlayerRemoving:Connect(function(player)
	held[player] = nil
	placed[player] = nil
	teleporting[player] = nil
end)
for _, player in Players:GetPlayers() do
	onPlayer(player)
end

while true do
	local wanted = {}
	for index = 0, ALWAYS_LOADED do
		wanted[index] = true
	end

	for _, player in Players:GetPlayers() do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root then
			local current = math.max(math.floor(root.Position.Z / Config.ChunkLength), 0)
			for index = math.max(current - Config.ChunksBehind, 0), current + Config.ChunksAhead do
				wanted[index] = true
			end
			player:SetAttribute("Distance", math.max(math.floor(root.Position.Z), 0))
			player:SetAttribute("Biome", MapGenerator.biomeName(seed, root.Position.Z))
			if placed[player] == player.Character and not player:GetAttribute("Rebirthing") then
				ProgressStore.reach(player, root.Position.Z)
			end
		end
	end

	local missing = {}
	for index in wanted do
		if not chunks[index] then
			table.insert(missing, index)
		end
	end
	table.sort(missing)
	for _, index in missing do
		buildChunk(index)
		task.wait()
	end

	for index, model in chunks do
		if not wanted[index] and not isHeld(index) then
			model:Destroy()
			chunks[index] = nil
		end
	end

	task.wait(0.5)
end
