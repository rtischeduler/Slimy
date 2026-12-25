local GameSettings = require(game:GetService("ReplicatedStorage"):WaitForChild("UI"):WaitForChild("GameSettings"))
local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Map = ReplicatedStorage:WaitForChild("Map")
local MapGenerator = require(Map:WaitForChild("MapGenerator"))

while not ReplicatedStorage:GetAttribute("MapSeed") do
	ReplicatedStorage:GetAttributeChangedSignal("MapSeed"):Wait()
end

local seed = ReplicatedStorage:GetAttribute("MapSeed")

local SPEED = 9
local SPACING = 40
local COUNT = 25
local BEHIND = 460
local LANE = 85
local LOW, HIGH = 64, 88
local VARIANTS = 5
local IMAGE_WIDTH, IMAGE_HEIGHT = 32, 8
local REPAINT_INTERVAL = 0.1

local folder = Instance.new("Model")
folder.Name = "Clouds"
folder.Parent = workspace

local function cloudTriangles(variant)
	local rng = Random.new(variant * 977)
	local triangles = {}

	local function puff(x, y, z, size)
		MapGenerator.blob(triangles, rng, Vector3.new(x, y, z), size, Color3.new(1, 1, 1), 0.2)
	end

	puff(0, 1.5, -4, rng:NextNumber(8, 9.5))
	puff(rng:NextNumber(-7, -5), 0, rng:NextNumber(-8, 0), rng:NextNumber(5, 6.5))
	puff(rng:NextNumber(5, 7), 0, rng:NextNumber(-6, 2), rng:NextNumber(5, 6.5))
	puff(rng:NextNumber(-2, 2), 0.5, rng:NextNumber(6, 8), rng:NextNumber(6, 7.5))
	puff(rng:NextNumber(-3, 3), -0.5, rng:NextNumber(14, 16), rng:NextNumber(4, 5))
	puff(rng:NextNumber(-3, 3), -1.2, rng:NextNumber(21, 23), rng:NextNumber(2.2, 3))

	for _, tri in triangles do
		for i = 1, 3 do
			local p = tri[i]
			tri[i] = Vector3.new(p.X, math.max(p.Y, -3), p.Z)
		end
	end

	return triangles
end

local function cloudShape(variant)
	local triangles = cloudTriangles(variant)
	local low = Vector3.one * math.huge
	local high = -low
	for _, tri in triangles do
		low = low:Min(tri[1]):Min(tri[2]):Min(tri[3])
		high = high:Max(tri[1]):Max(tri[2]):Max(tri[3])
	end
	local center = (low + high) / 2
	local size = high - low

	local mesh = AssetService:CreateEditableMesh()
	assert(mesh, "EditableMesh memory budget exceeded")

	for _, tri in triangles do
		local a, b, c = tri[1] - center, tri[2] - center, tri[3] - center
		local cross = (b - a):Cross(c - a)
		if cross.Magnitude < 0.001 then
			continue
		end
		local face = mesh:AddTriangle(mesh:AddVertex(a), mesh:AddVertex(b), mesh:AddVertex(c))
		local normalId = mesh:AddNormal(cross.Unit)
		mesh:SetFaceNormals(face, { normalId, normalId, normalId })

		local uvs = {}
		for i, p in { a, b, c } do
			local u = math.clamp(p.Z / size.Z + 0.5, 0.5 / IMAGE_WIDTH, 1 - 0.5 / IMAGE_WIDTH)
			local v = math.clamp(0.5 - p.Y / size.Y, 0.5 / IMAGE_HEIGHT, 1 - 0.5 / IMAGE_HEIGHT)
			uvs[i] = mesh:AddUV(Vector2.new(u, v))
		end
		mesh:SetFaceUVs(face, uvs)
	end

	local content = Content.fromObject(mesh)
	pcall(function()
		local result, stored = AssetService:CreateDataModelContentAsync(content)
		if result == Enum.CreateContentResult.Success then
			content = stored
			mesh:Destroy()
		end
	end)

	return content
end

local function cloudSlot(content)
	local part = AssetService:CreateMeshPartAsync(content, {
		CollisionFidelity = Enum.CollisionFidelity.Box,
	})

	local image = AssetService:CreateEditableImage({ Size = Vector2.new(IMAGE_WIDTH, IMAGE_HEIGHT) })
	assert(image, "EditableImage memory budget exceeded")

	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
	part.Color = Color3.new(1, 1, 1)
	part.TextureContent = Content.fromObject(image)

	return {
		part = part,
		image = image,
		baseSize = part.Size,
		pixels = buffer.create(IMAGE_WIDTH * IMAGE_HEIGHT * 4),
		id = nil,
		painted = nil,
		paintedAt = 0,
	}
end

local function biomeColor(z, row)
	local first, second, t = MapGenerator.weights(seed, z)
	local shade = row / (IMAGE_HEIGHT - 1)
	return first.cloud[1]:Lerp(first.cloud[2], shade):Lerp(second.cloud[1]:Lerp(second.cloud[2], shade), t)
end

local function uniformBiome(z, length)
	local a, b = MapGenerator.weights(seed, z - length / 2)
	local c, d = MapGenerator.weights(seed, z + length / 2)
	if a == b and b == c and c == d then
		return a
	end
	return nil
end

local function paint(slot, z, now)
	local length = slot.part.Size.Z
	local uniform = uniformBiome(z, length)
	if uniform then
		if slot.painted == uniform then
			return
		end
	elseif slot.painted == false and now - slot.paintedAt < REPAINT_INTERVAL then
		return
	end

	for x = 0, IMAGE_WIDTH - 1 do
		local columnZ = z + ((x + 0.5) / IMAGE_WIDTH - 0.5) * length
		for y = 0, IMAGE_HEIGHT - 1 do
			local color = biomeColor(columnZ, y)
			local offset = (y * IMAGE_WIDTH + x) * 4
			buffer.writeu8(slot.pixels, offset, math.round(color.R * 255))
			buffer.writeu8(slot.pixels, offset + 1, math.round(color.G * 255))
			buffer.writeu8(slot.pixels, offset + 2, math.round(color.B * 255))
			buffer.writeu8(slot.pixels, offset + 3, 255)
		end
	end
	slot.image:WritePixelsBuffer(Vector2.zero, slot.image.Size, slot.pixels)
	slot.painted = uniform or false
	slot.paintedAt = now
end

local function assign(slot, id)
	local rng = Random.new((seed * 7919 + id * 104729) % 2147483647)
	slot.id = id
	slot.painted = nil
	slot.lane = rng:NextNumber(-LANE, LANE)
	slot.height = rng:NextNumber(LOW, HIGH)
	slot.shift = rng:NextNumber(-12, 12)
	slot.phase = rng:NextNumber(0, math.pi * 2)
	slot.part.Size = slot.baseSize * rng:NextNumber(0.75, 1.4)
end

local slots = {}

local ok, message = pcall(function()
	local shapes = {}
	for variant = 1, VARIANTS do
		shapes[variant] = cloudShape(variant)
	end
	for index = 0, COUNT - 1 do
		slots[index] = cloudSlot(shapes[index % VARIANTS + 1])
	end
end)

if not ok then
	folder:Destroy()
	warn("Clouds unavailable: " .. tostring(message))
	return
end

local parts = {}
local cframes = table.create(COUNT)
for index = 0, COUNT - 1 do
	table.insert(parts, slots[index].part)
end

-- space has meteors instead: clouds that would sit over a planet are tucked under the sea
local MapConfig = require(Map:WaitForChild("MapConfig"))
local SPACE_START = #require(Map:WaitForChild("Biomes")).Order * MapConfig.ChunkLength * MapConfig.ChunksPerBiome

local function update()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local now = workspace:GetServerTimeNow()
	local drift = now * SPEED
	local first = math.ceil((camera.CFrame.Position.Z - BEHIND + drift) / SPACING)

	for id = first, first + COUNT - 1 do
		local index = id % COUNT
		local slot = slots[index]
		if slot.id ~= id then
			assign(slot, id)
		end

		local z = id * SPACING - drift + slot.shift
		local center = MapGenerator.trailAt(seed, z)
		local ahead = MapGenerator.trailAt(seed, z + 4)
		local behind = MapGenerator.trailAt(seed, z - 4)
		local forward = Vector3.new(ahead.X - behind.X, 0, 8).Unit
		local bob = math.sin(now * 0.4 + slot.phase) * 1.2
		local position = Vector3.new(center.X + slot.lane, if z >= SPACE_START then -500 else slot.height + bob, z)

		cframes[index + 1] = CFrame.lookAt(position, position - forward)
		paint(slot, z, now)
	end

	workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
end

update()
for _, part in parts do
	part.Parent = folder
end
local function show()
	folder.Parent = if GameSettings.get("vfx") then workspace else nil
end
GameSettings.Changed:Connect(show)
show()
RunService.RenderStepped:Connect(update)
