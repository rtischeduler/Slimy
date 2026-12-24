local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Map = ReplicatedStorage:WaitForChild("Map")
local Config = require(Map:WaitForChild("MapConfig"))
local MapGenerator = require(Map:WaitForChild("MapGenerator"))

local seed = if Config.Seed ~= 0 then Config.Seed else Random.new():NextInteger(1, 1000000)
local data = MapGenerator.generate(seed)

local baseplate = workspace:FindFirstChild("Baseplate")
if baseplate then
	baseplate:Destroy()
end

local model = Instance.new("Model")
model.Name = "MapCollision"
pcall(function()
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
end)

local function setup(part)
	part.Anchored = true
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Parent = model
	return part
end

local THICKNESS = 1

local function wedge(size, cframe, color)
	local part = Instance.new("WedgePart")
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	setup(part)
end

local function triangle(a, b, c, color)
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
	wedge(Vector3.new(THICKNESS, height, math.abs(ab:Dot(back))), CFrame.fromMatrix((a + b) / 2, right, up, back), color)
	wedge(Vector3.new(THICKNESS, height, math.abs(ac:Dot(back))), CFrame.fromMatrix((a + c) / 2, -right, up, -back), color)
end

for _, tri in data.terrain do
	triangle(tri[1], tri[2], tri[3], Config.Palette[tri[4]])
end

for _, collider in data.colliders do
	local part = Instance.new("Part")
	part.Size = collider.size
	part.CFrame = collider.cframe
	setup(part)
end

local seabed = setup(Instance.new("Part"))
seabed.Name = "Seabed"
seabed.Size = Vector3.new(2048, 2, 2048)
seabed.Position = Vector3.new(0, Config.SeaFloor - 1, 0)
seabed.Color = Config.Palette.WetSand
seabed.Transparency = 0

local water = setup(Instance.new("Part"))
water.Name = "Water"
water.Size = Vector3.new(2048, 1, 2048)
water.Position = Vector3.new(0, -0.5, 0)
water.Color = Config.Palette.Water
water.Transparency = 0.3
water.CanCollide = false
water.CanQuery = false

model.Parent = workspace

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
spawnLocation.CFrame = data.spawn

ReplicatedStorage:SetAttribute("MapSeed", seed)
