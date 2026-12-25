local AssetService = game:GetService("AssetService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local MapGenerator = require(ReplicatedStorage:WaitForChild("Map"):WaitForChild("MapGenerator"))
local PolyArt = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("PolyArt"))
local SlimeMotion = require(ReplicatedStorage:WaitForChild("Slimes"):WaitForChild("SlimeMotion"))
local Upgrades = require(ReplicatedStorage:WaitForChild("Upgrades"):WaitForChild("UpgradeConfig"))
local remote = ReplicatedStorage:WaitForChild("CoinDrop")
local Sfx = require(ReplicatedStorage:WaitForChild("Sfx"))

local rgb = Color3.fromRGB
local UP = Vector3.new(0, 1, 0)
local PICKUP = 10
local LIFETIME = 60

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local panel = playerGui:WaitForChild("Menus"):WaitForChild("CoinCounter"):WaitForChild("Panel")
local icon = panel:WaitForChild("Icon")
local amount = panel:WaitForChild("Amount")
local bounce = panel:WaitForChild("Bounce")

-- "2x" tag on the coin icon, shown to 2x Coins pass owners
local badge = Instance.new("TextLabel")
badge.Name = "Double"
badge.BackgroundTransparency = 1
badge.AnchorPoint = Vector2.new(0.5, 0.5)
badge.Position = UDim2.fromScale(0.78, 0.8)
badge.Size = UDim2.fromOffset(30, 20)
badge.Rotation = -10
badge.FontFace = Font.new(PolyArt.Font)
badge.Text = "2x"
badge.TextSize = 20
badge.TextColor3 = rgb(255, 255, 255)
badge.ZIndex = 2
local outline = Instance.new("UIStroke")
outline.Color = PolyArt.Ink
outline.Thickness = 2
outline.Parent = badge
badge.Parent = icon

local function renderBadge()
	badge.Visible = player:GetAttribute("DoubleCoins") == true
end
player:GetAttributeChangedSignal("DoubleCoins"):Connect(renderBadge)
renderBadge()

local gui = Instance.new("ScreenGui")
gui.Name = "CoinFlight"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ScreenInsets = Enum.ScreenInsets.None
gui.DisplayOrder = 5
gui.Parent = playerGui

local folder = Instance.new("Model")
folder.Name = "CoinVisuals"
folder.Parent = workspace

local function buildTemplate()
	local mesh = AssetService:CreateEditableMesh()
	assert(mesh, "EditableMesh memory budget exceeded")
	local function face(a, b, c, color)
		local triangle = mesh:AddTriangle(mesh:AddVertex(a), mesh:AddVertex(b), mesh:AddVertex(c))
		local normal = mesh:AddNormal((b - a):Cross(c - a).Unit)
		mesh:SetFaceNormals(triangle, { normal, normal, normal })
		local id = mesh:AddColor(color, 1)
		mesh:SetFaceColors(triangle, { id, id, id })
	end
	local function point(k, radius, z)
		local angle = k / 10 * math.pi * 2
		return Vector3.new(math.cos(angle) * radius, math.sin(angle) * radius, z)
	end
	local gold, edge, shine = rgb(255, 206, 62), rgb(232, 160, 32), rgb(255, 236, 140)
	for k = 0, 9 do
		local n = k + 1
		face(point(k, 1.1, -0.18), point(n, 1.1, -0.18), point(n, 1.1, 0.18), edge)
		face(point(k, 1.1, -0.18), point(n, 1.1, 0.18), point(k, 1.1, 0.18), edge)
		for _, side in { -1, 1 } do
			local function quad(a, b, c, d, color)
				if side == 1 then
					face(a, b, c, color)
					face(a, c, d, color)
				else
					face(a, c, b, color)
					face(a, d, c, color)
				end
			end
			local z = 0.18 * side
			quad(point(k, 0.82, z), point(k, 1.1, z), point(n, 1.1, z), point(n, 0.82, z), edge)
			local middle = Vector3.new(0, 0, 0.3 * side)
			if side == 1 then
				face(middle, point(k, 0.82, z), point(n, 0.82, z), if k % 2 == 0 then gold else shine)
			else
				face(middle, point(n, 0.82, z), point(k, 0.82, z), if k % 2 == 0 then gold else shine)
			end
		end
	end
	return AssetService:CreateMeshPartAsync(Content.fromObject(mesh), {
		CollisionFidelity = Enum.CollisionFidelity.Box,
	})
end

local ok, template = pcall(buildTemplate)
if not ok then
	warn("Coin mesh unavailable: " .. tostring(template))
	template = Instance.new("Part")
	template.Size = Vector3.new(2.2, 2.2, 0.4)
	template.Color = rgb(255, 206, 62)
end
template.Anchored = true
template.CanCollide = false
template.CanTouch = false
template.CanQuery = false
template.CastShadow = false
-- Neon ignores the sun and map shade, so coins stay bright everywhere.
template.Material = Enum.Material.Neon

local image = PolyArt.image(PolyArt.icon("Coin", 64))

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = { workspace:WaitForChild("Trail") }

-- Each coin draws its own shadow, so it looks the same in sun or shade.
local shadowTemplate = Instance.new("Part")
shadowTemplate.Shape = Enum.PartType.Cylinder
shadowTemplate.Anchored = true
shadowTemplate.CanCollide = false
shadowTemplate.CanTouch = false
shadowTemplate.CanQuery = false
shadowTemplate.CastShadow = false
shadowTemplate.Material = Enum.Material.SmoothPlastic
shadowTemplate.Color = Color3.new(0, 0, 0)

local shadows = Instance.new("Folder")
shadows.Name = "CoinShadows"
shadows.Parent = workspace

local coins = {}

local function placeShadow(coin, position)
	local normal = coin.normal
	local floor = coin.floor
	-- Follow the slope: find the ground plane's height under the coin.
	local y = floor.Y - (normal.X * (position.X - floor.X) + normal.Z * (position.Z - floor.Z)) / math.max(normal.Y, 0.2)
	local lift = math.clamp((position.Y - y - 1.6) / 4, 0, 1)
	local size = 2 * (1 - lift * 0.45)
	local side = normal:Cross(Vector3.zAxis).Unit
	coin.shadow.Size = Vector3.new(0.05, size, size)
	coin.shadow.Transparency = 0.55 + lift * 0.3
	coin.shadow.CFrame = CFrame.fromMatrix(Vector3.new(position.X, y, position.Z) + normal * 0.06, normal, side)
end
local flying = 0

local function render()
	amount.Text = tostring(math.max((player:GetAttribute("Coins") or 0) - flying, 0))
end
player:GetAttributeChangedSignal("Coins"):Connect(render)
render()

local function arrive(value)
	Sfx.play("CoinBalance")
	flying -= value
	render()
	bounce.Scale = 1.25
	TweenService:Create(bounce, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

local function flyToCounter(position, value)
	local camera = workspace.CurrentCamera
	local point = camera:WorldToViewportPoint(position)
	if point.Z < 0 then
		-- a pet can collect behind the camera: fly in from the bottom of the screen
		point = Vector3.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y, 0)
	end
	local sprite = Instance.new(if image then "ImageLabel" else "Frame")
	sprite.AnchorPoint = Vector2.new(0.5, 0.5)
	sprite.Position = UDim2.fromOffset(point.X, point.Y)
	sprite.Size = UDim2.fromOffset(56, 56)
	sprite.BorderSizePixel = 0
	if image then
		sprite.BackgroundTransparency = 1
		sprite.ImageContent = Content.fromObject(image)
	else
		sprite.BackgroundColor3 = rgb(255, 206, 62)
	end
	sprite.Parent = gui

	local target = icon.AbsolutePosition + icon.AbsoluteSize / 2 - gui.AbsolutePosition
	local tween = TweenService:Create(sprite, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		Position = UDim2.fromOffset(target.X, target.Y),
		Size = UDim2.fromOffset(14, 14),
		Rotation = 360,
	})
	tween.Completed:Once(function()
		sprite:Destroy()
		arrive(value)
	end)
	tween:Play()
end

local function remove(id)
	coins[id].part:Destroy()
	coins[id].shadow:Destroy()
	coins[id] = nil
end

remote.OnClientEvent:Connect(function(kind, id, position)
	if kind == "drop" then
		local angle = math.random() * math.pi * 2
		local spot = position + Vector3.new(math.cos(angle), 0, math.sin(angle)) * (1 + math.random() * 3)
		local hit = workspace:Raycast(spot + UP * 8, -UP * 24, params)
		local part = template:Clone()
		part.CFrame = CFrame.new(position + UP * 2)
		part.Parent = folder
		local shadow = shadowTemplate:Clone()
		shadow.Parent = shadows
		coins[id] = {
			part = part,
			shadow = shadow,
			floor = if hit then hit.Position else position,
			normal = if hit then hit.Normal else UP,
			from = position + UP * 2,
			rest = (if hit then hit.Position else position) + UP * 1.6,
			born = os.clock(),
			phase = math.random() * 6,
			asked = 0,
		}
	elseif kind == "taken" and coins[id] then
		coins[id].taken = os.clock()
		coins[id].start = coins[id].part.Position
		coins[id].value = position -- "taken" sends what the coin was worth
		flying += position
		render()
		Sfx.play("CoinPickup")
	elseif kind == "clear" then
		for key, coin in coins do
			if coin.taken then
				flying -= coin.value
			end
			remove(key)
		end
		render()
	end
end)

local function petPosition(pet)
	return SlimeMotion.sample(pet, workspace:GetServerTimeNow()) + UP * 1.5
end

-- the first of your living pets within pickup range
local function petNear(position, range)
	local pets = workspace:FindFirstChild("Pets")
	for _, pet in if pets then pets:GetChildren() else {} do
		if pet:GetAttribute("Owner") == player.UserId and not pet:GetAttribute("Dead") then
			if (petPosition(pet) - position).Magnitude < range then
				return pet
			end
		end
	end
	return nil
end

RunService.RenderStepped:Connect(function()
	local clock = os.clock()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	for id, coin in coins do
		local age = clock - coin.born
		local spin = CFrame.Angles(0, clock * 3 + coin.phase, 0)
		if coin.taken then
			local t = math.min((clock - coin.taken) / 0.25, 1)
			local goal = if coin.collector and coin.collector.Parent
				then petPosition(coin.collector)
				elseif root then root.Position
				else coin.start
			local position = coin.start:Lerp(goal, t * t)
			coin.part.CFrame = CFrame.new(position) * spin
			coin.shadow.Transparency = 1
			if t >= 1 then
				flyToCounter(position, coin.value)
				remove(id)
			end
		elseif age > LIFETIME then
			remove(id)
		else
			local t = math.min(age / 0.45, 1)
			local position = coin.from:Lerp(coin.rest, t) + UP * math.sin(t * math.pi) * 3
			if t >= 1 then
				position += UP * math.sin(clock * 2.5 + coin.phase) * 0.25
				if root and clock - coin.asked > 1 then
					local range = PICKUP * Upgrades.value(player, "CoinMagnet")
					local mine = (root.Position - position).Magnitude < range
					local pet = not mine and petNear(position, range) or nil
					if mine or pet then
						coin.asked = clock
						coin.collector = pet
						remote:FireServer(id)
					end
				end
			end
			coin.part.CFrame = CFrame.new(position) * spin
			placeShadow(coin, position)
		end
	end
end)
