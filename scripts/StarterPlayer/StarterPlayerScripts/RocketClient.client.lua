-- The rocket at the end of each rocket segment, and the flight to the next planet.
local GameSettings = require(game:GetService("ReplicatedStorage"):WaitForChild("UI"):WaitForChild("GameSettings"))
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local AssetService = game:GetService("AssetService")

local Map = ReplicatedStorage:WaitForChild("Map")
local Config = require(Map:WaitForChild("MapConfig"))
local MapGenerator = require(Map:WaitForChild("MapGenerator"))
local Biomes = require(Map:WaitForChild("Biomes"))
local launch = ReplicatedStorage:WaitForChild("RocketLaunch")

local player = Players.LocalPlayer
local SEGMENT = Config.ChunkLength * Config.ChunksPerBiome
local rgb = Color3.fromRGB
local UP = Vector3.yAxis

local function part(parent, size, cframe, color, shape, material)
	local p = Instance.new(if shape == "Wedge" then "WedgePart" else "Part")
	if shape == "Cylinder" then
		p.Shape = Enum.PartType.Cylinder
	elseif shape == "Ball" then
		p.Shape = Enum.PartType.Ball
	end
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = material or Enum.Material.SmoothPlastic
	p.Color = color
	p.Size = size
	p.CFrame = cframe
	p.Parent = parent
	return p
end

local WHITE, SHADE, RED = rgb(236, 240, 252), rgb(206, 212, 234), rgb(236, 82, 90)
local DARK, TRIM, GLASS = rgb(84, 86, 110), rgb(255, 196, 76), rgb(110, 214, 255)
local SIDES = 8

local function rocketTriangles()
	local list = {}
	-- `inside` is any point behind the face, so every face ends up pointing outwards
	local function tri(a, b, c, color, inside, index)
		if (b - a):Cross(c - a):Dot((a + b + c) / 3 - inside) < 0 then
			b, c = c, b
		end
		local tone = ((index or #list) % 3) * 0.035
		table.insert(list, { a, b, c, color:Lerp(Color3.new(0, 0, 0), tone) })
	end
	local function quad(a, b, c, d, color, inside, index)
		tri(a, b, c, color, inside, index)
		tri(a, c, d, color, inside, index)
	end
	local function point(k, y, r)
		local angle = (k + 0.5) / SIDES * math.pi * 2
		return Vector3.new(math.sin(angle) * r, y, -math.cos(angle) * r)
	end

	-- height, radius, and the colour of the band going up from there
	local profile = {
		{ 1, 2, DARK }, { 2.3, 1.45, DARK }, { 2.5, 2.3, TRIM }, { 3.1, 2.75, WHITE },
		{ 5, 3.3, WHITE }, { 8.4, 3.4, WHITE }, { 10.8, 3, TRIM }, { 11.4, 2.85, RED },
		{ 13.2, 2.25, RED }, { 14.7, 1.35, RED }, { 15.5, 0.55, RED },
	}
	for n = 1, #profile - 1 do
		local low, high = profile[n], profile[n + 1]
		local inside = Vector3.new(0, (low[1] + high[1]) / 2, 0)
		for k = 0, SIDES - 1 do
			quad(point(k, low[1], low[2]), point(k + 1, low[1], low[2]), point(k + 1, high[1], high[2]), point(k, high[1], high[2]), low[3], inside, k)
		end
	end
	local bottom, top = profile[1], profile[#profile]
	for k = 0, SIDES - 1 do
		tri(point(k, bottom[1], bottom[2]), point(k + 1, bottom[1], bottom[2]), Vector3.new(0, 1.6, 0), DARK, Vector3.new(0, 2, 0))
		tri(point(k, top[1], top[2]), point(k + 1, top[1], top[2]), Vector3.new(0, 15.85, 0), RED, Vector3.new(0, 15, 0), k)
	end

	-- a flat shape given some thickness
	local function slab(outline, offset, color)
		local middle = Vector3.zero
		for _, v in outline do
			middle += v / #outline
		end
		local inside = middle + offset / 2
		for n, a in outline do
			local b = outline[n % #outline + 1]
			tri(a, b, middle, color, inside)
			tri(a + offset, b + offset, middle + offset, color, inside)
			quad(a, b, b + offset, a + offset, color, inside, n)
		end
	end

	-- three stubby fins with blunt tips, none of them across the window
	for k = 0, 2 do
		local turn = CFrame.Angles(0, math.rad(k * 120), 0)
		local outline = {}
		for n, v in { { 2.5, 6.8 }, { 4.5, 5 }, { 5.3, 2.2 }, { 5.1, 0 }, { 4, 0 }, { 2.3, 2.9 } } do
			outline[n] = turn * Vector3.new(-0.45, v[2], v[1])
		end
		slab(outline, turn * Vector3.new(0.9, 0, 0), RED)
	end

	-- window: an eight-sided rim with glass standing just proud of it
	for _, ring in { { 1.55, -2.7, -0.75, TRIM }, { 1.05, -3.45, -0.2, GLASS } } do
		local outline = {}
		for k = 0, SIDES - 1 do
			local angle = (k + 0.5) / SIDES * math.pi * 2
			outline[k + 1] = Vector3.new(math.sin(angle) * ring[1], 7.6 + math.cos(angle) * ring[1], ring[2])
		end
		slab(outline, Vector3.new(0, 0, ring[3]), ring[4])
	end
	return list
end

local function rocketMesh()
	local triangles = rocketTriangles()
	local low, high = triangles[1][1], triangles[1][1]
	for _, t in triangles do
		low = low:Min(t[1]):Min(t[2]):Min(t[3])
		high = high:Max(t[1]):Max(t[2]):Max(t[3])
	end
	local center = (low + high) / 2
	local mesh = AssetService:CreateEditableMesh()
	local colorIds = {}
	for _, t in triangles do
		local a, b, c = t[1] - center, t[2] - center, t[3] - center
		local face = mesh:AddTriangle(mesh:AddVertex(a), mesh:AddVertex(b), mesh:AddVertex(c))
		local key = t[4]:ToHex()
		colorIds[key] = colorIds[key] or mesh:AddColor(t[4], 1)
		mesh:SetFaceColors(face, { colorIds[key], colorIds[key], colorIds[key] })
		local normal = mesh:AddNormal((b - a):Cross(c - a).Unit)
		mesh:SetFaceNormals(face, { normal, normal, normal })
	end
	-- bake it like the terrain does, so it does not sit in the small editable mesh budget
	local content = Content.fromObject(mesh)
	local baked = false
	pcall(function()
		local result, stored = AssetService:CreateDataModelContentAsync(content)
		if result == Enum.CreateContentResult.Success then
			content = stored
			baked = true
		end
	end)
	local body = AssetService:CreateMeshPartAsync(content, { CollisionFidelity = Enum.CollisionFidelity.Box })
	if baked then
		mesh:Destroy()
	end
	body.Anchored = true
	body.CanCollide = false
	body.CanQuery = false
	body.CanTouch = false
	body.CastShadow = false
	body.Material = Enum.Material.SmoothPlastic
	body.Color = Color3.new(1, 1, 1)
	body.CFrame = CFrame.new(center)
	return body
end

-- the same shape from thin wedges, for when the engine will not make meshes
local function wedgeRocket(model)
	for _, t in rocketTriangles() do
		local a, b, c, color = t[1], t[2], t[3], t[4]
		local drop = (b - a):Cross(c - a).Unit * 0.05
		a, b, c = a - drop, b - drop, c - drop
		-- put the longest edge opposite `a`, then split into two right triangles
		local ab, ac, bc = (b - a).Magnitude, (c - a).Magnitude, (c - b).Magnitude
		if ab > ac and ab > bc then
			c, a = a, c
		elseif ac > bc and ac > ab then
			a, b = b, a
		end
		local u, v, w = b - a, c - a, c - b
		local right = v:Cross(u).Unit
		local up = w:Cross(right).Unit
		local back = w.Unit
		local height = math.abs(u:Dot(up))
		part(model, Vector3.new(0.1, height, math.abs(u:Dot(back))), CFrame.fromMatrix((a + b) / 2, right, up, back), color, "Wedge")
		part(model, Vector3.new(0.1, height, math.abs(v:Dot(back))), CFrame.fromMatrix((a + c) / 2, -right, up, -back), color, "Wedge")
	end
	local root = part(model, Vector3.one, CFrame.new(0, 8, 0), WHITE)
	root.Transparency = 1
	return root
end

local template = nil

-- built upright with its feet at the origin
local function buildRocket()
	if not template then
		local model = Instance.new("Model")
		model.Name = "Rocket"
		local ok, body = pcall(rocketMesh)
		if ok then
			body.Parent = model
		else
			warn("Rocket mesh unavailable, building it from wedges: " .. tostring(body))
			body = wedgeRocket(model)
		end
		body.PivotOffset = body.CFrame:Inverse()
		model.PrimaryPart = body
		template = model
	end
	return template:Clone()
end

-- hexagon flames: three thin bars turned 60 degrees make a flat hexagon
local flames = {}
local fx = Instance.new("Folder")
fx.Name = "RocketFx"
fx.Parent = workspace
local HOT, WARM, COOL = rgb(255, 240, 130), rgb(255, 140, 40), rgb(230, 60, 50)

-- with `anchor`, position and velocity are measured from the rocket, so the flame rides with it
local function hexagon(position, velocity, size, life, color, anchor)
	if #flames > 160 or not GameSettings.get("vfx") then
		return
	end
	local bars = {}
	for i = 1, 3 do
		bars[i] = part(fx, Vector3.one, CFrame.new(position), color or HOT, nil, Enum.Material.Neon)
	end
	table.insert(flames, {
		bars = bars,
		position = position,
		velocity = velocity,
		size = size,
		life = life,
		age = 0,
		spin = math.random() * math.pi,
		fire = color == nil,
		anchor = anchor,
	})
end

RunService.RenderStepped:Connect(function(dt)
	local camera = workspace.CurrentCamera
	for index = #flames, 1, -1 do
		local flame = flames[index]
		flame.age += dt
		local t = flame.age / flame.life
		if t >= 1 then
			for _, bar in flame.bars do
				bar:Destroy()
			end
			table.remove(flames, index)
			continue
		end
		flame.position += flame.velocity * dt
		flame.spin += dt * 4
		local side = flame.size * (1 - t * 0.8)
		local at = if flame.anchor then flame.anchor:GetPivot():PointToWorldSpace(flame.position) else flame.position
		local face = CFrame.lookAt(at, camera.CFrame.Position)
		local color = if not flame.fire then nil elseif t < 0.5 then HOT:Lerp(WARM, t * 2) else WARM:Lerp(COOL, t * 2 - 1)
		for i, bar in flame.bars do
			bar.Size = Vector3.new(side, side * 1.732, 0.1 + i * 0.01)
			bar.CFrame = face * CFrame.Angles(0, 0, flame.spin + i * math.pi / 3)
			bar.Transparency = t * t
			if color then
				bar.Color = color
			end
		end
	end
end)

local function exhaust(position, amount)
	for _ = 1, amount do
		local drift = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 9
		hexagon(position + drift * 0.15, drift - UP * (14 + math.random() * 10), 0.9 + math.random(), 0.45 + math.random() * 0.4)
	end
end

-- a jet fixed under the rocket; `speed` pushes it out faster
local function thrust(rocket, amount, speed)
	for _ = 1, amount do
		local drift = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 5
		local down = UP * (30 + math.random() * 20) * speed
		hexagon(Vector3.new(drift.X * 0.2, 1.5, drift.Z * 0.2), drift - down, 1.2 + math.random(), 0.22 + math.random() * 0.15, nil, rocket)
	end
end

local SMOKE = { rgb(230, 232, 244), rgb(190, 194, 212), rgb(150, 154, 176) }

local function smoke(ground, amount, push)
	for _ = 1, amount do
		local angle = math.random() * math.pi * 2
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local velocity = out * push * (0.5 + math.random()) + UP * (1 + math.random() * 4)
		hexagon(ground + out * 3 + UP * 0.8, velocity, 1.4 + math.random() * 1.8, 0.8 + math.random() * 0.8, SMOKE[math.random(#SMOKE)])
	end
end

local function padCFrame(seed, segment)
	local z = (segment + 1) * SEGMENT - 12
	local spot = MapGenerator.trailAt(seed, z)
	return CFrame.new(spot + UP * 0.2)
end

local function ease(t)
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

local flying = false
local pad = buildRocket()
local prompt = Instance.new("ProximityPrompt")
prompt.ActionText = "Launch"
prompt.ObjectText = "Rocket"
prompt.HoldDuration = 0.4
prompt.RequiresLineOfSight = false
prompt.MaxActivationDistance = 16
prompt.Parent = pad.PrimaryPart

local padLock = Instance.new("BillboardGui")
padLock.Size = UDim2.fromScale(5, 5)
padLock.StudsOffsetWorldSpace = Vector3.new(0, 1, 0)
padLock.AlwaysOnTop = true
padLock.Parent = pad.PrimaryPart
local lockText = Instance.new("TextLabel")
lockText.BackgroundTransparency = 1
lockText.Size = UDim2.fromScale(1, 1)
lockText.TextScaled = true
lockText.Text = "\u{1F512}"
lockText.Parent = padLock

local padSegment = nil
prompt.Triggered:Connect(function()
	if padSegment and not flying then
		launch:FireServer(padSegment)
	end
end)

local ALTITUDE = 2400
-- moments in seconds: lift off, leave for the next world, touch down
local IGNITE, SWITCH, LAND = 1.2, 6, 10.8

local function setHidden(character, hide)
	if not character then
		return
	end
	for _, piece in character:GetDescendants() do
		if piece:IsA("BasePart") or piece:IsA("Decal") then
			piece.LocalTransparencyModifier = if hide then 1 else 0
		end
	end
end

local function flight(who, segment, duration)
	local seed = ReplicatedStorage:GetAttribute("MapSeed")
	local from = padCFrame(seed, segment).Position
	local to = MapGenerator.spawnCFrame(seed, (segment + 1) * SEGMENT + 30).Position
	local mine = who == player
	local rocket = buildRocket()
	rocket:PivotTo(CFrame.new(from))
	rocket.Parent = fx
	local camera = workspace.CurrentCamera
	if mine then
		flying = true
		pad.Parent = nil
		camera.CameraType = Enum.CameraType.Scriptable
		player:SetAttribute("ViewSegment", segment)
	end

	local start = os.clock()
	local carry = 0
	local dt = 0
	while os.clock() - start < LAND do
		local t = os.clock() - start
		local down = t >= SWITCH
		-- onlookers only see the leg that happens in their own world
		local view = player:GetAttribute("ViewSegment")
		local seen = mine or not down
		rocket.Parent = if seen then fx else nil

		local position, eye, look
		if not down then
			-- climb faster and faster until the ground is gone
			local u = math.clamp((t - IGNITE) / (SWITCH - IGNITE), 0, 1)
			position = from + UP * ALTITUDE * u ^ 2.4
			if t < IGNITE then
				position += Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 0.5
			end
			-- the camera swings underneath, so it ends up facing open space
			eye = position + Vector3.new(30, 14 - 52 * ease(u * 1.5), -34)
			look = position + UP * (7 + 14 * ease(u))
		else
			-- brake into a soft touchdown
			local u = math.clamp((t - SWITCH) / (LAND - SWITCH), 0, 1)
			position = to + UP * ALTITUDE * (1 - u) ^ 3
			eye = position + Vector3.new(30, -38 + 54 * ease((u - 0.2) / 0.6), -34)
			look = position + UP * (20 - 13 * ease((u - 0.2) / 0.6))
		end
		rocket:PivotTo(CFrame.new(position))

		if mine then
			-- space hides the swap from one world to the other
			local inSpace = t > SWITCH - 1.3 and t < SWITCH + 1
			player:SetAttribute("InSpace", inSpace or nil)
			if down and view ~= segment + 1 then
				player:SetAttribute("ViewSegment", segment + 1)
			end
			camera.CFrame = CFrame.lookAt(eye, look)
			if inSpace then
				for _ = 1, 2 do
					local spot = position + Vector3.new(math.random(-70, 70), math.random(-20, 60), math.random(10, 70))
					local rush = UP * (if down then 190 else -190)
					hexagon(spot, rush, 0.4, 0.5, rgb(255, 255, 255))
				end
			end
		end

		-- braking burns harder the closer the ground gets
		local braking = down and math.clamp((t - SWITCH) / (LAND - SWITCH), 0, 1) or 0
		carry += dt * (if down then 60 + 90 * braking else 80)
		local amount = math.floor(carry)
		carry -= amount
		if seen then
			if t < IGNITE then
				exhaust(position + UP * 1.5, amount)
				smoke(from, amount // 2, 14)
			else
				thrust(rocket, amount, if down then 1 + 1.5 * braking else 1)
			end
		end

		setHidden(who.Character, true)
		dt = RunService.RenderStepped:Wait()
	end

	rocket.Parent = fx
	rocket:PivotTo(CFrame.new(to))
	if not mine and player:GetAttribute("ViewSegment") == nil then
		local body = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not body or math.floor(body.Position.Z / SEGMENT) ~= segment + 1 then
			rocket:Destroy()
			setHidden(who.Character, false)
			return
		end
	end

	-- touchdown: one big burst, then the engine vents
	smoke(to, 45, 22)
	local landed = os.clock()
	while os.clock() - landed < 1.8 do
		local age = os.clock() - landed
		if math.random() < 0.7 * (1 - age / 1.8) then
			smoke(to, 2, 7)
		end
		if mine then
			local shake = math.max(0.35 - age, 0) * 2
			local jolt = Vector3.new(math.random() - 0.5, math.random() - 0.5, 0) * shake
			camera.CFrame = CFrame.lookAt(to + Vector3.new(30, 16, -34) + jolt, to + UP * 7)
		end
		setHidden(who.Character, true)
		RunService.RenderStepped:Wait()
	end

	if mine then
		-- wait for the server to set us down before looking through our own eyes
		local deadline = os.clock() + math.max(duration - LAND, 1) + 3
		while os.clock() < deadline do
			local body = who.Character and who.Character:FindFirstChild("HumanoidRootPart")
			if body and body.Position.Z >= (segment + 1) * SEGMENT then
				break
			end
			RunService.RenderStepped:Wait()
		end
		player:SetAttribute("InSpace", nil)
		player:SetAttribute("ViewSegment", nil)
		camera.CameraType = Enum.CameraType.Custom
		flying = false
	end
	setHidden(who.Character, false)

	task.wait(1)
	for i = 1, 20 do
		for _, piece in rocket:GetDescendants() do
			if piece:IsA("BasePart") then
				piece.Transparency = math.max(piece.Transparency, i / 20)
			end
		end
		task.wait(0.03)
	end
	rocket:Destroy()
end

launch.OnClientEvent:Connect(flight)

while true do
	local seed = ReplicatedStorage:GetAttribute("MapSeed")
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local frontier = player:GetAttribute("GateSegment")
	if seed and root and frontier and not flying then
		local here = math.floor(math.max(root.Position.Z, 0) / SEGMENT)
		if Biomes.isRocket(here) and here <= frontier then
			local ready = here < frontier or player:GetAttribute("RocketReady") == true
			padSegment = here
			pad:PivotTo(padCFrame(seed, here))
			pad.Parent = workspace
			prompt.Enabled = ready
			padLock.Enabled = not ready
		else
			padSegment = nil
			pad.Parent = nil
		end
	end
	task.wait(0.2)
end
