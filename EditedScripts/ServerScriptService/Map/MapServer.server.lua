local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Map = ReplicatedStorage:WaitForChild("Map")
local Config = require(Map:WaitForChild("MapConfig"))
local MapGenerator = require(Map:WaitForChild("MapGenerator"))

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

local function buildChunk(index)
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

local function sendToStart(character)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not root then
		return
	end
	while not character:IsDescendantOf(workspace) do
		character.AncestryChanged:Wait()
	end
	task.wait(0.1)
	root.AssemblyLinearVelocity = Vector3.zero
	character:PivotTo(spawnCFrame + Vector3.new(0, 4, 0))
end

local function onPlayer(player)
	player.RespawnLocation = spawnLocation
	player.CharacterAdded:Connect(sendToStart)
	if player.Character then
		task.spawn(sendToStart, player.Character)
	end
end

Players.PlayerAdded:Connect(onPlayer)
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
		if not wanted[index] then
			model:Destroy()
			chunks[index] = nil
		end
	end

	task.wait(0.5)
end
