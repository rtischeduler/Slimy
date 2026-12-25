-- The sky of the planets: drifting rocks, shooting stars, and meteors that hit the ground.
local GameSettings = require(game:GetService("ReplicatedStorage"):WaitForChild("UI"):WaitForChild("GameSettings"))
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Map = ReplicatedStorage:WaitForChild("Map")
local Config = require(Map:WaitForChild("MapConfig"))
local Biomes = require(Map:WaitForChild("Biomes"))
local remote = ReplicatedStorage:WaitForChild("Meteor")

local player = Players.LocalPlayer
local SEGMENT = Config.ChunkLength * Config.ChunksPerBiome
local rgb = Color3.fromRGB
local rng = Random.new()

-- kept under the camera so the other-world filter leaves it alone
local folder = Instance.new("Folder")
folder.Name = "Meteors"
folder.Parent = workspace.CurrentCamera

local function part(size, color, material)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = material or Enum.Material.SmoothPlastic
	p.Color = color
	p.Size = size
	p.Parent = folder
	return p
end

-- a lumpy rock: three blocks knocked together at odd angles
local function rock(size)
	local pieces = {}
	for i = 1, 3 do
		local block = part(Vector3.new(size, size * 0.8, size * 0.9), rgb(112 - i * 12, 92 - i * 10, 104 - i * 9))
		pieces[i] = { part = block, turn = CFrame.Angles(i * 0.9, i * 1.7, i * 0.6) }
	end
	return pieces
end

local function place(pieces, cframe)
	for _, piece in pieces do
		piece.part.CFrame = cframe * piece.turn
	end
end

local function remove(pieces)
	for _, piece in pieces do
		piece.part:Destroy()
	end
end

local drifting, streaks, sparks, falling = {}, {}, {}, {}
local shake = 0
local nextStar = 0

local function inSpace()
	local segment = player:GetAttribute("ViewSegment")
	if not segment then
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		segment = root and math.floor(root.Position.Z / SEGMENT)
	end
	return segment ~= nil and segment >= #Biomes.Order and not player:GetAttribute("InSpace")
end

local function spark(position, velocity, size, life, color)
	if #sparks > 120 or not GameSettings.get("vfx") then
		return
	end
	local p = part(Vector3.one * size, color, Enum.Material.Neon)
	p.CFrame = CFrame.new(position) * CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0)
	table.insert(sparks, { part = p, velocity = velocity, size = size, life = life, age = 0 })
end

local function crash(target)
	for i = 1, 22 do
		local angle = rng:NextNumber(0, math.pi * 2)
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle)) * rng:NextNumber(6, 24)
		local color = if i % 3 == 0 then rgb(120, 96, 110) else rgb(255, rng:NextInteger(110, 220), 60)
		spark(target + Vector3.new(0, 1, 0), out + Vector3.new(0, rng:NextNumber(8, 26), 0), rng:NextNumber(0.6, 1.8), rng:NextNumber(0.5, 0.9), color)
	end
	local camera = workspace.CurrentCamera
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if camera and root then
		-- gentle, and fading out with distance
		shake = math.max(shake, math.clamp(1 - (root.Position - target).Magnitude / 90, 0, 1) * 0.5)
	end
end

remote.OnClientEvent:Connect(function(target, lands)
	local duration = math.max(lands - workspace:GetServerTimeNow(), 0.3)
	local ring = part(Vector3.new(0.2, 2, 2), rgb(255, 80, 60), Enum.Material.Neon)
	ring.Shape = Enum.PartType.Cylinder
	ring.Transparency = 0.6
	table.insert(falling, {
		rock = rock(3.6),
		ring = ring,
		target = target,
		from = target + Vector3.new(rng:NextNumber(-90, 90), 230, rng:NextNumber(40, 130)),
		duration = duration,
		age = 0,
	})
end)

RunService.RenderStepped:Connect(function(dt)
	local camera = workspace.CurrentCamera
	local space = inSpace() and GameSettings.get("vfx") -- sky rocks and shooting stars
	local eye = camera.CFrame.Position
	local now = os.clock()

	-- big rocks hang in the sky where the clouds used to be
	if space and #drifting == 0 then
		for i = 1, 10 do
			drifting[i] = {
				rock = rock(rng:NextNumber(4, 11)),
				offset = Vector3.new(rng:NextNumber(-220, 220), rng:NextNumber(55, 120), rng:NextNumber(-200, 300)),
				spin = rng:NextNumber(0.1, 0.5),
			}
		end
	elseif not space and #drifting > 0 then
		for _, item in drifting do
			remove(item.rock)
		end
		drifting = {}
	end
	for _, item in drifting do
		-- drift slowly and wrap around the camera
		local x = (item.offset.X + now * item.spin * 8 - eye.X + 220) % 440 - 220
		local z = (item.offset.Z - eye.Z + 200) % 500 - 200
		place(item.rock, CFrame.new(eye.X + x, item.offset.Y, eye.Z + z) * CFrame.Angles(now * item.spin, now * item.spin * 0.7, 0))
	end

	if space and now >= nextStar then
		nextStar = now + rng:NextNumber(0.25, 0.9)
		local velocity = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-0.5, -0.2), rng:NextNumber(-0.3, 0.3)).Unit * rng:NextNumber(180, 300)
		local streak = part(Vector3.new(0.5, 0.5, rng:NextNumber(14, 28)), rgb(220, 235, 255), Enum.Material.Neon)
		local position = eye + Vector3.new(rng:NextNumber(-200, 200), rng:NextNumber(70, 160), rng:NextNumber(60, 300))
		table.insert(streaks, { part = streak, position = position, velocity = velocity, age = 0 })
	end
	for index = #streaks, 1, -1 do
		local star = streaks[index]
		star.age += dt
		if star.age >= 1.1 then
			star.part:Destroy()
			table.remove(streaks, index)
		else
			star.position += star.velocity * dt
			star.part.CFrame = CFrame.lookAlong(star.position, star.velocity)
			star.part.Transparency = math.abs(star.age / 1.1 * 2 - 1)
		end
	end

	for index = #falling, 1, -1 do
		local meteor = falling[index]
		meteor.age += dt
		local t = math.min(meteor.age / meteor.duration, 1)
		-- slow out of orbit, then faster and faster
		local position = meteor.from:Lerp(meteor.target, t * t)
		place(meteor.rock, CFrame.new(position) * CFrame.Angles(meteor.age * 5, meteor.age * 3, 0))
		spark(position + rng:NextUnitVector() * 1.5, rng:NextUnitVector() * 4, rng:NextNumber(1, 2.4), 0.4, rgb(255, rng:NextInteger(120, 230), 50))
		local width = 4 + 14 * t
		meteor.ring.Size = Vector3.new(0.2, width, width)
		meteor.ring.CFrame = CFrame.new(meteor.target + Vector3.new(0, 0.4, 0)) * CFrame.Angles(0, 0, math.rad(90))
		if t >= 1 then
			crash(meteor.target)
			remove(meteor.rock)
			meteor.ring:Destroy()
			table.remove(falling, index)
		end
	end

	for index = #sparks, 1, -1 do
		local item = sparks[index]
		item.age += dt
		if item.age >= item.life then
			item.part:Destroy()
			table.remove(sparks, index)
		else
			item.part.Position += item.velocity * dt
			item.velocity -= Vector3.new(0, 30 * dt, 0)
			item.part.Size = Vector3.one * item.size * (1 - item.age / item.life)
		end
	end
end)

-- runs after the camera is placed; only shifts position, so aim never drifts
RunService:BindToRenderStep("MeteorShake", Enum.RenderPriority.Camera.Value + 2, function(dt)
	if shake < 0.01 or not GameSettings.get("vfx") then
		shake = 0
		return
	end
	local camera = workspace.CurrentCamera
	if camera.CameraType ~= Enum.CameraType.Scriptable then
		local t = os.clock() * 22
		camera.CFrame += Vector3.new(math.noise(t, 0), math.noise(0, t), math.noise(t, t)) * shake * 1.4
	end
	shake *= math.exp(-6 * dt)
end)
