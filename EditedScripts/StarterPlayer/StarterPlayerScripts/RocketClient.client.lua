-- The rocket at the end of each rocket segment, and the flight to the next planet.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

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

-- built upright with its feet at the origin
local function buildRocket()
	local model = Instance.new("Model")
	model.Name = "Rocket"
	local upright = CFrame.Angles(0, 0, math.rad(90))
	local body = part(model, Vector3.new(9, 6, 6), CFrame.new(0, 7.5, 0) * upright, rgb(240, 244, 255), "Cylinder")
	part(model, Vector3.new(1, 6.4, 6.4), CFrame.new(0, 11, 0) * upright, rgb(240, 74, 84), "Cylinder")
	for step = 0, 4 do
		local width = 5.6 - step * 1.1
		part(model, Vector3.new(1, width, width), CFrame.new(0, 12.5 + step, 0) * upright, rgb(240, 74, 84), "Cylinder")
	end
	part(model, Vector3.new(2.4, 2.4, 2.4), CFrame.new(0, 8.5, -2.2), rgb(110, 220, 255), "Ball", Enum.Material.Neon)
	part(model, Vector3.new(1.4, 3.6, 3.6), CFrame.new(0, 2.4, 0) * upright, rgb(90, 90, 110), "Cylinder")
	for k = 0, 3 do
		local turn = CFrame.Angles(0, k * math.pi / 2, 0)
		part(model, Vector3.new(0.6, 5, 3), turn * CFrame.new(0, 2.8, -4.2), rgb(240, 74, 84), "Wedge")
	end
	model.PrimaryPart = body
	model.WorldPivot = CFrame.new()
	body.PivotOffset = body.CFrame:Inverse()
	return model
end

-- hexagon flames: three thin bars turned 60 degrees make a flat hexagon
local flames = {}
local HOT, WARM, COOL = rgb(255, 240, 130), rgb(255, 140, 40), rgb(230, 60, 50)

local function hexagon(position, velocity, size, life, color)
	if #flames > 90 then
		return
	end
	local bars = {}
	for i = 1, 3 do
		bars[i] = part(workspace, Vector3.one, CFrame.new(position), color or HOT, nil, Enum.Material.Neon)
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
		local face = CFrame.lookAt(flame.position, camera.CFrame.Position)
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

local function flight(who, segment, duration)
	local seed = ReplicatedStorage:GetAttribute("MapSeed")
	local from = padCFrame(seed, segment).Position
	local to = MapGenerator.spawnCFrame(seed, (segment + 1) * SEGMENT + 30).Position
	local mine = who == player
	local rocket = buildRocket()
	rocket:PivotTo(CFrame.new(from))
	rocket.Parent = workspace
	local camera = workspace.CurrentCamera
	if mine then
		flying = true
		pad.Parent = nil
		camera.CameraType = Enum.CameraType.Scriptable
	end

	local start = os.clock()
	local carry = 0
	local position = from
	while os.clock() - start < duration do
		local t = (os.clock() - start) / duration
		local previous = position
		-- shake, climb, cross, then come down upright on the next planet
		local lift = ease((t - 0.1) / 0.38) * (1 - ease((t - 0.6) / 0.36))
		local along = ease((t - 0.3) / 0.45)
		position = from:Lerp(to, along) + UP * lift * 130
		local shake = if t < 0.12 then Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 0.5 else Vector3.zero
		local step = position - previous
		local lean = math.clamp(step.Z * 0.25, -0.6, 0.6) * (1 - ease((t - 0.65) / 0.15))
		rocket:PivotTo(CFrame.new(position + shake) * CFrame.Angles(lean, 0, 0))

		carry += RunService.RenderStepped:Wait() * (if t < 0.96 then 55 else 0)
		local amount = math.floor(carry)
		carry -= amount
		exhaust(rocket:GetPivot() * Vector3.new(0, 1.5, 0), amount)

		if who.Character then
			for _, piece in who.Character:GetDescendants() do
				if piece:IsA("BasePart") or piece:IsA("Decal") then
					piece.LocalTransparencyModifier = 1
				end
			end
		end
		if mine then
			local eye = position + Vector3.new(34, 14, -30)
			camera.CFrame = camera.CFrame:Lerp(CFrame.lookAt(eye, position + UP * 7), 0.2)
		end
	end

	rocket:PivotTo(CFrame.new(to))
	for k = 1, 18 do
		local angle = k / 18 * math.pi * 2
		local out = Vector3.new(math.cos(angle), 0.15, math.sin(angle))
		hexagon(to + out * 3 + UP, out * 18, 2.2, 0.9, rgb(220, 224, 240))
	end
	task.wait(0.5)
	if who.Character then
		for _, piece in who.Character:GetDescendants() do
			if piece:IsA("BasePart") or piece:IsA("Decal") then
				piece.LocalTransparencyModifier = 0
			end
		end
	end
	if mine then
		camera.CameraType = Enum.CameraType.Custom
		flying = false
	end
	-- the empty rocket blasts off again and is gone
	for i = 1, 40 do
		rocket:PivotTo(CFrame.new(to + UP * (i * i * 0.12)))
		exhaust(to + UP * (i * i * 0.12 + 1.5), 1)
		RunService.RenderStepped:Wait()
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
