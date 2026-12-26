local GameSettings = require(game:GetService("ReplicatedStorage"):WaitForChild("UI"):WaitForChild("GameSettings"))
local AssetService = game:GetService("AssetService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Map = ReplicatedStorage:WaitForChild("Map")
local MapGenerator = require(Map:WaitForChild("MapGenerator"))
local Slimes = ReplicatedStorage:WaitForChild("Slimes")
local Events = require(Map:WaitForChild("BiomeEventConfig"))
local SlimeKinds = require(Slimes:WaitForChild("SlimeKinds"))
local SlimeMotion = require(Slimes:WaitForChild("SlimeMotion"))

local PetConfig = require(Slimes:WaitForChild("PetConfig"))
local SlimeModel = require(Slimes:WaitForChild("SlimeModel"))
local addBody, addFace = SlimeModel.addBody, SlimeModel.addFace
local accessories, meshTemplate = SlimeModel.accessories, SlimeModel.meshTemplate

local attack = ReplicatedStorage:WaitForChild("SlimeAttack")
local report = ReplicatedStorage:WaitForChild("SlimeHit")

local Weapons = ReplicatedStorage:WaitForChild("Weapons")
local WeaponConfig = require(Weapons:WaitForChild("WeaponConfig"))
local Upgrades = require(game:GetService("ReplicatedStorage"):WaitForChild("Upgrades"):WaitForChild("UpgradeConfig"))
local WeaponAnimations = require(Weapons:WaitForChild("WeaponAnimations"))

local player = Players.LocalPlayer
local Sfx = require(ReplicatedStorage:WaitForChild("Sfx"))

local rgb = Color3.fromRGB
local UP = Vector3.new(0, 1, 0)
local DARK = rgb(28, 30, 44)
local WHITE = rgb(255, 255, 255)
local BLACK = rgb(0, 0, 0)

local folder = Instance.new("Model")
folder.Name = "SlimeVisuals"
folder.Parent = workspace

local templates = {}
local shardTemplate

local function blob(color)
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
	part.Color = color
	part.Size = Vector3.new(5.5, 3.6, 5.5)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	return part
end

local Variants = require(Slimes:WaitForChild("SlimeVariants"))

-- Built the first time each shade is seen, then reused.
-- spitters are a paler version; ones that lead their shots are pale pink
local GOLD = rgb(255, 200, 36)

local function bodyColor(kind, shade, style)
	if style == 4 then
		return GOLD
	end
	local color = Variants.shade(kind.color, shade)
	if style == 1 then
		return color:Lerp(Color3.new(1, 1, 1), 0.5)
	elseif style == 2 then
		return color:Lerp(Color3.fromRGB(255, 190, 200), 0.65)
	end
	return color
end

local function addCrown(list)
	local gold = rgb(255, 204, 48)
	MapGenerator.prism(list, Vector3.new(0, 3.05, 0), Vector3.new(0, 3.75, 0), 1.45, 1.55, 8, gold, 0)
	for k = 0, 7 do
		local angle = k / 8 * math.pi * 2
		local base = Vector3.new(math.cos(angle) * 1.35, 3.65, math.sin(angle) * 1.35)
		MapGenerator.prism(list, base, base + UP * 1.2, 0.42, 0, 4, gold, 0)
	end
end

local building = {}
local failed = {}

local function keyFor(biome, index, shade, style)
	return biome .. index .. ":" .. shade .. ":" .. (style or 0)
end

local function build(biome, index, shade, style)
	local key = keyFor(biome, index, shade, style)
	local kind = SlimeKinds[biome][index]
	building[key] = true
	local ok, result = pcall(function()
		local rng = Random.new(index * 131)
		local triangles = {}
		addBody(triangles, rng, bodyColor(kind, shade, style))
		if kind.eyes then
			SlimeModel.alienFace(triangles, rng, kind, bodyColor(kind, shade, style))
		else
			addFace(triangles, rng)
		end
		if style == 3 then
			addCrown(triangles)
		else
			accessories[kind.accessory](triangles, rng, if style == 4 then rgb(255, 240, 150) else kind.accent)
		end
		return (meshTemplate(triangles, true))
	end)
	building[key] = nil
	if ok then
		templates[key] = result
	else
		failed[key] = os.clock() + 10
		warn("Slime mesh unavailable: " .. tostring(result))
	end
end

local function templateFor(biome, index, shade, style)
	local key = keyFor(biome, index, shade, style)
	if not templates[key] and not building[key] and os.clock() >= (failed[key] or 0) then
		task.spawn(build, biome, index, shade, style)
	end
	if templates[key] or building[key] then
		return templates[key]
	end
	if key ~= keyFor(biome, index, 1) then
		return templateFor(biome, index, 1)
	end
	return nil
end

for biome, kinds in SlimeKinds do
	if kinds[1].eyes then
		continue -- aliens are built when first seen
	end
	for index in kinds do
		build(biome, index, 1)
	end
end

local shardOk, shardResult = pcall(function()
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
	return (meshTemplate(shard, false))
end)
shardTemplate = if shardOk then shardResult else blob(WHITE)

local function petPart(kind, face, ghost, fallback)
	local ok, result = pcall(function()
		return (SlimeModel.pet(kind, face, ghost))
	end)
	if ok then
		return result
	end
	return fallback:Clone()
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
	if not GameSettings.get("vfx") then
		return
	end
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
	if not GameSettings.get("vfx") then
		return
	end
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

local visuals = {}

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

local GHOST = 0.4

local function styleBar(gui, ghost)
	local top, bottom = rgb(132, 240, 110), rgb(40, 160, 62)
	if ghost then
		top, bottom = rgb(196, 196, 200), rgb(128, 128, 136)
	end
	for _, item in gui:GetDescendants() do
		if item:IsA("UIGradient") then
			item.Color = ColorSequence.new(top, bottom)
		elseif item:IsA("Frame") then
			item.BackgroundTransparency = if ghost then GHOST else 0
		end
	end
end

local function setGhost(visual, ghost)
	local faded = ghost or visual.other
	visual.ghost = ghost
	local part = petPart(visual.kind, visual.face, faded, visual.template)
	if visual.removed then
		part:Destroy()
		return
	end
	part.Transparency = if faded then GHOST else 0
	part.CFrame = visual.part.CFrame
	part.Size = Vector3.zero
	visual.gui.Parent = part
	visual.part:Destroy()
	part.Parent = folder
	visual.part = part
	visual.born = os.clock()
	visual.died = nil
	styleBar(visual.gui, ghost)
end

local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local floorParams = RaycastParams.new()
floorParams.FilterType = Enum.RaycastFilterType.Include
floorParams.FilterDescendantsInstances = { workspace:WaitForChild("Trail") }

local function puddle(position, color)
	if not GameSettings.get("vfx") then
		return
	end
	local hit = workspace:Raycast(position + UP * 6, -UP * 20, floorParams)
	if not hit then
		return
	end
	local size = random:NextNumber(0.8, 1.8)
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Cylinder
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
	part.Color = color
	part.Size = Vector3.new(0.12, 0.2, 0.2)
	local side = hit.Normal:Cross(Vector3.zAxis).Unit
	part.CFrame = CFrame.fromMatrix(hit.Position + hit.Normal * 0.08, hit.Normal, side)
	part.Parent = folder
	TweenService:Create(part, TweenInfo.new(0.15, Enum.EasingStyle.Back), { Size = Vector3.new(0.12, size, size) }):Play()
	TweenService:Create(part, TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.In, 0, false, 1.2), {
		Size = Vector3.new(0.12, 0.1, 0.1),
		Transparency = 1,
	}):Play()
	Debris:AddItem(part, 2.2)
end

local function weaponHit(slime)
	local visual = visuals[slime]
	if not visual or not visual.part.Parent then
		return
	end
	if GameSettings.get("flash") then
		local flash = Instance.new("Highlight")
		flash.FillColor = GameSettings.flashColor()
		flash.FillTransparency = 0
		flash.OutlineColor = BLACK
		flash.OutlineTransparency = 0
		flash.DepthMode = Enum.HighlightDepthMode.Occluded
		flash.Parent = visual.part
		TweenService:Create(flash, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { FillTransparency = 1 }):Play()
		Debris:AddItem(flash, 0.2)
	end

	local position = visual.part.Position
	local radius = 2.7 * visual.scale
	Sfx.play("Hit", position)
	splash(position, visual.color, radius * 0.5, 12, 1.15)
	for _ = 1, 5 do
		local angle = random:NextNumber(0, math.pi * 2)
		local reach = radius + random:NextNumber(0.3, 2.5)
		puddle(position + Vector3.new(math.cos(angle) * reach, 0, math.sin(angle) * reach), visual.color)
	end
end

local function critPopup(slime)
	local visual = visuals[slime]
	if not visual or not visual.part.Parent or slime:GetAttribute("CritBy") ~= player.UserId then
		return
	end
	local position = visual.part.Position
	if not GameSettings.get("indicators") then
		splash(position, rgb(255, 224, 80), 2.7 * visual.scale * 0.6, 14, 1.4)
		return
	end
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one * 0.2
	anchor.Position = position + UP * (visual.part.Size.Y / 2 + 2)
	anchor.Parent = folder

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(7, 2.2)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.Parent = anchor

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.Size = UDim2.fromScale(0, 0)
	label.Rotation = random:NextNumber(-12, 12)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = rgb(255, 214, 40)
	label.TextStrokeColor3 = DARK
	label.TextStrokeTransparency = 0
	label.Text = `CRIT {slime:GetAttribute("CritDamage")}!`
	label.Parent = gui

	TweenService:Create(label, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Size = UDim2.fromScale(1, 1) }):Play()
	TweenService:Create(anchor, TweenInfo.new(0.8, Enum.EasingStyle.Quad), { Position = anchor.Position + UP * 3 }):Play()
	TweenService:Create(label, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.5), {
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	}):Play()
	Debris:AddItem(anchor, 0.9)
	splash(position, rgb(255, 224, 80), 2.7 * visual.scale * 0.6, 14, 1.4)
end

local function disc(color, transparency)
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Cylinder
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Color = color
	part.Transparency = transparency
	return part
end

local function warning(slime)
	local visual = visuals[slime]
	local spot, land = slime:GetAttribute("PounceSpot"), slime:GetAttribute("PounceLand")
	if not visual or not spot or not land then
		return
	end
	local duration = land - workspace:GetServerTimeNow()
	if duration <= 0 then
		return
	end
	local wide = (2.7 * visual.scale + 3) * 2
	local flatten = CFrame.Angles(0, 0, math.pi / 2)
	local outer = disc(rgb(255, 50, 50), 0.65)
	outer.Size = Vector3.new(0.15, wide, wide)
	outer.CFrame = CFrame.new(spot + UP * 0.35) * flatten
	outer.Parent = folder
	local inner = disc(rgb(255, 210, 60), 0.35)
	inner.Size = Vector3.new(0.2, 0.5, 0.5)
	inner.CFrame = CFrame.new(spot + UP * 0.45) * flatten
	inner.Parent = folder
	TweenService:Create(inner, TweenInfo.new(duration, Enum.EasingStyle.Linear), { Size = Vector3.new(0.2, wide, wide) }):Play()
	Debris:AddItem(outer, duration)
	Debris:AddItem(inner, duration)
end

local function dizzy(slime)
	local visual = visuals[slime]
	local finish = slime:GetAttribute("StunUntil")
	if not visual or not finish then
		return
	end
	local stars = {}
	for index = 1, if GameSettings.get("vfx") then 5 else 0 do
		local star = shardTemplate:Clone()
		star.Color = rgb(255, 228, 60)
		star.Size = Vector3.one * 1.4
		star.Parent = folder
		stars[index] = star
	end
	local anchor = disc(WHITE, 1)
	anchor.Size = Vector3.one * 0.2
	anchor.Parent = folder
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(12, 1.8)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.Parent = anchor
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = rgb(120, 240, 255)
	label.TextStrokeTransparency = 0
	label.Text = "DIZZY! 2x DAMAGE"
	gui.Enabled = GameSettings.get("indicators")
	label.Parent = gui
	local connection
	connection = RunService.RenderStepped:Connect(function()
		local now = workspace:GetServerTimeNow()
		if now >= finish or visuals[slime] ~= visual or slime:GetAttribute("Dead") then
			connection:Disconnect()
			anchor:Destroy()
			for _, star in stars do
				star:Destroy()
			end
			return
		end
		local top = visual.part.Position + UP * (visual.part.Size.Y / 2 + 1)
		local reach = visual.part.Size.X * 0.35
		anchor.Position = top + UP * 4
		for index, star in stars do
			local angle = now * 5 + index / #stars * math.pi * 2
			star.CFrame = CFrame.new(top + Vector3.new(math.cos(angle) * reach, math.sin(angle * 2) * 0.3, math.sin(angle) * reach)) * CFrame.Angles(angle, angle, 0)
		end
	end)
end

local function popup(position, value, color)
	if not GameSettings.get("indicators") then
		return
	end
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one * 0.2
	anchor.Position = position
	anchor.Parent = folder

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(12, 2.2)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.Parent = anchor

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.Size = UDim2.fromScale(0, 0)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = color
	label.TextStrokeColor3 = DARK
	label.TextStrokeTransparency = 0
	label.Text = value
	label.Parent = gui

	TweenService:Create(label, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Size = UDim2.fromScale(1, 1) }):Play()
	TweenService:Create(anchor, TweenInfo.new(1.2, Enum.EasingStyle.Quad), { Position = position + UP * 3 }):Play()
	Debris:AddItem(anchor, 1.3)
end

local function add(slime)
	local pet = slime:GetAttribute("Owner") ~= nil
	if not pet and slime:GetAttribute("Dead") then
		return
	end
	local biome = slime:GetAttribute("Biome")
	local index = slime:GetAttribute("Kind")
	local shade = slime:GetAttribute("Shade") or 1
	local boss = slime:GetAttribute("Boss")
	local golden = slime:GetAttribute("Golden")
	local style = if golden then 4 elseif boss then 3 elseif slime:GetAttribute("Leads") then 2 elseif slime:GetAttribute("Spitter") then 1 else 0
	local kind = SlimeKinds[biome] and SlimeKinds[biome][index]
	if not kind then
		return
	end
	local template = templateFor(biome, index, shade, style)
	local key = keyFor(biome, index, shade, style)
	if golden and not templates[key] and building[key] then
		template = nil
	end
	if not template then
		local source = slime.Parent
		task.delay(0.2, function()
			if source and slime.Parent == source and not visuals[slime] then
				add(slime)
			end
		end)
		return
	end
	if pet then
		kind = PetConfig.look(kind, slime:GetAttribute("Variant"))
	end
	local face = slime:GetAttribute("Face")
	local other = pet and slime:GetAttribute("Owner") ~= player.UserId
	local part = if pet then petPart(kind, face, other, template) else template:Clone()
	if not slime.Parent or visuals[slime] then
		part:Destroy()
		return
	end
	if other then
		part.Transparency = 0.4
	end
	local size = part.Size
	local scale = slime:GetAttribute("Scale")
	local gui, fill = healthBar(part)
	if boss then
		gui.Size = UDim2.fromScale(12, 1.3)
		gui.MaxDistance = 220
		gui.ClipsDescendants = false
		local title = Instance.new("TextLabel")
		title.BackgroundTransparency = 1
		title.Position = UDim2.fromScale(0, -1.5)
		title.Size = UDim2.fromScale(1, 1.4)
		title.Font = Enum.Font.FredokaOne
		title.TextScaled = true
		title.TextColor3 = rgb(255, 214, 60)
		title.TextStrokeTransparency = 0
		title.Text = biome:gsub("(%l)(%u)", "%1 %2") .. " King"
		title.Parent = gui
	end
	if golden then
		gui.Size = UDim2.fromScale(5, 0.6)
		gui.MaxDistance = 160
		gui.ClipsDescendants = false
		local title = Instance.new("TextLabel")
		title.BackgroundTransparency = 1
		title.Position = UDim2.fromScale(0, -2)
		title.Size = UDim2.fromScale(1, 1.8)
		title.Font = Enum.Font.FredokaOne
		title.TextScaled = true
		title.TextColor3 = GOLD
		title.TextStrokeTransparency = 0
		title.Text = "Golden Slime"
		title.Parent = gui
		local light = Instance.new("PointLight")
		light.Color = GOLD
		light.Range = 14
		light.Brightness = 2
		light.Parent = part
		slime:GetAttributeChangedSignal("Fleeing"):Connect(function()
			local visual = visuals[slime]
			if visual then
				popup(visual.part.Position + UP * 4, "GOLDEN SLIME!", GOLD)
				Sfx.play("CoinBalance", visual.part.Position)
			end
		end)
	end
	local to = slime:GetAttribute("To")
	part.Size = Vector3.zero
	part.CFrame = CFrame.new(to)
	part.Parent = folder

	local stopFollowing = SlimeMotion.follow(slime)
	local _, _, airborne = SlimeMotion.sample(slime, workspace:GetServerTimeNow())

	visuals[slime] = {
		part = part,
		tint = part.Color,
		shown = 1,
		stopFollowing = stopFollowing,
		gui = gui,
		fill = fill,
		color = bodyColor(kind, shade, style),
		scale = scale,
		baseSize = size * scale,
		pet = pet,
		other = other,
		kind = kind,
		face = face,
		template = template,
		ghost = false,
		facing = CFrame.Angles(0, random:NextNumber(0, math.pi * 2), 0).LookVector,
		health = slime:GetAttribute("Health"),
		server = slime:GetAttribute("Health"),
		pending = {},
		born = os.clock(),
		landed = 0,
		hit = 0,
		airborne = airborne,
		phase = random:NextNumber(0, 6),
		died = nil,
		gone = false,
		ripple = 0,
		golden = golden,
		sparkle = 0,
		leapt = false,
	}
	if pet then
		styleBar(gui, false)
	else
		slime:GetAttributeChangedSignal("PounceLand"):Connect(function()
			task.defer(warning, slime)
		end)
		slime:GetAttributeChangedSignal("StunUntil"):Connect(function()
			dizzy(slime)
		end)
		slime:GetAttributeChangedSignal("CritAt"):Connect(function()
			critPopup(slime)
		end)
		slime:GetAttributeChangedSignal("WeaponHit"):Connect(function()
			if slime:GetAttribute("WeaponHitBy") ~= player.UserId then
				weaponHit(slime)
			end
		end)
	end
end

local slimeFolder = workspace:WaitForChild("Slimes")

local function removeVisual(slime)
	local visual = visuals[slime]
	if visual then
		visual.removed = true
		visual.stopFollowing()
		visual.part:Destroy()
		visuals[slime] = nil
	end
end

for _, source in { slimeFolder, workspace:WaitForChild("Pets") } do
	source.ChildAdded:Connect(add)
	source.ChildRemoved:Connect(removeVisual)
	for _, slime in source:GetChildren() do
		add(slime)
	end
end

local function predicted(visual, actual, clock)
	local pending = visual.pending
	local drop = visual.server - actual
	visual.server = actual
	while drop > 0 and pending[1] do
		local taken = math.min(drop, pending[1].amount)
		pending[1].amount -= taken
		drop -= taken
		if pending[1].amount <= 0 then
			table.remove(pending, 1)
		end
	end
	local total = 0
	for index = #pending, 1, -1 do
		if clock > pending[index].expires then
			table.remove(pending, index)
		else
			total += pending[index].amount
		end
	end
	return math.max(actual - total, 0)
end

local function update(slime, visual, dt, clock, now, cameraPosition)
	local health = predicted(visual, slime:GetAttribute("Health"), clock)
	local dead = slime:GetAttribute("Dead") or (not visual.pet and health <= 0)
	if not visual.pet and not dead and visual.died then
		visual.died = nil
		visual.gone = false
		visual.born = clock
		visual.part.Transparency = 0
		visual.gui.Enabled = true
	end
	if visual.gone then
		return
	end

	local position, progress, airborne = SlimeMotion.sample(slime, now)
	local radius = 2.7 * visual.scale
	local close = (position - cameraPosition).Magnitude < 180

	if health < visual.health then
		visual.hit = clock
		if close then
			splash(position + UP * radius * 0.5, visual.color, radius * 0.5, 6, 1)
		end
	end
	visual.health = health
	local target = if visual.pet and dead then 1 else health / slime:GetAttribute("MaxHealth")
	visual.shown += (target - visual.shown) * (1 - math.exp(-12 * dt))
	visual.fill.Size = UDim2.fromScale(visual.shown, 1)
	visual.fill.Visible = health > 0 or (visual.pet and dead)

	if visual.pet then
		if dead and not visual.ghost then
			visual.died = visual.died or clock
			local t = (clock - visual.died) / 0.45
			if t < 1 then
				visual.part.Transparency = GHOST * t
				visual.part.Size = visual.baseSize * (1 - t * t)
				visual.part.CFrame = CFrame.lookAlong(position + UP * (visual.baseSize.Y * 0.4 + t * 2), visual.facing)
				return
			end
			puff(position + UP * 1.5, radius)
			setGhost(visual, true)
		elseif not dead and visual.ghost then
			setGhost(visual, false)
			splash(position, visual.color, radius, 10, 1)
		end
		if visual.ghost then
			local grow = math.min((clock - visual.born) / 0.4, 1)
			local size = visual.baseSize * grow
			local direction = (SlimeMotion.direction(slime)) * Vector3.new(1, 0, 1)
			if direction.Magnitude > 0.2 then
				visual.facing = direction.Unit
			end
			visual.part.Size = size
			visual.part.CFrame = CFrame.lookAlong(position + UP * (size.Y / 2 + 1 + 0.35 * math.sin(clock * 2.5 + visual.phase)), visual.facing)
			visual.gui.StudsOffsetWorldSpace = UP * (size.Y / 2 + 0.8)
			return
		end
	elseif dead then
		if not visual.died and close then
			Sfx.play("SlimeSplat", position)
		end
		visual.died = visual.died or clock
		local shrink = 1 - (clock - visual.died) / 0.3
		if shrink <= 0 then
			visual.gone = true
			visual.part.Transparency = 1
			visual.gui.Enabled = false
			puff(position + UP * visual.baseSize.Y * 0.4, radius)
			if visual.golden then
				if slime:GetAttribute("Escaped") then
					popup(position + UP * 4, "Got away!", WHITE)
				else
					splash(position + UP, GOLD, radius * 1.5, 30, 1.6)
					popup(position + UP * 4, "JACKPOT!", GOLD)
					Sfx.play("CoinBalance", position)
				end
			end
			return
		end
		visual.part.Size = visual.baseSize * shrink
		visual.part.CFrame = CFrame.lookAlong(position + UP * visual.baseSize.Y * 0.4, visual.facing)
		return
	end

	if not visual.pet then
		visual.part.Color = if slime:GetAttribute("Burning") then visual.tint:Lerp(BLACK, 0.32) else visual.tint
	end

	local slideStart = slime:GetAttribute("SlideStart")
	if slideStart and now < slideStart + Events.SlideTime then
		local from, to = slime:GetAttribute("SlideFrom"), slime:GetAttribute("To")
		local t = math.max(now - slideStart, 0) / Events.SlideTime
		local here = Events.slide(from, to, t)
		local ahead = Events.slide(from, to, t + 0.05)
		local grow = math.clamp((now - slideStart) / 0.3, 0, 1)
		local size = visual.baseSize * grow
		local downhill = (to - from) * Vector3.new(1, 0, 1)
		if downhill.Magnitude > 0.1 then
			visual.facing = downhill.Unit
		end
		local tilt = math.clamp(math.atan2(ahead.Y - here.Y, ((ahead - here) * Vector3.new(1, 0, 1)).Magnitude + 0.01), -0.9, 0)
		visual.part.Size = size
		visual.part.CFrame = CFrame.lookAlong(here + UP * (size.Y / 2), visual.facing) * CFrame.Angles(tilt, 0, math.sin(clock * 14 + visual.phase) * 0.12)
		visual.gui.StudsOffsetWorldSpace = UP * (size.Y / 2 + 0.8)
		visual.gui.Enabled = grow > 0.5
		visual.born = 0
		visual.landed = clock
		return
	end
	visual.gui.Enabled = true

	if visual.golden and close and clock > visual.sparkle and GameSettings.get("vfx") then
		visual.sparkle = clock + 0.12
		local direction = random:NextUnitVector()
		emit(squarePool, {
			position = position + UP * radius * 0.6 + direction * radius,
			velocity = direction * 2 + UP * 3,
			gravity = -2,
			drag = 2,
			life = random:NextNumber(0.4, 0.8),
			size = random:NextNumber(0.3, 0.8),
			roll = random:NextNumber(0, math.pi),
			square = true,
			color = rgb(255, 232, 110),
		})
	end

	local emergeAt = slime:GetAttribute("EmergeAt")
	if emergeAt and now < slime:GetAttribute("EmergeUntil") then
		local spot = slime:GetAttribute("EmergeSpot")
		local tint = slime:GetAttribute("EmergeColor")
		if now < emergeAt then
			visual.gui.Enabled = false
			if close and clock > visual.ripple then
				visual.ripple = clock + 0.15
				splash(spot, tint, 2.5, 5, 0.5)
			end
		elseif not visual.leapt then
			visual.leapt = true
			if close then
				splash(spot, tint, 3, 18, 1.5)
				Sfx.play(if spot.Y < 0.5 then "WaterSplash" else "Rustle", spot)
			end
		end
	end

	if airborne ~= visual.airborne then
		visual.airborne = airborne
		if not airborne then
			visual.landed = clock
		end
		if close then
			splash(position, visual.color, radius, if airborne then 7 else 10, if airborne then 0.75 else 1)
			Sfx.play(if airborne then "SlimeJump" else "SlimeSplat", position)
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

	local direction = SlimeMotion.direction(slime)
	direction = Vector3.new(direction.X, 0, direction.Z)
	if slime:GetAttribute("Reverse") then
		direction = -direction
	end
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
		-- spitters swell before firing; pouncers flatten and flush red before leaping
		if not visual.pet and not visual.gone and not slime:GetAttribute("Dead") then
			local spit = (slime:GetAttribute("SpitAt") or 0) - now
			if spit > 0 and spit < 0.45 then
				visual.part.Size *= 1 + 0.3 * (1 - spit / 0.45)
			end
			local leap = (slime:GetAttribute("PounceAt") or 0) - now
			if leap > 0 and leap < 0.7 then
				local k = 1 - leap / 0.7
				visual.part.Size *= Vector3.new(1 + 0.35 * k, 1 - 0.45 * k, 1 + 0.35 * k)
				visual.part.Color = visual.tint:Lerp(Color3.fromRGB(255, 50, 50), k)
			end
		end
	end
	updateParticles(dt, cameraPosition)
end)

local nextSwing = 0
local swingId = 0

local function alive()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 then
		return nil
	end
	return character, root
end

local function targetsInReach(root, stats)
	local hits = {}
	local now = workspace:GetServerTimeNow()
	for slime, visual in visuals do
		local slideStart = slime:GetAttribute("SlideStart")
		local emerging = now < (slime:GetAttribute("EmergeUntil") or 0)
		if visual.pet or visual.died or slime:GetAttribute("Dead") or emerging or (slideStart and now < slideStart + Events.SlideTime) then
			continue
		end
		local offset = SlimeMotion.sample(slime, now) - root.Position
		local flat = Vector3.new(offset.X, 0, offset.Z)
		local distance = flat.Magnitude - 2.7 * visual.scale
		if distance < stats.range and math.abs(offset.Y) < 9 then
			table.insert(hits, { slime = slime, visual = visual, distance = distance, ahead = flat:Dot(root.CFrame.LookVector) >= 0 })
		end
	end
	table.sort(hits, function(a, b)
		return a.distance < b.distance
	end)
	local chosen = {}
	for index, hit in hits do
		if #chosen >= stats.targets then
			break
		end
		if index == 1 or hit.ahead then
			table.insert(chosen, hit)
		end
	end
	return chosen
end

local function predictHit(hit, stats, source, lifetime)
	local slime, visual = hit.slime, hit.visual
	local clock = os.clock()
	table.insert(visual.pending, { amount = Upgrades.damage(game:GetService("Players").LocalPlayer, stats.damage), expires = clock + lifetime })
	weaponHit(slime)
	local health = predicted(visual, slime:GetAttribute("Health"), clock)
	visual.health = health
	visual.hit = clock
	if health <= 0 then
		return
	end

	local position = SlimeMotion.sample(slime, workspace:GetServerTimeNow())
	local away = Vector3.new(position.X - source.X, 0, position.Z - source.Z)
	if away.Magnitude < 0.1 then
		return
	end
	if slime:GetAttribute("Boss") or workspace:GetServerTimeNow() < (slime:GetAttribute("PounceLand") or 0) then
		return
	end
	local goal = position + away.Unit * stats.knock
	local floor = workspace:Raycast(goal + UP * 8, -UP * 20, floorParams)
	if not floor or math.abs(floor.Position.Y - position.Y) > 6 then
		return
	end
	local stamp = slime:GetAttribute("HopStart")
	SlimeMotion.push(slime, floor.Position, 0.35, 1 + stats.knock * 0.15)
	task.delay(lifetime, function()
		if visuals[slime] == visual and slime:GetAttribute("HopStart") == stamp then
			SlimeMotion.push(slime, slime:GetAttribute("To"), 0.25, 1)
		end
	end)
end

local function swing()
	local weapon = WeaponConfig.get(player:GetAttribute("Weapon"))
	local stats = weapon or WeaponConfig.Fists
	local clock = os.clock()
	local character = alive()
	if clock < nextSwing or not character or player:GetAttribute("Paused") then
		return
	end
	nextSwing = clock + 1 / stats.speed
	swingId += 1
	local id = swingId
	attack:FireServer(id)
	Sfx.play("Swing")
	if weapon then
		WeaponAnimations.play(character, weapon.kind.id, weapon.speed)
	end
	task.delay(WeaponAnimations.duration(stats.speed) * WeaponAnimations.HIT, function()
		local current, root = alive()
		if current ~= character then
			return
		end
		local claimed = {}
		local lifetime = 1 + player:GetNetworkPing() * 2
		for _, hit in targetsInReach(root, stats) do
			table.insert(claimed, hit.slime)
			predictHit(hit, stats, root.Position, lifetime)
		end
		report:FireServer(id, claimed)
	end)
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.F or input.KeyCode == Enum.KeyCode.ButtonR2 then
		swing()
	end
end)

UserInputService.TouchTapInWorld:Connect(function(_, processed)
	if not processed then
		swing()
	end
end)
