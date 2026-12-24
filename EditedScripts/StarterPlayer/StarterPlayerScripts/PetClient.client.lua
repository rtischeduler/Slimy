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
local equipRemote = ReplicatedStorage:WaitForChild("EquipPet")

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
	return { part = part, center = center, size = part.Size }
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
	ScreenInsets = Enum.ScreenInsets.None,
})

local revealing = false

local ground = RaycastParams.new()
ground.FilterType = Enum.RaycastFilterType.Include
ground.FilterDescendantsInstances = { workspace:WaitForChild("Trail") }

local stage = make("Folder", workspace, { Name = "PetJar" })

local function flyToInventory(kind, face, position)
	local button = playerGui.Menus:FindFirstChild("Dot", true).Parent
	local point = workspace.CurrentCamera:WorldToViewportPoint(position)
	local sprite = viewport(overlay, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(point.X, point.Y),
		Size = UDim2.fromOffset(160, 160),
	}, Vector3.new(0, 5, -14), Vector3.new(0, 2.2, 0))
	local part, center = SlimeModel.pet(kind, face)
	part.CFrame = CFrame.new(center)
	part.Parent = sprite

	local target = button.AbsolutePosition + button.AbsoluteSize / 2 - overlay.AbsolutePosition
	local tween = TweenService:Create(sprite, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		Position = UDim2.fromOffset(target.X, target.Y),
		Size = UDim2.fromOffset(20, 20),
	})
	tween:Play()
	tween.Completed:Wait()
	sprite:Destroy()

	local hover = button.Hover
	hover.Scale = 1.35
	TweenService:Create(hover, TweenInfo.new(0.4, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	local inventory = playerGui.Menus:FindFirstChild("PetSlot1", true)
	local window = inventory:FindFirstAncestorOfClass("ImageButton")
	button.Dot.Visible = not (window and window.Visible)
end

local function reveal(pet)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local rarity = PetConfig.Rarities[pet.rarity]
	local kind = SlimeKinds[pet.biome][pet.kind]

	local look = workspace.CurrentCamera.CFrame.LookVector * Vector3.new(1, 0, 1)
	look = if look.Magnitude > 0.1 then look.Unit else root.CFrame.LookVector
	local spot = root.Position + look * 9
	local hit = workspace:Raycast(spot + UP * 10, -UP * 40, ground)
	spot = if hit then hit.Position else spot - UP * 3
	local anchor = CFrame.lookAt(spot, Vector3.new(root.Position.X, spot.Y, root.Position.Z))

	local parts = jar(stage, rarity.color)
	local slimePart, center = SlimeModel.pet(kind, pet.face)
	local size = slimePart.Size
	local function place(item, scale, offset)
		item.part.Size = item.size * scale
		item.part.CFrame = anchor * offset * CFrame.new(item.center * scale)
	end
	for _, item in parts do
		place(item, 0.01, CFrame.identity)
	end

	local start = os.clock()
	local labels = {}
	local position = spot
	while true do
		local t = os.clock() - start
		if t < 1.8 then
			local scale = math.max(TweenService:GetValue(math.min(t / 0.5, 1), Enum.EasingStyle.Back, Enum.EasingDirection.Out), 0.01)
			local power = math.clamp((t - 0.5) / 1.3, 0, 1) ^ 2 * 0.28
			local tilt = CFrame.Angles(0, 0, math.sin(t * 34) * power)
			for _, item in parts do
				place(item, scale, tilt)
			end
		else
			local open = t - 1.8
			local shrink = math.max(1 - math.max(open - 0.9, 0) / 0.3, 0.01)
			for name, item in parts do
				if name ~= "lid" then
					place(item, shrink, CFrame.identity)
					if shrink <= 0.01 then
						item.part.Transparency = 1
					end
				end
			end
			local lid = parts.lid
			lid.part.Size = lid.size * shrink
			lid.part.CFrame = anchor * CFrame.new(lid.center + Vector3.new(open * 7, math.max(open * 14 - open * open * 12, -3.5), 0)) * CFrame.Angles(0, 0, -open * 9)
			lid.part.Transparency = if shrink <= 0.01 then 1 else 0

			if open > 0.15 then
				slimePart.Parent = stage
				local hop = math.min((open - 0.15) / 0.7, 1)
				local scale = 0.25 + 0.4 * hop
				position = anchor:PointToWorldSpace(Vector3.new(0, 0, -4 * hop) + UP * math.sin(hop * math.pi) * 4)
				local spin = math.max(open - 0.85, 0) * 5
				slimePart.Size = size * scale
				slimePart.CFrame = CFrame.new(position) * anchor.Rotation * CFrame.Angles(0, spin, 0) * CFrame.new(center * scale)
			end
			if open > 0.9 and #labels == 0 then
				table.insert(labels, label(overlay, kind.name .. "  " .. pet.face, UDim2.fromScale(0.5, 0.72), UDim2.fromScale(0.8, 0.06)))
				table.insert(labels, label(overlay, rarity.name, UDim2.fromScale(0.5, 0.79), UDim2.fromScale(0.6, 0.05), rarity.color))
			end
			if open > 2.6 then
				break
			end
		end
		RunService.RenderStepped:Wait()
	end

	local from = position
	local began = os.clock()
	local scaled = slimePart.Size
	while os.clock() - began < 0.3 do
		local t = (os.clock() - began) / 0.3
		position = from:Lerp(root.Position, t * t)
		slimePart.Size = scaled * (1 - t * 0.4)
		slimePart.CFrame = CFrame.new(position) * anchor.Rotation
		RunService.RenderStepped:Wait()
	end
	stage:ClearAllChildren()
	for _, item in labels do
		item:Destroy()
	end
	flyToInventory(kind, pet.face, position)
end

local function setupInventory()
	local menus = playerGui:WaitForChild("Menus")
	local count = menus:FindFirstChild("PetCount", true)
	while not count do
		task.wait(0.2)
		count = menus:FindFirstChild("PetCount", true)
	end
	local page = 0
	local pager = make("TextButton", count, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "" })

	local function refresh()
		local value = player:GetAttribute("PetInventory") or ""
		local list = if value == "" then {} else string.split(value, ";")
		local pages = math.max(math.ceil(#list / 18), 1)
		page %= pages
		count.Text = if pages > 1 then `{#list} pets  -  page {page + 1}/{pages} >` else `{#list} pets`
		local equipped = player:GetAttribute("Pet")
		local marked = false
		for index = 1, 18 do
			local slot = menus:FindFirstChild("PetSlot" .. index, true)
			local old = slot:FindFirstChild("Pet")
			if old then
				old:Destroy()
			end
			local entry = list[#list - page * 18 - index + 1]
			if not entry then
				continue
			end
			local data = string.split(entry, "|")
			local kind = SlimeKinds[data[1]][tonumber(data[2])]
			local button = make("TextButton", slot, { Name = "Pet", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "" })
			local view = viewport(button, { Size = UDim2.fromScale(1, 1) }, Vector3.new(0, 5, -14), Vector3.new(0, 2.2, 0))
			local part, center = SlimeModel.pet(kind, data[3])
			part.CFrame = CFrame.new(center)
			part.Parent = view
			make("UICorner", button, { CornerRadius = UDim.new(0, 10) })
			local active = entry == equipped and not marked
			marked = marked or active
			make("UIStroke", button, {
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Color = if active then WHITE else PetConfig.Rarities[tonumber(data[4])].color,
				Thickness = if active then 5 else 2,
			})
			button.Activated:Connect(function()
				equipRemote:FireServer(entry)
			end)
		end
	end

	pager.Activated:Connect(function()
		page += 1
		refresh()
	end)
	player:GetAttributeChangedSignal("PetInventory"):Connect(refresh)
	player:GetAttributeChangedSignal("Pet"):Connect(refresh)
	refresh()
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
			playerGui.Menus:SetAttribute("Close", os.clock())
			local shown, problem = pcall(reveal, pet)
			if not shown then
				warn("Pet reveal failed: " .. tostring(problem))
				overlay:ClearAllChildren()
				stage:ClearAllChildren()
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
task.spawn(setupInventory)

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
		if value and root then
			follow(owner, root, value, now)
		else
			drop(owner)
		end
	end
end)
