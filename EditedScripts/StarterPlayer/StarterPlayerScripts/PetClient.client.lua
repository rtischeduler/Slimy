local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Slimes = ReplicatedStorage:WaitForChild("Slimes")
local SlimeKinds = require(Slimes:WaitForChild("SlimeKinds"))
local SlimeModel = require(Slimes:WaitForChild("SlimeModel"))
local PetConfig = require(Slimes:WaitForChild("PetConfig"))
local MapGenerator = require(ReplicatedStorage:WaitForChild("Map"):WaitForChild("MapGenerator"))
local PolyArt = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("PolyArt"))
local buy = ReplicatedStorage:WaitForChild("BuyPetJar")

local rgb = Color3.fromRGB
local UP = Vector3.new(0, 1, 0)
local WHITE = rgb(255, 255, 255)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local function make(className, parent, properties)
	local instance = Instance.new(className)
	for key, value in properties do
		instance[key] = value
	end
	instance.Parent = parent
	return instance
end

local function label(parent, value, position, size, color)
	local text = make("TextLabel", parent, {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = position,
		Size = size,
		FontFace = Font.new(PolyArt.Font),
		Text = value,
		TextScaled = true,
		TextColor3 = color or WHITE,
	})
	make("UIStroke", text, { Color = PolyArt.Ink, Thickness = 2 })
	return text
end

local function piece(parent, from, to, radius, sides, color, transparency)
	local triangles = {}
	MapGenerator.prism(triangles, UP * from, UP * to, radius, radius, sides, color, 0)
	local part, center = SlimeModel.meshTemplate(triangles, true)
	part.Transparency = transparency or 0
	part.CFrame = CFrame.new(center)
	part.Parent = parent
	return { part = part, center = center }
end

local function jar(parent, color)
	return {
		contents = piece(parent, 0.2, 2.5, 1.5, 8, color),
		glass = piece(parent, 0, 3.2, 1.75, 8, rgb(210, 240, 255), 0.7),
		rim = piece(parent, 3.2, 3.55, 1.35, 8, rgb(170, 214, 236)),
		lid = piece(parent, 3.55, 4.2, 1.6, 8, rgb(190, 122, 72)),
	}
end

local function viewport(parent, properties, eye, look)
	local frame = make("ViewportFrame", parent, properties)
	frame.BackgroundTransparency = 1
	frame.Ambient = rgb(180, 180, 195)
	frame.LightColor = WHITE
	frame.LightDirection = Vector3.new(-0.4, -1, 0.7)
	local camera = make("Camera", frame, { FieldOfView = 35, CFrame = CFrame.lookAt(eye, look) })
	frame.CurrentCamera = camera
	return frame
end

local overlay = make("ScreenGui", playerGui, {
	Name = "PetReveal",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 10,
})

local revealing = false

local function reveal(pet)
	local rarity = PetConfig.Rarities[pet.rarity]
	local kind = SlimeKinds[pet.biome][pet.kind]

	local shade = make("TextButton", overlay, {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = rgb(16, 14, 28),
		BackgroundTransparency = 0.35,
		AutoButtonColor = false,
		Text = "",
	})
	local view = viewport(shade, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.46),
		Size = UDim2.fromScale(0.9, 0.7),
	}, Vector3.new(0, 7, -20), Vector3.new(0, 3, 0))
	local scale = make("UIScale", view, {})

	local parts = jar(view, rarity.color)
	local slimePart, center = SlimeModel.pet(kind, pet.face)
	local size = slimePart.Size

	local start = os.clock()
	local named = false
	while true do
		local t = os.clock() - start
		if t < 1.3 then
			local power = (t / 1.3) ^ 2 * 0.28
			local tilt = CFrame.Angles(0, 0, math.sin(t * 34) * power)
			for _, item in parts do
				item.part.CFrame = tilt * CFrame.new(item.center)
			end
		else
			local open = t - 1.3
			local lid = parts.lid
			lid.part.CFrame = CFrame.new(lid.center + Vector3.new(open * 7, open * 14 - open * open * 12, 0)) * CFrame.Angles(0, 0, -open * 9)

			local hop = math.clamp((open - 0.15) / 0.7, 0, 1)
			if open > 0.15 then
				slimePart.Parent = view
				local grow = 0.4 + 0.6 * hop
				local position = Vector3.new(0, 0.4, 0):Lerp(Vector3.new(0, 0, -5), hop) + UP * math.sin(hop * math.pi) * 3
				local spin = if open > 0.85 then (open - 0.85) * 3.5 else 0
				slimePart.Size = size * grow
				slimePart.CFrame = CFrame.new(position) * CFrame.Angles(0, spin, 0) * CFrame.new(center * grow)
			end
			if hop >= 1 then
				for _, item in parts do
					item.part.Transparency = 1
				end
			end
			if open > 0.9 and not named then
				named = true
				label(shade, kind.name .. "  " .. pet.face, UDim2.fromScale(0.5, 0.78), UDim2.fromScale(0.8, 0.07))
				label(shade, rarity.name, UDim2.fromScale(0.5, 0.86), UDim2.fromScale(0.6, 0.06), rarity.color)
			end
		end
		if t > 4.6 then
			break
		end
		RunService.RenderStepped:Wait()
	end

	local leave = TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = 0 })
	leave:Play()
	leave.Completed:Wait()
	shade:Destroy()
end

local function setupShop()
	local slot = playerGui:WaitForChild("Menus"):FindFirstChild("PetsSlot", true)
	while not slot do
		task.wait(0.2)
		slot = playerGui.Menus:FindFirstChild("PetsSlot", true)
	end

	local button = make("TextButton", slot, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "" })
	label(button, "Pets", UDim2.fromScale(0.5, 0.1), UDim2.fromOffset(130, 30))
	local view = viewport(button, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.18),
		Size = UDim2.fromOffset(130, 100),
	}, Vector3.new(0, 5, -12), Vector3.new(0, 2.1, 0))
	local price = label(button, PetConfig.Price .. " Coins", UDim2.fromScale(0.5, 0.7), UDim2.fromOffset(130, 26), rgb(255, 220, 80))
	for index, rarity in PetConfig.Rarities do
		label(button, rarity.chance .. "%", UDim2.fromOffset(19 + (index - 1) * 28, 190), UDim2.fromOffset(28, 16), rarity.color)
	end

	local ok, message = pcall(function()
		local parts = jar(view, PetConfig.Rarities[1].color)
		local shown = {}
		for index, rarity in PetConfig.Rarities do
			shown[index] = if index == 1 then parts.contents else piece(view, 0.2, 2.5, 1.5, 8, rarity.color)
			shown[index].part.Transparency = if index == 1 then 0 else 1
		end
		task.spawn(function()
			local current = 1
			while true do
				task.wait(1)
				shown[current].part.Transparency = 1
				current = current % #shown + 1
				shown[current].part.Transparency = 0
			end
		end)
	end)
	if not ok then
		warn("Jar preview unavailable: " .. tostring(message))
	end

	button.Activated:Connect(function()
		if revealing then
			return
		end
		revealing = true
		local sent, pet, reason = pcall(buy.InvokeServer, buy)
		if sent and pet then
			local shown, problem = pcall(reveal, pet)
			if not shown then
				warn("Pet reveal failed: " .. tostring(problem))
				overlay:ClearAllChildren()
			end
		else
			price.Text = if sent then reason else "Try again"
			task.wait(1.5)
			price.Text = PetConfig.Price .. " Coins"
		end
		revealing = false
	end)
end

task.spawn(setupShop)

local folder = make("Folder", workspace, { Name = "PetVisuals" })
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = { workspace:WaitForChild("Trail") }

local followers = {}

local function drop(owner)
	local follower = followers[owner]
	if follower then
		follower.part:Destroy()
		followers[owner] = nil
	end
end

Players.PlayerRemoving:Connect(drop)

local function follow(owner, root, value, now)
	local follower = followers[owner]
	if not follower or follower.value ~= value then
		drop(owner)
		local data = string.split(value, "|")
		local kinds = SlimeKinds[data[1]]
		local kind = kinds and kinds[tonumber(data[2])]
		if not kind then
			return
		end
		local part, center = SlimeModel.pet(kind, data[3])
		local scale = kind.scale * 0.42
		follower = {
			value = value,
			part = part,
			center = center * scale,
			size = part.Size * scale,
			from = root.Position,
			to = root.Position - UP * 3,
			start = 0,
			facing = root.CFrame.LookVector,
		}
		followers[owner] = follower
		part.Parent = folder
	end

	local goal = root.CFrame:PointToWorldSpace(Vector3.new(3, -3, 4))
	local t = (now - follower.start) / 0.24
	if t >= 1.15 then
		local offset = goal - follower.to
		if offset.Magnitude > 60 then
			follower.from, follower.to = goal, goal
		elseif Vector3.new(offset.X, 0, offset.Z).Magnitude > 1.5 then
			local step = offset.Unit * math.min(offset.Magnitude, 7)
			local spot = follower.to + step
			local hit = workspace:Raycast(Vector3.new(spot.X, root.Position.Y + 8, spot.Z), -UP * 30, params)
			follower.from = follower.to
			follower.to = if hit then hit.Position else Vector3.new(spot.X, goal.Y, spot.Z)
			follower.start = now
			local flat = Vector3.new(step.X, 0, step.Z)
			if flat.Magnitude > 0.1 then
				follower.facing = flat.Unit
			end
			t = 0
		end
	end

	t = math.clamp(t, 0, 1)
	local air = math.sin(t * math.pi)
	local position = follower.from:Lerp(follower.to, t) + UP * air * 1.6
	local stretch = 1 + air * 0.18
	follower.part.Size = follower.size * Vector3.new(1 / math.sqrt(stretch), stretch, 1 / math.sqrt(stretch))
	follower.part.CFrame = CFrame.lookAlong(position, follower.facing) * CFrame.new(follower.center)
end

RunService.RenderStepped:Connect(function()
	local now = os.clock()
	for _, owner in Players:GetPlayers() do
		local value = owner:GetAttribute("Pet")
		local character = owner.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if value and root and not (owner == player and revealing) then
			follow(owner, root, value, now)
		else
			drop(owner)
		end
	end
end)
