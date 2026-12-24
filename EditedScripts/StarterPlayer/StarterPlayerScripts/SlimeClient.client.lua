local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Map = ReplicatedStorage:WaitForChild("Map")
local MapGenerator = require(Map:WaitForChild("MapGenerator"))
local Slimes = ReplicatedStorage:WaitForChild("Slimes")
local SlimeKinds = require(Slimes:WaitForChild("SlimeKinds"))
local SlimeMotion = require(Slimes:WaitForChild("SlimeMotion"))

local attack = ReplicatedStorage:WaitForChild("SlimeAttack")

local rgb = Color3.fromRGB
local UP = Vector3.new(0, 1, 0)
local DARK = rgb(28, 30, 44)
local WHITE = rgb(255, 255, 255)
local BLACK = rgb(0, 0, 0)

local folder = Instance.new("Folder")
folder.Name = "SlimeVisuals"
folder.Parent = workspace

local function addBody(list, rng, color)
	local sides = 10
	local rings = { { 2.3, 0 }, { 2.75, 0.7 }, { 2.45, 1.9 }, { 1.65, 2.9 }, { 0.75, 3.4 } }
	local shades = { color:Lerp(BLACK, 0.2), color:Lerp(BLACK, 0.06), color, color:Lerp(WHITE, 0.14), color:Lerp(WHITE, 0.3) }
	local points = {}
	for r, ring in rings do
		points[r] = {}
		for k = 0, sides - 1 do
			local angle = (k + 0.5) / sides * math.pi * 2 - math.pi / 2 - math.pi / sides * 2
			local radius = ring[1] * (1 + rng:NextNumber(-0.025, 0.025))
			points[r][k] = Vector3.new(math.cos(angle) * radius, ring[2], math.sin(angle) * radius)
		end
	end

	local center = Vector3.new(0, 1.5, 0)
	local function face(a, b, c, shade)
		if (b - a):Cross(c - a):Dot((a + b + c) / 3 - center) < 0 then
			b, c = c, b
		end
		table.insert(list, { a, b, c, shade })
	end

	local top = Vector3.new(0, 3.55, 0)
	for k = 0, sides - 1 do
		local n = (k + 1) % sides
		for r = 1, #rings - 1 do
			face(points[r][k], points[r][n], points[r + 1][n], shades[r])
			face(points[r][k], points[r + 1][n], points[r + 1][k], shades[r])
		end
		face(points[#rings][k], points[#rings][n], top, shades[#rings])
		face(points[1][n], points[1][k], Vector3.zero, shades[1])
	end
end

local function addFace(list, rng)
	for _, side in { -1, 1 } do
		MapGenerator.blob(list, rng, Vector3.new(side * 0.85, 1.9, -2.2), 0.45, DARK, 0)
		MapGenerator.blob(list, rng, Vector3.new(side * 0.85 + 0.12, 2.08, -2.63), 0.14, WHITE, 0)
	end
	MapGenerator.blob(list, rng, Vector3.new(0, 1.2, -2.42), 0.24, DARK, 0)
end

local accessories = {}

function accessories.Sprout(list, rng, color)
	local top = Vector3.new(0, 4.4, 0)
	MapGenerator.prism(list, Vector3.new(0, 3.4, 0), top, 0.2, 0.14, 5, color, 0)
	for _, side in { -1, 1 } do
		local middle = top + Vector3.new(side * 0.7, 0.4, 0)
		MapGenerator.prism(list, top, middle, 0.1, 0.5, 4, color, 0)
		MapGenerator.prism(list, middle, middle + Vector3.new(side * 0.7, 0.2, 0), 0.5, 0, 4, color, 0)
	end
end

function accessories.Starfish(list, rng, color)
	local center = Vector3.new(0.7, 3.4, -0.2)
	for k = 0, 4 do
		local angle = k / 5 * math.pi * 2
		local out = Vector3.new(math.cos(angle) * 1.3, -0.15, math.sin(angle) * 1.3)
		MapGenerator.prism(list, center, center + out, 0.45, 0, 4, color, 0)
	end
	MapGenerator.blob(list, rng, center + UP * 0.1, 0.45, color:Lerp(WHITE, 0.25), 0.1)
end

function accessories.Mushroom(list, rng, color)
	MapGenerator.prism(list, Vector3.new(0, 3.2, 0), Vector3.new(0, 4, 0), 0.6, 0.45, 6, rgb(244, 232, 208), 0)
	MapGenerator.prism(list, Vector3.new(0, 3.8, 0), Vector3.new(0, 5.2, 0), 1.9, 0.3, 7, color, 0.3)
end

function accessories.Crystal(list, rng, color)
	for _, data in { { 0, 0, 2.1, 0.5 }, { -0.8, 0.2, 1.4, 0.36 }, { 0.7, 0.5, 1.2, 0.32 } } do
		local base = Vector3.new(data[1], 3, data[2])
		local tilt = Vector3.new(data[1] * 0.45, 1, data[2] * 0.3).Unit
		local middle = base + tilt * data[3] * 0.7
		MapGenerator.prism(list, base, middle, data[4] * 0.8, data[4], 5, color, 0)
		MapGenerator.prism(list, middle, base + tilt * data[3], data[4], 0, 5, color, 0)
	end
end

function accessories.Leaf(list, rng, color)
	local stem = Vector3.new(0, 4.1, 0)
	local middle = Vector3.new(1, 4.5, 0)
	MapGenerator.prism(list, Vector3.new(0, 3.4, 0), stem, 0.18, 0.12, 4, rgb(140, 90, 52), 0)
	MapGenerator.prism(list, stem, middle, 0.1, 0.8, 4, color, 0.8)
	MapGenerator.prism(list, middle, Vector3.new(2.2, 4.3, 0), 0.8, 0, 4, color, 0.8)
end

function accessories.Snowcap(list, rng, color)
	MapGenerator.prism(list, Vector3.new(0, 2.85, 0), Vector3.new(0, 3.9, 0), 1.9, 0.55, 8, color, 0.2)
	MapGenerator.blob(list, rng, Vector3.new(0, 4.15, 0), 0.6, color, 0.15)
end

function accessories.Cactus(list, rng, color)
	for k = 0, 6 do
		local angle = k / 7 * math.pi * 2 + 0.3
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local base = out * 1.8 + UP * 2.5
		MapGenerator.prism(list, base, base + out * 0.9 + UP * 0.6, 0.25, 0, 4, color, 0)
	end
	MapGenerator.prism(list, Vector3.new(0, 3.4, 0), Vector3.new(0, 4, 0), 0.35, 0.9, 6, rgb(255, 108, 140), 0)
	MapGenerator.blob(list, rng, Vector3.new(0, 4.1, 0), 0.35, rgb(255, 214, 60), 0.1)
end

function accessories.Bubbles(list, rng, color)
	MapGenerator.blob(list, rng, Vector3.new(-0.6, 3.5, 0.3), 0.75, color, 0.1)
	MapGenerator.blob(list, rng, Vector3.new(0.9, 3.1, -0.2), 0.5, color, 0.1)
	MapGenerator.blob(list, rng, Vector3.new(0.2, 4.4, 0), 0.32, color:Lerp(WHITE, 0.3), 0.1)
	MapGenerator.blob(list, rng, Vector3.new(-2.2, 1.6, 0.8), 0.5, color, 0.1)
end

function accessories.Blossom(list, rng, color)
	local center = Vector3.new(0.5, 3.6, -0.3)
	for k = 0, 4 do
		local angle = k / 5 * math.pi * 2
		local out = Vector3.new(math.cos(angle), 0.15, math.sin(angle))
		MapGenerator.prism(list, center, center + out * 0.8, 0.2, 0.6, 5, color, 0)
		MapGenerator.prism(list, center + out * 0.8, center + out * 1.35, 0.6, 0, 5, color, 0)
	end
	MapGenerator.blob(list, rng, center + UP * 0.25, 0.38, rgb(255, 214, 60), 0.1)
end

function accessories.Flame(list, rng, color)
	for _, data in { { 0, 2.3, 0.75 }, { -0.8, 1.4, 0.5 }, { 0.8, 1.6, 0.5 } } do
		local base = Vector3.new(data[1], 3.2, 0.2)
		local middle = base + Vector3.new(data[1] * 0.3, data[2] * 0.5, 0)
		MapGenerator.prism(list, base, middle, data[3] * 0.6, data[3], 6, color, 0)
		MapGenerator.prism(list, middle, base + Vector3.new(data[1] * 0.4, data[2], 0.3), data[3], 0, 6, color:Lerp(rgb(255, 232, 90), 0.5), 0)
	end
end

function accessories.Sprinkles(list, rng, color)
	local palette = { color, rgb(110, 190, 255), rgb(255, 206, 70), rgb(130, 222, 120) }
	for k = 0, 8 do
		local angle = k / 9 * math.pi * 2
		local radius = if k % 2 == 0 then 1.2 else 0.65
		local base = Vector3.new(math.cos(angle) * radius, 3.55 - radius * 0.35, math.sin(angle) * radius)
		local lean = Vector3.new(rng:NextNumber(-0.5, 0.5), 0.2, rng:NextNumber(-0.5, 0.5))
		MapGenerator.prism(list, base, base + lean, 0.16, 0.16, 4, palette[k % #palette + 1], 0)
	end
end

local function meshTemplate(triangles, colored)
	local low = Vector3.one * math.huge
	local high = -low
	for _, tri in triangles do
		low = low:Min(tri[1]):Min(tri[2]):Min(tri[3])
		high = high:Max(tri[1]):Max(tri[2]):Max(tri[3])
	end
	local center = (low + high) / 2

	local mesh = AssetService:CreateEditableMesh()
	assert(mesh, "EditableMesh memory budget exceeded")

	local colorIds = {}
	for _, tri in triangles do
		local a, b, c = tri[1] - center, tri[2] - center, tri[3] - center
		local cross = (b - a):Cross(c - a)
		if cross.Magnitude < 0.0001 then
			continue
		end
		local face = mesh:AddTriangle(mesh:AddVertex(a), mesh:AddVertex(b), mesh:AddVertex(c))
		local normalId = mesh:AddNormal(cross.Unit)
		mesh:SetFaceNormals(face, { normalId, normalId, normalId })
		if colored then
			local colorId = colorIds[tri[4]]
			if not colorId then
				colorId = mesh:AddColor(tri[4], 1)
				colorIds[tri[4]] = colorId
			end
			mesh:SetFaceColors(face, { colorId, colorId, colorId })
		end
	end

	local content = Content.fromObject(mesh)
	pcall(function()
		local result, stored = AssetService:CreateDataModelContentAsync(content)
		if result == Enum.CreateContentResult.Success then
			content = stored
			mesh:Destroy()
		end
	end)

	local part = AssetService:CreateMeshPartAsync(content, {
		CollisionFidelity = Enum.CollisionFidelity.Box,
	})
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
	part.Color = WHITE
	return part
end

local templates = {}
local shardTemplate

local ok, message = pcall(function()
	for biome, kinds in SlimeKinds do
		templates[biome] = {}
		for index, kind in kinds do
			local rng = Random.new(index * 131)
			local triangles = {}
			addBody(triangles, rng, kind.color)
			addFace(triangles, rng)
			accessories[kind.accessory](triangles, rng, kind.accent)
			templates[biome][index] = meshTemplate(triangles, true)
		end
	end

	local points = { Vector3.xAxis, -Vector3.xAxis, Vector3.yAxis, -Vector3.yAxis, Vector3.zAxis, -Vector3.zAxis }
	local shard = {}
	for _, x in { 1, 2 } do
		for _, y in { 3, 4 } do
			for _, z in { 5, 6 } do
				local a, b, c = points[x], points[y], points[z]
				if (b - a):Cross(c - a):Dot(a + b + c) < 0 then
					b, c = c, b
				end
				table.insert(shard, { a, b, c, WHITE })
			end
		end
	end
	shardTemplate = meshTemplate(shard, false)
end)

if not ok then
	warn("Slime meshes unavailable: " .. tostring(message))
	return
end

local random = Random.new()
local particles = {}
local shardPool = {}
local squarePool = {}

for _ = 1, 140 do
	table.insert(shardPool, shardTemplate:Clone())
end

for _ = 1, 220 do
	local square = Instance.new("Part")
	square.Anchored = true
	square.CanCollide = false
	square.CanTouch = false
	square.CanQuery = false
	square.CastShadow = false
	square.Material = Enum.Material.Neon
	square.Color = WHITE
	table.insert(squarePool, square)
end

local function emit(pool, data)
	local part = table.remove(pool)
	if not part then
		return
	end
	data.part = part
	data.pool = pool
	data.age = 0
	part.Size = Vector3.zero
	part.Transparency = 0
	part.Color = data.color or WHITE
	part.CFrame = CFrame.new(data.position)
	part.Parent = folder
	table.insert(particles, data)
end

local function splash(position, color, radius, count, power)
	for i = 1, count do
		local angle = i / count * math.pi * 2 + random:NextNumber(-0.3, 0.3)
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local size = random:NextNumber(0.45, 0.85)
		emit(shardPool, {
			position = position + out * radius * 0.8 + UP * 0.3,
			velocity = out * random:NextNumber(5, 10) * power + UP * random:NextNumber(9, 16) * power,
			gravity = 42,
			drag = 0.6,
			life = random:NextNumber(0.4, 0.65),
			size = size,
			spin = random:NextUnitVector(),
			square = false,
			color = color:Lerp(WHITE, random:NextNumber(0, 0.25)),
		})
	end
end

local function puff(position, radius)
	for _ = 1, 18 do
		local direction = random:NextUnitVector()
		emit(squarePool, {
			position = position + direction * radius * 0.4,
			velocity = direction * random:NextNumber(8, 17) + UP * 3,
			gravity = -3,
			drag = 4.5,
			life = random:NextNumber(0.45, 0.75),
			size = random:NextNumber(0.5, 1.3),
			roll = random:NextNumber(0, math.pi),
			square = true,
		})
	end
end

local function updateParticles(dt, cameraPosition)
	for i = #particles, 1, -1 do
		local p = particles[i]
		p.age += dt
		local t = p.age / p.life
		if t >= 1 then
			p.part.Parent = nil
			table.insert(p.pool, p.part)
			particles[i] = particles[#particles]
			particles[#particles] = nil
			continue
		end
		p.velocity = p.velocity * math.exp(-p.drag * dt) - UP * p.gravity * dt
		p.position += p.velocity * dt
		if p.square then
			local size = p.size * math.min(t * 8, 1) * (1 - t * t * 0.6)
			p.part.Size = Vector3.new(size, size, 0.05)
			p.part.Transparency = t * t
			p.part.CFrame = CFrame.lookAt(p.position, cameraPosition) * CFrame.Angles(0, 0, p.roll)
		else
			local size = p.size * (1 - t)
			p.part.Size = Vector3.one * size
			p.part.CFrame = CFrame.new(p.position) * CFrame.fromAxisAngle(p.spin, p.age * 9)
		end
	end
end

local BAR_WIDTH, BAR_HEIGHT = 3.4, 0.5
local BORDER = 0.08

local function frame(parent, size, color)
	local instance = Instance.new("Frame")
	instance.AnchorPoint = Vector2.new(0, 0.5)
	instance.Position = UDim2.fromScale(0, 0.5)
	instance.Size = size
	instance.BackgroundColor3 = color
	instance.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = instance
	instance.Parent = parent
	return instance
end

local function healthBar(part)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Health"
	gui.Size = UDim2.fromScale(BAR_WIDTH, BAR_HEIGHT)
	gui.MaxDistance = 110
	gui.LightInfluence = 0

	local border = frame(gui, UDim2.fromScale(1, 1), BLACK)

	local back = frame(border, UDim2.fromScale(1 - BORDER * 2 / BAR_WIDTH, 1 - BORDER * 2 / BAR_HEIGHT), rgb(52, 30, 36))
	back.AnchorPoint = Vector2.new(0.5, 0.5)
	back.Position = UDim2.fromScale(0.5, 0.5)

	local fill = frame(back, UDim2.fromScale(1, 1), WHITE)

	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, rgb(255, 122, 112)),
		ColorSequenceKeypoint.new(0.349, rgb(255, 122, 112)),
		ColorSequenceKeypoint.new(0.35, rgb(234, 52, 56)),
		ColorSequenceKeypoint.new(0.699, rgb(234, 52, 56)),
		ColorSequenceKeypoint.new(0.7, rgb(170, 26, 44)),
		ColorSequenceKeypoint.new(1, rgb(170, 26, 44)),
	})
	gradient.Parent = fill

	gui.Parent = part
	return gui, fill
end

local visuals = {}

local function add(slime)
	if slime:GetAttribute("Dead") then
		return
	end
	local biome = slime:GetAttribute("Biome")
	local index = slime:GetAttribute("Kind")
	local template = templates[biome] and templates[biome][index]
	if not template then
		return
	end
	local part = template:Clone()
	local scale = slime:GetAttribute("Scale")
	local gui, fill = healthBar(part)
	local to = slime:GetAttribute("To")
	part.Size = Vector3.zero
	part.CFrame = CFrame.new(to)
	part.Parent = folder

	local _, _, airborne = SlimeMotion.sample(slime, workspace:GetServerTimeNow())

	visuals[slime] = {
		part = part,
		gui = gui,
		fill = fill,
		color = SlimeKinds[biome][index].color,
		scale = scale,
		baseSize = template.Size * scale,
		facing = CFrame.Angles(0, random:NextNumber(0, math.pi * 2), 0).LookVector,
		health = slime:GetAttribute("Health"),
		born = os.clock(),
		landed = 0,
		hit = 0,
		airborne = airborne,
		phase = random:NextNumber(0, 6),
		died = nil,
		gone = false,
	}
end

local slimeFolder = workspace:WaitForChild("Slimes")

slimeFolder.ChildAdded:Connect(add)
slimeFolder.ChildRemoved:Connect(function(slime)
	local visual = visuals[slime]
	if visual then
		visual.part:Destroy()
		visuals[slime] = nil
	end
end)

for _, slime in slimeFolder:GetChildren() do
	add(slime)
end

local function update(slime, visual, dt, clock, now, cameraPosition)
	if visual.gone then
		return
	end

	local position, progress, airborne = SlimeMotion.sample(slime, now)
	local health = slime:GetAttribute("Health")
	local dead = slime:GetAttribute("Dead")
	local radius = 2.7 * visual.scale
	local close = (position - cameraPosition).Magnitude < 180

	if health < visual.health then
		visual.hit = clock
		if close then
			splash(position + UP * radius * 0.5, visual.color, radius * 0.5, 6, 1)
		end
	end
	visual.health = health
	visual.fill.Size = UDim2.fromScale(health / slime:GetAttribute("MaxHealth"), 1)
	visual.fill.Visible = health > 0

	if dead then
		visual.died = visual.died or clock
		local shrink = 1 - (clock - visual.died) / 0.3
		if shrink <= 0 then
			visual.gone = true
			visual.part.Transparency = 1
			visual.gui.Enabled = false
			puff(position + UP * visual.baseSize.Y * 0.4, radius)
			return
		end
		visual.part.Size = visual.baseSize * shrink
		visual.part.CFrame = CFrame.lookAlong(position + UP * visual.baseSize.Y * 0.4, visual.facing)
		return
	end

	if airborne ~= visual.airborne then
		visual.airborne = airborne
		if not airborne then
			visual.landed = clock
		end
		if close then
			splash(position, visual.color, radius, if airborne then 7 else 10, if airborne then 0.75 else 1)
		end
	end

	local start = slime:GetAttribute("HopStart")
	local stretch
	if airborne then
		stretch = 1.04 + 0.2 * math.abs(1 - 2 * progress)
	elseif now < start then
		stretch = 1 - 0.28 * math.clamp(1 - (start - now) / 0.18, 0, 1)
	else
		local since = clock - visual.landed
		stretch = 1 - 0.3 * math.exp(-since * 9) * math.cos(since * 22) + 0.035 * math.sin(clock * 3 + visual.phase)
	end
	local since = clock - visual.hit
	stretch += 0.3 * math.exp(-since * 10) * math.sin(since * 40)

	local direction = slime:GetAttribute("To") - slime:GetAttribute("From")
	direction = Vector3.new(direction.X, 0, direction.Z)
	if direction.Magnitude > 0.2 and since > 0.4 then
		local blended = visual.facing:Lerp(direction.Unit, 1 - math.exp(-10 * dt))
		visual.facing = if blended.Magnitude > 0.01 then blended.Unit else direction.Unit
	end

	local grow = math.min((clock - visual.born) / 0.3, 1)
	local wide = 1 / math.sqrt(stretch)
	local size = visual.baseSize * Vector3.new(wide, stretch, wide) * grow
	visual.part.Size = size
	visual.part.CFrame = CFrame.lookAlong(position + UP * (size.Y / 2 - 0.15), visual.facing)
	visual.gui.StudsOffsetWorldSpace = UP * (size.Y / 2 + 0.8)
end

RunService.RenderStepped:Connect(function(dt)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local cameraPosition = camera.CFrame.Position
	local clock = os.clock()
	local now = workspace:GetServerTimeNow()
	for slime, visual in visuals do
		update(slime, visual, dt, clock, now, cameraPosition)
	end
	updateParticles(dt, cameraPosition)
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.F or input.KeyCode == Enum.KeyCode.ButtonR2 then
		attack:FireServer()
	end
end)

UserInputService.TouchTapInWorld:Connect(function(_, processed)
	if not processed then
		attack:FireServer()
	end
end)
