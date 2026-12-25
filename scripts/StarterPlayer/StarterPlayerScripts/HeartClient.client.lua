local GameSettings = require(game:GetService("ReplicatedStorage"):WaitForChild("UI"):WaitForChild("GameSettings"))
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Sfx = require(ReplicatedStorage:WaitForChild("Sfx"))
local SlimeModel = require(ReplicatedStorage:WaitForChild("Slimes"):WaitForChild("SlimeModel"))

local rgb = Color3.fromRGB
local UP = Vector3.new(0, 1, 0)
local RED = rgb(255, 66, 100)
local PINK = rgb(255, 150, 176)

local player = Players.LocalPlayer
local rng = Random.new()
local hearts = {}
local template = nil

local function build()
	local outline = {
		{ 0, 0.55 }, { 0.45, 1 }, { 1, 1 }, { 1.35, 0.55 }, { 1.25, 0 }, { 0.7, -0.6 },
		{ 0, -1.25 }, { -0.7, -0.6 }, { -1.25, 0 }, { -1.35, 0.55 }, { -1, 1 }, { -0.45, 1 },
	}
	local shades = { RED, rgb(232, 40, 82), rgb(255, 96, 124), rgb(206, 30, 70) }
	local triangles = {}
	for index, point in outline do
		local after = outline[index % #outline + 1]
		local a = Vector3.new(point[1], point[2], 0) * 1.3
		local b = Vector3.new(after[1], after[2], 0) * 1.3
		for _, side in { -1, 1 } do
			local apex = Vector3.new(0, 0.1, side * 0.75) * 1.3
			local second, third = a, b
			if (second - apex):Cross(third - apex).Z * side < 0 then
				second, third = third, second
			end
			local shade = if side < 0 and (index == 10 or index == 11) then PINK else shades[index % #shades + 1]
			table.insert(triangles, { apex, second, third, shade })
		end
	end
	local ok, result = pcall(function()
		return (SlimeModel.meshTemplate(triangles, true))
	end)
	if ok then
		template = result
	else
		warn("Heart mesh unavailable: " .. tostring(result))
	end
end

local function plain(size, color)
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Size = size
	part.Color = color
	return part
end

local function model()
	if template then
		return template:Clone()
	end
	task.spawn(build)
	return plain(Vector3.new(2, 2, 0.8), RED)
end

local function popup(position, value)
	if not GameSettings.get("indicators") then
		return
	end
	local anchor = plain(Vector3.one * 0.2, RED)
	anchor.Transparency = 1
	anchor.Position = position
	anchor.Parent = workspace
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(7, 2)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.Parent = anchor
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = rgb(120, 255, 150)
	label.TextStrokeTransparency = 0
	label.Text = `+{value} HP`
	label.Parent = gui
	TweenService:Create(anchor, TweenInfo.new(0.9, Enum.EasingStyle.Quad), { Position = position + UP * 3.5 }):Play()
	TweenService:Create(label, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.6), {
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	}):Play()
	Debris:AddItem(anchor, 1.1)
end

local function burst(character, value)
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	if not GameSettings.get("vfx") then
		popup(root.Position + UP * 3, value)
		Sfx.play("CoinBalance")
		return
	end
	local glow = Instance.new("Highlight")
	glow.FillColor = PINK
	glow.FillTransparency = 0.25
	glow.OutlineColor = rgb(255, 255, 255)
	glow.Parent = character
	TweenService:Create(glow, TweenInfo.new(0.7), { FillTransparency = 1, OutlineTransparency = 1 }):Play()
	Debris:AddItem(glow, 0.75)

	for index = 1, 9 do
		local angle = index / 9 * math.pi * 2
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local mini = model()
		local size = mini.Size
		mini.Size = size * 0.35
		mini.CFrame = CFrame.lookAlong(root.Position + out, out)
		mini.Parent = workspace
		TweenService:Create(mini, TweenInfo.new(0.8, Enum.EasingStyle.Quad), {
			CFrame = CFrame.lookAlong(root.Position + out * 4.5 + UP * rng:NextNumber(2, 5), out),
			Size = size * 0.08,
			Transparency = 1,
		}):Play()
		Debris:AddItem(mini, 0.85)
	end

	local ring = plain(Vector3.new(0.2, 1, 1), PINK)
	ring.Shape = Enum.PartType.Cylinder
	ring.Transparency = 0.2
	ring.CFrame = CFrame.new(root.Position - UP * 2.6) * CFrame.Angles(0, 0, math.pi / 2)
	ring.Parent = workspace
	TweenService:Create(ring, TweenInfo.new(0.5, Enum.EasingStyle.Quad), { Size = Vector3.new(0.2, 14, 14), Transparency = 1 }):Play()
	Debris:AddItem(ring, 0.55)

	popup(root.Position + UP * 3, value)
	Sfx.play("CoinBalance")
end

ReplicatedStorage:WaitForChild("HeartDrop").OnClientEvent:Connect(function(id, from, to, start, flight)
	local part = model()
	part.CFrame = CFrame.new(from)
	part.Parent = workspace
	local light = Instance.new("PointLight")
	light.Color = RED
	light.Range = 10
	light.Brightness = 2
	light.Parent = part
	hearts[id] = { part = part, size = part.Size, from = from, to = to, start = start, flight = flight }
end)

ReplicatedStorage:WaitForChild("HeartTaken").OnClientEvent:Connect(function(id, userId, value)
	local heart = hearts[id]
	hearts[id] = nil
	if heart then
		heart.part:Destroy()
	end
	local other = userId and Players:GetPlayerByUserId(userId)
	if other then
		burst(other.Character, value)
	end
end)

RunService.RenderStepped:Connect(function()
	local now = workspace:GetServerTimeNow()
	for _, heart in hearts do
		local t = math.clamp((now - heart.start) / heart.flight, 0, 1)
		local position = heart.from:Lerp(heart.to + UP * 2.2, t) + UP * (32 * t * (1 - t))
		if t >= 1 then
			position += UP * math.sin(now * 3) * 0.5
		end
		local beat = 1 + 0.12 * math.max(math.sin(now * 7), 0)
		heart.part.Size = heart.size * beat
		heart.part.CFrame = CFrame.new(position) * CFrame.Angles(0, now * 2.2, 0)
	end
end)

build()
